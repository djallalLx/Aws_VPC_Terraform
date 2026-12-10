# Atelier · Application trois tiers sur AWS

Atelier est un tableau de tâches partagé. Nginx sert l’interface et transmet les requêtes à une API FastAPI. PostgreSQL conserve les tâches. Le nom de l’instance API affiché en bas de page permet d’observer la répartition des requêtes.

**Le nouveau projet se trouve dans [three-tier](three-tier/).** La configuration Terraform à la racine correspond au prototype VPC historique. Les deux configurations utilisent des états distincts. Le nouveau projet réutilise [le module VPC](modules/vpc/).

## Démonstration locale

Avec Docker Compose v2, depuis la racine du dépôt, lance les commandes suivantes.

```sh
cd three-tier
docker compose up --build --wait
python tests/smoke.py
```

Ouvre [Atelier sur localhost](http://127.0.0.1:8080). Crée une tâche, coche-la, puis recharge la page. Pour arrêter les services en conservant les données, utilise `docker compose down`.

## Architecture AWS

```mermaid
flowchart TD
    Client[Client autorisé] --> Edge[ALB public]
    Edge --> Web[Nginx · groupe Auto Scaling privé]
    Web --> Internal[ALB interne]
    Internal --> API[FastAPI · groupe Auto Scaling privé]
    API --> DB[(RDS PostgreSQL isolé)]
    API --> Secret[Secrets Manager]
    Web --> NAT[NAT · sorties HTTPS]
    API --> NAT
```

| Ressource | Démonstration | Haute disponibilité |
| --- | --- | --- |
| Zones et sous-réseaux | 2 zones, 6 sous-réseaux | Idem |
| Instances minimales | 1 web et 1 API | 2 web et 2 API |
| Passerelles NAT | 1 partagée | 1 par zone |
| PostgreSQL | Une zone, sauvegardes 1 jour | Multi-AZ, sauvegardes 7 jours |
| Entrée | HTTP restreint ou HTTPS | HTTPS obligatoire |

Les deux profils utilisent deux ALB, un stockage chiffré, des rôles IAM, Session Manager et des alarmes CloudWatch. Le profil de démonstration AWS est payant. La démonstration Docker fonctionne sans AWS.

Voir le [guide de déploiement](three-tier/README.md) pour les prérequis, les tests, les coûts et la suppression.
