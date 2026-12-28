# testing/

Headless unit-test suite for the godot-openstreetmap project, built on the
**gdUnit4** framework (addon vendored in `addons/gdUnit4/`, version 6.2.3).

## Run the suite

Godot 4.7.2 is required (the project targets Godot 4.7.2 — see `project.godot`).
The suite runs headless, no display needed:

```bash
./testing/run_tests.sh
```

With Nix, use the Godot 4.7.2 package:

```bash
nix shell nixpkgs#godot --command bash -c 'GODOT_BIN=godot ./testing/run_tests.sh'
```

If Godot is not on `PATH`, point the runner to a Godot 4.7.2 binary:

```bash
GODOT_BIN=/opt/godot4/godot4.7.2 ./testing/run_tests.sh
```

## Interactive editor (nixGL)

On machines where the nixpkgs `godot` build cannot open a window because its
bundled Mesa/GL stack does not match the host GPU drivers (the editor crashes
with `fbc is null` / `EGL_EXT_platform_base not found`), run the editor through
**nixGL**, the standard bridge between nixpkgs GUI apps and the host graphics
stack (tested with `nixGLIntel` on an Intel UHD 630):

```bash
GODOT_BIN=$(nix shell nixpkgs#godot --command which godot)
nix run --impure github:guibou/nixGL#nixGLIntel -- "$GODOT_BIN" -e --path .
```

Adjust the wrapper to your GPU (`nixGLNvidia`, `nixGLDefault`, …). Opening the
project with Godot 4.7.2 sets `config/features` to `"4.7"`, which is now the
project target.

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
(`4.7.2.stable.official.ed1daf0bf`): **58/58 test cases passed, exit code 0** (test suites
`test_geometry.gd`, `test_osm.gd`, `test_check_roof_holes.gd`,
`test_background.gd`, `test_map.gd` and `test_objects.gd`). No test exercises
network access or renders a scene.
File-based tests use gdUnit4 temporary fixtures, so the run remains
deterministic. The earlier run
also surfaced a genuine Godot 3 leftover in
`addons/openstreetmap/global/geometry.gd` (`PackedInt32Array.remove` →
`remove_at` in `triangulate_polygon`), which was fixed so the suite passes.

The project target is Godot 4.7.2.

## What is covered

- `tests/test_geometry.gd` — polygon helpers of the `geometry` autoload:
  `polygon_area`, `reverse_polygon`, `fix_polygon`, `polygon_has_problems`,
  `polygon_is_convex`, `triangulate_polygon`, `triangles_area`, `clamp_polygon`,
  `create_straight_skeleton`, `is_inside_edge`, `intersect_line_with_edge`.
- `tests/test_osm.gd` — tiling math and item helpers of the `osm` autoload:
  `TILE_SIZE`, `TWM_ID`/`TWM_VERSION`, `pos2tile`/`tile2pos` round-trip,
  `way_center`, `add_item`, `surface_id`, `building_levels`, `store_list`,
  `is_valid`.
- `tests/test_check_roof_holes.gd` — standalone roof-hole diagnostic: binary
  TWM parsing, sport surface filtering and containment thresholds, roof
  clipping, hole stitching and triangulation.
- `tests/test_background.gd` — worker/main-thread integration: a pure action
  runs on a worker and its callback is deferred to the main thread; a missing
  TWM is converted in the background and the tile children plus ground-texture
  request are updated on the main thread.
- `tests/test_map.gd` — squared-distance tile ordering, including negative
  offsets that previously produced NaN.
- `tests/test_objects.gd` — pooled object transform reset and pool bounds.

The geometry and map tests use only pure functions. The object tests use
lightweight scene instances. The OSM, roof-hole and background tests use
gdUnit4 temporary files for serialization, XML validation and binary fixtures;
no test exercises network access or renders a scene, so all suites are safe
under `--headless`.

## Conventions

- Test files live in `tests/`, named `test_*.gd` with `class_name` +
  `extends GdUnitTestSuite` (see `testing/tests/test_geometry.gd`).
- `testing/results/` contains gdUnit4 reports and is ignored by Git.
- `testing/logs/` contains test logs and is ignored by Git.
