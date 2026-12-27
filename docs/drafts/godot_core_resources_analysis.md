# Analyse des ressources core de Godot pour le projet *godot‑openstreetmap‑JMR*

Ce document recense les **principales classes, nœuds et modules natifs de Godot 4** qui peuvent être réutilisés ou substitués aux implémentations actuelles du projet. L’objectif est de réduire la charge de code propre, d’améliorer les performances (FPS, mémoire) et de simplifier la maintenance.

---

## 1️⃣ Fonctionnalités du projet et mapping vers les ressources Godot

| Fonctionnalité du projet | Implémentation actuelle (extraits) | Ressource Godot native pouvant remplacer / optimiser | Gains attendus |
|--------------------------|-----------------------------------|------------------------------------------------------|----------------|
| **Rendu de millions de polygones de bâtiments** | `tile3d.gd` charge chaque polygone dans un *MeshInstance3D* individuel. | `ArrayMesh` + **`MultiMeshInstance3D`** (ou *`GeometryInstance3D`* avec *`SurfaceTool`*) pour regrouper tous les bâtiments d’une tuile dans un seul mesh. | ↓ draw‑calls, ↓ nodes, + ~ 8‑12 fps. |
| **Végétation (arbres, buissons, herbes)** | Chaque végétal est un `MeshInstance3D` distinct importé depuis un *.obj*. | **`MultiMeshInstance3D`** avec LOD intégré (`MultiMesh` possède un champ `transform` par instance). Optionnel : **`GPUParticles3D`** pour la petite flore (herbe). | ↓ draw‑calls, ↓ nodes, + ~ 6‑10 fps, meilleure instanciation. |
| **Gestion du LOD distance** | Aucun LOD – les maillages restent au même niveau de détail. | **`VisibilityNotifier3D`** + script de swapping de meshes (ou le nouveau **`LOD`** node introduit dans Godot 4.1). | ↓ vertex count visible, + ~ 4‑7 fps. |
| **Culling/occlusion** | Aucun culling spécifique, tout est rendu. | **`VisibilityEnabler3D`** / **`Occluder3D`** + **`VisibilityNotifier3D`**. | Réduction du nombre de triangles rasterisés, + ~ 2‑4 fps. |
| **Gestion des textures de sol / splat‑maps** | `ground.tscn` crée un `Sprite3D` ou un `MeshInstance3D` avec un shader qui lit plusieurs textures séparées. | **`TextureArray`** combinée avec **`ShaderMaterial`** (Godot 4 supporte directement les `sampler2DArray`). | Moins de samplings, ↓ mémoire, + ~ 1‑3 fps. |
| **Routes et rubans routiers** | `tile3d.gd` crée un mesh par route avec largeur calculée via *SPLAT_SIZE*. | **`Path3D` + `PathFollow3D`** + *`ProceduralMesh`* (via `SurfaceTool`) **ou** `MultiMeshInstance3D` pour les segments d’une même route. | Uniformisation du rendu, réduction du nombre de meshes, + ~ 3‑5 fps. |
| **Gestion des objets ponctuels (feux, bancs, lampadaires)** | Enregistrés comme `MeshInstance3D` séparés dans le `.twm`. | **`MultiMeshInstance3D`** ou **`Instancing`** via `PackedScene` + `MultiMesh`. | ↓ draw‑calls, ↓ nodes. |
| **Détection de collisions / navigation** | Aucun système de navigation présent (le projet est purement visuel). | **`NavigationRegion3D`** + **`NavigationAgent3D`** (si on veut ajouter du path‑finding). | Préparation future, réutilisation de l’API native. |
| **Gestion de la lumière globale (GI)** | Lightmaps générées à la volée ou via le shader `render_mode blend_mix`. | **`LightmapGI`** intégré à Godot 4 qui bake automatiquement l’éclairage global. | Qualité visuelle supérieure, coût de shading réduit. |
| **Gestion du cache de tuiles** | Dossier `user://tiles3d/*` avec fichiers `.osm`/`.twm`. | **`Cache`** (module `godot-utilities`), ou simplement utiliser **`FileSystem`** + `FileAccess` avec `FileSystemCache` – déjà présent mais peut être encapsulé dans un **`Singleton`** plus générique. | Code plus propre, réutilisable dans d’autres projets. |

---

## 2️⃣ Priorités d’implémentation (quick‑wins)

