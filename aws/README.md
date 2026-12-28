# Déploiement AWS — EC2 + Docker Compose

Cette configuration crée une instance **EC2 Ubuntu 22.04** avec :

- un security group autorisant le port WebSocket `9080` ;
- SSH désactivé par défaut ;
- Docker et Docker Compose installés au premier boot ;
- le clone du dépôt Git du projet dans `/opt/beumerang-foufou` ;
- le build de l’image Godot headless et le démarrage du serveur avec Compose.

Aucune ressource AWS n’est créée par les fichiers de ce dépôt tant que tu n’exécutes pas Terraform.

## Prérequis

1. Pousser le projet vers un dépôt Git accessible en HTTPS depuis EC2. Le user-data utilise `project_repo_url` et `project_ref` pour le cloner.
2. Installer **Terraform ≥ 1.5** et configurer les identifiants AWS, par exemple avec `aws configure` ou des variables d’environnement.
3. Vérifier l’accès avec :

   ```sh
   aws sts get-caller-identity
   ```

La configuration suppose le **VPC par défaut AWS**. Le dépôt doit être lisible par l’instance. Évite de mettre un token privé dans `terraform.tfvars` ou dans le user-data.

## Déployer

```sh
cd aws
cp terraform.tfvars.example terraform.tfvars
```

Modifier `terraform.tfvars`, notamment :

- `aws_region` : région AWS ;
- `project_repo_url` : URL HTTPS de ton dépôt ;
- `project_ref` : branche, tag ou commit à déployer ;
- `allowed_cidr` : IP ou plage autorisée à contacter le jeu ;
- `key_name` et `ssh_cidr` : facultatifs, pour l’administration SSH.

Puis :

```sh
terraform init
terraform plan
terraform apply
```

Terraform affiche notamment `websocket_url`. Copie cette adresse dans **Rejoindre en ligne** dans le menu du jeu, par exemple :

```text
ws://54.123.45.67:9080
```

Le premier boot peut prendre plusieurs minutes : le user-data installe Docker, clone le projet et compile l’image Godot.

## Logs et mise à jour

Si SSH est configuré :

```sh
ssh -i ~/.ssh/NOM_DE_LA_CLE.pem ubuntu@IP_PUBLIQUE
sudo tail -f /var/log/beumerang-deploy.log
```

Pour déployer une nouvelle version du code :

```sh
cd /opt/beumerang-foufou
git pull
docker compose up -d --build
```

Sans SSH, consulter les logs depuis la console EC2 ou configurer un accès d’administration AWS adapté.

## Sécurité et coût

- `allowed_cidr = "0.0.0.0/0"` est pratique pour un test initial, mais il expose le port de jeu à Internet. Restreins-le si possible.
- SSH n’est ouvert que si `ssh_cidr` est renseigné. Ne laisse pas SSH ouvert à `0.0.0.0/0`.
- L’URL `ws://` n’est pas chiffrée. Pour une production publique, placer un reverse proxy avec TLS et utiliser `wss://`.
- L’instance `t3.micro` convient au prototype ; arrête-la ou détruis les ressources lorsque tu ne les utilises plus.

## Tester le conteneur localement

Avec Docker installé :

```sh
docker compose build
docker compose up
```

Le serveur écoute alors sur `ws://127.0.0.1:9080`.
