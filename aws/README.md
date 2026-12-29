# Déploiement AWS — EC2 + Docker Compose

Cette configuration crée une instance **EC2 Ubuntu 22.04** avec :

- un security group autorisant le port WebSocket direct `9080` pour les tests et le port `80` uniquement depuis les plages CloudFront ;
- un sidecar Nginx qui transmet les connexions WebSocket au serveur Godot ;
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

## Client Web, WSS et Amplify

Le preset `Web` exporte le client dans `build/web` avec la prise en charge Web sans threads. Pour le reconstruire :

```sh
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
# Remplace `godot` par le chemin de ton exécutable Godot 4.8 si besoin.
```

Le fichier `amplify.jsonc` référence l’application `beumerang-foufou` et ce dossier. Le déploiement Amplify utilise `--prebuilt`, car l’export Godot est déjà construit localement :

```sh
aws amplifygen3 deploy --prebuilt build/web --env preview
```

La commande affiche l’URL `Visit:` à copier dans le navigateur. Dans **Rejoindre en ligne**, saisis ensuite l’URL `secure_websocket_url` affichée par Terraform, par exemple :

```text
wss://d2km9l87qgxqu2.cloudfront.net
```

Ne lance `deploy -e production` qu’après une confirmation explicite de l’utilisateur. Les URL et le moniteur de deployment doivent toujours être lus dans la sortie de la CLI.

## Architecture WSS et logs

- CloudFront fournit le endpoint `wss://` avec son certificat de domaine par défaut.
- Nginx écoute sur le port `80` de EC2 et transmet au conteneur Godot sur `9080`.
- Le security group n’accepte le port `80` que depuis le prefix list géré `com.amazonaws.global.cloudfront.origin-facing`.
- WAF est associé à CloudFront en mode **Count** pour observer sans bloquer les joueurs. Ses logs vont dans `aws-waf-logs-beumerang-foufou` dans CloudWatch Logs (`us-east-1`), avec `authorization` et `cookie` masqués.
- Les logs d’accès CloudFront v2 vont dans le bucket S3 chiffré créé par Terraform, avec une politique limitée au compte et à la delivery source.

Pour le prototype avec le domaine CloudFront fourni, le trajet viewer → CloudFront est chiffré, mais le trajet CloudFront → EC2 reste en HTTP et CloudFront applique sa politique TLS automatique. Pour une production avec chiffrement de bout en bout et politique TLS 1.2+ imposée, utilise un domaine personnalisé avec un certificat ACM dans `us-east-1` et configure aussi TLS sur l’origine.

Les ressources de logs peuvent entraîner des coûts. Après les tests, vérifie si tu veux conserver l’instance EC2 et les autres ressources ou les nettoyer.
