# Beumerang Foufou — prototype 2D

Un petit prototype Godot 4.8 vu du dessus : déplacer le personnage, viser avec la souris et lancer un boomerang qui revient automatiquement. Chaque cible touchée rapporte 100 points. Quand toutes les cibles d’une vague sont touchées, une nouvelle vague apparaît.

## Contrôles

- **WASD** ou **flèches** : se déplacer.
- **Souris** : viser.
- **Clic gauche** ou **Espace** : lancer le boomerang.
- **R** : recommencer le prototype.

Le boomerang ne peut pas être relancé tant qu’il est en vol. Il touche les cibles pendant les trajets aller et retour, puis est rattrapé par le joueur.

## Lancer le projet

Ouvrir `project.godot` avec Godot 4.8, puis lancer la scène principale. Si l’exécutable Godot est dans le `PATH` :

```sh
godot --path .
```

La scène de départ est `scenes/main.tscn`. Les graphismes sont dessinés avec des formes Godot natives ; aucune image externe n’est nécessaire.

## Test de fumée

```sh
godot --headless --path . --script res://tests/smoke_test.gd
```

Le test vérifie la création des cibles, le score, le retour du boomerang, la réinitialisation et l’apparition de la vague suivante.

## Structure

- `scripts/game.gd` : boucle de jeu, entrées, collisions, score et interface.
- `scripts/player.gd` : déplacement et visée.
- `scripts/boomerang.gd` : trajet aller, retour et rattrapage.
- `scripts/target.gd` : cibles dessinées.
- `scenes/main.tscn` : scène principale.
- `tests/smoke_test.gd` : test automatisé du prototype.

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

Ne pas ouvrir le fichier `index.html` directement avec `file://` : le WebAssembly et le PCK doivent être chargés par HTTP. Le dossier `build/` est ignoré par Git.
