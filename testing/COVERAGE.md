# Test coverage matrix

For feature-level specification → code → test links and the current gap list,
see [docs/traceability.md](../docs/traceability.md). Exact case names are in
the [addon inventory](../addons/openstreetmap/testing/TESTS.md) and the
[root integration inventory](TESTS.md).

## Scope and current functional verification

The current static inventory covers first-party GDScript under
`addons/openstreetmap/`, `openstreetmap_demos/`, and `tools/`. Vendored
frameworks and test code are excluded, specifically both
`addons/openstreetmap/testing/` and `testing/tests/`. The addon has **30 first-party GDScript files**, including
`waterways_poly.gd`, `object_positioning.gd`, and `examples/basic_map.gd`; the current full static scope is 50 files (30 addon, 15
demo, and 5 tool files). Python tests are functional checks and are not
additional GDScript files in this inventory. The separate `testing/smoke/`
SceneTree script is test code and is likewise excluded from this production
file scope and from the gdUnit4 case counts.

The current functional verification used `/snap/bin/godot-4` version
`4.8.stable.mono.official.6b1d9928d`, with each suite run separately:

| Check | Result |
|---|---:|
| Addon gdUnit4 | **207/207 cases**, 31 suites |
| Root integration gdUnit4 | **28/28 cases**, 4 suites |
| Addon Python | **3/3 cases** |
| Root Python | **8/8 cases** |
| Demo-switch SceneTree smoke | **passed**, `failures=0` |
| Combined | **235 gdUnit4 cases / 35 suites; 11 Python cases** |

An additional clean-host validation copied only the addon and gdUnit4, without
the demo directory or root CA certificate. Its import, **207/207 gdUnit4 cases**,
**3/3 Python cases**, and graphical offline example all passed; the example
loaded **9 cached tiles with 0 HTTP requests**.

The smoke script is separate from the gdUnit4 and Python case counts. The
project targets **Godot 4.8**. The Snap 4.8 runs above are functional
verification only, not a coverage run.

Coverage CI runs `res://addons/openstreetmap/testing/tests/` and
`res://testing/tests/` separately and produces separate
`addon-coverage.lcov` and `integration-coverage.lcov` artifacts. Both test
directories are excluded from production coverage. The workflow currently uses
`gdcov-4.8-rc1` because no stable 4.8 runner is published. Functional tests use
Godot 4.8 stable; RC coverage reports must be labeled as RC results and are not
directly comparable with the historical 4.7.2 tables.

## Historical gdcov measurement — 230 tests on Godot 4.7.2

On 2026-12-29 (UTC), `gdcov 4.7.2.stable.custom_build.ed1daf0bf` ran both
suites successfully: **207/207 addon cases** and **23/23 integration cases**.
This predates the current 235-case inventory and is not a new coverage measurement.
No stable `gdcov 4.8` runner was available; the published 4.8 runner was an RC.

| Scope and metric | Addon session (207 cases) | Integration session (23 cases) | Union (230 cases) |
|---|---:|---:|---:|
| All 48 files — lines | 2635 / 4036 (65.3%) | 500 / 4036 (12.4%) | **3066 / 4036 (76.0%)** |
| All 48 files — branches | 613 / 1077 (56.9%) | 88 / 1077 (8.2%) | **698 / 1077 (64.8%)** |
| All 48 files — functions | 204 / 314 (65.0%) | 56 / 314 (17.8%) | **253 / 314 (80.6%)** |
| Addon 29 files — lines | 2635 / 2909 (90.6%) | 69 / 2909 (2.4%) | **2635 / 2909 (90.6%)** |
| Addon 29 files — branches | 613 / 795 (77.1%) | 3 / 795 (0.4%) | **613 / 795 (77.1%)** |
| Addon 29 files — functions | 204 / 217 (94.0%) | 7 / 217 (3.2%) | **204 / 217 (94.0%)** |

For the #79 component, the integration and union tracefiles cover
`scale_indicator.gd` at **106 / 116 lines (91.4%)**, **34 / 40 branches (85.0%)**,
and **13 / 13 functions (100%)**. `scale_bar.gd` reaches **16 / 16 lines**,
**4 / 4 branches**, and **2 / 2 functions**.

The union column merges covered line, branch, and function keys from both
tracefiles; it is not a third engine run. Percentages from the separate
sessions overlap and must not be added. The current scope has 50 files, whereas
the historical 212-test snapshot below has 43, so the totals are not
like-for-like targets.

