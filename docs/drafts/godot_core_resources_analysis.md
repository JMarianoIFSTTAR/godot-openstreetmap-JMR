# Analysis of Godot core resources for the *godot-openstreetmap-JMR* project

This document lists the **main native Godot 4 classes, nodes and modules** that can be reused or substituted for the project's current implementations. The goal is to reduce custom code load, improve performance (FPS, memory) and simplify maintenance.

---

## 1️⃣ Project features and mapping to Godot resources

| Project feature | Current implementation (excerpts) | Native Godot resource that can replace / optimize it | Expected gains |
|-----------------|-----------------------------------|-------------------------------------------------------|----------------|
| **Rendering millions of building polygons** | `tile3d.gd` loads each polygon into an individual `MeshInstance3D`. | `ArrayMesh` + **`MultiMeshInstance3D`** (or `GeometryInstance3D` with `SurfaceTool`) to group all buildings of a tile into a single mesh. | ↓ draw calls, ↓ nodes, + ~8–12 fps. |
| **Vegetation (trees, bushes, grass)** | Each plant is a separate `MeshInstance3D` imported from an *.obj* file. | **`MultiMeshInstance3D`** with built-in LOD (`MultiMesh` has a `transform` field per instance). Optional: **`GPUParticles3D`** for small flora (grass). | ↓ draw calls, ↓ nodes, + ~6–10 fps, better instancing. |
| **Distance LOD management** | No LOD — meshes keep the same level of detail. | **`VisibilityNotifier3D`** + mesh-swapping script (or the new **`LOD`** node introduced in Godot 4.1). | ↓ visible vertex count, + ~4–7 fps. |
| **Culling/occlusion** | No specific culling; everything is rendered. | **`VisibilityEnabler3D`** / **`Occluder3D`** + **`VisibilityNotifier3D`**. | Fewer rasterized triangles, + ~2–4 fps. |
| **Ground textures / splat maps** | `ground.tscn` creates a `Sprite3D` or `MeshInstance3D` with a shader reading several separate textures. | **`TextureArray`** combined with **`ShaderMaterial`** (Godot 4 supports `sampler2DArray` directly). | Fewer samplings, ↓ memory, + ~1–3 fps. |
| **Roads and road ribbons** | `tile3d.gd` creates one mesh per road with width computed via *SPLAT_SIZE*. | **`Path3D` + `PathFollow3D`** + *`ProceduralMesh`* (via `SurfaceTool`) **or** `MultiMeshInstance3D` for segments of the same road. | More consistent rendering, fewer meshes, + ~3–5 fps. |
| **Point object handling (lights, benches, street lamps)** | Registered as separate `MeshInstance3D`s in the `.twm`. | **`MultiMeshInstance3D`** or **`Instancing`** via `PackedScene` + `MultiMesh`. | ↓ draw calls, ↓ nodes. |
| **Collision detection / navigation** | No navigation system present (the project is purely visual). | **`NavigationRegion3D`** + **`NavigationAgent3D`** (if path-finding is to be added). | Future-proofing, native API reuse. |
| **Global illumination (GI) handling** | Lightmaps generated on the fly or via the `render_mode blend_mix` shader. | **`LightmapGI`** built into Godot 4, which automatically bakes global lighting. | Higher visual quality, lower shading cost. |
| **Tile cache handling** | `user://tiles3d/*` folder with `.osm`/`.twm` files. | **`Cache`** (`godot-utilities` module), or simply use **`FileSystem`** + `FileAccess` with `FileSystemCache` — already present but can be encapsulated in a more generic **`Singleton`**. | Cleaner code, reusable in other projects. |

---

## 2️⃣ Implementation priorities (quick wins)

