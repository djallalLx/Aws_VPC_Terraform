"""Shared task board. The network boundary determines who can edit."""
import json
import os
import socket
import time
from contextlib import asynccontextmanager, contextmanager
from threading import Lock

import boto3
import psycopg
from fastapi import FastAPI, HTTPException, Response
from fastapi.responses import JSONResponse
from psycopg.rows import dict_row
from pydantic import BaseModel, ConfigDict, Field

secret_lock = Lock()
cached = None
expires = 0.0


def credentials(refresh=False):
    global cached, expires
    if not os.getenv("DB_SECRET"):
        return {"user": os.environ["POSTGRES_USER"], "password": os.environ["POSTGRES_PASSWORD"]}
    with secret_lock:
        if refresh or time.monotonic() >= expires:
            from botocore.config import Config
            client = boto3.client("secretsmanager", config=Config(
                connect_timeout=3, read_timeout=4, retries={"total_max_attempts": 2}))
            value = json.loads(client.get_secret_value(SecretId=os.environ["DB_SECRET"])["SecretString"])
            cached = {"user": value["username"], "password": value["password"]}
            expires = time.monotonic() + 300
        return cached


def connect():
    params = dict(host=os.environ["DB_HOST"], dbname="atelier", connect_timeout=5,
                  options="-c statement_timeout=5000", row_factory=dict_row)
    try:
        return psycopg.connect(**params, **credentials())
    except psycopg.OperationalError:
        if not os.getenv("DB_SECRET"):
            raise
        return psycopg.connect(**params, **credentials(refresh=True))


def migrate():
    with connect() as db:
        db.execute("SELECT pg_advisory_xact_lock(42107)")
        db.execute("""CREATE TABLE IF NOT EXISTS public.tasks (
            id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
            title varchar(140) NOT NULL CHECK (length(trim(title)) > 0),
            done boolean NOT NULL DEFAULT false,
            created_at timestamptz NOT NULL DEFAULT now())""")
        if not db.execute("SELECT 1 FROM pg_roles WHERE rolname='atelier_writer'").fetchone():
            db.execute("CREATE ROLE atelier_writer NOLOGIN")
        db.execute("GRANT atelier_writer TO CURRENT_USER")
        db.execute("GRANT USAGE ON SCHEMA public TO atelier_writer")
        db.execute("GRANT SELECT, INSERT, UPDATE, DELETE ON public.tasks TO atelier_writer")
        db.execute("GRANT USAGE ON SEQUENCE public.tasks_id_seq TO atelier_writer")


@contextmanager
def session():
    with connect() as db:
        db.execute("SET LOCAL ROLE atelier_writer")
        yield db


@asynccontextmanager
async def lifespan(app):
    migrate()
    yield


app = FastAPI(title="Atelier", version="1.0", lifespan=lifespan)


@app.exception_handler(psycopg.Error)
async def unavailable(request, error):
    return JSONResponse({"detail": "Base temporairement indisponible"}, status_code=503)


class Task(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True, extra="forbid", strict=True)
    title: str = Field(min_length=1, max_length=140)
    done: bool = False


@app.get("/health")
def alive():
    return {"status": "ok"}


@app.get("/api/status")
def status():
    with session() as db:
        db.execute("SELECT id FROM public.tasks LIMIT 1")
    return {"database": "ok", "instance": socket.gethostname()}


@app.get("/api/tasks")
def tasks(response: Response):
    response.headers["Cache-Control"] = "no-store"
    with session() as db:
        return db.execute("SELECT * FROM public.tasks ORDER BY id DESC").fetchall()


@app.post("/api/tasks", status_code=201)
def create(task: Task):
    with session() as db:
        return db.execute("INSERT INTO public.tasks(title,done) VALUES (%s,%s) RETURNING *",
                          (task.title, task.done)).fetchone()


@app.put("/api/tasks/{task_id}")
def replace(task_id: int, task: Task):
    with session() as db:
        row = db.execute("UPDATE public.tasks SET title=%s, done=%s WHERE id=%s RETURNING *",
                         (task.title, task.done, task_id)).fetchone()
        if not row:
            raise HTTPException(404, "Tâche introuvable")
        return row


@app.delete("/api/tasks/{task_id}", status_code=204)
def delete(task_id: int):
    with session() as db:
        if not db.execute("DELETE FROM public.tasks WHERE id=%s", (task_id,)).rowcount:
            raise HTTPException(404, "Tâche introuvable")
    return Response(status_code=204)
