# database

PostgreSQL privé chiffré, sauvegardes et protections selon le profil. Le compte applicatif et le compte de migration restent à séparer.

Le provider AWS est fourni par l'appelant. Exemple d'intégration : [module racine](../../main.tf).

## Entrées

| Nom | Type | Description |
|---|---|---|
| `name` | `string` | Préfixe de nommage |
| `prod` | `bool` | Protections et redondance de production |
| `subnet_ids` | `list(string)` | Sous-réseaux de la base |
| `security_group_id` | `string` | Groupe de sécurité de RDS |
| `engine_version` | `string` | Version PostgreSQL |
| `instance_class` | `string` | Classe RDS |
| `allocated_storage` | `number` | Stockage gp3 en Gio |

## Sorties

| Nom | Description |
|---|---|
| `address` | DNS PostgreSQL |
| `secret_arn` | ARN du secret RDS, sans valeur du mot de passe |
| `publicly_accessible` | Accès public |
| `storage_encrypted` | Chiffrement |
| `multi_az` | Multi-AZ |
| `deletion_protection` | Protection suppression |
| `managed_password` | Mot de passe géré par AWS |
