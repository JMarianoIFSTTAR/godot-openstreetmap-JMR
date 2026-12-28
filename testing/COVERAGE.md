# Test coverage matrix

## Scope and method

This is a static inventory of first-party GDScript files under
`addons/openstreetmap/`, `openstreetmap_demos/` and `tools/`. Vendored gdUnit4
and GDScript Linter files, and the test files themselves, are excluded.

This document does **not** claim line or branch coverage. It records whether a
module has a dedicated test suite, is exercised only indirectly or partially,
or has no dedicated test. Exact test names and counts are in
[TESTS.md](TESTS.md).

The last verified full run used Godot `4.7.2.stable.official.ed1daf0bf` and
passed **64/64 test cases**, with `0 errors`, `0 failures`, and exit code `0`.
Logs: `testing/logs/objects-tests.log` and `testing/logs/coverage-commit.log`.
The tests do not use the network or render a scene.

## Summary

| Coverage category | File count | Files |
|---|---:|---|
| Dedicated test suite | 6 | `geometry.gd`, `osm.gd`, `background.gd`, `map.gd`, `objects.gd`, `check_roof_holes.gd` |
| Partial or indirect coverage | 2 | `tile3d.gd`, `http.gd` |
| No dedicated test | 32 | 17 other addon scripts, 11 demo scripts, 4 tools |
| **Total** | **40** | |

## Detailed matrix for `addons/openstreetmap/`

This breakdown covers the **24 first-party GDScript files** in the addon:
**5** have dedicated suites, **2** have partial or indirect coverage, and **17**
have no dedicated test. The global summary's sixth dedicated suite is
`tools/check_roof_holes.gd`, which is outside this directory.

“Direct” tests preload or instantiate the script. “Indirect” tests exercise it
through another script or scene.

| File | Coverage | Tests or exercise | Main remaining gap |
|---|---|---|---|
| `addons/openstreetmap/buildings.gd` | No dedicated test | — | Building wall/roof mesh generation and deferred updates. |
| `addons/openstreetmap/collider.gd` | No dedicated test | — | Ground and wall collision shapes. |
| `addons/openstreetmap/details.gd` | No dedicated test | — | Ground texture and center propagation. |
| `addons/openstreetmap/draw_ground.gd` | No dedicated test | — | Ground data and `_draw()` rendering. |
| `addons/openstreetmap/global/background.gd` | Dedicated | 2 integration tests in `test_background.gd` | FIFO with multiple actions, errors and shutdown remain. |
| `addons/openstreetmap/global/factory.gd` | No dedicated test | — | Dedicated pool creation, reuse and bounds tests. |
| `addons/openstreetmap/global/game_state.gd` | No dedicated test | — | Persistence through `read()`, `write()` and `reset()`. |
| `addons/openstreetmap/global/geometry.gd` | Dedicated | 24 tests in `test_geometry.gd` | Complex straight skeletons and additional edge cases remain. |
| `addons/openstreetmap/global/http.gd` | Partial / indirect | Idle `cancel()` through map recentering in `test_map.gd` | Queueing, callbacks, failures, coalescing and active cancellation remain. |
| `addons/openstreetmap/global/meshes.gd` | No dedicated test | — | Mesh builder helpers and generated surfaces. |
| `addons/openstreetmap/global/osm.gd` | Dedicated | 23 tests in `test_osm.gd`; indirect `gen_twm()` conversion in `test_background.gd` | Complete XML fixtures for relations, water, parking, sports, roads, POIs and errors remain. |
| `addons/openstreetmap/ground.gd` | No dedicated test | — | Ground texture updates. |
| `addons/openstreetmap/multi_mesh.gd` | No dedicated test | — | Multimesh updates and instance lifecycle. |
| `addons/openstreetmap/objects.gd` | Dedicated | 3 tests in `test_objects.gd` | Other object categories, distinct scene contents and invalid inputs remain. |
| `addons/openstreetmap/roads_poly.gd` | No dedicated test | — | Road ribbon geometry, ring smoothing and mesh updates. |
| `addons/openstreetmap/scripts/ground_details.gd` | No dedicated test | — | Detail placement and updates. |
| `addons/openstreetmap/scripts/house.gd` | No dedicated test | — | House geometry and editor update paths. |
| `addons/openstreetmap/scripts/map.gd` | Dedicated | 5 tests in `test_map.gd` | Tile instantiation, `map_objects`, `_ready()`, effective ground-texture generation and active HTTP cancellation remain. |
| `addons/openstreetmap/scripts/render_ground.gd` | No dedicated test | — | Terrain image generation and drawing. |
| `addons/openstreetmap/scripts/tile3d.gd` | Partial / indirect | Integration through `tile3d.tscn` in `test_background.gd` | Real renderer children, downloads, ground texture and malformed TWM input remain. |
| `addons/openstreetmap/tools/map2polygons.gd` | No dedicated test | — | Map-file conversion workflow. |
| `addons/openstreetmap/tools/polygon_clamp_test.gd` | No dedicated test | — | Tool-level clipping and drawing; geometry helpers are covered separately. |
| `addons/openstreetmap/tools/skeleton_test.gd` | No dedicated test | — | Tool-level skeleton visualization and drawing. |
| `addons/openstreetmap/zones_poly.gd` | No dedicated test | — | Zone triangulation and sport-surface material grouping. |

