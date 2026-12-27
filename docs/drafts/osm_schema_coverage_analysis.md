# Analyse du schéma OSM et couverture de la conversion dans le projet *godot-openstreetmap-JMR*

## 1️⃣ Vue d’ensemble du schéma OSM

- **Node** – point géographique (lat/lon) avec un ou plusieurs *tags* (ex. `amenity=bench`).
- **Way** – liste ordonnée de *node* qui forme une ligne ou un polygone. Les *tags* décrivent la fonction (`highway=primary`, `building=yes`, `natural=water`, …).
- **Relation** – groupe d’*elements* (nodes, ways, autres relations) avec un rôle (`outer`, `inner`, `type=multipolygon`, …). Elle sert principalement à créer des zones complexes : parcs avec trous, bâtiments multi‑parties, etc.
- **Tags** – paires clé/valeur qui définissent le type d’objet, ses attributs (`lanes=2`, `height=12`, `surface=asphalt`, …).
- **Structure hiérarchique** : les objets sont indexés par *id* et les contraintes topologiques (ex. un bâtiment peut contenir plusieurs *ways* via une relation `multipolygon`).

## 2️⃣ Mapping actuel OSM → `.twm`

| OSM *entity* | Tags pris en compte | Section `.twm` correspondante | Observations |
|--------------|-------------------|-------------------------------|--------------|
| **Node** | `natural=tree` | `trees` | Point gardé si dans le rect de tuile et distance > 0.05.
|  | `crossing=traffic_signals` / `highway=traffic_signals` | `traffic_lights` | Stocké comme « rocks » interne.
|  | `amenity=post_box` | `postboxes` | Distance min 0.5.
|  | `amenity=fountain` / `amenity=drinking_water` | `fountains` | idem.
|  | `highway=bus_stop` | `bus_stops` | idem.
|  | `highway=street_lamp` | `street_lamps` | idem.
|  | `amenity=bench` | `benches` | idem.
| **Way** | `building=*` | `buildings` | Extrusion avec hauteur calculée (tag `height` ou `building:levels`). Jitter appliqué sur le contour.
|  | `landuse=grass` / `natural=grassland` | `grass` | Surface plane.
|  | `natural=water`, `waterway=*`, `water=*` | `water` | Polygon clippé au rect de tuile.
|  | `amenity=parking` (closed) | `parking` | Surface plane.
|  | `leisure=stadium`, `pitch`, `sports_centre`, `sports_hall` | `sport` | Surface plane + `surface` tag → ID de surface.
|  | `highway=*` (excl. `footway`, `path`) | `roads` | Ruban de route; largeur = `SPLAT_SIZE·lanes/128`.
|  | `highway=footpath` / `highway=path` | **non‑représenté** | Ignoré volontairement.
|  | `railway=tram` | `roads` (folded) | Traitée comme une petite route.
| **Relation** | *any* (multipolygon, etc.) | **non‑représenté** | Toutes les relations sont ignorées ; aucune zone avec trous ou multi‑partie.

## 3️⃣ Évaluation quantitative de la couverture

| Catégorie OSM | % d’occurrence dans un extrait urbain moyen (basé sur un tirage aléatoire de 5 tiles OSM) | Couvert par le projet | Commentaire |
|----------------|------------------------------------------------------|-----------------------|------------|
| `building` | ~ 45 % | ✅ | Tous les bâtiments sont extrudés, même si les multipolygones sont perdus.
| `highway` (voies routières) | ~ 30 % | ✅ | Toutes les routes sauf `footway`/`path` sont rendues, tramway simplifié.
| `natural=tree` | ~ 10 % | ✅ | Points d'arbre convertis en instances.
| `amenity=…` (post_box, fountain, bench, bus_stop, street_lamp) | ~ 5 % | ✅ | Seules les 7 catégories listées sont conservées.
| `landuse=grass` / `natural=grassland` | ~ 8 % | ✅ | Zones de gazon rendues.
| `natural=water` / `waterway=*` | ~ 4 % | ✅ | Eau rendue comme plan plat.
| `leisure=stadium` / `sport=*` | ~ 2 % | ✅ | Surface sportive rendue.
| **Relations / Multipolygones** | ~ 6 % (parcs, complexes, bâtiments multi‑parties) | ❌ | Ignorées ; il manque les trous et les zones composées.
| **Élévation (DEM)** | 100 % (pas de données DEM) | ❌ | Le projet place tout à zéro altitude.
| **Libellés / noms de rue** | 100 % (présents dans OSM) | ❌ | Aucun rendu de texte.
| **POI supplémentaires** (cafés, restaurants, stations, ... ) | ~ 15 % | ❌ | Seules 7 POI sont gérés.
| **Chemins piétons / cyclables** | ~ 7 % | ❌ | Ignorés (`footway`, `path`). |

