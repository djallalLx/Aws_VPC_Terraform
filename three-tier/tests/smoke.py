"""Parcours HTTP complet du vrai gestionnaire de stock."""
import json
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from uuid import uuid4

BASE = "http://127.0.0.1:8080"


def call(path, method="GET", body=None, expected=200):
    data = json.dumps(body).encode() if body is not None else None
    req = Request(BASE + path, data=data, method=method,
                  headers={"Content-Type": "application/json"})
    try:
        response = urlopen(req, timeout=15)
    except HTTPError as exc:
        response = exc
    with response:
        payload = response.read()
        assert response.status == expected, (method, path, response.status, payload[:200])
        return json.loads(payload) if payload else None


assert call("/api/status")["database"] == "ok"
sku = "SMOKE-" + uuid4().hex[:12]
product = call("/api/products", "POST", {
    "sku": sku, "name": "Article de contrôle", "category": "Test",
    "quantity": 12, "minimum_quantity": 3, "unit_price": 4.5
}, 201)
pid = product["id"]
try:
    assert product["quantity"] == 12
    call("/api/products", "POST", {"sku": sku, "name": "Doublon"}, 409)
    changed = call(f"/api/products/{pid}/movements", "POST",
                   {"delta": -2, "reason": "Commande smoke"})
    assert changed["quantity"] == 10
    assert len(call(f"/api/products/{pid}/movements")) == 2
    assert len(call("/api/products?search=" + sku)) == 1
    call(f"/api/products/{pid}/movements", "POST",
         {"delta": -100, "reason": "Sortie impossible"}, 409)
    call(f"/api/products/{pid}", "DELETE", expected=409)
finally:
    call(f"/api/products/{pid}/movements", "POST",
         {"delta": 1, "reason": "Nettoyage smoke"})
    # La présence d'un historique interdit la suppression. Le produit de test est
    # volontairement identifiable et la base CI est détruite à la fin du workflow.
print("Gestion de stock, recherche, mouvements et protections OK")
