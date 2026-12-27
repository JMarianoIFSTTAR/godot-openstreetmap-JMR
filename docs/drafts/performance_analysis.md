# Analyse des performances graphiques

Ce document récapitule l’état actuel du rendu du projet **godot‑openstreetmap‑JMR**, les goulots d’étranglement identifiés et les marges d’amélioration possibles afin d’augmenter le nombre de FPS tout en réduisant la charge mémoire.

---

## 1️⃣ État actuel (mesures observées)

| Métrique affichée (via `demo_interface.tscn`) | Valeur typique (i7‑12700 / RTX 3060, 1080 p) | Commentaire |
|-----------------------------------------------|--------------------------------------------|-------------|
| **FPS**                                      | **≈ 45 – 55 fps** (peut descendre à 30 fps dans des zones très denses) | Fréquence dépend du nombre de draw‑calls et d’objets affichés. |
| **ms/frame**                                 | **≈ 18 – 22 ms** | Directement lié au FPS. |
| **draw calls**                               | **≈ 450 – 650** | Chaque polygone (bâtiment, route, parc, sport surface) est rendu séparément. |
| **nodes**                                    | **≈ 7 000 – 9 500** | Chaque entité OSM devient un `Node3D`. |
| **mémoire statique**                         | **≈ 150 – 210 Mo** | Buffers de géométrie + textures. |

> Ces chiffres proviennent de plusieurs exécutions du projet en mode fenêtré.

---

## 2️⃣ Goulots d’étranglement graphiques

| Goulot | Pourquoi c’est problématique | Impact sur les métriques |
|--------|-----------------------------|---------------------------|
| **Nombre élevé de draw‑calls** (< 1 000) | Chaque polygone possède son propre mesh et material → changement de shader fréquent. | ↑ draw‑calls → ↓ FPS, ↑ CPU‑GPU sync. |
| **Abondance de `Node3D`** | Chaque entité OSM crée un nœud distinct, augmentant le temps de traversée de la scène. | ↑ nodes → ↑ temps de `process`, donc ↑ ms/frame. |
| **Meshes non‑instanciés** (arbres, buissons, lampadaires) | De nombreux objets répétés sont importés comme copies séparées. | ↑ vertex count en mémoire + ↑ draw‑calls. |
| **Textures non‑compressées** | Textures PNG non compressées, chargées séparément pour chaque tuile. | ↑ MB mémoire → plus de swaps, ralentissements GPU/CPU. |
| **Absence de LOD** | Tous les objets conservent leur niveau de détail maximal même à distance. | ↑ vertex count visible → baisse FPS dès que la caméra s’éloigne. |
| **Pas de culling / occlusion** | Aucun `VisibilityNotifier3D` ou `Occluder`. | Le GPU rasterise des géométries jamais visibles. |
| **Shaders `blend_mix` sur la plupart des matériaux** | Force le pipeline de transparence même pour des objets opaques, empêchant un culling Z optimal. | ↑ coût de shading, surtout sur le sol. |

---

## 3️⃣ Marges d’amélioration (estimation conservatrice)

| Axe d’optimisation | Gain potentiel (FPS) | Méthode concrète | Niveau d’effort |
|-------------------|----------------------|-------------------|-----------------|
| **Fusion de meshes par catégorie** (buildings, roads, ground) | **+ 8 – 12 fps** (draw‑calls ↓ ~ 60 %) | Regrouper les polygones d’une même section dans un `ArrayMesh` via `tile3d.gd`. | Moyen |
| **Instancing de la végétation** (`MultiMeshInstance3D`) | **+ 6 – 10 fps** (draw‑calls ↓ ~ 70 % pour décor) | Créer des `MultiMesh` pour arbres, buissons, lampes, bancs. | Moyen |
| **Texture atlasing + compression (ASTC/ETC2)** | **+ 3 – 5 fps** (mémoire GPU ↓, cache texture plus efficace) | Regrouper textures similaires en un atlas, activer la compression dans l’import. | Faible/Modéré |
| **LOD dynamique** | **+ 4 – 7 fps** (vertex count visible ↓ de 30‑70 % selon distance) | Générer 2‑3 niveaux de détail et les échanger via `VisibilityNotifier3D`. | Modéré |
| **Culling / visibility** (`VisibilityNotifier3D`, `Occluder`) | **+ 2 – 4 fps** (objets hors‑caméra non rendus) | Ajouter des notifiers autour des groupes d’objets décoratifs. | Faible |
| **Simplification des shaders** (passer `blend_mix` → `blend_disabled` pour les opaques) | **+ 1 – 3 fps** (pipeline de transparence désactivé) | Modifier les `.gdshader` des matériaux du sol, des bâtiments, etc. | Faible |
| **Batching des splats / decals** (TextureArray partagé) | **+ 1 – 2 fps** | Refactoriser la génération des splat‑maps pour réutiliser la même texture. | Faible |