Generated tracefiles are `testing/results/addon-coverage.lcov` and
`testing/results/integration-coverage.lcov`; logs are
`testing/logs/gdcov-addon.log` and `testing/logs/gdcov-integration.log`.
They are ignored artifacts. The numerical LCOV tables are historical
measurements (230 tests on 2026-12-29 and older 212-test snapshots), not a
coverage run for the current 235-test inventory.

## Current static test matrix

Addon suite names in this matrix are under
`addons/openstreetmap/testing/tests/`; root integration suite names are under
`testing/tests/`. A dedicated suite does not imply complete behavioral or
rendering coverage.

### Addon files — 30

| File | Direct addon evidence | Integration evidence and main remaining gap |
|---|---|---|
| `addons/openstreetmap/buildings.gd` | 10 tests in `test_buildings.gd` | Complex skeleton roofs, additional wall edge cases, and deferred scene integration remain. |
| `addons/openstreetmap/catenary_masts.gd` | 4 tests in `test_catenary_masts.gd` | Multi-track selection, tilted terrain, and demo-scene integration remain. |
| `addons/openstreetmap/collider.gd` | 2 tests in `test_collider.gd` | Disabled paths and real physics queries remain; root `test_demo_objects.gd` adds car-tree collision evidence. |
| `addons/openstreetmap/details.gd` | 4 tests in `test_details.gd` | Particle rendering and `condition_mask` behavior remain. |
| `addons/openstreetmap/draw_ground.gd` | 4 tests in `test_draw_ground.gd`, plus OSM traceability integration | Renderer pixel capture and SubViewport splatmap readback remain. |
| `addons/openstreetmap/examples/basic_map.gd` | Clean-host import and graphical offline example: 9 cached tiles, 0 HTTP requests | Supplied host template and local ground shader; no dedicated gdUnit case. |
| `addons/openstreetmap/global/background.gd` | 2 tests in `test_background.gd` | FIFO with multiple actions, errors, and shutdown remain. |
| `addons/openstreetmap/global/factory.gd` | 3 tests in `test_factory.gd` | The `newnew()` early-return edge case when the pool is larger than requested remains. |
| `addons/openstreetmap/global/game_state.gd` | 5 tests in `test_game_state.gd` | Corrupt save data and real user-data integration remain; persistence tests use isolated paths. |
| `addons/openstreetmap/global/geometry.gd` | 30 tests in `test_geometry.gd` | Complex straight skeletons and additional edge cases remain. |
| `addons/openstreetmap/global/http.gd` | **19 addon tests** in `addons/openstreetmap/testing/tests/test_http.gd` | Root `testing/tests/test_host_tls.gd` adds **1 host TLS integration case**. Native `HTTPRequest` network integration and chunked transfers remain; queueing, retries, cancellation, redirects, and buffers use a fake transport. |
| `addons/openstreetmap/global/meshes.gd` | 6 tests in `test_meshes.gd` | Additional wall/roof edge cases and full renderer integration remain. |
| `addons/openstreetmap/global/osm.gd` | 32 tests in `test_osm.gd`, **15 tests** in `test_osm_conversion.gd`, and 4 in `test_osm_traceability.gd` | Additional malformed inputs and less common feature/tag combinations remain; the conversion cases include open waterways, closed water, lane-marking and oneway flags, and explicit underground filtering. |
| `addons/openstreetmap/ground.gd` | 4 tests in `test_ground.gd` | Generated-texture integration remains. |
| `addons/openstreetmap/multi_mesh.gd` | 4 tests in `test_multi_mesh.gd` | Headless dummy transform readback is limited; a renderer-capable assertion covers traffic-light placement. |
| `addons/openstreetmap/objects.gd` | **6 addon tests** in `addons/openstreetmap/testing/tests/test_objects.gd` | Root `testing/tests/test_demo_objects.gd` adds **1 demo integration case** for car-tree ground collision. Traffic-light roadside placement is covered; other object categories, distinct scene contents, and invalid inputs remain. |
| `addons/openstreetmap/object_positioning.gd` | Shared evidence from `test_objects.gd` (6 cases) and `test_multi_mesh.gd` (1 case) | Root `test_demo_objects.gd` adds oneway direction, road-edge, low-speed, and intersection evidence. Exact signal direction, complex miter joins, and dense road-network placement remain approximations. |
| `addons/openstreetmap/platforms_poly.gd` | 5 tests in `test_platforms_poly.gd` | Material fallback, degenerate polygons, and real scene integration remain. |
| `addons/openstreetmap/railways_poly.gd` | 6 tests in `test_railways_poly.gd` | Closed-ring smoothing, multiple tracks, and real scene integration remain. |
| `addons/openstreetmap/roads_poly.gd` | 9 tests in `test_roads_poly.gd`, plus pipeline integration | Full renderer-scene integration and ring-smoothing limitations remain; dashed geometry and multi-lane opt-in conditions are covered. |
| `addons/openstreetmap/scripts/ground_details.gd` | 2 tests in `test_ground_details.gd` | Transform readback and out-of-bounds positions remain. |
| `addons/openstreetmap/scripts/house.gd` | 2 tests in `test_house.gd` | Editor `Polygon2D` synchronization and straight-skeleton roof paths remain. |
| `addons/openstreetmap/scripts/map.gd` | 11 tests in `test_map.gd` | Native renderer image readback remains under `GPU-VISUAL`; cache setup, `map_objects`, notifications, image fallback, and ground-texture queueing are covered. |
| `addons/openstreetmap/scripts/render_ground.gd` | 3 tests in `test_render_ground.gd` | Canvas drawing and additional rasterization edge cases remain. |
| `addons/openstreetmap/scripts/tile3d.gd` | 6 tests in `test_tile_download.gd`, plus background and pipeline integration | Real renderer children, effective ground texture, and malformed TWM input remain. |
| `addons/openstreetmap/tools/map2polygons.gd` | 1 test in `test_map2polygons.gd` | Malformed binary files and editor integration remain. |
| `addons/openstreetmap/tools/polygon_clamp_test.gd` | 2 tests in `test_polygon_clamp_test.gd` | Actual clamp drawing and `show_polygons` behavior remain. |
| `addons/openstreetmap/tools/skeleton_test.gd` | 1 test in `test_skeleton_test.gd` | Actual `_draw()` skeleton visualization remains. |
| `addons/openstreetmap/waterways_poly.gd` | **2 tests** in `addons/openstreetmap/testing/tests/test_waterways_poly.gd` | Flat ribbon width/height/material and empty-data behavior are covered; complex waterway geometry and renderer integration remain. |
| `addons/openstreetmap/zones_poly.gd` | 2 tests in `test_zones_poly.gd` | Fallback materials and malformed parallel arrays remain. |

