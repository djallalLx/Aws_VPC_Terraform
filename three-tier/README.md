# Déploiement d’Atelier

Guide de la configuration `three-tier/`. Ne lance pas un `terraform apply` avant d’avoir examiné le plan, défini un budget AWS et confirmé que ton compte peut créer ces ressources.

## Démo sans AWS

Prérequis : Docker Desktop avec Compose v2 en fonctionnement.

Depuis la racine du dépôt :

```sh
cd three-tier
docker compose up --build --wait --wait-timeout 180
python tests/smoke.py
```

Ouvre http://127.0.0.1:8080. Les données persistent dans le volume local `three-tier_tasks`. `docker compose down` arrête les conteneurs et conserve le volume. `docker compose down -v` efface les tâches locales.

## Vérification Terraform sans AWS

La configuration requiert Terraform 1.9 ou supérieur. La région par défaut est Paris (`eu-west-3`).

```sh
cd three-tier
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
terraform test
```

Ces tests emploient des fournisseurs simulés. Ils ne créent aucune ressource AWS et ne remplacent pas une validation des quotas et des prix de ta région.

## Profil AWS de démonstration

Le profil `demo` répartit six sous-réseaux sur deux zones. Il crée un ALB public, un ALB interne, un NAT partagé, deux groupes Auto Scaling à une instance chacun et une base RDS PostgreSQL chiffrée dans une seule zone. La base ne reçoit pas de trafic Internet. Un seul accès NAT réduit le coût, mais crée un point de panne et une dépendance entre zones.

Depuis un shell Linux/macOS, remplace le CIDR d’exemple par **ton adresse IP publique avec `/32`**. Les exemples `192.0.2.10/32` sont réservés à la documentation et ne permettront pas ta connexion.

```sh
cd three-tier
cp demo.tfvars.example demo.tfvars
# Éditer client_cidr dans demo.tfvars
terraform init
terraform plan -var-file=demo.tfvars -out=demo.plan
terraform show demo.plan
# Après vérification explicite du plan :
terraform apply demo.plan
terraform output -raw alb_dns
```

L’URL produite utilise HTTP si aucun ARN ACM n’est fourni. Pour TLS dans le profil `demo`, ajoute un certificat ACM dans `eu-west-3` et définis `certificate_arn`.

## Profil haute disponibilité

Le profil `ha` exige un certificat ACM dans la même région. Il crée deux NAT Gateway, un minimum de deux nœuds par couche, une RDS Multi-AZ, sept jours de sauvegarde et la protection contre suppression de la base.

```sh
cp ha.tfvars.example ha.tfvars
# Remplacer l’adresse IP, le compte AWS et l’ARN ACM
terraform plan -var-file=ha.tfvars -out=ha.plan
terraform show ha.plan
terraform apply ha.plan
```

Les NAT Gateway, ALB et RDS sont payants même lorsque la démonstration ne reçoit aucun trafic. La version `ha` est plus coûteuse. Vérifie les tarifs actuels AWS et configure une alerte de budget avant le déploiement.

## Session Manager et alertes

Les instances n’ont pas d’adresse publique. Les rôles IAM donnent accès à Systems Manager et à la seule valeur du secret maître RDS. Le backend se connecte à PostgreSQL avec TLS et `verify-full`. Les instances installent leurs paquets au premier démarrage via NAT. Vérifie l’état des cibles ALB et CloudWatch après environ dix minutes.

Renseigne `alarm_email` dans le fichier tfvars pour recevoir les alarmes de capacité. Confirme l’abonnement SNS depuis la boîte mail. Les alarmes portent sur le nombre de cibles saines.

## Nettoyage AWS

Le déploiement d’une infrastructure AWS est une action payante. Après la démo, examine le plan de destruction, puis détruis le profil qui a été appliqué :

```sh
terraform plan -destroy -var-file=demo.tfvars -out=destroy.plan
terraform show destroy.plan
terraform apply destroy.plan
```

Pour le profil `ha`, utilise `ha.tfvars`. La protection contre suppression de RDS doit être désactivée explicitement avant la destruction. La base de production exige aussi un instantané final. Conserve cet instantané ou supprime-le manuellement après confirmation de sa nécessité. Terraform ne supprime pas l’état local.

## État Terraform

L’état local contient des identifiants de ressources et des métadonnées sensibles. Le fichier est exclu de Git. Pour un travail partagé, configure un backend distant chiffré et verrouillé avant d’importer ou de créer des ressources. Le dossier `three-tier/` a son état propre et n’est pas automatiquement lié à l’infrastructure historique à la racine.
