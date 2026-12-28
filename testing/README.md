# testing/

Headless unit-test suite for the godot-openstreetmap project, built on the
**gdUnit4** framework (addon vendored in `addons/gdUnit4/`, version 6.2.3).

## Run the suite

Godot 4.7.2 is required (the project targets Godot 4.7.2 — see `project.godot`).
The suite runs headless, no display needed:

```bash
./testing/run_tests.sh
```

Run the Python tool tests separately:

```bash
python3 -m unittest discover -s testing/tests -p 'test_*.py'
```

For the nixpkgs test command, see [Nix and nixGL](../docs/nix.md#headless-tests).

If Godot is not on `PATH`, point the runner to a Godot 4.7.2 binary:

```bash
GODOT_BIN=/opt/godot4/godot4.7.2 ./testing/run_tests.sh
```

## Interactive editor

For the nixpkgs/nixGL launch commands and host GPU requirements, see
[Nix and nixGL](../docs/nix.md#graphical-applications-editor-and-demos).

Opening the project with Godot 4.7.2 sets `config/features` to `"4.7"`, which is
now the project target.

Once the editor is open and the gdUnit4 plugin is loaded (`Loading GdUnit4 Plugin
success`):

- the **run controls** live in the **GdUnit** dock (left side, editor
  inspector area): the ▶ run-all button, or press **Alt+F7** (run all tests;
  **Alt+F8** stops the run, **Ctrl+Alt+F5** runs the test under the cursor);
- results stream into the **gdUnitConsole** bottom panel tab, which appears
  automatically when a run starts.

The suites execute live in the running editor with that workflow. The same
session can be triggered from the shell against the open editor (the editor
runs a GdUnit TCP server, port 31002): write `addons/gdUnit4/GdUnitRunner.cfg`
with the test cases and server port — exactly what the run-all button does —
then spawn the client runner headless (plain `godot --no-window` crashes on
hosts with mismatched host GL, so use headless, which still talks to the editor
over TCP):

```bash
godot --headless --path . res://addons/gdUnit4/src/core/runners/GdUnitTestRunner.tscn
```

Independently of the panel, every session writes a machine-readable verdict to
`<project>/reports/report_1/results.xml` (JUnit XML: `tests`, `failures`,
`errors`, `skipped` counts). Both `reports/` and `GdUnitRunner.cfg` are
gitignored runtime artifacts.

The runner:

1. runs a Godot `--import` pass so the `.godot` cache and the global script
   class list are built (needed to resolve `extends GdUnitTestSuite` headless);
2. launches `addons/gdUnit4/bin/GdUnitCmdTool.gd` on `res://testing/tests`
   with `-c` (run the full suite) and `--ignoreHeadlessMode`;
3. writes the log to `testing/logs/tests.log`.

Exit code is `0` only when every test passes.

## Validated run

The suite was run headless with Godot 4.7.2
(`4.7.2.stable.official.ed1daf0bf`): **212/212 test cases passed, exit code 0**
across 32 suites. The Python tool suite also passes **8/8 tests**, exit code 0.
No test requires external network access or a graphical renderer. File-based tests use gdUnit4 temporary fixtures, and HTTP tests use an
overridden transport, so the run remains deterministic. The earlier run
also surfaced a genuine Godot 3 leftover in
`addons/openstreetmap/global/geometry.gd` (`PackedInt32Array.remove` →
`remove_at` in `triangulate_polygon`), which was fixed so the suite passes.

The project target is Godot 4.7.2.

## What is covered

See [TESTS.md](TESTS.md) for the complete 212-test inventory and
[COVERAGE.md](COVERAGE.md) for the coverage matrix, measured LCOV snapshot, and
prioritized gaps. Highlights include:

- `tests/test_geometry.gd` — polygon helpers of the `geometry` autoload:
  `polygon_area`, `reverse_polygon`, `fix_polygon`, `polygon_has_problems`,
  `polygon_is_convex`, `triangulate_polygon`, `triangulate_polygon_with_holes`,
  `triangles_area`, `clamp_polygon`, `create_straight_skeleton`,
  `is_inside_edge`, and `intersect_line_with_edge`.
- `tests/test_osm.gd` — tiling math and item helpers of the `osm` autoload:
  `TILE_SIZE`, `TWM_ID`/`TWM_VERSION`, `pos2tile`/`tile2pos` round-trip,
  double-precision `pos2local`, segment/polyline clipping, `way_center`,
  `add_item`, surface/railway/road IDs, road widths, `building_levels`,
  `store_list`, and `is_valid`.
- `tests/test_check_roof_holes.gd` — standalone roof-hole diagnostic: binary
  TWM parsing, sport surface filtering and containment thresholds, roof
  clipping, hole stitching and triangulation.
- `tests/test_background.gd` — worker/main-thread integration: a pure action
  runs on a worker and its callback is deferred to the main thread; a missing
  TWM is converted in the background and the tile children plus ground-texture
  request are updated on the main thread.
- `tests/test_pipeline_integration.gd` — end-to-end mocked HTTPS download,
  real OSM → TWM conversion and tile loading, ground-texture callback, and
  building/road mesh generation with the actual renderers.
- `tests/test_tile_download.gd` — bounded retry wiring, retry success and
  exhaustion, invalid-XML handling, visible error state, notifications, and
  valid OSM/TWM cache fallback with a fake transport and manual retry timers.
- `tests/test_map.gd` — tile metrics and ordering, grid creation/reuse,
  `map_objects`, isolated cache-directory setup, HTTP cancellation, notification
  wiring with and without a label, queued ground-texture generation, and the
  valid/missing-image conversion paths. User-directory settings are restored
  after every test.
- `tests/test_demo_ui.gd` — overlay time/memory units, location JSON loading and
  coordinate signals, CanvasLayer hosting and signal wiring, bottom-left layout
  at multiple window sizes, and full-rect menu stretch behavior.
- `tests/test_objects.gd` — transform reset, independent scene pools, pool
  bounds, object-type data selection, and car tree ground collisions.
- `tests/test_http.gd` — deterministic HTTP queue, callbacks, bounded retries,
  terminal failure notification, cancellation, response codes, native response
  headers and download buffers using an overridden transport, manual retry timers
  and temporary files, plus HTTPS-only URL enforcement, redirect rejection and
  TLS bundle configuration.
- `tests/test_purge_cache.py` — Python CLI tests for dry-run and confirmed cache
  removal, missing caches, environment selection, unsafe paths, and symlinks.
- `tests/test_shader_organization.py` — dedicated addon/demo shader directories,
  resolved resource references, and no unreferenced standalone shader files.
- `tests/test_game_state.gd` — in-memory values plus isolated `write()`, `read()`,
  `reset()`, missing-file and write-failure persistence tests.
- `tests/test_buildings.gd` — mesh helpers and flat/convex/courtyard-hole
  `update_data()` building pipelines with input-polygon preservation checks.
- `tests/test_draw_ground.gd` — area layers, sport surfaces, normal road geometry
  and degenerate-road handling; pixel readback remains a renderer-capable gap.
- `tests/test_roads_poly.gd` — closed-ring smoothing, ribbons, cycleways and
  lanes, offsets, road-class widths and parking-aisle scaling.
- `tests/test_ground.gd` — material handling and `_ready()` plane/material
  duplication.
- `tests/test_osm_conversion.gd` — OSM XML conversion with temporary fixtures:
  missing nodes/input, relations and split rings, building holes, road clipping
  and classes, railways, platforms, points, precision and insufficient geometry.
- `tests/test_osm_traceability.gd` — every documented POI and area/sport
  variant, binary rereading, and stale-header reconstruction; linked from
  [docs/traceability.md](../docs/traceability.md).
- `tests/test_railways_poly.gd` — railway ballast/rail surfaces, physical gauge
  widths, narrow-gauge scaling, latitude scaling and empty-data handling.
- `tests/test_platforms_poly.gd` — raised platform top and side surfaces,
  latitude-scaled height, minimum-height fallback and empty-data handling.
- `tests/test_catenary_masts.gd` — mast placement and orientation toward the
  nearest railway, latitude scaling, instance pooling and solid physics
  collision.

The geometry tests use only pure functions. The map and object tests use
lightweight test doubles. The OSM, roof-hole and background tests use gdUnit4
temporary files for serialization, XML validation and binary fixtures. The HTTP
tests use an overridden transport; no test requires external network access or
renders a scene, so all suites are safe under `--headless`.

## Line and branch coverage

The local setup uses **gdUnit4 Coverage 1.0.1**, vendored in
`addons/gdunit4_coverage/` and enabled in `project.godot`. A matching `gdcov`
runner is required; use the plugin's Coverage Runner setup for Godot 4.7 rather
than replacing the engine binary blindly.

From the repository root, with `gdcov` on `PATH`:

```bash
gdcov --headless --path . -s -d --ignore-error-breaks \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://testing/tests/ \
  -rd res://testing/results --ignoreHeadlessMode -- --gdunit4-coverage
```

The command writes `testing/results/coverage.lcov` and a JUnit/HTML report under
`testing/results/`. These generated files are ignored by Git. The current
measured snapshot and remaining gaps are documented in [COVERAGE.md](COVERAGE.md);
the implementation notes and remaining work are in
[`docs/drafts/line-branch-coverage.md`](../docs/drafts/line-branch-coverage.md).

## Conventions

- Test files live in `tests/`, named `test_*.gd` with `class_name` +
  `extends GdUnitTestSuite` (see `testing/tests/test_geometry.gd`).
- `testing/results/` contains gdUnit4 reports and LCOV coverage exports; it is
  ignored by Git.
- `testing/logs/` contains test logs and is ignored by Git. The editor's older
  `reports/` output directory is ignored as well.
