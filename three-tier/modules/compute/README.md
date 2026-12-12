# compute

ALB public et interne, EC2 avec IMDSv2 et EBS chiffrés, Auto Scaling et bootstrap. Les fichiers de l'application sont fournis par l'appelant.

Le provider AWS est fourni par l'appelant. Exemple : [module racine](../../main.tf).

## Entrées

| Nom | Type | Description |
|---|---|---|
| `name` | `string` | Préfixe de nommage |
| `prod` | `bool` | Protections et redondance de production |
| `region` | `string` | Région AWS |
| `vpc_id` | `string` | ID VPC |
| `subnet_ids` | `object({ public = list(string), compute = list(string) })` | Sous-réseaux des ALB et EC2 |
| `security_group_ids` | `map(string)` | Groupes de sécurité par couche |
| `instance_profiles` | `map(string)` | Profils IAM par couche |
| `certificate_arn` | `string` | ARN ACM ou null pour HTTP en DEV |
| `db_address` | `string` | DNS de PostgreSQL |
| `db_secret_arn` | `string` | ARN du secret RDS |
| `app_dir` | `string` | Chemin des sources applicatives |
| `boot_dir` | `string` | Chemin des scripts de bootstrap |
| `instance_type` | `string` | Type EC2 x86_64 compatible AL2023 |
| `volume_size` | `number` | Volume EBS en Gio |
| `min_capacity` | `number` | Capacité minimale par couche |
| `max_capacity` | `number` | Capacité maximale par couche |
| `cpu_target` | `number` | Cible CPU Auto Scaling |

## Sorties

| Nom | Description |
|---|---|
| `alb_dns` | DNS public de l'application |
| `lb_suffixes` | Suffixes ARN des ALB |
| `target_suffixes` | Suffixes ARN des Target Groups |
| `internal` | ALB internes |
| `protocols` | Protocoles des listeners |
| `min_capacities` | Capacités minimales |
