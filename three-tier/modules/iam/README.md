# iam

Rôles distincts Web/API, accès SSM, seul API peut lire le secret RDS. Aucune clé statique.

Le provider AWS est fourni par l'appelant. Exemple d'intégration : [module racine](../../main.tf).

## Entrées

| Nom | Type | Description |
|---|---|---|
| `name` | `string` | Préfixe de nommage |
| `db_secret_arn` | `string` | ARN du seul secret RDS autorisé |

## Sorties

| Nom | Description |
|---|---|
| `instance_profiles` | Noms des profils EC2 par couche |
