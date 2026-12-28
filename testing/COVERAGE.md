# Test coverage matrix

For feature-level specification → code → test links and the current gap list,
see [docs/traceability.md](../docs/traceability.md). This file retains the
static module inventory and current and historical LCOV snapshots.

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
`4.7.2.stable.official.ed1daf0bf` and passed **212/212 test cases across 32
suites**, with `0 errors`, `0 failures`, and exit code `0`. Log:
`testing/logs/tests.log`; XML reports: `testing/results/`.
The tests do not use external network access or require a graphical renderer.
File-based tests use gdUnit4 temporary fixtures; the real `user://savedata.bin`
file is not touched.

The current local `gdcov` run with 212 tests produced this snapshot for all
43 first-party files on 2026-12-28 (UTC). Log:
`testing/logs/gdunit4-coverage-map.log`; tracefile:
`testing/results/coverage.lcov`.

| Scope | Lines | Branches | Functions |
|---|---:|---:|---:|
| All 43 files | 2553 / 3565 (71.6%) | 554 / 913 (60.7%) | 206 / 281 (73.3%) |
| Addon only (27 files) | 2390 / 2648 (90.3%) | 537 / 693 (77.5%) | 192 / 205 (93.7%) |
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

Only GDScript files under `addons/openstreetmap/` are included in this chart.
The baseline is the earlier 127-test snapshot covering 24 files; the current
column covers 27 files with 212 tests. The changed scope means the baseline is
historical context, not a like-for-like target.

| Metric | Historical baseline (127 tests, 24 files) | Current (212 tests, 27 files) |
|---|---:|---:|
| Lines | 1336 / 1833 (72.9%) | 2390 / 2648 (90.3%) |
| Branches | 242 / 458 (52.8%) | 537 / 693 (77.5%) |

![Addon line and branch coverage: baseline versus current](../docs/coverage-lines-branches.svg)

The generated tracefile is `testing/results/coverage.lcov`; the earlier global baseline
is `testing/results/coverage-baseline.lcov` (52.8% lines, 38.2% branches). Both
are ignored generated artifacts, not versioned fixtures.

## Summary

| Coverage category | File count | Files |
|---|---:|---|
| Dedicated test suite | 31 | 27 addon scripts, `tools/check_roof_holes.gd`, and 3 demo UI scripts |
| Partial or indirect coverage | 6 | 6 demo scripts instantiated by the UI hosting tests |
| No dedicated test | 6 | 2 demo scripts and 4 remaining tools |
| **Total** | **43** | |

## Detailed matrix for `addons/openstreetmap/`

This breakdown covers the **27 first-party GDScript files** in the addon: all
**27** have dedicated suites. A dedicated suite does not imply complete
behavioral or rendering coverage.

