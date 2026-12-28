# Test coverage matrix

For feature-level specification → code → test links and the current gap list,
see [docs/traceability.md](../docs/traceability.md). This file retains the
static module inventory and historical LCOV snapshots.

## Scope and method

This is a static inventory of first-party GDScript files under
`addons/openstreetmap/`, `openstreetmap_demos/` and `tools/`. Vendored gdUnit4,
GDScript Linter and gdUnit4 Coverage files, and the test files themselves, are
excluded.

This document combines a static inventory with a measured LCOV snapshot. The
inventory records whether a module has a dedicated test suite, is exercised only
indirectly or partially, or has no dedicated test. Exact test names and counts
are in [TESTS.md](TESTS.md).

The last verified full run on 2026-12-28 (UTC) used Godot
`4.7.2.stable.official.ed1daf0bf` and passed **206/206 test cases across 31
suites**, with `0 errors`, `0 failures`, and exit code `0`. Log:
`testing/logs/tests.log`; XML reports: `testing/results/`.
The tests do not use external network access or require a graphical renderer.
File-based tests use gdUnit4 temporary fixtures; the real `user://savedata.bin`
file is not touched.

The current `gdcov` run with 206 tests produced this snapshot for all 43
first-party files. Log: `testing/logs/gdunit4-coverage-map.log`; tracefile:
`testing/results/coverage.lcov`.

| Scope | Lines | Branches | Functions |
|---|---:|---:|---:|
| All 43 files | 2502 / 3566 (70.2%) | 554 / 913 (60.7%) | 200 / 280 (71.4%) |
| `addons/openstreetmap/scripts/map.gd` | 90 / 91 (98.9%) | 19 / 20 (95.0%) | 9 / 9 (100%) |

The only uncovered `map.gd` line is the native `ViewportTexture.get_image()` call
that requires a rendering device. It remains tracked under `GPU-VISUAL`; the
headless fallback, queueing, and image-conversion paths are covered.

An earlier `gdcov` run on the same date with the then-current 127 tests produced
this global snapshot for the 40 first-party files in scope at that time. Log:
`testing/logs/gdunit4-coverage-after-type-hints.log`; XML/HTML reports:
`testing/results/report_88/`:

| Metric | Covered / total | Percent |
|---|---:|---:|
| Lines | 1536 / 2768 | 55.5% |
| Branches | 282 / 690 | 40.9% |
| Functions | 129 / 215 | 60.0% |

### Addon-only line and branch coverage

Only the 24 GDScript files under `addons/openstreetmap/` are included in this
chart and its accompanying values:

| Metric | Baseline | Current |
|---|---:|---:|
| Lines | 1336 / 1833 (72.9%) | 1426 / 1864 (76.5%) |
| Branches | 242 / 458 (52.8%) | 265 / 470 (56.4%) |

![Addon line and branch coverage: baseline versus current](../docs/coverage-lines-branches.svg)

The generated tracefile is `testing/results/coverage.lcov`; the earlier global baseline
is `testing/results/coverage-baseline.lcov` (52.8% lines, 38.2% branches). Both
are ignored generated artifacts, not versioned fixtures.

## Summary

| Coverage category | File count | Files |
|---|---:|---|
| Dedicated test suite | 28 | 27 addon scripts plus `tools/check_roof_holes.gd` |
| Partial or indirect coverage | 0 | None |
| No dedicated test | 15 | 11 demo scripts and 4 remaining tools |
| **Total** | **43** | |

## Detailed matrix for `addons/openstreetmap/`

This breakdown covers the **27 first-party GDScript files** in the addon: all
**27** have dedicated suites. A dedicated suite does not imply complete
behavioral or rendering coverage.

