"""Application de gestion des stocks. PostgreSQL est la source de vérité."""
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
    params = dict(host=os.environ["DB_HOST"], dbname="stock", connect_timeout=5,
                  options="-c statement_timeout=5000", row_factory=dict_row)
    try:
        return psycopg.connect(**params, **credentials())
    except psycopg.OperationalError:
        if not os.getenv("DB_SECRET"):
            raise
        return psycopg.connect(**params, **credentials(refresh=True))


def migrate():
    with connect() as db:
        db.execute("SELECT pg_advisory_xact_lock(42108)")
        db.execute("""CREATE TABLE IF NOT EXISTS public.products (
            id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
            sku varchar(40) NOT NULL UNIQUE,
            name varchar(140) NOT NULL CHECK (length(trim(name)) > 0),
            category varchar(80) NOT NULL DEFAULT 'Général',
            quantity integer NOT NULL DEFAULT 0 CHECK (quantity >= 0),
            minimum_quantity integer NOT NULL DEFAULT 5 CHECK (minimum_quantity >= 0),
            unit_price numeric(12,2) NOT NULL DEFAULT 0 CHECK (unit_price >= 0),
            updated_at timestamptz NOT NULL DEFAULT now(),
            created_at timestamptz NOT NULL DEFAULT now())""")
        db.execute("""CREATE TABLE IF NOT EXISTS public.stock_movements (
            id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
            product_id integer NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
            delta integer NOT NULL CHECK (delta <> 0),
            reason varchar(240) NOT NULL,
            created_at timestamptz NOT NULL DEFAULT now())""")
        if not db.execute("SELECT 1 FROM pg_roles WHERE rolname='stock_app'").fetchone():
            db.execute("CREATE ROLE stock_app NOLOGIN")
        db.execute("GRANT stock_app TO CURRENT_USER")
        db.execute("GRANT USAGE ON SCHEMA public TO stock_app")
        db.execute("GRANT SELECT, INSERT, UPDATE, DELETE ON public.products TO stock_app")
        db.execute("GRANT SELECT, INSERT ON public.stock_movements TO stock_app")
        db.execute("GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO stock_app")


@contextmanager
def session():
    with connect() as db:
        db.execute("SET LOCAL ROLE stock_app")
        yield db


@asynccontextmanager
async def lifespan(app):
    migrate()
    yield


app = FastAPI(title="Gestion de stock", version="1.0", lifespan=lifespan)


@app.exception_handler(psycopg.Error)
async def unavailable(request, error):
    return JSONResponse({"detail": "Base temporairement indisponible"}, status_code=503)


class Product(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True, extra="forbid", strict=True)
    sku: str = Field(min_length=1, max_length=40, pattern=r"^[A-Za-z0-9._/-]+$")
    name: str = Field(min_length=1, max_length=140)
    category: str = Field(default="Général", min_length=1, max_length=80)
    quantity: int = Field(default=0, ge=0, le=2_000_000_000)
    minimum_quantity: int = Field(default=5, ge=0, le=2_000_000_000)
    unit_price: float = Field(default=0, ge=0, le=9_999_999_999)


class Movement(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True, extra="forbid", strict=True)
    delta: int = Field(ge=-2_000_000_000, le=2_000_000_000)
    reason: str = Field(min_length=1, max_length=240)


@app.get("/health")
def alive():
    return {"status": "ok"}


@app.get("/api/status")
def status():
    with session() as db:
        db.execute("SELECT 1").fetchone()
    return {"database": "ok", "instance": socket.gethostname()}


@app.get("/api/products")
def products(response: Response, search: str = "", category: str = "", low_stock: bool = False):
    response.headers["Cache-Control"] = "no-store"
    with session() as db:
        return db.execute("""SELECT * FROM public.products
            WHERE (sku ILIKE %s OR name ILIKE %s)
            AND (%s = '' OR category = %s)
            AND (NOT %s OR quantity <= minimum_quantity)
            ORDER BY name,id""",
            (f"%{search[:100]}%", f"%{search[:100]}%", category, category,
             low_stock)).fetchall()


@app.post("/api/products", status_code=201)
def create_product(product: Product):
    with session() as db:
        try:
            row = db.execute("""INSERT INTO public.products
                (sku,name,category,quantity,minimum_quantity,unit_price)
                VALUES (%s,%s,%s,%s,%s,%s) RETURNING *""",
                (product.sku, product.name, product.category, product.quantity,
                 product.minimum_quantity, product.unit_price)).fetchone()
        except psycopg.errors.UniqueViolation:
            raise HTTPException(409, "Cette référence existe déjà")
        if product.quantity:
            db.execute("""INSERT INTO public.stock_movements(product_id,delta,reason)
                          VALUES (%s,%s,%s)""", (row["id"], product.quantity, "Stock initial"))
        return row


@app.put("/api/products/{product_id}")
def update_product(product_id: int, product: Product):
    with session() as db:
        try:
            row = db.execute("""UPDATE public.products SET sku=%s,name=%s,category=%s,
                minimum_quantity=%s,unit_price=%s,updated_at=now()
                WHERE id=%s RETURNING *""",
                (product.sku, product.name, product.category, product.minimum_quantity,
                 product.unit_price, product_id)).fetchone()
        except psycopg.errors.UniqueViolation:
            raise HTTPException(409, "Cette référence existe déjà")
        if not row:
            raise HTTPException(404, "Article introuvable")
        return row


@app.post("/api/products/{product_id}/movements")
def movement(product_id: int, change: Movement):
    if change.delta == 0:
        raise HTTPException(422, "Le mouvement doit être différent de zéro")
    with session() as db:
        row = db.execute("""UPDATE public.products
            SET quantity=quantity+%s,updated_at=now()
            WHERE id=%s AND quantity+%s >= 0 RETURNING *""",
            (change.delta, product_id, change.delta)).fetchone()
        if not row:
            exists = db.execute("SELECT 1 FROM public.products WHERE id=%s", (product_id,)).fetchone()
            if not exists:
                raise HTTPException(404, "Article introuvable")
            raise HTTPException(409, "Stock insuffisant pour cette sortie")
        db.execute("""INSERT INTO public.stock_movements(product_id,delta,reason)
                      VALUES (%s,%s,%s)""", (product_id, change.delta, change.reason))
        return row


@app.get("/api/products/{product_id}/movements")
def movements(product_id: int, response: Response):
    response.headers["Cache-Control"] = "no-store"
    with session() as db:
        if not db.execute("SELECT 1 FROM public.products WHERE id=%s", (product_id,)).fetchone():
            raise HTTPException(404, "Article introuvable")
        return db.execute("""SELECT id,delta,reason,created_at FROM public.stock_movements
            WHERE product_id=%s ORDER BY id DESC LIMIT 100""", (product_id,)).fetchall()


@app.delete("/api/products/{product_id}", status_code=204)
def delete_product(product_id: int):
    with session() as db:
        if db.execute("SELECT 1 FROM public.stock_movements WHERE product_id=%s LIMIT 1",
                      (product_id,)).fetchone():
            raise HTTPException(409, "Un article avec un historique ne peut pas être supprimé")
        if not db.execute("DELETE FROM public.products WHERE id=%s RETURNING id",
                          (product_id,)).fetchone():
            raise HTTPException(404, "Article introuvable")
    return Response(status_code=204)
