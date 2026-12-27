# Glossary – Project Terminology

Ce glossaire regroupe les termes techniques rencontrés dans le projet **godot‑openstreetmap‑JMR**, séparés en deux parties : ceux liés à **Godot** (moteur de jeu) et ceux liés à **OpenStreetMap (OSM)**. Chaque entrée fournit une définition pédagogique afin de faciliter la prise en main du code.

---

## Côté Godot

| Terme | Définition pédagogique |
|-------|------------------------|
| **Godot** | Moteur de jeu open‑source, multiplateforme, qui utilise un système de **scènes** composées de nœuds. Il supporte le langage GDScript (similaire à Python) ainsi que C# et d’autres langages. |
| **SceneTree** | Structure hiérarchique qui gère toutes les scènes et leurs nœuds pendant l’exécution. Le script `convert_twm.gd` hérite de `SceneTree` pour pouvoir accéder aux autoloads du projet. |
| **autoload** | Singleton chargé automatiquement au démarrage du projet, accessible depuis n’importe quel script via son nom (ex. `osm`). Utile pour partager des services ou des données globales. |
| **`tile3d.gd`** | Script GDScript chargé de **charger** les fichiers `.twm` et de convertir leurs données binaires en structures utilisables (arrays, `PackedVector2Array`, etc.) pour le rendu 3 D. |
| **`osm` autoload** | Singleton qui fournit les fonctions de conversion OSM → TWM (`gen_twm`), ainsi que des constantes comme `TWM_VERSION`. |
| **PackedVector2Array** | Type de tableau optimisé par Godot contenant des vecteurs 2 D (`Vector2`). Utilisé pour stocker les listes de points (coins de polygones, positions d’arbres, etc.). |
| **`res://`** | Chemin racine du projet Godot (ressources embarquées). Tous les scripts et assets du projet sont référencés relativement à ce préfixe. |
| **`user://`** | Chemin d’accès aux données persistantes de l’utilisateur (cache, sauvegardes). Le répertoire `tiles3d/osm` et `tiles3d/twm` y sont stockés. |
| **`SPLAT_SIZE`** | Constante (512) utilisée pour convertir le nombre de voies d’une route en largeur visuelle (`width = SPLAT_SIZE * lanes / 128`). |
| **`gdUnit4`** | Framework de tests unitaires pour GDScript. Les dossiers `addons/gdUnit4` contiennent les outils de tests du projet. |
| **`SceneTree.quit()`** | Méthode qui termine l’exécution du moteur (utilisée dans les scripts de conversion en mode headless). |
| **`OS.get_cmdline_user_args()`** | Fonction qui récupère les arguments passés après `--` sur la ligne de commande (ex. `-- 33410 22127`). |
| **`DirAccess`** | Classe permettant de parcourir et manipuler le système de fichiers depuis GDScript. |
| **`FileAccess.store_*`** | Méthodes d’écriture binaire (ex. `store_8`, `store_16`, `store_float`) utilisées pour créer le format `.twm`. |

---

## Côté OpenStreetMap (OSM)

| Terme | Définition pédagogique |
|-------|------------------------|
| **OpenStreetMap (OSM)** | Base de données cartographique collaborative et libre, contenant des *nodes* (points), *ways* (lignes/polygones) et *relations* (groupes). Le projet télécharge des extraits OSM pour en extraire les géométries utiles à la 3 D. |
| **`.osm` file** | Fichier XML (ou PBF compressé) contenant les données OSM brutes d’une tuile (coordonnées, tags, etc.). Il est le point de départ de la conversion vers `.twm`. |
| **`osm.gen_twm()`** | Méthode du singleton `osm` qui lit un fichier `.osm`, filtre les objets pertinents (bâtiments, routes, parcs, etc.), les transforme en coordonnées locales et les écrit dans le format binaire **TWM**. |
| **`TWM` (Tile World Map)** | Format binaire propriétaire du projet (décrit dans `docs/twm-format.md`). Il regroupe les géométries filtrées par type afin d’être rapidement chargé par le moteur. |
| **`TWM_ID` / `TWM_VERSION`** | En‑tête du fichier `.twm` : `TWM_ID = 7938` identifie le format, `TWM_VERSION` indique la version du layout (actuellement **14**). Si l’en‑tête ne correspond pas, le cache est considéré comme obsolète. |
| **`osm_relations.py`**, **`osm.gd`** | Scripts utilitaires qui analysent les *relations* OSM (ex. restrictions de circulation, zones de stationnement) et les traduisent en objets utilisables en 3 D. |
| **Tags OSM** | Paires `clé=valeur` attachées aux objets OSM. Exemples : `building=residential`, `highway=primary`, `railway=tram`. Le convertisseur utilise ces tags pour décider dans quelle section du fichier TWM placer chaque géométrie. |
| **Tile (tuile)** | Portion de la surface cartographique délimitée par un niveau de zoom (dans le projet, zoom = 16). Chaque tuile possède un identifiant `x_y` et ses fichiers correspondants : `tile_16_x_y.osm` → `tile_16_x_y.twm`. |
| **Cache** | Stockage local (`user://tiles3d/osm` et `user://tiles3d/twm`) des fichiers OSM et TWM afin d’éviter de les retélécharger ou reconvertir à chaque lancement. |
| **`tools/capture_city.gd`** | Script qui interroge l’API Overpass (ou le serveur local) pour récupérer un ensemble de tuiles OSM correspondant à une zone urbaine donnée, puis les sauvegarde dans le cache. |
| **`tools/check_roof_mesh.gd`**, **`tools/check_building_roofs.gd`** | Scripts de validation qui s’assurent que les toits extraits d’Osm sont correctement convertis (triangulation, normales, etc.). |
| **`tools/twm_inspect.py`** | Petit programme Python qui lit le format binaire `.twm` et en affiche un résumé lisible (nombre de bâtiments, routes, etc.). Utile pour le debugging et la vérification de la conversion. |
| **`osm.gen_twm()` versioning** | Le projet a connu plusieurs versions de TWM (v11‑v14). Chaque version ajoute ou modifie des sections (ex. multipolygone buildings, sport surfaces). Le script de conversion reconstruit les tuiles lorsqu’une version plus récente est détectée. |

---

## Utilisation du glossaire

- **Référencer** : lorsqu’un terme apparaît dans le code ou la documentation, pensez à consulter ce glossaire pour la définition exacte et le contexte.
- **Mettre à jour** : si vous ajoutez de nouvelles fonctionnalités (ex. nouvelles sections TWM, nouveaux tags OSM), ajoutez immédiatement l’entrée correspondante afin de garder le glossaire à jour.

*Ce document vise à rendre le projet plus accessible aux nouveaux contributeurs et à favoriser une compréhension partagée des concepts clés.*
