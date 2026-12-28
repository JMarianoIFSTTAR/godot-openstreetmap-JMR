# Draft: Unifying Ground Rendering in **godot-openstreetmap-JMR**

## Why we need a single ground‑rendering mechanism
The project currently ships two different ways to paint the ground:

1. **Tile‑based splat‑map rendering** – used by the *simple* demo.  It generates a per‑tile texture mask (R=grass, G=rock, B=sand, A=water) that is blended by a shader.  This approach scales to large maps and reflects the actual OSM land‑use data.
2. **Legacy single‑material ground** – used by the *car* and *third‑person* demos.  It simply applies a static material (``mat_simpleground.tres``) with an albedo texture.

Both exist for historical reasons (backward compatibility) and for performance on small, fixed‑size scenes.  However, keeping two systems increases maintenance effort, complicates the CI pipeline and documentation, and makes the roadmap harder to follow.

## Decision
We will **retain only the splat‑map system** as the core ground‑rendering mechanism and extend it with a **fallback mode** that mimics the legacy behaviour when no splat‑map is supplied.  This unification satisfies all current use‑cases while reducing technical debt.

## Implementation plan (aligned with ROADMAP item **R12**)
| Step | Action | Files affected | Notes |
|------|--------|----------------|-------|
| 1 | Create a unified shader that can operate with or without a splat‑map. | `addons/openstreetmap/materials/ground_unified.gdshader` | Adds a `bool use_splatmap` uniform and blends textures only if true. |
| 2 | Create a new material resource using the unified shader. | `addons/openstreetmap/materials/unified_ground.tres` | Holds the four base textures (grass, rock, sand, water) and the fallback `albedo_color`. |
| 3 | Update the tile‑generation code (`render_ground.gd` / `ground.gd`) to load `unified_ground.tres` and enable `use_splatmap`. | `addons/openstreetmap/scripts/render_ground.gd`, `addons/openstreetmap/scripts/ground.gd` | No functional change for the *simple* demo; it continues to use splat‑maps. |
| 4 | Add a small helper script for legacy demos that creates a single plane and forces `use_splatmap = false`. | `addons/openstreetmap/scripts/legacy_ground.gd` (new) | Used by the *car* and *third‑person* scenes. |
| 5 | Replace references in demo scenes (`car`, `third_person`) to use the new helper script instead of `mat_simpleground.tres`. | `openstreetmap_demos/car/`, `openstreetmap_demos/third_person/` | Ensures those demos display a uniform colour (green by default). |
| 6 | Remove or archive obsolete resources (`mat_simpleground.tres`, `ground.tres`). | `addons/openstreetmap/materials/` | Optional archival folder `deprecated/` for safety. |
| 7 | Update documentation:
   * `README.md` – explain that there is now a single ground‑rendering system.
   * `docs/README.md` – describe the unified shader and how to switch modes.
   * Add a **How‑to‑use** section for legacy demos.
| 8 | Extend tests:
   * Integration test that loads a tile with a real splat‑map.
   * Unit test that forces the fallback mode and checks the resulting colour.
| 9 | Adjust CI pipeline to compile the new shader and run the expanded test suite. | `.github/workflows/ci.yml` | Ensure the build passes on both Godot 4.7.2 and Godot 5 (when available). |
|10| Close ROADMAP item **R12** and create a new issue **Unify ground rendering** (P1) to track the work. |

## Benefits of the unified approach
| Aspect | Before | After |
|--------|--------|-------|
| **Maintainability** | Two separate materials, two sets of shaders, duplicated logic. | One shader, one material – single source of truth. |
| **Scalability** | Large maps required the splat‑map system; small demos used a separate path. | All scenes use the same pipeline; the fallback mode simply disables the splat‑map. |
| **Extensibility** | Adding a new land‑use type required editing both systems. | New texture added once to the unified shader; optional splat‑map channel. |
| **Testing** | Tests had to cover two rendering paths. | One rendering path with two configurable modes – fewer test cases, higher coverage. |
| **Future‑proofing** | Migration to Godot 5 would require updating two shaders. | Only the unified shader needs updating. |

## Risks & Mitigations
| Risk | Mitigation |
|------|------------|
| Legacy demos break because they rely on `mat_simpleground.tres`. | Provide the `legacy_ground.gd` helper that disables the splat‑map and supplies a default green colour. |
| Performance regression if the fallback mode still executes splat‑map code. | The shader checks `use_splatmap` early and returns the simple colour path without texture look‑ups. |
| Lost visual fidelity for existing screenshots. | Keep a copy of the original material in `deprecated/` so that users can revert if needed. |
| CI failures due to shader compilation errors on Godot 5. | Test the shader on both Godot 4.7.2 (current CI) and on a temporary Godot 5 container before merging. |

## Timeline (approx.)
| Week | Milestone |
|------|-----------|
| 1 | Shader and material created; demo scenes updated to use the new material. |
| 2 | Legacy helper script added; old materials archived. |
| 3 | Documentation updated; test suite extended. |
| 4 | CI pipeline updated; final validation on both Godot versions. |
| 5 | ROADMAP R12 closed; issue **Unify ground rendering** created and closed. |

---
*Prepared by the audit sub‑agent (jmr‑audit‑dev) and reviewed by the development team.*
