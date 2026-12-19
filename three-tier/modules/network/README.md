# Module network

Ce module utilise `terraform-aws-modules/vpc/aws` version 5.21.0 du Terraform Registry pour créer le VPC, six sous-réseaux sur deux AZ, une IGW, des NAT et des routes. Les sous-réseaux de données sont isolés d'Internet. Le passage depuis l'ancien module réseau exige une migration du state et une vérification du plan avant toute application.

## Entrées

| Nom | Type | Description |
|---|---|---|
| name | string | Préfixe de nommage |
| vpc_cidr | string | CIDR IPv4 /16 à /19 |
| nat_count | number | 1 ou 2 |

## Sorties

- vpc_id : identifiant VPC.
- subnet_ids : sous-réseaux par couche public, compute, data.
- subnet_count et nat_count : compteurs de ressources.

Le provider AWS est configuré par l'appelant. Voir [main.tf](../../main.tf).