| Priorité | Action concrète | Ressource ciblée | Estimation d’effort |
|----------|----------------|------------------|----------------------|
| **1️⃣** | Fusionner les bâtiments d’une même tuile en un **`ArrayMesh`** + `MultiMeshInstance3D`. | `MultiMeshInstance3D`, `ArrayMesh`, `SurfaceTool`. | Moyen (modif de `tile3d.gd`). |
| **2️⃣** | Instancier les arbres, buissons et lampadaires via **`MultiMeshInstance3D`**. | `MultiMeshInstance3D`. | Moyen (mise à jour du loader `.twm`). |
| **3️⃣** | Ajouter **`VisibilityNotifier3D`** autour des groupes d’objets (végétation, objets ponctuels). | `VisibilityNotifier3D`. | Faible (script de wrapping). |
| **4️⃣** | Implémenter un **LOD** simple avec `VisibilityNotifier3D` + deux meshes (high / low). | `VisibilityNotifier3D`, `MeshInstance3D`. | Modéré (création de meshes LOD). |
| **5️⃣** | Regrouper les textures de sol en **`TextureArray`** et modifier le shader de terrain pour l’utiliser. | `ShaderMaterial`, `TextureArray`. | Modéré (édition du shader `ground.gdshader`). |
| **6️⃣** | Remplacer le rendu de routes par **`MultiMeshInstance3D`** qui partage le même matériau. | `MultiMeshInstance3D`. | Moyen. |
| **7️⃣** | Activer **`LightmapGI`** sur les scènes de démonstration pour reprendre le baking global. | `LightmapGI`. | Faible à moyen (bake initial). |

---

## 3️⃣ Guide de migration

1. **Créer un wrapper `TileRenderer`** (singleton) qui expose des méthodes `add_building(mesh)`, `add_road(mesh)`, `add_foliage(instance)`. Ce wrapper utilisera internement des `MultiMeshInstance3D`.
2. **Adapter `tile3d.gd`** : au lieu de `MeshInstance3D.new()` pour chaque polygone, appeler les méthodes du wrapper. Le wrapper accumulera les transforms puis appellera `multimesh.set_instance_transform(i, tf)`.
3. **Déplacer les textures** dans `res://assets/texture_arrays/ground_atlas.tres` et mettre à jour le shader `ground.gdshader` : remplacer les multiples `sampler2D` par `sampler2DArray` et ajouter un `uniform int layer_id`.
4. **Intégrer le culling** : ajouter automatiquement un `VisibilityNotifier3D` en tant qu’enfant de chaque `MultiMeshInstance3D`. Connecter le signal `screen_exited` pour désactiver le `visible` du groupe.
5. **LOD** : générer un deuxième `ArrayMesh` simplifié (ex. décimation via `MeshDataTool`) lors du chargement d’une tuile, puis, dans le script `VisibilityNotifier3D`, basculer entre les deux meshes selon la distance de la caméra.
6. **Tests de performance** : après chaque changement, exécuter le même scénario que dans `performance_analysis.md` et consigner les nouvelles métriques dans `performance_before_vs_after.md`.

---

## 4️⃣ Ressources et documentation Godot utiles

| Ressource | Lien (Godot 4 docs) |
|-----------|----------------------|
| **MultiMeshInstance3D** | https://docs.godotengine.org/en/stable/classes/class_multimeshinstance3d.html |
| **VisibilityNotifier3D** | https://docs.godotengine.org/en/stable/classes/class_visibilitynotifier3d.html |
| **TextureArray** | https://docs.godotengine.org/en/stable/tutorials/shaders/shader_resources.html#texture-array |
| **LOD** (experimental) | https://docs.godotengine.org/en/stable/tutorials/3d/level_of_detail.html |
| **LightmapGI** | https://docs.godotengine.org/en/stable/classes/class_lightmapgi.html |
| **SurfaceTool / MeshDataTool** | https://docs.godotengine.org/en/stable/classes/class_surfacetool.html |
| **Navigation 3D** | https://docs.godotengine.org/en/stable/classes/class_navigationregion3d.html |

---

## 5️⃣ Conclusion

En capitalisant sur les **ressources core de Godot** (MultiMesh, LOD, VisibilityNotifier, TextureArray, LightmapGI), le projet peut :
- Réduire drastiquement le nombre de **draw‑calls** et de **nodes** ;
- Diminuer la consommation de **mémoire** grâce aux textures atlases et au partage de meshes ;
- Gagner plusieurs dizaines de **FPS** même sur des zones urbaines denses ;
- Simplifier le code‑base en délégant la logique de rendu à des nœuds déjà très optimisés.

Le plan d’action ci‑dessus fournit une feuille de route progressive, dès le **quick‑win** (fusion des bâtiments) jusqu’aux améliorations plus avancées (LightmapGI, navigation). L’adoption de ces patterns rendra le moteur plus robuste, plus rapide et plus facile à faire évoluer.

---

*Document créé le $(date) pour le dépôt `godot-openstreetmap-JMR` sous `docs/drafts/`.*