| File | Coverage | Tests or exercise | Main remaining gap |
|---|---|---|---|
| `addons/openstreetmap/buildings.gd` | Dedicated | 7 tests in `test_buildings.gd` | Deferred scene integration and additional roof/wall edge cases remain; flat and convex `update_data()` paths are covered. |
| `addons/openstreetmap/catenary_masts.gd` | Dedicated | 4 tests in `test_catenary_masts.gd` | Multi-track nearest selection, tilted terrain and demo-scene integration remain. |
| `addons/openstreetmap/collider.gd` | Dedicated | 2 tests in `test_collider.gd` | Disabled ground/walls paths and real physics queries remain; renderer-computed wall heights are covered. |
| `addons/openstreetmap/details.gd` | Dedicated | 4 tests in `test_details.gd` | Particle rendering and `condition_mask` behavior remain. |
| `addons/openstreetmap/draw_ground.gd` | Dedicated | 1 test in `test_draw_ground.gd` | Actual `_draw()` and SubViewport splatmap capture remain. |
| `addons/openstreetmap/global/background.gd` | Dedicated | 2 integration tests in `test_background.gd` | FIFO with multiple actions, errors and shutdown remain. |
| `addons/openstreetmap/global/factory.gd` | Dedicated | 3 tests in `test_factory.gd` | The `newnew()` early-return edge case when the pool is larger than requested remains. |
| `addons/openstreetmap/global/game_state.gd` | Dedicated | 5 tests in `test_game_state.gd` | Corrupt save data and real user-data integration remain; persistence tests use isolated paths. |
| `addons/openstreetmap/global/geometry.gd` | Dedicated | 24 tests in `test_geometry.gd` | Complex straight skeletons and additional edge cases remain. |
| `addons/openstreetmap/global/http.gd` | Dedicated | 20 tests in `test_http.gd` | Native HTTPRequest network integration and chunked transfers remain; retries, terminal callbacks, redirects, response codes, cancellation, and native response-header handling are covered with a fake transport. |
| `addons/openstreetmap/global/meshes.gd` | Dedicated | 5 tests in `test_meshes.gd` | Wall/roof edge cases and full renderer integration remain. |
| `addons/openstreetmap/global/osm.gd` | Dedicated | 25 tests in `test_osm.gd`, 4 conversion tests in `test_osm_conversion.gd`, and indirect coverage in `test_background.gd` | Complete XML fixtures for relations and additional feature categories remain; missing-node handling has a regression test. |
| `addons/openstreetmap/ground.gd` | Dedicated | 4 tests in `test_ground.gd` | Generated-texture integration remains; `_ready()` plane setup and material duplication are covered. |
| `addons/openstreetmap/multi_mesh.gd` | Dedicated | 3 tests in `test_multi_mesh.gd` | Instance transform readback needs a renderer-capable test; headless Godot returns identity transforms. |
| `addons/openstreetmap/objects.gd` | Dedicated | 4 tests in `test_objects.gd` | Other object categories, distinct scene contents and invalid inputs remain; car tree ground collision is covered. |
| `addons/openstreetmap/platforms_poly.gd` | Dedicated | 5 tests in `test_platforms_poly.gd` | Material fallback, degenerate polygons and real scene integration remain. |
| `addons/openstreetmap/railways_poly.gd` | Dedicated | 6 tests in `test_railways_poly.gd` | Closed-ring smoothing, multiple tracks and real scene integration remain. |
| `addons/openstreetmap/roads_poly.gd` | Dedicated | 6 tests in `test_roads_poly.gd` | Full renderer-scene integration and ring-smoothing limitations remain. |
| `addons/openstreetmap/scripts/ground_details.gd` | Dedicated | 2 tests in `test_ground_details.gd` | Transform readback and out-of-bounds positions remain. |
| `addons/openstreetmap/scripts/house.gd` | Dedicated | 2 tests in `test_house.gd` | Editor `Polygon2D` synchronization and straight-skeleton roof paths remain. |
| `addons/openstreetmap/scripts/map.gd` | Dedicated | 11 tests in `test_map.gd` | 90/91 lines (98.9%), 19/20 branches (95.0%), and 9/9 functions (100%). Cache setup, `map_objects`, HTTP cancellation, notifications, and ground-texture queueing are covered; only native renderer image readback remains under `GPU-VISUAL`. |
| `addons/openstreetmap/scripts/render_ground.gd` | Dedicated | 3 tests in `test_render_ground.gd` | Canvas drawing and additional rasterization edge cases remain. |
| `addons/openstreetmap/scripts/tile3d.gd` | Dedicated | 6 tests in `test_tile_download.gd`, plus background and pipeline integration | Retry success/exhaustion, invalid XML, error notification, and OSM/TWM fallback are covered; real renderer children, effective ground texture, and malformed TWM input remain. |
| `addons/openstreetmap/tools/map2polygons.gd` | Dedicated | 1 test in `test_map2polygons.gd` | Malformed binary files and editor integration remain. |
| `addons/openstreetmap/tools/polygon_clamp_test.gd` | Dedicated | 2 tests in `test_polygon_clamp_test.gd` | Actual clamp drawing and `show_polygons` behavior remain. |
| `addons/openstreetmap/tools/skeleton_test.gd` | Dedicated | 1 test in `test_skeleton_test.gd` | Actual `_draw()` skeleton visualization remains. |
| `addons/openstreetmap/zones_poly.gd` | Dedicated | 2 tests in `test_zones_poly.gd` | Fallback materials and malformed parallel arrays remain. |

