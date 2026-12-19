# Déployer le gestionnaire de stock sur AWS

Le dossier décrit une véritable application trois tiers, son API, sa base de données et son infrastructure AWS. L'infrastructure est assemblée à partir de six modules dans ce dossier. Le module réseau utilise `terraform-aws-modules/vpc/aws` version 5.21.0 depuis le Terraform Registry. Terraform n’a encore rien déployé. Les ressources ci-dessous sont facturées par AWS.

## Prérequis

- Compte AWS avec quotas et droits de création pour VPC, EC2, ALB, RDS, NAT, IAM, SNS et CloudWatch.
- AWS CLI configuré avec un profil et Terraform 1.9 ou supérieur.
- Une adresse IPv4 publique fixe pour limiter l’accès réseau. Fournir l’adresse en CIDR `/32`.
- Pour HTTPS et le profil haute disponibilité, un nom de domaine et un certificat ACM valide dans la région choisie.

La région par défaut est Paris `eu-west-3`. Les fichiers d’exemple utilisent des adresses réservées à la documentation. Elles doivent être remplacées.

## Structure et réutilisation

| Module | Responsabilité |
|---|---|
| [network](modules/network/README.md) | VPC, six subnets, routes, NAT |
| [security](modules/security/README.md) | Security Groups et flux |
| [database](modules/database/README.md) | RDS PostgreSQL |
| [iam](modules/iam/README.md) | Rôles et profils EC2 |
| [compute](modules/compute/README.md) | ALB, EC2, ASG, bootstrap |
| [monitoring](modules/monitoring/README.md) | CloudWatch et SNS |

Chaque module contient `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf` et un README. Le provider AWS est configuré dans le module racine. Les modules communiquent uniquement via leurs entrées et sorties. Le module `network` télécharge le module VPC du Terraform Registry pendant `terraform init`.

Pour adapter le projet, modifier uniquement un fichier tfvars : région, nom, CIDR VPC, type EC2, taille EBS, classe et stockage RDS, version PostgreSQL, tags, cible CPU et paramètres d'accès. Les valeurs par défaut préservent les capacités historiques dev/prod. Le CIDR du VPC doit avoir un masque /16 à /19. Choisir une classe EC2 x86_64 et des classes RDS disponibles dans la région.

Le dépôt ne doit pas recevoir de clés AWS ni de secrets. Utiliser un profil AWS CLI, AWS SSO ou un rôle. Les mots de passe RDS restent gérés par AWS.

## Choisir le profil

`dev` crée six sous-réseaux sur deux zones, deux load balancers, deux groupes Auto Scaling avec une instance chacun, une NAT Gateway et PostgreSQL chiffré en zone unique.

`prod` demande deux instances minimum par couche, une NAT Gateway par zone, une base PostgreSQL Multi-AZ, sept jours de sauvegarde et un certificat HTTPS.

Les deux profils ont des coûts même si personne n’utilise le site. Une NAT Gateway, un ALB et RDS sont généralement les principaux coûts fixes. Vérifie le calculateur AWS dans ta région et crée une alerte de budget avant de continuer.

## Isoler le state (obligatoire pour plusieurs environnements)

Avec le backend local par défaut, utiliser deux clones dans des répertoires différents pour DEV et PROD. Ne jamais appliquer le profil prod sur le state dev.

Pour une équipe, utiliser le backend S3 optionnel (Terraform >= 1.10). Créer préalablement un bucket privé de state, activer son versioning et son chiffrement, bloquer tout accès public et limiter les droits IAM au préfixe et au fichier de verrouillage de l'environnement. Les exemples n'automatisent pas la création du bucket.

```sh
cp backend.tf.example backend.tf
cp dev.backend.hcl.example dev.backend.hcl
# Renseigner le nom du bucket et adapter key/region.
terraform init -backend-config=dev.backend.hcl
```

Utiliser un autre répertoire de travail et `prod.backend.hcl` pour PROD. Pour plusieurs installations, choisir une clé distincte pour chaque projet/environnement. Si un state local existe déjà, sauvegarder ce state de manière sécurisée puis employer `terraform init -migrate-state -backend-config=dev.backend.hcl` en vérifiant le bucket et la clé. Ne pas utiliser -reconfigure pour migrer les données.

Ne jamais publier les states, les plans enregistrés ou les fichiers de credentials. Le fichier `moved.tf` conserve les correspondances historiques pour les autres modules. Le passage au module VPC Registry modifie les adresses des ressources réseau et nécessite une migration de state spécifique. Ne pas appliquer cette version sur une infrastructure existante sans sauvegarder le state, préparer sa migration et examiner attentivement le plan. Des remplacements de ressources réseau sont possibles. En cas de migration d'une infrastructure déjà déployée, conserver les mêmes variables et vérifier le plan ; aucun remplacement inattendu ne doit être accepté. Les tags par défaut peuvent changer.

## Préparer puis examiner le plan

Depuis `three-tier/`, copie `dev.tfvars.example` vers `dev.tfvars` (ou `prod.tfvars.example` vers `prod.tfvars`) et remplace au minimum `client_cidr`. Pour HTTPS, choisis un certificat ACM et un nom d’hôte prévu pour ce certificat.

```sh
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
terraform plan -var-file=dev.tfvars -out=site.plan
terraform show site.plan
```

Le plan simulé de `terraform test` ne contacte pas AWS. Le plan réel affiche les modifications prévues ; il ne calcule pas leurs coûts. Vérifie-le avant toute création.

Après vérification explicite et connexion AWS :

```sh
terraform apply site.plan
terraform output -raw alb_dns
```

Le DNS renvoyé correspond au load balancer public. Avec HTTPS, utiliser le domaine correspondant au certificat ACM et configurer son DNS vers l'ALB. L’application initialise son schéma PostgreSQL au démarrage. Pour le profil `prod`, utilise `prod.tfvars` et un certificat ACM dans la même région.

Pour recevoir les alarmes de capacité par courriel, renseigne `alarm_email` et confirme l’abonnement SNS reçu.

## Sécurité et limites à connaître

Les instances n’ont pas d’adresse publique. Systems Manager fournit l’administration. RDS n’accepte des connexions que du groupe API et le disque est chiffré. Le rôle API lit uniquement le secret RDS géré par AWS. Ce secret est encore celui du compte administrateur RDS : séparer les identités de migration et d'exécution avant un usage production. Les sessions PostgreSQL utilisent TLS avec vérification du certificat.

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
