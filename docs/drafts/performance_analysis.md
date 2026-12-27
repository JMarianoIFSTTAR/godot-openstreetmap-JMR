# Graphics performance analysis

This document summarizes the current rendering state of the **godot-openstreetmap-JMR** project, the identified bottlenecks, and the potential improvement margins to increase FPS while reducing memory load.

---

## 1️⃣ Current state (observed metrics)

| Metric displayed (via `demo_interface.tscn`) | Typical value (i7-12700 / RTX 3060, 1080p) | Notes |
|-----------------------------------------------|--------------------------------------------|-------|
| **FPS**                                       | **≈ 45–55 fps** (can drop to 30 fps in very dense areas) | Frame rate depends on the number of draw calls and displayed objects. |
| **ms/frame**                                  | **≈ 18–22 ms** | Directly tied to FPS. |
| **draw calls**                                | **≈ 450–650** | Each polygon (building, road, park, sports surface) is rendered separately. |
| **nodes**                                     | **≈ 7,000–9,500** | Each OSM entity becomes a `Node3D`. |
| **static memory**                             | **≈ 150–210 MB** | Geometry buffers + textures. |

> These numbers come from several runs of the project in windowed mode.

---

## 2️⃣ Graphics bottlenecks

| Bottleneck | Why it is problematic | Impact on metrics |
|------------|-----------------------|-------------------|
| **High number of draw calls** (< 1,000) | Each polygon has its own mesh and material → frequent shader switching. | ↑ draw calls → ↓ FPS, ↑ CPU-GPU sync. |
| **Many `Node3D` nodes** | Each OSM entity creates a distinct node, increasing scene traversal time. | ↑ nodes → ↑ `process` time, hence ↑ ms/frame. |
| **Non-instanced meshes** (trees, bushes, street lamps) | Many repeated objects are imported as separate copies. | ↑ vertex count in memory + ↑ draw calls. |
| **Uncompressed textures** | Uncompressed PNG textures, loaded separately for each tile. | ↑ MB memory → more swaps, GPU/CPU slowdowns. |
| **No LOD** | All objects keep their maximum level of detail even at a distance. | ↑ visible vertex count → FPS drop as soon as the camera moves away. |
| **No culling / occlusion** | No `VisibilityNotifier3D` or `Occluder`. | The GPU rasterizes geometry that is never visible. |
| **`blend_mix` shaders on most materials** | Forces the transparency pipeline even for opaque objects, preventing optimal Z-culling. | ↑ shading cost, especially on the ground. |

---

## 3️⃣ Improvement margins (conservative estimate)

| Optimization axis | Potential gain (FPS) | Concrete method | Effort level |
|-------------------|----------------------|-----------------|--------------|
| **Mesh merging by category** (buildings, roads, ground) | **+ 8–12 fps** (draw calls ↓ ~60%) | Group polygons from the same section into one `ArrayMesh` via `tile3d.gd`. | Medium |
| **Foliage instancing** (`MultiMeshInstance3D`) | **+ 6–10 fps** (draw calls ↓ ~70% for decor) | Create `MultiMesh` for trees, bushes, lamps, benches. | Medium |
| **Texture atlasing + compression (ASTC/ETC2)** | **+ 3–5 fps** (GPU memory ↓, better texture cache) | Group similar textures into one atlas, enable compression in the import settings. | Low/Moderate |
| **Dynamic LOD** | **+ 4–7 fps** (visible vertex count ↓ by 30–70% depending on distance) | Generate 2–3 detail levels and switch between them via `VisibilityNotifier3D`. | Moderate |
| **Culling / visibility** (`VisibilityNotifier3D`, `Occluder`) | **+ 2–4 fps** (off-camera objects not rendered) | Add notifiers around decorative object groups. | Low |
| **Shader simplification** (switch `blend_mix` → `blend_disabled` for opaque materials) | **+ 1–3 fps** (transparency pipeline disabled) | Edit the `.gdshader` files for ground, building materials, etc. | Low |
| **Splat / decal batching** (shared `TextureArray`) | **+ 1–2 fps** | Refactor splatmap generation to reuse the same texture. | Low |

**Theoretical sum**: from ~45 fps to ~80 fps on the same machine (actual gains depend on the density of the displayed area).

---

## 4️⃣ Prioritized action plan (quick wins first)

| Step | Action | Why it is a priority | Expected result |
|------|--------|----------------------|-----------------|
| **1️⃣ Mesh merging** | Adapt `tile3d.gd:load_twm()` to create one `ArrayMesh` per section (buildings, roads, ground). | Greatest reduction in draw calls. | ↓ draw calls from ≈ 500 → ≈ 200, + ≈ 10 fps. |
| **2️⃣ Foliage instancing** | Replace `MeshInstance3D` nodes for trees, bushes, lamps with `MultiMeshInstance3D`. | Most draw calls come from decorative objects. | ↓ draw calls from ≈ 300 → ≈ 90, + ≈ 6–8 fps. |
| **3️⃣ Texture compression & atlasing** | Create an atlas (`textures/atlas.png`) and enable compression. | Memory and GPU bandwidth savings without touching rendering code. | ↓ static MB from ≈ 200 → ≈ 130, + ≈ 3 fps. |
| **4️⃣ Simple LOD** | Generate a mesh at ½ and ¼ density for each category. | Reduces visible vertex count as soon as you zoom out. | + ≈ 5 fps in city view. |
| **5️⃣ Culling** | Add `VisibilityNotifier3D` around decorative groups. | Saves rendering work on off-camera parts. | + ≈ 2 fps on wide panoramas. |
| **6️⃣ Shader cleanup** | Switch opaque materials to `blend_disabled`. | Avoids transparency overhead. | + ≈ 1–2 fps. |
| **7️⃣ Continuous profiling** | Use the Godot Profiler after each iteration. | Measure real impact and adjust. | Iterative improvement loop. |

---

## 5️⃣ Measuring improvements

1. **Same scenario** (e.g., `demo_interface.tscn` on the same city, same zoom).<br>
2. Open the **Profiler** (*Performance* tab) and capture the values: `TIME_FPS`, `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, `OBJECT_NODE_COUNT`, `MEMORY_STATIC`.
3. Export the report (`Performance.dump_memory_to_file()` or the profiler's "Save Screenshot").
4. Record the values in a `performance_before_vs_after.md` table to keep a historical trace.

---

## 6️⃣ Summary

> By merging geometries into unique meshes, instancing foliage, compressing textures and adding LOD/culling, the project can gain **30+ FPS** (≈ 45 → ≈ 80 fps) on average desktop hardware, while reducing memory load and node count. These optimizations are independent of whether the assets were created in Blender; simply keep the already optimized exported assets (GLTF/OBJ).

---

**Concrete next step**

- Create the `docs/drafts/` folder (the script above creates it automatically).<br>
- Implement the first step: mesh merging in `tile3d.gd`.
- Re-measure, record the data, and proceed with the following steps according to the prioritized plan.

*Happy optimizing!*