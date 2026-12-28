# Glossary – Project Terminology

Ce glossaire regroupe les termes techniques rencontrés dans le projet **godot‑openstreetmap‑JMR**, séparés en deux parties : ceux liés à **Godot** (moteur de jeu) et ceux liés à **OpenStreetMap (OSM)**. Chaque entrée fournit une définition pédagogique afin de faciliter la prise en main du code.

---

## Côté Godot

| Terme | Définition pédagogique (FR) | Definition (EN) |
|-------|----------------------------|-----------------|
| **Godot** | Moteur de jeu open‑source, multiplateforme, qui utilise un système de **scènes** composées de nœuds. Il supporte le langage GDScript (similaire à Python) ainsi que C# et d’autres langages. | Open‑source, cross‑platform game engine that uses a *scene* system made of nodes. It supports GDScript (Python‑like), C# and other languages. |
| **SceneTree** | Structure hiérarchique qui gère toutes les scènes et leurs nœuds pendant l’exécution. Le script `convert_twm.gd` hérite de `SceneTree` pour pouvoir accéder aux autoloads du projet. | Hierarchical structure that manages all scenes and their nodes during runtime. The `convert_twm.gd` script inherits from `SceneTree` to access project autoloads. |
| **autoload** | Singleton chargé automatiquement au démarrage du projet, accessible depuis n’importe quel script via son nom (ex. `osm`). Utile pour partager des services ou des données globales. | Singleton automatically loaded at project start, reachable from any script by its name (e.g., `osm`). Handy for sharing services or global data. |
| **`tile3d.gd`** | Script GDScript chargé de **charger** les fichiers `.twm` et de convertir leurs données binaires en structures utilisables (arrays, `PackedVector2Array`, etc.) pour le rendu 3 D. | GDScript that loads `.twm` files and converts their binary data into usable structures (arrays, `PackedVector2Array`, etc.) for 3D rendering. |
| **`osm` autoload** | Singleton qui fournit les fonctions de conversion OSM → TWM (`gen_twm`), ainsi que des constantes comme `TWM_VERSION`. | Autoload singleton that provides OSM → TWM conversion functions (`gen_twm`) and constants such as `TWM_VERSION`. |
| **PackedVector2Array** | Type de tableau optimisé par Godot contenant des vecteurs 2 D (`Vector2`). Utilisé pour stocker les listes de points (coins de polygones, positions d’arbres, etc.). | Godot‑optimized array type holding 2‑D vectors (`Vector2`). Used to store point lists (polygon vertices, tree positions, etc.). |
| **`res://`** | Chemin racine du projet Godot (ressources embarquées). Tous les scripts et assets du projet sont référencés relativement à ce préfixe. | Root path of a Godot project (embedded resources). All scripts and assets are referenced relative to this prefix. |
| **`user://`** | Chemin d’accès aux données persistantes de l’utilisateur (cache, sauvegardes). Le répertoire `tiles3d/osm` et `tiles3d/twm` y sont stockés. | Path to user‑persistent data (cache, saves). The `tiles3d/osm` and `tiles3d/twm` directories are stored here. |
| **`SPLAT_SIZE`** | Constante (512) utilisée pour convertir le nombre de voies d’une route en largeur visuelle (`width = SPLAT_SIZE * lanes / 128`). | Constant (512) used to convert a road's lane count into visual width (`width = SPLAT_SIZE * lanes / 128`). |
| **`gdUnit4`** | Framework de tests unitaires pour GDScript. Les dossiers `addons/gdUnit4` contiennent les outils de tests du projet. | Unit‑testing framework for GDScript. The `addons/gdUnit4` folder contains the project's testing tools. |
| **`SceneTree.quit()`** | Méthode qui termine l’exécution du moteur (utilisée dans les scripts de conversion en mode headless). | Method that terminates the engine execution (used in headless conversion scripts). |
| **`OS.get_cmdline_user_args()`** | Fonction qui récupère les arguments passés après `--` sur la ligne de commande (ex. `-- 33410 22127`). | Function that retrieves arguments passed after `--` on the command line (e.g., `-- 33410 22127`). |
| **`DirAccess`** | Classe permettant de parcourir et manipuler le système de fichiers depuis GDScript. | Class that allows browsing and manipulating the filesystem from GDScript. |
| **`FileAccess.store_*`** | Méthodes d’écriture binaire (ex. `store_8`, `store_16`, `store_float`) utilisées pour créer le format `.twm`. | Binary write methods (e.g., `store_8`, `store_16`, `store_float`) used to create the `.twm` format. |
| **Shader** | Programme exécuté sur le GPU qui détermine comment chaque fragment/pixel d’un mesh est rendu (couleur, éclairage, transparence, effets). Utilisé dans Godot via des fichiers `.gdshader` ou `.shader`. | Small program executed on the GPU that defines how each fragment/pixel of a mesh is rendered (color, lighting, transparency, effects). Used in Godot through `.gdshader` or `.shader` files. |

---

## Côté OpenStreetMap (OSM)

