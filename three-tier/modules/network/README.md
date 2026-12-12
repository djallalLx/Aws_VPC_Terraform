# Module network

Module autonome : VPC, six sous-réseaux sur deux AZ, IGW, NAT et routes. Les sous-réseaux de données sont isolés d'Internet. Aucun module historique requis.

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
