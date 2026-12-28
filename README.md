# Beumerang Foufou — prototype 2D

Un prototype Godot 4.8 vu du dessus : déplacer le personnage, viser avec la souris et lancer un boomerang qui revient automatiquement. Chaque cible touchée rapporte 100 points. Le projet propose un mode solo et un mode multijoueur compétitif avec serveur dédié.

## Lancer le projet

Ouvrir `project.godot` avec Godot 4.8, puis lancer la scène principale. Si l’exécutable Godot est dans le `PATH` :

```sh
godot --path .
```

Le menu permet de choisir **Jouer en solo** ou **Rejoindre en ligne**. Les graphismes sont dessinés avec des formes Godot natives ; aucune image externe n’est nécessaire.

## Contrôles

- **WASD** ou **flèches** : se déplacer.
- **Souris** : viser.
- **Clic gauche** ou **Espace** : lancer le boomerang.
- **R** : recommencer le prototype solo.
- **Échap** : retour au menu en mode en ligne.

Le boomerang ne peut pas être relancé tant qu’il est en vol. Il touche les cibles pendant les trajets aller et retour, puis est rattrapé par le joueur.

## Multijoueur en ligne

Le mode en ligne est **compétitif** : chaque joueur a son propre score. Les boomerangs peuvent toucher les autres joueurs. Un coup PvP provoque un recul et **0,8 seconde d’invulnérabilité**, sans supprimer le joueur.

### Lancer le serveur dédié

Dans un premier terminal :

```sh
godot --headless --path . res://server/server.tscn
```

Le serveur écoute sur le port WebSocket **9080**. Pour changer de port :

```sh
BOOMERANG_PORT=9081 godot --headless --path . res://server/server.tscn
```

### Rejoindre avec un client

Lancer le projet avec `godot --path .`, choisir **Rejoindre en ligne**, puis entrer :

```text
ws://127.0.0.1:9080
```

Pour un test local à deux, lancer deux instances du client avec cette adresse. Le serveur simule la partie à 60 Hz et envoie des instantanés à 20 Hz ; les clients envoient leurs entrées à 30 Hz. Le serveur est autoritaire pour les positions, les collisions et les scores.

### Tester le protocole avec deux clients automatiques

Avec le serveur actif, ouvrir deux autres terminaux :

```sh
PROBE_ROLE=1 godot --headless --path . res://tests/network_probe.tscn
```

```sh
PROBE_ROLE=2 godot --headless --path . res://tests/network_probe.tscn
```

Les sondes restent connectées pendant six secondes. Le premier client déclenche un tir vers l’autre ; les journaux montrent les instantanés et l’événement PvP.

### Passage en ligne public

Un navigateur ne peut pas héberger le serveur WebSocket. Pour jouer depuis Internet, il faut une machine accessible qui exécute `server/server.tscn`, avec le port ouvert et une adresse `ws://` ou `wss://` accessible aux clients. Pour une page servie en HTTPS, utiliser un reverse proxy TLS vers le serveur Godot.

Le serveur actuel est un prototype local : il ne fournit pas encore d’authentification, de chiffrement TLS ni de protection contre les abus. Le test à deux instances locales a été validé ; le déploiement public reste à faire.

## Tests

Test du mode solo :

```sh
godot --headless --path . --script res://tests/smoke_test.gd
```

Le test vérifie la création des cibles, le score, le retour du boomerang, la réinitialisation et l’apparition de la vague suivante. Le test réseau est décrit dans la section multijoueur.

## Structure

- `scripts/game.gd` : boucle solo, entrées, collisions, score et interface.
- `scripts/online_game.gd` : rendu et entrées du client multijoueur.
- `scripts/network_client.gd` : connexion WebSocket et RPC du client.
- `scripts/rules.gd` : règles et constantes partagées.
- `scripts/player.gd`, `scripts/boomerang.gd`, `scripts/target.gd` : dessin et comportement visuel.
- `server/server.gd` : serveur dédié autoritaire.
- `scenes/main_menu.tscn` : menu solo/en ligne.
- `scenes/main.tscn` : scène solo.
- `scenes/online_game.tscn` : scène multijoueur.
- `tests/smoke_test.gd` : test du mode solo.
- `tests/network_probe.gd` : test d’intégration réseau.

## Déploiement AWS

Le dossier `aws/` contient une configuration **EC2 + Docker Compose** :

- `Dockerfile` et `docker-compose.yml` pour empaqueter le serveur Godot headless ;
- Terraform pour créer l’instance EC2 et son security group ;
- un user-data qui installe Docker, clone le projet et lance Compose.

Le guide complet est dans [`aws/README.md`](aws/README.md). Aucune ressource AWS n’est créée automatiquement.

## Export Web

Un preset **`Web`** est inclus dans `export_presets.cfg`, avec les threads désactivés pour simplifier l’hébergement.

1. Installer les templates d’export officiels de **Godot 4.8.stable** depuis Godot : *Editor → Manage Export Templates*.
2. Exporter :

   ```sh
   godot --headless --path . --export-release "Web" build/web/index.html
   ```

3. Servir le dossier dans un serveur HTTP, par exemple :

   ```sh
   python3 -m http.server 8060 --directory build/web
   ```

   Puis ouvrir `http://localhost:8060`.

Ne pas ouvrir le fichier `index.html` directement avec `file://` : le WebAssembly et le PCK doivent être chargés par HTTP. Le dossier `build/` est ignoré par Git. Pour le multijoueur Web, le client devra en plus contacter le serveur WebSocket décrit ci-dessus.
