"""Exercise the local Compose stack via its public HTTP entry point."""
import json
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from uuid import uuid4

BASE = "http://127.0.0.1:8080"


def call(path, method="GET", body=None, expected=200):
    data = json.dumps(body).encode() if body is not None else None
    req = Request(BASE + path, data=data, method=method, headers={"Content-Type": "application/json"})
    try:
        response = urlopen(req, timeout=15)
    except HTTPError as exc:
        response = exc
    with response:
        payload = response.read()
        assert response.status == expected, (method, path, response.status, payload[:200])
        if path == "/":
            return payload.decode()
        return json.loads(payload) if payload else None


assert "Atelier" in call("/")
assert call("/api/status")["database"] == "ok"
for bad in ("  ", "x" * 141):
    call("/api/tasks", "POST", {"title": bad}, 422)
name = "Vérifier l’équipe " + uuid4().hex
row = call("/api/tasks", "POST", {"title": name}, 201)
path = "/api/tasks/" + str(row["id"])
try:
    assert not row["done"] and row["title"] == name
    updated = call(path, "PUT", {"title": name + " ✓", "done": True})
    assert updated["done"] and updated in call("/api/tasks")
finally:
    call(path, "DELETE", expected=204)
call(path, "DELETE", expected=404)
print("Interface, PostgreSQL, validation, création, modification et suppression OK")