| File | Coverage | Tests or exercise | Main remaining gap |
|---|---|---|---|
| `addons/openstreetmap/buildings.gd` | Dedicated | 10 tests in `test_buildings.gd` | Complex skeleton roofs, additional wall edge cases and deferred scene integration remain; flat, convex and courtyard-hole `update_data()` paths are covered. |
| `addons/openstreetmap/catenary_masts.gd` | Dedicated | 4 tests in `test_catenary_masts.gd` | Multi-track nearest selection, tilted terrain and demo-scene integration remain. |
| `addons/openstreetmap/collider.gd` | Dedicated | 2 tests in `test_collider.gd` | Disabled ground/walls paths and real physics queries remain; renderer-computed wall heights are covered. |
| `addons/openstreetmap/details.gd` | Dedicated | 4 tests in `test_details.gd` | Particle rendering and `condition_mask` behavior remain. |
| `addons/openstreetmap/draw_ground.gd` | Dedicated | 4 tests in `test_draw_ground.gd`, plus OSM traceability integration | Renderer pixel capture and SubViewport splatmap readback remain; area layers, sport surfaces, and normal/degenerate road geometry are covered. |
| `addons/openstreetmap/global/background.gd` | Dedicated | 2 integration tests in `test_background.gd` | FIFO with multiple actions, errors and shutdown remain. |
| `addons/openstreetmap/global/factory.gd` | Dedicated | 3 tests in `test_factory.gd` | The `newnew()` early-return edge case when the pool is larger than requested remains. |
| `addons/openstreetmap/global/game_state.gd` | Dedicated | 5 tests in `test_game_state.gd` | Corrupt save data and real user-data integration remain; persistence tests use isolated paths. |
| `addons/openstreetmap/global/geometry.gd` | Dedicated | 30 tests in `test_geometry.gd` | Complex straight skeletons and additional edge cases remain; triangulation with zero, one or two holes is covered. |
| `addons/openstreetmap/global/http.gd` | Dedicated | 20 tests in `test_http.gd` | Native HTTPRequest network integration and chunked transfers remain; retries, terminal callbacks, redirects, response codes, cancellation, and native response-header handling are covered with a fake transport. |
| `addons/openstreetmap/global/meshes.gd` | Dedicated | 6 tests in `test_meshes.gd` | Additional wall/roof edge cases and full renderer integration remain; ring-hole triangulation is covered. |
| `addons/openstreetmap/global/osm.gd` | Dedicated | 32 tests in `test_osm.gd`, 13 conversion tests in `test_osm_conversion.gd`, 3 traceability tests in `test_osm_traceability.gd`, and indirect coverage in `test_background.gd` | Additional malformed inputs and less common feature/tag combinations remain; relations, split rings, road clipping, documented POI/area variants, and missing-node handling are covered. |
| `addons/openstreetmap/ground.gd` | Dedicated | 4 tests in `test_ground.gd` | Generated-texture integration remains; `_ready()` plane setup and material duplication are covered. |
| `addons/openstreetmap/multi_mesh.gd` | Dedicated | 3 tests in `test_multi_mesh.gd` | Instance transform readback needs a renderer-capable test; headless Godot returns identity transforms. |
| `addons/openstreetmap/objects.gd` | Dedicated | 4 tests in `test_objects.gd` | Other object categories, distinct scene contents and invalid inputs remain; car tree ground collision is covered. |
| `addons/openstreetmap/platforms_poly.gd` | Dedicated | 5 tests in `test_platforms_poly.gd` | Material fallback, degenerate polygons and real scene integration remain. |
| `addons/openstreetmap/railways_poly.gd` | Dedicated | 6 tests in `test_railways_poly.gd` | Closed-ring smoothing, multiple tracks and real scene integration remain. |
| `addons/openstreetmap/roads_poly.gd` | Dedicated | 8 tests in `test_roads_poly.gd`, plus pipeline integration | Full renderer-scene integration and ring-smoothing limitations remain; class widths, cycleways, offsets and parking-aisle scaling are covered. |
| `addons/openstreetmap/scripts/ground_details.gd` | Dedicated | 2 tests in `test_ground_details.gd` | Transform readback and out-of-bounds positions remain. |
| `addons/openstreetmap/scripts/house.gd` | Dedicated | 2 tests in `test_house.gd` | Editor `Polygon2D` synchronization and straight-skeleton roof paths remain. |
| `addons/openstreetmap/scripts/map.gd` | Dedicated | 11 tests in `test_map.gd` | Only native renderer image readback remains under `GPU-VISUAL`; cache setup, `map_objects`, HTTP cancellation, notifications, image fallback, and ground-texture queueing are covered. |
| `addons/openstreetmap/scripts/render_ground.gd` | Dedicated | 3 tests in `test_render_ground.gd` | Canvas drawing and additional rasterization edge cases remain. |
| `addons/openstreetmap/scripts/tile3d.gd` | Dedicated | 6 tests in `test_tile_download.gd`, plus background and pipeline integration | Retry success/exhaustion, invalid XML, error notification, and OSM/TWM fallback are covered; real renderer children, effective ground texture, and malformed TWM input remain. |
| `addons/openstreetmap/tools/map2polygons.gd` | Dedicated | 1 test in `test_map2polygons.gd` | Malformed binary files and editor integration remain. |
| `addons/openstreetmap/tools/polygon_clamp_test.gd` | Dedicated | 2 tests in `test_polygon_clamp_test.gd` | Actual clamp drawing and `show_polygons` behavior remain. |
| `addons/openstreetmap/tools/skeleton_test.gd` | Dedicated | 1 test in `test_skeleton_test.gd` | Actual `_draw()` skeleton visualization remains. |
| `addons/openstreetmap/zones_poly.gd` | Dedicated | 2 tests in `test_zones_poly.gd` | Fallback materials and malformed parallel arrays remain. |

