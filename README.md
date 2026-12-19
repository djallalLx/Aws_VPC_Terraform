# Gestion de stock · application AWS trois tiers

Application de gestion des articles, des quantités et de l’historique des mouvements. Nginx sert l’interface, FastAPI fournit l’API métier et PostgreSQL enregistre les données.

La configuration Terraform se trouve dans [three-tier](three-tier/). Elle assemble six modules : network, security, database, iam, compute et monitoring. Le module réseau utilise `terraform-aws-modules/vpc/aws` version 5.21.0 depuis le Terraform Registry. L’état Terraform de cette application est distinct de celui du prototype VPC conservé sur `main`.

## Fonctions

- Articles avec référence SKU, nom, catégorie, prix et seuil d’alerte.
- Recherche et filtre du stock bas.
- Entrées et sorties avec motif, historique des mouvements.
- Protection contre les sorties supérieures au stock, les références dupliquées et la suppression d’articles ayant un historique.
- Interface Nginx, API FastAPI et base PostgreSQL.

## Architecture AWS

Le client se connecte au load balancer public. Celui-ci transmet les requêtes à Nginx dans des instances privées. Nginx transmet les appels API au load balancer interne, qui les envoie à FastAPI. L’API écrit dans RDS PostgreSQL, inaccessible depuis Internet.

Des variables typées permettent de personnaliser le réseau, la région et les tailles des ressources sans modifier les modules. Terraform crée six sous-réseaux sur deux zones, deux load balancers, des groupes Auto Scaling, NAT, règles réseau par couche, une base chiffrée, des rôles IAM, Secrets Manager et des alarmes CloudWatch.

Les profils `dev` et `prod` contrôlent capacité, Multi-AZ, sauvegardes et NAT. Tous deux créent des ressources AWS payantes. Le profil `dev` sert aux changements et validations avant le passage en `prod`.

## Lancer sur AWS

Consulte le [guide de déploiement et de coûts](three-tier/README.md) avant de lancer `terraform apply`. Il faut un compte AWS, Terraform et un CIDR client restreint. Le profil `prod` exige aussi un certificat ACM régional.

Aucune ressource AWS n’a été créée pour cette version.