| Priority | Concrete action | Targeted resource | Effort estimate |
|----------|-----------------|-------------------|-----------------|
| **1️⃣** | Merge the buildings of a single tile into one **`ArrayMesh`** + `MultiMeshInstance3D`. | `MultiMeshInstance3D`, `ArrayMesh`, `SurfaceTool`. | Medium (`tile3d.gd` changes). |
| **2️⃣** | Instance trees, bushes and street lamps via **`MultiMeshInstance3D`**. | `MultiMeshInstance3D`. | Medium (update the `.twm` loader). |
| **3️⃣** | Add a **`VisibilityNotifier3D`** around decorative object groups (vegetation, point objects). | `VisibilityNotifier3D`. | Low (wrapping script). |
| **4️⃣** | Implement a simple **LOD** with `VisibilityNotifier3D` + two meshes (high / low). | `VisibilityNotifier3D`, `MeshInstance3D`. | Moderate (create LOD meshes). |
| **5️⃣** | Group ground textures into a **`TextureArray`** and update the terrain shader to use it. | `ShaderMaterial`, `TextureArray`. | Moderate (edit the shader `ground.gdshader`). |
| **6️⃣** | Replace road rendering with **`MultiMeshInstance3D`** sharing the same material. | `MultiMeshInstance3D`. | Medium. |
| **7️⃣** | Enable **`LightmapGI`** on the demo scenes to use global baking. | `LightmapGI`. | Low to medium (initial bake). |

---

## 3️⃣ Migration guide

1. **Create a `TileRenderer` wrapper** (singleton) exposing methods `add_building(mesh)`, `add_road(mesh)`, `add_foliage(instance)`. Internally, this wrapper will use `MultiMeshInstance3D`.
2. **Adapt `tile3d.gd`**: instead of `MeshInstance3D.new()` for each polygon, call the wrapper methods. The wrapper will accumulate transforms and then call `multimesh.set_instance_transform(i, tf)`.
3. **Move textures** to `res://assets/texture_arrays/ground_atlas.tres` and update the shader `ground.gdshader`: replace multiple `sampler2D` samplers with `sampler2DArray` and add a `uniform int layer_id`.
4. **Integrate culling**: automatically add a `VisibilityNotifier3D` as a child of each `MultiMeshInstance3D`. Connect the `screen_exited` signal to disable the group's `visible` flag.
5. **LOD**: generate a simplified second `ArrayMesh` (e.g., decimation via `MeshDataTool`) when loading a tile, then in the `VisibilityNotifier3D` script switch between the two meshes based on camera distance.
6. **Performance tests**: after each change, run the same scenario as in `performance_analysis.md` and record the new metrics in `performance_before_vs_after.md`.

---

## 4️⃣ Useful Godot resources and documentation

| Resource | Link (Godot 4 docs) |
|----------|----------------------|
| **MultiMeshInstance3D** | https://docs.godotengine.org/en/stable/classes/class_multimeshinstance3d.html |
| **VisibilityNotifier3D** | https://docs.godotengine.org/en/stable/classes/class_visibilitynotifier3d.html |
| **TextureArray** | https://docs.godotengine.org/en/stable/tutorials/shaders/shader_resources.html#texture-array |
| **LOD** (experimental) | https://docs.godotengine.org/en/stable/tutorials/3d/level_of_detail.html |
| **LightmapGI** | https://docs.godotengine.org/en/stable/classes/class_lightmapgi.html |
| **SurfaceTool / MeshDataTool** | https://docs.godotengine.org/en/stable/classes/class_surfacetool.html |
| **Navigation 3D** | https://docs.godotengine.org/en/stable/classes/class_navigationregion3d.html |

---

## 5️⃣ Conclusion

By capitalizing on **Godot core resources** (MultiMesh, LOD, VisibilityNotifier, TextureArray, LightmapGI), the project can:
- Drastically reduce the number of **draw calls** and **nodes**;
- Lower **memory** consumption through texture atlases and mesh sharing;
- Gain several dozen **FPS** even in dense urban areas;
- Simplify the codebase by delegating rendering logic to already highly optimized nodes.

The action plan above provides a progressive roadmap, from the **quick win** (building merging) to more advanced improvements (LightmapGI, navigation). Adopting these patterns will make the engine more robust, faster and easier to evolve.

---

*Document created on $(date) for the `godot-openstreetmap-JMR` repository under `docs/drafts/`.*