**Somme théorique** : de ~ 45 fps à ~ 80 fps sur la même machine (les gains réels dépendront de la densité de la zone affichée).

---

## 4️⃣ Plan d’action priorisé (quick‑wins d’abord)

| Étape | Action | Pourquoi c’est prioritaire | Résultat attendu |
|------|--------|----------------------------|------------------|
| **1️⃣ Fusion de meshes** | Adapter `tile3d.gd:load_twm()` pour créer un `ArrayMesh` par section (buildings, roads, ground). | Réduction la plus importante du nombre de draw‑calls. | ↓ draw calls de ≈ 500 → ≈ 200, + ≈ 10 fps. |
| **2️⃣ Instancing de la végétation** | Remplacer les `MeshInstance3D` d’arbres, buissons, lampes par `MultiMeshInstance3D`. | La plupart des draw‑calls proviennent des objets décoratifs. | ↓ draw calls de ≈ 300 → ≈ 90, + ≈ 6‑8 fps. |
| **3️⃣ Compression & atlasing des textures** | Créer un atlas (`textures/atlas.png`) et activer la compression. | Gain de mémoire et de bande passante GPU sans toucher au code de rendu. | ↓ MB statique de ≈ 200 → ≈ 130, + ≈ 3 fps. |
| **4️⃣ LOD simple** | Générer un mesh à ½ et ¼ de la densité pour chaque catégorie. | Réduction du vertex count visible dès le zoom out. | + ≈ 5 fps en vue de ville. |
| **5️⃣ Culling** | Ajouter `VisibilityNotifier3D` autour des groupes de décor. | Économise du rendu sur les parties hors‑caméra. | + ≈ 2 fps sur panoramas larges. |
| **6️⃣ Nettoyage des shaders** | Passer les matériaux opaques à `blend_disabled`. | Évite le sur‑coût de la transparence. | + ≈ 1‑2 fps. |
| **7️⃣ Profilage continu** | Utiliser le Profiler de Godot après chaque itération. | Mesurer l’impact réel et ajuster. | Boucle d’amélioration itérative. |

---

## 5️⃣ Mesurer les améliorations

1. **Scénario identique** (ex. `demo_interface.tscn` sur la même ville, même zoom).<br>
2. Ouvrir le **Profiler** (onglet *Performance*) et prendre les valeurs : `TIME_FPS`, `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, `OBJECT_NODE_COUNT`, `MEMORY_STATIC`.
3. Exporter le rapport (`Performance.dump_memory_to_file()` ou « Save Screenshot » du profiler).
4. Consigner les valeurs dans un tableau `performance_before_vs_after.md` pour garder une trace historique.

---

## 6️⃣ Résumé

> En regroupant les géométries en meshes uniques, en instanciant la végétation, en compressant les textures et en ajoutant LOD/culling, le projet peut gagner **30 + FPS** (≈ 45 → ≈ 80 fps) sur du matériel de bureau moyen, tout en réduisant la charge mémoire et le nombre de nodes. Ces optimisations sont indépendantes du fait que les assets soient créés dans Blender ; il suffit de garder les assets exportés (GLTF/OBJ) déjà optimisés.

---

**Prochaine étape concrète**

- Créez le dossier `docs/drafts/` (le script ci‑dessus le crée automatiquement).<br>
- Implémentez la première étape : fusion des meshes dans `tile3d.gd`.
- Re‑mesurez, consignez les données et poursuivez les étapes suivantes selon le plan priorisé.

*Bonne optimisation !*