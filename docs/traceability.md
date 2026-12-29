# Specification → code → test traceability

Status: **in progress — issue #57 remains open while any row is Partial or Gap**.

## Reading the matrix

- **Covered:** the documented behavior has a direct or integration test linked
  below. This is evidence of behavior, not a claim of exhaustive proof.
- **Partial:** some behavior is tested, but the named gaps remain.
- **Gap:** no automated test currently covers the documented behavior.
- Addon gdUnit4 test links point to `../addons/openstreetmap/testing/tests/`;
  root demo/host/tools integration links point to `../testing/tests/`. Python
  tests live in both corresponding directories and run separately from gdUnit4,
  as documented in the [addon test guide](../addons/openstreetmap/testing/README.md)
  and [root test guide](../testing/README.md).
- Key scripts carry comments in the form `Traceability: ID`; those IDs resolve
  to rows in this matrix.

Current result: **17 Covered, 9 Partial, 2 Gap** across 28 documented features.
The closure criterion for issue #57 is that every row is Covered with a spec,
implementation, and automated test link.

## Core pipeline and rendering

| ID | Specification | Implementation | Automated evidence | Status and remaining gap |
|---|---|---|---|---|
| TILE-COORDS | [Tile conversions](../docs/tiles-and-coordinates.md#world--tile-conversions-osmgd) | [`osm.gd`](../addons/openstreetmap/global/osm.gd) — `pos2tile`, `tile2pos`, `pos2local` | [`test_osm.gd`](../addons/openstreetmap/testing/tests/test_osm.gd), [`test_osm_conversion.gd`](../addons/openstreetmap/testing/tests/test_osm_conversion.gd) | **Covered** — round trips, tile size, and double-precision local projection. |
| MAP-GRID | [Map grid](../docs/tiles-and-coordinates.md#the-map-grid) and [ground texture](../docs/rendering.md#ground-splatmap-texture) | [`map.gd`](../addons/openstreetmap/scripts/map.gd) | [`test_map.gd`](../addons/openstreetmap/testing/tests/test_map.gd) | **Covered** — metrics, ordering, creation/reuse, `map_objects`, isolated cache setup, HTTP cancellation, notifications, and queued ground textures are covered. Native renderer pixel readback remains under GPU-VISUAL. |
| HTTP-QUEUE | [HTTP autoload](../docs/data-pipeline.md#the-http-autoload) | [`http.gd`](../addons/openstreetmap/global/http.gd) | [`test_http.gd`](../addons/openstreetmap/testing/tests/test_http.gd), [`test_host_tls.gd`](../testing/tests/test_host_tls.gd) | **Covered** for queueing, coalescing, bounded retries, terminal callbacks, cancellation, HTTPS-only URLs, redirects, response codes, and buffers with a fake transport; the root suite also checks the host CA bundle configuration. Native transport is tracked separately. |
| TILE-RECOVERY | [Download and validation](../docs/data-pipeline.md#step-1--download-update_tile) | [`tile3d.gd`](../addons/openstreetmap/scripts/tile3d.gd) — `finish_download`, `handle_download_failure`; [`map.gd`](../addons/openstreetmap/scripts/map.gd) — notification | [`test_tile_download.gd`](../addons/openstreetmap/testing/tests/test_tile_download.gd), [`test_http.gd`](../addons/openstreetmap/testing/tests/test_http.gd), [`test_map.gd`](../addons/openstreetmap/testing/tests/test_map.gd) | **Covered** — bounded retry success/exhaustion, invalid XML without requeue loops, error state and notification, and valid OSM/TWM fallback. Native transport remains under NATIVE-HTTP. |
| OSM-VALIDATE | [Validation](../docs/data-pipeline.md#step-2--validation-osmis_valid) | [`osm.gd`](../addons/openstreetmap/global/osm.gd) — `is_valid` | [`test_osm.gd`](../addons/openstreetmap/testing/tests/test_osm.gd), [`test_osm_conversion.gd`](../addons/openstreetmap/testing/tests/test_osm_conversion.gd) | **Covered** — valid XML, missing input, and HTML error-page deletion. |
| OSM-CONVERT | [Conversion](../docs/data-pipeline.md#step-3--conversion-osmgen_twm) | [`osm.gd`](../addons/openstreetmap/global/osm.gd) — `gen_twm`, relations, buildings, underground filtering | [`test_osm_conversion.gd`](../addons/openstreetmap/testing/tests/test_osm_conversion.gd), [`test_osm_traceability.gd`](../addons/openstreetmap/testing/tests/test_osm_traceability.gd), [`test_background.gd`](../addons/openstreetmap/testing/tests/test_background.gd) | **Covered** for documented conversion paths, missing nodes, relations, incomplete geometry, explicit underground filtering, and worker loading. |
| OSM-POINTS | [Point features](../docs/data-pipeline.md#point-features-node-tags) | [`osm.gd`](../addons/openstreetmap/global/osm.gd) — node tags, deferred insertion, underground filtering, and deduplication | [`test_osm_traceability.gd`](../addons/openstreetmap/testing/tests/test_osm_traceability.gd), [`test_osm.gd`](../addons/openstreetmap/testing/tests/test_osm.gd) | **Covered** — every documented point section, both traffic-signal tags, both fountain tags, tag-order-independent underground filtering, and distance deduplication. |
| OSM-AREAS | [Way features](../docs/data-pipeline.md#way-features-way-tags) | [`osm.gd`](../addons/openstreetmap/global/osm.gd), [`draw_ground.gd`](../addons/openstreetmap/draw_ground.gd) | [`test_osm_traceability.gd`](../addons/openstreetmap/testing/tests/test_osm_traceability.gd), [`test_draw_ground.gd`](../addons/openstreetmap/testing/tests/test_draw_ground.gd) | **Covered** for grass/water/parking variants, all sport surfaces, conversion, loading, and drawing logic. Pixel capture is tracked under GPU-VISUAL. |
| OSM-LINEAR | [Way features](../docs/data-pipeline.md#way-features-way-tags) | [`osm.gd`](../addons/openstreetmap/global/osm.gd) — roads, railways, platforms | [`test_osm_conversion.gd`](../addons/openstreetmap/testing/tests/test_osm_conversion.gd), [`test_roads_poly.gd`](../addons/openstreetmap/testing/tests/test_roads_poly.gd), [`test_railways_poly.gd`](../addons/openstreetmap/testing/tests/test_railways_poly.gd), [`test_platforms_poly.gd`](../addons/openstreetmap/testing/tests/test_platforms_poly.gd) | **Covered** — road classes/types, railway classes, crossing lines, and closed platforms. |
| TWM-WRITE | [Binary sections](../docs/twm-format.md#sections-in-order) | [`osm.gd`](../addons/openstreetmap/global/osm.gd) — serializers | [`test_osm_conversion.gd`](../addons/openstreetmap/testing/tests/test_osm_conversion.gd), [`test_osm_traceability.gd`](../addons/openstreetmap/testing/tests/test_osm_traceability.gd) | **Covered** for the current TWM v26 sections through binary rereading; v26 changes cache validity, not the byte layout. |
| TWM-LOAD | [Reading side](../docs/twm-format.md#reading-side) | [`tile3d.gd`](../addons/openstreetmap/scripts/tile3d.gd) — `load_twm` | [`test_background.gd`](../addons/openstreetmap/testing/tests/test_background.gd), [`test_pipeline_integration.gd`](../addons/openstreetmap/testing/tests/test_pipeline_integration.gd), [`test_osm_traceability.gd`](../addons/openstreetmap/testing/tests/test_osm_traceability.gd) | **Partial** — valid loading and stale-header rebuild are covered; truncated payloads and malformed section lengths remain. |
| GROUND-DRAW | [Ground splatmap](../docs/rendering.md#ground-splatmap-texture) | [`draw_ground.gd`](../addons/openstreetmap/draw_ground.gd) | [`test_draw_ground.gd`](../addons/openstreetmap/testing/tests/test_draw_ground.gd) | **Covered** for area layers, sport surfaces, normal road geometry, and zero/single-point roads. Pixel readback is tracked under GPU-VISUAL. |
| ROAD-RENDER | [Roads](../docs/rendering.md#roads) | [`roads_poly.gd`](../addons/openstreetmap/roads_poly.gd) | [`test_roads_poly.gd`](../addons/openstreetmap/testing/tests/test_roads_poly.gd), [`test_pipeline_integration.gd`](../addons/openstreetmap/testing/tests/test_pipeline_integration.gd) | **Covered** — normal roads, cycleways/lanes, aisles, offsets, and class widths. |
| BUILDING-RENDER | [Buildings and roofs](../docs/rendering.md#buildings-and-roofs) | [`buildings.gd`](../addons/openstreetmap/buildings.gd), [`meshes.gd`](../addons/openstreetmap/global/meshes.gd) | [`test_buildings.gd`](../addons/openstreetmap/testing/tests/test_buildings.gd), [`test_meshes.gd`](../addons/openstreetmap/testing/tests/test_meshes.gd), [`test_house.gd`](../addons/openstreetmap/testing/tests/test_house.gd) | **Partial** — flat/convex roofs, courtyards, and integration are covered; complex skeleton and additional wall/roof edge cases remain. |
| RAIL-RENDER | [Data pipeline](../docs/data-pipeline.md#step-4--loading-load_twm) | [`railways_poly.gd`](../addons/openstreetmap/railways_poly.gd), [`platforms_poly.gd`](../addons/openstreetmap/platforms_poly.gd), [`catenary_masts.gd`](../addons/openstreetmap/catenary_masts.gd) | [`test_railways_poly.gd`](../addons/openstreetmap/testing/tests/test_railways_poly.gd), [`test_platforms_poly.gd`](../addons/openstreetmap/testing/tests/test_platforms_poly.gd), [`test_catenary_masts.gd`](../addons/openstreetmap/testing/tests/test_catenary_masts.gd) | **Covered** — ballast/rails, gauges, platforms, mast orientation, scaling, and pooling. |
| OBJECT-RENDER | [Street objects](../docs/rendering.md#street-objects) | [`objects.gd`](../addons/openstreetmap/objects.gd), [`multi_mesh.gd`](../addons/openstreetmap/multi_mesh.gd), [`object_positioning.gd`](../addons/openstreetmap/object_positioning.gd), [`details.gd`](../addons/openstreetmap/details.gd) | [`test_objects.gd`](../addons/openstreetmap/testing/tests/test_objects.gd), [`test_multi_mesh.gd`](../addons/openstreetmap/testing/tests/test_multi_mesh.gd), [`test_details.gd`](../addons/openstreetmap/testing/tests/test_details.gd) | **Partial** — pooling, selected objects, deterministic roadside placement, and intersection fallback are covered; exact signal direction, other POI categories, invalid inputs, and some renderer transform readback remain. |
| COLLISION | [Collision](../docs/rendering.md#collision) | [`collider.gd`](../addons/openstreetmap/collider.gd) | [`test_collider.gd`](../addons/openstreetmap/testing/tests/test_collider.gd), [`test_objects.gd`](../addons/openstreetmap/testing/tests/test_objects.gd), [`test_demo_objects.gd`](../testing/tests/test_demo_objects.gd) | **Partial** — renderer heights, selected addon collisions, and car-tree ground-level collision are covered; disabled paths and real physics queries remain. |
| PIPELINE-E2E | [Complete data pipeline](../docs/data-pipeline.md) | [`tile3d.gd`](../addons/openstreetmap/scripts/tile3d.gd), [`http.gd`](../addons/openstreetmap/global/http.gd), [`osm.gd`](../addons/openstreetmap/global/osm.gd) | [`test_pipeline_integration.gd`](../addons/openstreetmap/testing/tests/test_pipeline_integration.gd) | **Covered** — mocked HTTPS download, real OSM→TWM conversion/loading, ground callback, and actual building/road meshes. |
| CACHE-PURGE | [Cache purge](../tools/README.md#purge-the-tile-cache) | [`purge_cache.py`](../tools/purge_cache.py) | [`test_purge_cache.py`](../testing/tests/test_purge_cache.py) | **Covered** — dry-run, confirmed deletion, missing cache, environment selection, unsafe paths, and symlinks. |
| TOOLS-DIAGNOSTICS | [Tools](../tools/README.md) | [`tools/`](../tools/) | [`test_check_roof_holes.gd`](../testing/tests/test_check_roof_holes.gd), [`test_map2polygons.gd`](../addons/openstreetmap/testing/tests/test_map2polygons.gd) | **Partial** — selected diagnostics are covered; `convert_twm.gd`, `capture_city.gd`, `check_building_roofs.gd`, and `check_roof_mesh.gd` CLIs remain. |

## Demos and environment-dependent behavior

| ID | Specification | Implementation | Automated evidence | Status and remaining gap |
|---|---|---|---|---|
| DEMO-MENU | [Main menu](../docs/demos.md) | [`menu.gd`](../openstreetmap_demos/menu.gd) | Layout and stretch checks in [`test_demo_ui.gd`](../testing/tests/test_demo_ui.gd) | **Partial** — full-rect layout and stretch are covered; scene switching and button activation need smoke tests. |
| DEMO-LOCATIONS | [Location picker](../docs/demos.md#locationstscn-location-picker) | [`locations.gd`](../openstreetmap_demos/locations.gd) | [`test_demo_ui.gd`](../testing/tests/test_demo_ui.gd) | **Covered** — JSON loading, initial and subsequent country/city selection, coordinate fields, and `new_location` emissions are covered. Real-window visual confirmation remains under GPU-VISUAL. |
| DEMO-SIMPLE | [Simple demo](../docs/demos.md#simple-demo--simpletesttscn-works) | [`simple/test.gd`](../openstreetmap_demos/simple/test.gd), [`simple/camera.gd`](../openstreetmap_demos/simple/camera.gd) | Hosting and signal wiring in [`test_demo_ui.gd`](../testing/tests/test_demo_ui.gd) | **Partial** — location signal wiring is covered; teleport execution, click movement, and map recentering need smoke tests. |
| DEMO-CAR | [Vehicle demo](../docs/demos.md#vehicle-demo--cartesttscn-works) | [`vehicle.gd`](../openstreetmap_demos/car/vehicle.gd), [`follow_camera.gd`](../openstreetmap_demos/car/follow_camera.gd) | Hosting and signal wiring in [`test_demo_ui.gd`](../testing/tests/test_demo_ui.gd); car-tree collision in [`test_demo_objects.gd`](../testing/tests/test_demo_objects.gd) | **Partial** — location signal wiring and car-tree ground collision are covered; steering, engine/brake input, follow camera, and runtime smoke tests remain. |
| DEMO-THIRD-PERSON | [Third-person demo](../docs/demos.md#third-person-demo--third_persontesttscn-works) | [`player.gd`](../openstreetmap_demos/third_person/player.gd), [`human.gd`](../openstreetmap_demos/third_person/human.gd) | Hosting and signal wiring in [`test_demo_ui.gd`](../testing/tests/test_demo_ui.gd) | **Partial** — location signal wiring is covered; movement, jumping, animation, and runtime smoke tests remain. |
| DEMO-SCALE | [Camera zoom and scale indicator](../docs/demos.md#camera-zoom-and-scale-indicator) | [`scale_indicator.gd`](../openstreetmap_demos/scale_indicator.gd), [`scale_bar.gd`](../openstreetmap_demos/scale_bar.gd), [`scale_indicator.tscn`](../openstreetmap_demos/scale_indicator.tscn) | Formatting, ground math, wheel/zoom/tilt/resize updates, provider-group and follow-camera fallback, and layout in [`test_demo_ui.gd`](../testing/tests/test_demo_ui.gd); Vulkan captures on 2026-12-29 | **Covered** — deterministic calculations, simple and follow cameras, small-window layout, mouse filtering, and renderer-capable visual behavior are checked; the local scale approximation is documented. |
| NATIVE-HTTP | [HTTP autoload](../docs/data-pipeline.md#the-http-autoload) | Native `HTTPRequest` transport | Fake transport in [`test_http.gd`](../addons/openstreetmap/testing/tests/test_http.gd); host bundle configuration in [`test_host_tls.gd`](../testing/tests/test_host_tls.gd) | **Gap** — loopback-only native integration is still needed for redirects, chunked transfers, and native TLS behavior; the host bundle check is configuration evidence only. |
| GPU-VISUAL | [Rendering](../docs/rendering.md) and [demos](../docs/demos.md) | SubViewport capture, MultiMesh readback, shaders, and particles | Headless queue/fallback tests in [`test_map.gd`](../addons/openstreetmap/testing/tests/test_map.gd) and layout tests in [`test_demo_ui.gd`](../testing/tests/test_demo_ui.gd); no renderer-capable readback | **Gap** — renderer-capable pixel, transform, shader, particle, and visual checks remain. |

## Maintaining the matrix

1. Link every new documented feature to its specification, implementation, and
   test in the same change.
2. Add or update the relevant `Traceability: ID` comment in the key script.
3. Move a row to **Covered** only when its named gaps have automated evidence.
4. Run the combined gdUnit4 runner and both Python discovery commands, and
   record the result in the [root test guide](../testing/README.md) and
   [addon test guide](../addons/openstreetmap/testing/README.md):

   ```bash
   ./testing/run_tests.sh
   python3 -m unittest discover -s addons/openstreetmap/testing/tests -p 'test_*.py'
   python3 -m unittest discover -s testing/tests -p 'test_*.py'
   ```

   The root runner runs both gdUnit4 paths. For an addon-only gdUnit4 run, use
   `./addons/openstreetmap/testing/run_tests.sh`.

Python boundary evidence is in
[`test_addon_subproject.py`](../addons/openstreetmap/testing/tests/test_addon_subproject.py)
(addon-owned) and [`test_shader_organization.py`](../testing/tests/test_shader_organization.py)
(root integration), alongside the root cache tests linked above.

The static/LCOV inventory remains in [testing/COVERAGE.md](../testing/COVERAGE.md);
this matrix is the feature-level specification link and gap tracker for #57.
