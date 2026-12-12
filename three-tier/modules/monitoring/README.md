# monitoring

Alarmes CloudWatch sur les cibles saines et notifications SNS facultatives.

Le provider AWS est fourni par l'appelant. Exemple : [module racine](../../main.tf).

## Entrées

| Nom | Type | Description |
|---|---|---|
| `name` | `string` | Préfixe de nommage |
| `alarm_email` | `string` | Email SNS optionnel, null si désactivé |
| `min_capacity` | `number` | Seuil de cibles saines |
| `lb_suffixes` | `map(string)` | Suffixes ARN des ALB |
| `target_suffixes` | `map(string)` | Suffixes ARN des Target Groups |

## Sorties

| Nom | Description |
|---|---|
| `topic_arn` | ARN du topic SNS |