## Measured LCOV snapshot

These per-file values come from the current local 212-test `gdcov` run on
2026-12-28 (UTC). They are a snapshot, not targets. A dash means that the file
has no instrumented branches.

| File | Lines | Branches | Functions |
|---|---:|---:|---:|
| `addons/openstreetmap/buildings.gd` | 107 / 118 (90.7%) | 14 / 20 (70.0%) | 6 / 6 (100.0%) |
| `addons/openstreetmap/catenary_masts.gd` | 54 / 58 (93.1%) | 8 / 14 (57.1%) | 5 / 5 (100.0%) |
| `addons/openstreetmap/collider.gd` | 41 / 42 (97.6%) | 6 / 10 (60.0%) | 4 / 4 (100.0%) |
| `addons/openstreetmap/details.gd` | 33 / 33 (100.0%) | 2 / 2 (100.0%) | 3 / 3 (100.0%) |
| `addons/openstreetmap/draw_ground.gd` | 88 / 91 (96.7%) | 24 / 27 (88.9%) | 10 / 10 (100.0%) |
| `addons/openstreetmap/global/background.gd` | 27 / 30 (90.0%) | 6 / 10 (60.0%) | 3 / 4 (75.0%) |
| `addons/openstreetmap/global/factory.gd` | 28 / 39 (71.8%) | 11 / 18 (61.1%) | 3 / 4 (75.0%) |
| `addons/openstreetmap/global/game_state.gd` | 24 / 24 (100.0%) | 6 / 6 (100.0%) | 6 / 6 (100.0%) |
| `addons/openstreetmap/global/geometry.gd` | 300 / 335 (89.6%) | 61 / 74 (82.4%) | 21 / 21 (100.0%) |
| `addons/openstreetmap/global/http.gd` | 137 / 146 (93.8%) | 43 / 48 (89.6%) | 13 / 16 (81.2%) |
| `addons/openstreetmap/global/meshes.gd` | 195 / 199 (98.0%) | 22 / 24 (91.7%) | 11 / 11 (100.0%) |
| `addons/openstreetmap/global/osm.gd` | 540 / 569 (94.9%) | 213 / 262 (81.3%) | 24 / 24 (100.0%) |
| `addons/openstreetmap/ground.gd` | 15 / 15 (100.0%) | 7 / 10 (70.0%) | 2 / 2 (100.0%) |
| `addons/openstreetmap/multi_mesh.gd` | 14 / 14 (100.0%) | — | 2 / 2 (100.0%) |
| `addons/openstreetmap/objects.gd` | 27 / 27 (100.0%) | 2 / 2 (100.0%) | 2 / 2 (100.0%) |
| `addons/openstreetmap/platforms_poly.gd` | 34 / 35 (97.1%) | 5 / 8 (62.5%) | 4 / 4 (100.0%) |
| `addons/openstreetmap/railways_poly.gd` | 101 / 116 (87.1%) | 16 / 20 (80.0%) | 9 / 10 (90.0%) |
| `addons/openstreetmap/roads_poly.gd` | 109 / 110 (99.1%) | 19 / 22 (86.4%) | 8 / 8 (100.0%) |
| `addons/openstreetmap/scripts/ground_details.gd` | 38 / 38 (100.0%) | — | 3 / 3 (100.0%) |
| `addons/openstreetmap/scripts/house.gd` | 39 / 52 (75.0%) | 2 / 8 (25.0%) | 8 / 8 (100.0%) |
| `addons/openstreetmap/scripts/map.gd` | 90 / 91 (98.9%) | 19 / 20 (95.0%) | 9 / 9 (100.0%) |
| `addons/openstreetmap/scripts/render_ground.gd` | 91 / 139 (65.5%) | 20 / 36 (55.6%) | 14 / 16 (87.5%) |
| `addons/openstreetmap/scripts/tile3d.gd` | 187 / 227 (82.4%) | 26 / 40 (65.0%) | 13 / 15 (86.7%) |
| `addons/openstreetmap/tools/map2polygons.gd` | 25 / 27 (92.6%) | 1 / 2 (50.0%) | 2 / 2 (100.0%) |
| `addons/openstreetmap/tools/polygon_clamp_test.gd` | 10 / 26 (38.5%) | 0 / 2 (0.0%) | 3 / 5 (60.0%) |
| `addons/openstreetmap/tools/skeleton_test.gd` | 6 / 17 (35.3%) | 0 / 2 (0.0%) | 2 / 3 (66.7%) |
| `addons/openstreetmap/zones_poly.gd` | 30 / 30 (100.0%) | 4 / 6 (66.7%) | 2 / 2 (100.0%) |
| `openstreetmap_demos/car/follow_camera.gd` | 8 / 34 (23.5%) | 0 / 10 (0.0%) | 0 / 2 (0.0%) |
| `openstreetmap_demos/car/vehicle.gd` | 4 / 36 (11.1%) | 0 / 20 (0.0%) | 0 / 2 (0.0%) |
| `openstreetmap_demos/demo_interface.gd` | 4 / 8 (50.0%) | — | 2 / 4 (50.0%) |
| `openstreetmap_demos/locations.gd` | 19 / 19 (100.0%) | — | 4 / 4 (100.0%) |
| `openstreetmap_demos/menu.gd` | 0 / 4 (0.0%) | — | 0 / 2 (0.0%) |
| `openstreetmap_demos/simple/buildings.gd` | 0 / 100 (0.0%) | 0 / 20 (0.0%) | 0 / 9 (0.0%) |
| `openstreetmap_demos/simple/camera.gd` | 5 / 69 (7.2%) | 0 / 24 (0.0%) | 0 / 7 (0.0%) |
| `openstreetmap_demos/simple/test.gd` | 6 / 28 (21.4%) | 0 / 14 (0.0%) | 0 / 3 (0.0%) |
| `openstreetmap_demos/third_person/camera.gd` | 1 / 15 (6.7%) | 0 / 4 (0.0%) | 0 / 2 (0.0%) |
| `openstreetmap_demos/third_person/human.gd` | 0 / 6 (0.0%) | 0 / 2 (0.0%) | 0 / 2 (0.0%) |
| `openstreetmap_demos/third_person/player.gd` | 4 / 50 (8.0%) | 0 / 20 (0.0%) | 0 / 3 (0.0%) |
| `tools/capture_city.gd` | 0 / 55 (0.0%) | 0 / 14 (0.0%) | 0 / 3 (0.0%) |
| `tools/check_building_roofs.gd` | 0 / 162 (0.0%) | 0 / 34 (0.0%) | 0 / 12 (0.0%) |
| `tools/check_roof_holes.gd` | 112 / 171 (65.5%) | 17 / 36 (47.2%) | 8 / 11 (72.7%) |
| `tools/check_roof_mesh.gd` | 0 / 112 (0.0%) | 0 / 10 (0.0%) | 0 / 7 (0.0%) |
| `tools/convert_twm.gd` | 0 / 48 (0.0%) | 0 / 12 (0.0%) | 0 / 3 (0.0%) |

