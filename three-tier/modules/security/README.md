# security

Cinq groupes de sécurité, flux limités entre couches, aucun SSH public. HTTPS sortant nécessaire au bootstrap et aux API AWS.

Le provider AWS est fourni par l'appelant. Exemple d'intégration : [module racine](../../main.tf).

## Entrées

| Nom | Type | Description |
|---|---|---|
| `name` | `string` | Préfixe de nommage |
| `vpc_id` | `string` | ID du VPC |
| `client_cidr` | `string` | CIDR IPv4 autorisé |
| `tls` | `bool` | HTTPS sur ALB public |

## Sorties

| Nom | Description |
|---|---|
| `group_ids` | IDs par couche |
| `client_cidr` | CIDR autorisé |
| `database_port` | Port PostgreSQL |
