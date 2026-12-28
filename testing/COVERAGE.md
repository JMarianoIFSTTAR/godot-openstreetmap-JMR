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
passed **107/107 test cases**, with `0 errors`, `0 failures`, and exit code `0`.
Log: `testing/logs/tests.log`; XML reports: `testing/results/` (latest run).
The tests do not use the network or render a scene. File-based tests use gdUnit4
temporary fixtures; the real `user://savedata.bin` file is not touched.

## Summary

| Coverage category | File count | Files |
|---|---:|---|
| Dedicated test suite | 23 | 22 addon scripts plus `tools/check_roof_holes.gd` |
| Partial or indirect coverage | 2 | `tile3d.gd`, `http.gd` |
| No dedicated test | 15 | 11 demo scripts and 4 remaining tools |
| **Total** | **40** | |

## Detailed matrix for `addons/openstreetmap/`

This breakdown covers the **24 first-party GDScript files** in the addon:
**22** have dedicated suites and **2** have partial or indirect coverage. A
dedicated suite does not imply complete behavioral or rendering coverage.

| File | Coverage | Tests or exercise | Main remaining gap |
|---|---|---|---|
| `addons/openstreetmap/buildings.gd` | Dedicated | 5 tests in `test_buildings.gd` | Full `update_data()` building/roof pipeline and deferred scene integration remain. |
| `addons/openstreetmap/collider.gd` | Dedicated | 1 test in `test_collider.gd` | Actual per-building wall height and disabled ground/walls paths remain; see issue #10. |
| `addons/openstreetmap/details.gd` | Dedicated | 4 tests in `test_details.gd` | Particle rendering and `condition_mask` behavior remain. |
| `addons/openstreetmap/draw_ground.gd` | Dedicated | 1 test in `test_draw_ground.gd` | Actual `_draw()` and SubViewport splatmap capture remain. |
| `addons/openstreetmap/global/background.gd` | Dedicated | 2 integration tests in `test_background.gd` | FIFO with multiple actions, errors and shutdown remain. |
| `addons/openstreetmap/global/factory.gd` | Dedicated | 3 tests in `test_factory.gd` | The `newnew()` early-return edge case when the pool is larger than requested remains. |
| `addons/openstreetmap/global/game_state.gd` | Dedicated | 2 in-memory tests in `test_game_state.gd` | `read()`, `write()` and `reset()` persistence need an isolated save path. |
| `addons/openstreetmap/global/geometry.gd` | Dedicated | 24 tests in `test_geometry.gd` | Complex straight skeletons and additional edge cases remain. |
| `addons/openstreetmap/global/http.gd` | Partial / indirect | Idle `cancel()` through map recentering in `test_map.gd` | Queueing, callbacks, failures, coalescing and active cancellation remain; see issues #2 and #15. |
| `addons/openstreetmap/global/meshes.gd` | Dedicated | 5 tests in `test_meshes.gd` | Wall/roof edge cases and full renderer integration remain. |
| `addons/openstreetmap/global/osm.gd` | Dedicated | 23 tests in `test_osm.gd`; indirect `gen_twm()` conversion in `test_background.gd` | Complete XML fixtures and missing-node handling remain; see issue #12. |
| `addons/openstreetmap/ground.gd` | Dedicated | 3 tests in `test_ground.gd` | `_ready()` transform/material duplication and generated-texture integration remain. |
| `addons/openstreetmap/multi_mesh.gd` | Dedicated | 3 tests in `test_multi_mesh.gd` | Instance transform readback needs a renderer-capable test; headless Godot returns identity transforms. |
| `addons/openstreetmap/objects.gd` | Dedicated | 3 tests in `test_objects.gd` | Other object categories, distinct scene contents and invalid inputs remain. |
| `addons/openstreetmap/roads_poly.gd` | Dedicated | 3 tests in `test_roads_poly.gd` | Full `update_data()` integration and ring-smoothing limitations remain. |
| `addons/openstreetmap/scripts/ground_details.gd` | Dedicated | 2 tests in `test_ground_details.gd` | Transform readback and out-of-bounds positions remain. |
| `addons/openstreetmap/scripts/house.gd` | Dedicated | 2 tests in `test_house.gd` | Editor `Polygon2D` synchronization and straight-skeleton roof paths remain. |
| `addons/openstreetmap/scripts/map.gd` | Dedicated | 5 tests in `test_map.gd` | Tile instantiation, `map_objects`, `_ready()`, effective ground-texture generation and active HTTP cancellation remain. |
| `addons/openstreetmap/scripts/render_ground.gd` | Dedicated | 3 tests in `test_render_ground.gd` | Canvas drawing and additional rasterization edge cases remain. |
| `addons/openstreetmap/scripts/tile3d.gd` | Partial / indirect | Integration through `tile3d.tscn` in `test_background.gd` | Real renderer children, downloads, ground texture and malformed TWM input remain. |
| `addons/openstreetmap/tools/map2polygons.gd` | Dedicated | 1 test in `test_map2polygons.gd` | Malformed binary files and editor integration remain. |
| `addons/openstreetmap/tools/polygon_clamp_test.gd` | Dedicated | 2 tests in `test_polygon_clamp_test.gd` | Actual clamp drawing and `show_polygons` behavior remain. |
| `addons/openstreetmap/tools/skeleton_test.gd` | Dedicated | 1 test in `test_skeleton_test.gd` | Actual `_draw()` skeleton visualization remains. |
| `addons/openstreetmap/zones_poly.gd` | Dedicated | 2 tests in `test_zones_poly.gd` | Fallback materials and malformed parallel arrays remain. |

## Other first-party scripts

| Module | Tests | Assessment and main gaps |
|---|---:|---|
| `tools/check_roof_holes.gd` | 7 direct | Binary reading, hole filtering and roof statistics are covered. The CLI and complete diagnostic workflow are not. |
| Demo scripts — 11 files | No dedicated tests | Menu, locations, cameras, vehicle and player need smoke tests; see the appendix. |
| Remaining tools — 4 files | No dedicated tests | `convert_twm.gd`, `capture_city.gd`, `check_building_roofs.gd` and `check_roof_mesh.gd`. |

## Prioritized gaps

1. **Complete tile pipeline:** test `tile3d.gd` with real renderer children and
   `map.generate_ground_texture()` using a controlled viewport or test double.
2. **HTTP queue:** test `http.gd` with a fake or local transport, covering
   callbacks, failures, coalescing and active cancellation without external
   network access.
3. **OSM and rendering integration:** add complete `osm.gen_twm()` XML fixtures,
   then exercise the polygon/ground renderers with deterministic geometries and
   a renderer-capable test environment.
4. **Persistence and smoke tests:** use an isolated save path for `game_state.gd`,
   and cover demo entry points and conversion/diagnostic tools, especially
   `convert_twm.gd` and `capture_city.gd`.

## Appendix: files without dedicated tests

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