### Historical 206-test snapshot

The post-merge CI run `52399680120` with 206 tests produced this earlier
snapshot. It is retained as historical context, not as the current result.

| Scope | Lines | Branches | Functions |
|---|---:|---:|---:|
| All 43 files | 2502 / 3566 (70.2%) | 554 / 913 (60.7%) | 200 / 280 (71.4%) |
| Addon only (27 files) | 2390 / 2648 (90.3%) | 537 / 693 (77.5%) | 192 / 205 (93.7%) |
| `addons/openstreetmap/scripts/map.gd` | 90 / 91 (98.9%) | 19 / 20 (95.0%) | 9 / 9 (100%) |

### Historical 127-test snapshot

These eight per-file values come from the earlier 127-test `gdcov` run and are
retained only as historical context. That run predates the dedicated suites for
`railways_poly.gd`, `platforms_poly.gd` and `catenary_masts.gd`.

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
| `openstreetmap_demos/demo_interface.gd` | 2 direct | Overlay formatting, seconds-to-ms conversion, and bytes-to-MiB labeling are covered. Back/restart button behavior remains. |
| `openstreetmap_demos/locations.gd` | 3 direct | JSON loading, country/city selection, signal emissions, CanvasLayer hosting, and headless layout are covered. Real-window visual confirmation remains. |
| `openstreetmap_demos/menu.gd` | 1 direct | Full-rect layout and stretch configuration are covered. Scene switching, button activation, and quit behavior remain. |
| Demo scripts — 6 files | Indirect | UI hosting tests instantiate these scripts, but their runtime behavior still needs smoke tests; see the appendix. |
| Demo scripts — 2 files | No dedicated tests | `simple/buildings.gd` and `third_person/human.gd` remain without dedicated behavioral tests. |
| Remaining tools — 4 files | No dedicated tests | `convert_twm.gd`, `capture_city.gd`, `check_building_roofs.gd` and `check_roof_mesh.gd`. |