### Root integration and Python evidence

| Suite | Cases | Current evidence |
|---|---:|---|
| `testing/tests/test_check_roof_holes.gd` | 7 | Binary reading, sport-surface filtering, roof clipping/stitching, and area helpers for `tools/check_roof_holes.gd`. |
| `testing/tests/test_demo_ui.gd` | 16 | Demo map/city synchronization, overlay/compass/scale/location layout, menu stretch, switch-button configuration, first-visit derivation, exact Simple/Car round trips, and invalid-state fallback. |
| `testing/smoke/demo_switch_smoke.gd` | Separate smoke | Real button signals and SceneTree changes, exact round trips, button disabling, Restart, Back to menu, and transient-state clearing with isolated offline fixtures. |
| `testing/tests/test_demo_objects.gd` | 4 | Car-demo tree/street-lamp collision plus oneway road edges, intersection suppression, progressive warning/braking, reset, and tile-local vehicle aggregation. |
| `testing/tests/test_host_tls.gd` | 1 | Host `network/tls/certificate_bundle_override` points to an existing non-empty `res://ca-certificates.crt`. |
| `testing/tests/test_purge_cache.py` | 6 | Dry-run/confirmed purge, missing cache, environment/confirmation, unsafe paths, and symlinks. |
| `testing/tests/test_shader_organization.py` | 2 | Dedicated shader directories, resolved references, and no unreferenced standalone shaders. |

### Current file-scope summary

| Scope | Files | Test evidence |
|---|---:|---|
| Addon | 30 | Every addon file has dedicated, shared, or clean-host example evidence; root integration adds host/demo evidence where noted. |
| Demo | 15 | Direct UI/demo-switch behavior checks plus hosting and indirect evidence; see the suite rows above. |
| Tools | 5 | `check_roof_holes.gd` has 7 root cases; 4 other tools have no dedicated suite. |
| **Total current static scope** | **50** | Historical LCOV tables below retain their older 43-file scope. |

## Historical LCOV context — 212 tests on Godot 4.7.2

These tables are **historical**: the 2026-12-28 (UTC) run used Godot
`4.7.2.stable.official.ed1daf0bf` and the old **212-test inventory**. They are
not current 4.8 results. The old log and reports were under `testing/logs/`
and `testing/results/`.

The historical local `gdcov` run with 212 tests produced this snapshot for
the 43 first-party files in scope at that time on 2026-12-28 (UTC). The old
tracefile was `testing/results/coverage.lcov`; it is not a current 4.8
measurement.