| Terme | Définition pédagogique (FR) | Definition (EN) |
|-------|----------------------------|-----------------|
| **OpenStreetMap (OSM)** | Base de données cartographique collaborative et libre, contenant des *nodes* (points), *ways* (lignes/polygones) et *relations* (groupes). Le projet télécharge des extraits OSM pour en extraire les géométries utiles à la 3 D. | Collaborative, open‑source geographic database containing *nodes* (points), *ways* (lines/polygons) and *relations* (groups). The project downloads OSM extracts to build 3D‑ready geometries. |
| **`.osm` file** | Fichier XML (ou PBF compressé) contenant les données OSM brutes d’une tuile (coordonnées, tags, etc.). Il est le point de départ de la conversion vers `.twm`. | XML (or compressed PBF) file containing raw OSM data for a tile (coordinates, tags, etc.). It is the starting point for conversion to `.twm`. |
| **`osm.gen_twm()`** | Méthode du singleton `osm` qui lit un fichier `.osm`, filtre les objets pertinents (bâtiments, routes, parcs, etc.), les transforme en coordonnées locales et les écrit dans le format binaire **TWM**. | Singleton `osm` method that reads an `.osm` file, filters relevant objects (buildings, roads, parks, etc.), converts them to local coordinates and writes them into the proprietary **TWM** binary format. |
| **`TWM` (Tile World Map)** | Format binaire propriétaire du projet (décrit dans `docs/twm-format.md`). Il regroupe les géométries filtrées par type afin d’être rapidement chargé par le moteur. | Project‑specific proprietary binary format (described in `docs/twm-format.md`). It groups filtered geometries by type for fast loading by the engine. |
| **`TWM_ID` / `TWM_VERSION`** | En‑tête du fichier `.twm` : `TWM_ID = 7938` identifie le format, `TWM_VERSION` indique la version du layout (actuellement **18**). Le cache est considéré obsolète si l’en‑tête ne correspond pas. | Header of a `.twm` file: `TWM_ID = 7938` identifies the format, `TWM_VERSION` indicates layout version (currently **18**). The cache is considered stale if the header mismatches. |
| **Tags OSM** | Paires `clé=valeur` attachées aux objets OSM. Exemples : `building=residential`, `highway=primary`, `railway=tram`, `power=catenary_mast`. Le convertisseur utilise ces tags pour décider dans quelle section du fichier TWM placer chaque géométrie. | Key‑value pairs attached to OSM objects. Examples: `building=residential`, `highway=primary`, `railway=tram`, `power=catenary_mast`. The converter uses these tags to decide which TWM section each geometry belongs to. |
| **Tile (tuile)** | Portion de la surface cartographique délimitée par un niveau de zoom (dans le projet, zoom = 16). Chaque tuile possède un identifiant `x_y` et ses fichiers correspondants : `tile_16_x_y.osm` → `tile_16_x_y.twm`. | Portion of the map surface defined by a zoom level (project uses zoom = 16). Each tile has an identifier `x_y` and corresponding files: `tile_16_x_y.osm` → `tile_16_x_y.twm`. |
| **Cache** | Stockage local (`user://tiles3d/osm` et `user://tiles3d/twm`) des fichiers OSM et TWM afin d’éviter de les retélécharger ou reconvertir à chaque lancement. | Local storage (`user://tiles3d/osm` and `user://tiles3d/twm`) of OSM and TWM files to avoid re‑downloading or reconverting on each launch. |
| **`tools/capture_city.gd`** | Script qui interroge l’API Overpass (ou le serveur local) pour récupérer un ensemble de tuiles OSM correspondant à une zone urbaine donnée, puis les sauvegarde dans le cache. | Script that queries the Overpass API (or a local server) to fetch a set of OSM tiles for a given urban area, then stores them in the cache. |
| **`tools/check_roof_mesh.gd`**, **`tools/check_building_roofs.gd`** | Scripts de validation qui s’assurent que les toits extraits d’Osm sont correctement convertis (triangulation, normales, etc.). | Validation scripts that ensure roofs extracted from OSM are correctly converted (triangulation, normals, etc.). |
| **`tools/twm_inspect.py`** | Petit programme Python qui lit le format binaire `.twm` et en affiche un résumé lisible (nombre de bâtiments, routes, etc.). Utile pour le debugging et la vérification de la conversion. | Small Python utility that reads the binary `.twm` format and prints a readable summary (number of buildings, roads, etc.). Handy for debugging and conversion verification. |
| **`osm.gen_twm()` versioning** | Le projet a connu plusieurs versions de TWM (v11‑v18). Les versions récentes ajoutent des sections et des types de route (ex. multipolygones de bâtiments, surfaces sportives, voies ferrées, quais, infrastructures ferroviaires, poteaux caténaires et pistes cyclables). Le script de conversion reconstruit les tuiles lorsqu’une version plus récente est détectée. | The project has gone through several TWM versions (v11‑v18). Recent versions add sections and road types (e.g., building multipolygons, sports surfaces, railways, platforms, railway infrastructure, catenary masts and cycleways). The conversion script rebuilds tiles when a newer version is detected. |

---

## Utilisation du glossaire

- **Référencer** : lorsqu’un terme apparaît dans le code ou la documentation, pensez à consulter ce glossaire pour la définition exacte et le contexte.
- **Mettre à jour** : si vous ajoutez de nouvelles fonctionnalités (ex. nouvelles sections TWM, nouveaux tags OSM), ajoutez immédiatement l’entrée correspondante afin de garder le glossaire à jour.

*Ce document vise à rendre le projet plus accessible aux nouveaux contributeurs et à favoriser une compréhension partagée des concepts clés.*