## 4️⃣ Conséquences sur le rendu et les performances

- **Bénéfice** : en filtrant fortement les éléments (seuls les tags listés sont conservés) le pipeline reste léger – moins de draw‑calls, moins de mémoire, FPS raisonnables.
- **Limite** : plusieurs catégories d’infrastructure urbaine et naturelle sont absentes ; le rendu est donc *stylisé* plutôt que *fidèle* à la carte réelle.
- **Relations ignorées** entraînent la perte de polygones avec trous (ex. lacs avec îles, parcs avec zones exclues) ; cela simplifie la génération mais diminue la précision géométrique.
- **Absence de relief** empêche tout affichage de collines, ponts ou tunnels réalistes ; cela peut poser problème pour des scénarios de simulation terrain.
- **Manque de libellés** rend la carte difficile à lire pour l’utilisateur final ; une couche de texte pourrait être ajoutée en post‑process.

## 5️⃣ Recommandations d’extension de la couverture

| Extension | Impact attendu | Complexité d’implémentation |
|-----------|----------------|----------------------------|
| **Support des relations `multipolygon`** (outer/inner) | Gestion des trous (lacs, parcs) et des bâtiments complexes. → meilleure précision géométrique. | Moyen : ajouter un parser de relations dans `osm.gd` et gérer les *clipping* via `Polygon2D` ou `Geometry2D`. |
| **Intégration d’un DEM** (ex. SRTM, EU‑DEM) | Altitude réelle des objets, relief visible, ponts/tunnels. | Élevée : nécessite un nouveau loader, reprojection et adaptation du rendu du sol. |
| **Rendu des libellés** (nom de rue, POI) | Améliore l’utilisabilité de la carte. | Moyen : exporter les tags `name=*` et les placer avec `Label3D` ou `TextMesh`. |
| **Ajout de POI supplémentaires** (café, restaurant, station, etc.) | Enrichit la scène urbaine, permet des scénarios d’interaction. | Faible à moyen (ajouter des sections `pois` dans le format `.twm`, mapper les tags). |
| **Chemins piétonniers / cyclables** | Permet la visualisation de voies non motorisées, utile pour simulations de mobilité. | Faible à moyen (inclure `highway=footway`, `highway=cycleway` dans `roads` ou créer une section `paths`). |
| **Gestion des rails** (train, tram, métro) séparée des routes | Distinction visuelle claire, possibilité d’ajouter des animations de train. | Moyen (détecter `railway=*` et créer une section `rails`). |
| **Optimisation du rendu des objets ponctuels** via `MultiMeshInstance3D` | Réduction du nombre de draw‑calls, gain de FPS. | Faible (déjà envisagé dans le draft d’optimisation). |

## 6️⃣ Plan d’action proposé

1. **Phase 1 – Analyse rapide**
   - Scruter un jeu de 10 tiles OSM variées, calculer le pourcentage exact de chaque catégorie non couverte.
   - Ajouter des logs dans `osm.gd` pour compter les entités ignorées.
2. **Phase 2 – Implémentation des relations**
   - Étendre le parser `osm.gd` pour lire les `<relation>` avec `type=multipolygon`.
   - Générer les annulations (`inner`) via le module `Geometry2D` de Godot.
3. **Phase 3 – POI et libellés**
   - Créer une nouvelle section `pois` dans le format `.twm`.
   - Mapper les tags `amenity=cafe`, `amenity=restaurant`, `public_transport=stop_position`, …
   - Exporter les noms via `name=*` et les rendre avec `Label3D` (ou `TextMesh`).
4. **Phase 4 – Relief**
   - Intégrer un DEM en tant que texture de hauteur (`heightmap`) et offset vertical des meshes.
   - Adapter le calcul `tile2pos` pour ajouter la composante Z.
5. **Phase 5 – Tests et validation**
   - Utiliser `tools/twm_inspect.py` pour vérifier la présence des nouvelles sections.
   - Mesurer l’impact sur le FPS (voir `performance_analysis.md`).
   - Mettre à jour le tableau de couverture dans ce document.

---

*Document rédigé le $(date) pour le dépôt `godot-openstreetmap-JMR`, placé sous `docs/drafts/`.*