## Matrix by module

| Module | Tests | Assessment and main gaps |
|---|---:|---|
| `global/geometry.gd` | 24 direct | Most complete coverage of geometry helpers. Complex straight skeletons and additional edge cases remain. |
| `global/osm.gd` | 23 direct + simple `gen_twm` integration | Good helper and tile-math coverage. Complete XML parsing is not covered: relations, water, parking, sports, roads, POIs, invalid XML and error paths need fixtures. |
| `global/background.gd` | 2 integration tests | T22 worker/main-thread behavior is covered. FIFO with multiple actions, errors and shutdown remain. |
| `scripts/map.gd` | 5 direct | Distance, ordering and recentering have a good base. New tile instantiation, `map_objects`, `_ready()`, effective ground-texture generation and active HTTP cancellation remain. |
| `objects.gd` | 3 direct | T19, independent pools and `object_type` are covered. Other object categories, genuinely distinct scene contents and invalid inputs remain. |
| `scripts/tile3d.gd` | Integration through `test_background` | Partial TWM loading coverage. `set_tile()`, real renderer children, downloads, ground texture and malformed TWM input remain. |
| `global/http.gd` | Idle `cancel()` only | Very limited coverage. Queueing, callbacks, failures, coalescing and active cancellation remain. |
| `tools/check_roof_holes.gd` | 7 direct | Binary reading, hole filtering and roof statistics are covered. The CLI and complete diagnostic workflow are not. |
| Other addon scripts — 17 files | No dedicated tests | Rendering, meshes, ground, colliders, details, services and addon tools need coverage; see the appendix. |
| Demo scripts — 11 files | No dedicated tests | Menu, locations, cameras, vehicle and player need smoke tests; see the appendix. |
| Remaining tools — 4 files | No dedicated tests | `convert_twm.gd`, `capture_city.gd`, `check_building_roofs.gd` and `check_roof_mesh.gd`. |

## Prioritized gaps

1. **Complete tile pipeline:** test `tile3d.gd` with real renderer children and
   `map.generate_ground_texture()` using a controlled viewport or test double.
2. **HTTP queue:** test `http.gd` with a fake or local transport, covering
   callbacks, failures, coalescing and active cancellation without external
   network access.
3. **OSM and rendering:** add complete `osm.gen_twm()` XML fixtures, then test
   `meshes.gd` and the polygon/ground renderers with small deterministic
   geometries.
4. **Smoke tests:** cover demo entry points and conversion/diagnostic tools,
   especially `convert_twm.gd` and `capture_city.gd`.

## Appendix: files without dedicated tests

### Other addon scripts — 17 files

- `addons/openstreetmap/buildings.gd`
- `addons/openstreetmap/collider.gd`
- `addons/openstreetmap/details.gd`
- `addons/openstreetmap/draw_ground.gd`
- `addons/openstreetmap/global/factory.gd`
- `addons/openstreetmap/global/game_state.gd`
- `addons/openstreetmap/global/meshes.gd`
- `addons/openstreetmap/ground.gd`
- `addons/openstreetmap/multi_mesh.gd`
- `addons/openstreetmap/roads_poly.gd`
- `addons/openstreetmap/scripts/ground_details.gd`
- `addons/openstreetmap/scripts/house.gd`
- `addons/openstreetmap/scripts/render_ground.gd`
- `addons/openstreetmap/tools/map2polygons.gd`
- `addons/openstreetmap/tools/polygon_clamp_test.gd`
- `addons/openstreetmap/tools/skeleton_test.gd`
- `addons/openstreetmap/zones_poly.gd`

### Demo scripts — 11 files

- `openstreetmap_demos/car/follow_camera.gd`
- `openstreetmap_demos/car/vehicle.gd`
- `openstreetmap_demos/demo_interface.gd`
- `openstreetmap_demos/locations.gd`
- `openstreetmap_demos/menu.gd`
- `openstreetmap_demos/simple/buildings.gd`
- `openstreetmap_demos/simple/camera.gd`
- `openstreetmap_demos/simple/test.gd`
- `openstreetmap_demos/third_person/camera.gd`
- `openstreetmap_demos/third_person/human.gd`
- `openstreetmap_demos/third_person/player.gd`

### Remaining tools — 4 files

- `tools/capture_city.gd`
- `tools/check_building_roofs.gd`
- `tools/check_roof_mesh.gd`
- `tools/convert_twm.gd`