| Scope | Lines | Branches | Functions |
|---|---:|---:|---:|
| All 43 files | 2553 / 3565 (71.6%) | 554 / 913 (60.7%) | 206 / 281 (73.3%) |
| Addon only (27 files) | 2390 / 2648 (90.3%) | 537 / 693 (77.5%) | 192 / 205 (93.7%) |
| `addons/openstreetmap/scripts/map.gd` | 90 / 91 (98.9%) | 19 / 20 (95.0%) | 9 / 9 (100%) |

The only uncovered `map.gd` line is the native `ViewportTexture.get_image()` call
that requires a rendering device. It remains tracked under `GPU-VISUAL`; the
headless fallback, queueing, and image-conversion paths are covered.

An earlier `gdcov` run on the same date with 127 tests produced
this global snapshot for the 40 first-party files in scope at that time. Log:
`testing/logs/gdunit4-coverage-after-type-hints.log`; XML/HTML reports:
`testing/results/report_88/`:

| Metric | Covered / total | Percent |
|---|---:|---:|
| Lines | 1536 / 2768 | 55.5% |
| Branches | 282 / 690 | 40.9% |
| Functions | 129 / 215 | 60.0% |

### Historical addon-only line and branch coverage

Only GDScript files under `addons/openstreetmap/` are included in this chart.
Both columns are historical: the baseline is the earlier 127-test snapshot
covering 24 files, and the other column covers 27 files with 212 tests. The
changed scope means these are not like-for-like targets or current 4.8 data.

| Metric | Historical baseline (127 tests, 24 files) | Historical 212-test snapshot (27 files) |
|---|---:|---:|
| Lines | 1336 / 1833 (72.9%) | 2390 / 2648 (90.3%) |
| Branches | 242 / 458 (52.8%) | 537 / 693 (77.5%) |

![Historical addon line and branch coverage snapshots](../docs/coverage-lines-branches.svg)

The historical generated tracefiles are `testing/results/coverage.lcov` and
`testing/results/coverage-baseline.lcov` (52.8% lines, 38.2% branches in the
older baseline). They are ignored generated artifacts, not current 4.8
measurements or versioned fixtures.


## Historical per-file LCOV snapshots

These per-file values come from the **historical** local 212-test `gdcov`
run on 2026-12-28 (UTC), using Godot 4.7.2 and the file scope of that run.
They are retained for comparison, not as current 4.8 coverage or targets. A
dash means that the file has no instrumented branches.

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

## Other first-party scripts and prioritized gaps

- `openstreetmap_demos/compass.gd`: 3 direct cases in root `test_demo_ui.gd`.
- `openstreetmap_demos/demo_interface.gd`: 2 direct overlay cases plus switch-button/layout and SceneTree smoke evidence.
- `openstreetmap_demos/demo_switch.gd`: first-visit, round-trip, and fallback UI cases plus the persistent offline SceneTree smoke.
- `openstreetmap_demos/locations.gd`: 3 direct hosting/loading/layout cases.
- `openstreetmap_demos/menu.gd`: 1 direct stretch/layout case.
- `openstreetmap_demos/scale_indicator.gd` and `scale_bar.gd`: 4 direct
  scale/zoom/layout cases in root `test_demo_ui.gd`, plus Vulkan captures.
- Six demo scripts have hosting or indirect evidence: `car/follow_camera.gd`,
  `car/vehicle.gd`, `simple/camera.gd`, `simple/test.gd`,
  `third_person/camera.gd`, and `third_person/player.gd`.
- `openstreetmap_demos/simple/buildings.gd` and
  `openstreetmap_demos/third_person/human.gd` have no dedicated behavioral
  suite.
- `tools/capture_city.gd`, `tools/check_building_roofs.gd`,
  `tools/check_roof_mesh.gd`, and `tools/convert_twm.gd` have no dedicated
  suite.

Prioritized remaining work:

1. Add renderer-capable pixel capture for `draw_ground.gd` and real renderer
   children for `tile3d.gd`.
2. Exercise native `HTTPRequest` against a local server for redirects, response
   codes, chunked transfers, and TLS behavior; the root host bundle check does
   not replace native transport integration.
3. Add malformed/truncated TWM payloads and less common OSM feature/tag
   combinations, including more waterway geometry cases.
4. Check MultiMesh transforms, native `map.gd` SubViewport image readback,
   shaders, GPU particles, and visual output separately; confirm demo entry
   points and conversion/diagnostic tools with smoke tests.

## Appendix: current files without dedicated behavioral tests

### Demo scripts with indirect or hosting coverage — 6 files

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
