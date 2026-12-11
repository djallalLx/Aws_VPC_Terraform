# Déployer le gestionnaire de stock sur AWS

Le dossier décrit une véritable application trois tiers, son API, sa base de données et son infrastructure AWS. Terraform n’a encore rien déployé. Les ressources ci-dessous sont facturées par AWS.

## Prérequis

- Compte AWS avec quotas et droits de création pour VPC, EC2, ALB, RDS, NAT, IAM, SNS et CloudWatch.
- AWS CLI configuré avec un profil et Terraform 1.9 ou supérieur.
- Une adresse IPv4 publique fixe pour limiter l’accès réseau. Fournir l’adresse en CIDR `/32`.
- Pour HTTPS et le profil haute disponibilité, un nom de domaine et un certificat ACM valide dans la région choisie.

La région par défaut est Paris `eu-west-3`. Les fichiers d’exemple utilisent des adresses réservées à la documentation. Elles doivent être remplacées.

## Choisir le profil

`dev` crée six sous-réseaux sur deux zones, deux load balancers, deux groupes Auto Scaling avec une instance chacun, une NAT Gateway et PostgreSQL chiffré en zone unique.

`prod` demande deux instances minimum par couche, une NAT Gateway par zone, une base PostgreSQL Multi-AZ, sept jours de sauvegarde et un certificat HTTPS.

Les deux profils ont des coûts même si personne n’utilise le site. Une NAT Gateway, un ALB et RDS sont généralement les principaux coûts fixes. Vérifie le calculateur AWS dans ta région et crée une alerte de budget avant de continuer.

## Préparer puis examiner le plan

Depuis `three-tier/`, copie le fichier de profil qui convient et remplace au minimum `client_cidr`. Pour HTTPS, choisis un certificat ACM et un nom d’hôte prévu pour ce certificat.

```sh
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
terraform plan -var-file=dev.tfvars -out=site.plan
terraform show site.plan
```

Le plan simulé de `terraform test` ne contacte pas AWS. Le plan réel affiche les créations et coûts associés. Vérifie-le avant toute création.

Après vérification explicite et connexion AWS :

```sh
terraform apply site.plan
terraform output -raw alb_dns
```

Le DNS renvoyé correspond au load balancer public. L’application initialise son schéma PostgreSQL au démarrage. Pour le profil `prod`, utilise `prod.tfvars` et un certificat ACM dans la même région.

Pour recevoir les alarmes de capacité par courriel, renseigne `alarm_email` et confirme l’abonnement SNS reçu.

## Sécurité et limites à connaître

Les instances n’ont pas d’adresse publique. Systems Manager fournit l’administration. RDS n’accepte des connexions que du groupe API et le disque est chiffré. Le rôle API lit uniquement le secret RDS géré par AWS.

L’accès web est restreint au CIDR fourni. L’application ne possède pas encore de comptes utilisateurs ni de rôles applicatifs. Pour une utilisation multiutilisateur sur Internet, il faut ajouter l’authentification Cognito et un nom de domaine HTTPS avant de l’ouvrir à un public plus large.

Le déploiement des paquets et l’accès à Secrets Manager exigent une sortie Internet HTTPS via NAT. Vérifie les cibles ALB et les journaux de démarrage si l’état de santé ne devient pas « healthy ».

## Arrêter et détruire

Examiner les ressources avant destruction :

```sh
terraform plan -destroy -var-file=dev.tfvars -out=destroy.plan
terraform show destroy.plan
terraform apply destroy.plan
```

Pour `prod`, utilise `prod.tfvars`. La protection contre suppression de la base doit être désactivée explicitement et une décision doit être prise pour l’instantané final. Sauvegarde les données avant toute destruction. L’état local Terraform contient des informations d’infrastructure et ne doit pas être publié.

## Vérification automatisée

Le workflow GitHub Actions valide Terraform et démarre un PostgreSQL temporaire pour le test HTTP du parcours de stock. Il n’effectue aucune création AWS.