## Prioritized gaps

1. **Complete the drawing and tile pipelines:** exercise renderer-capable pixel
   capture for `draw_ground.gd` and `tile3d.gd` with real renderer children.
2. **HTTP integration:** exercise native `HTTPRequest` against a local server
   for redirects, response codes and chunked transfers; deterministic queue
   tests use a fake transport.
3. **Complete OSM and tile fixtures:** add malformed/truncated TWM payloads and
   less common feature/tag combinations, then exercise the remaining polygon and
   ground renderer paths with deterministic geometries.
4. **Renderer-capable and smoke tests:** check MultiMesh transforms, native
   `map.gd` SubViewport image readback, shaders, GPU particles and visual output
   separately, confirm the location selector in a real window, and cover demo entry
   points and conversion/diagnostic tools such as `convert_twm.gd` and
   `capture_city.gd`. Persistence now has isolated-path tests and is no longer the
   first priority.

## Appendix: files without dedicated tests

### Demo scripts with indirect coverage — 6 files

The UI hosting test instantiates these scripts but does not verify their runtime
behavior:

- `openstreetmap_demos/car/follow_camera.gd`
- `openstreetmap_demos/car/vehicle.gd`
- `openstreetmap_demos/simple/camera.gd`
- `openstreetmap_demos/simple/test.gd`
- `openstreetmap_demos/third_person/camera.gd`
- `openstreetmap_demos/third_person/player.gd`

### Demo scripts without dedicated tests — 2 files

- `openstreetmap_demos/simple/buildings.gd`
- `openstreetmap_demos/third_person/human.gd`

### Remaining tools — 4 files

- `tools/capture_city.gd`
- `tools/check_building_roofs.gd`
- `tools/check_roof_mesh.gd`
- `tools/convert_twm.gd`