## Measured LCOV snapshot

These per-file values come from the earlier 127-test `gdcov` run summarized
above and therefore do not include `railways_poly.gd`, `platforms_poly.gd` or `catenary_masts.gd`.
They are a snapshot, not targets.

| File | Lines covered | Branches covered |
|---|---:|---:|
| `addons/openstreetmap/global/game_state.gd` | 24 / 24 (100%) | 6 / 6 (100%) |
| `addons/openstreetmap/buildings.gd` | 88 / 99 (88.9%) | 9 / 14 (64.3%) |
| `addons/openstreetmap/collider.gd` | 41 / 42 (97.6%) | 6 / 10 (60.0%) |
| `addons/openstreetmap/ground.gd` | 15 / 15 (100%) | 7 / 10 (70.0%) |
| `addons/openstreetmap/global/osm.gd` | 223 / 313 (71.2%) | 77 / 157 (49.0%) |
| `addons/openstreetmap/draw_ground.gd` | 4 / 71 (5.6%) | 0 / 25 (0.0%) |
| `addons/openstreetmap/scripts/tile3d.gd` | 87 / 159 (54.7%) | 11 / 28 (39.3%) |
| `addons/openstreetmap/scripts/map.gd` | 43 / 70 (61.4%) | 5 / 12 (41.7%) |

## Other first-party scripts

| Module | Tests | Assessment and main gaps |
|---|---:|---|
| `tools/check_roof_holes.gd` | 7 direct | Binary reading, hole filtering and roof statistics are covered. The CLI and complete diagnostic workflow are not. |
| Demo scripts — 11 files | No dedicated tests | Menu, locations, cameras, vehicle and player need smoke tests; see the appendix. |
| Remaining tools — 4 files | No dedicated tests | `convert_twm.gd`, `capture_city.gd`, `check_building_roofs.gd` and `check_roof_mesh.gd`. |

## Prioritized gaps

1. **Complete the drawing and tile pipelines:** exercise `draw_ground.gd` drawing
   and `tile3d.gd` with real renderer children and renderer-capable pixel checks.
2. **HTTP integration:** exercise native `HTTPRequest` against a local server
   for redirects, response codes and chunked transfers; deterministic queue
   tests use a fake transport.
3. **Complete OSM and map fixtures:** add relation and other feature-category
   XML fixtures, then exercise the remaining map and polygon/ground renderer
   paths with deterministic geometries.
4. **Renderer-capable and smoke tests:** check MultiMesh transforms, native
   `map.gd` SubViewport image readback, shaders, GPU particles and visual output
   separately, and cover demo entry points and conversion/diagnostic tools such
   as `convert_twm.gd` and `capture_city.gd`. Persistence now has isolated-path tests and is no longer
   the first priority.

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
