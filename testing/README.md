# testing/

Headless unit-test suite for the godot-openstreetmap project, built on the
**gdUnit4** framework (addon vendored in `addons/gdUnit4/`, version 6.2.3).

## Run the suite

Godot 4.2.x is required (the project targets Godot 4.2 — see `project.godot`).
The suite runs headless, no display needed:

```bash
./testing/run_tests.sh
```

An alternative with Nix (the nixpkgs `godot` package tracks Godot 4.7.x, so it
runs the suite on a newer engine than the project target):

```bash
nix shell nixpkgs#godot --command bash -c 'GODOT_BIN=godot ./testing/run_tests.sh'
```

If Godot is not on `PATH`, point the runner to a binary:

```bash
GODOT_BIN=/opt/godot4/godot4.2 ./testing/run_tests.sh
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

Adjust the wrapper to your GPU (`nixGLNvidia`, `nixGLDefault`, …). Note that
opening the project this way (Godot 4.7.x) makes the editor rewrite
`config/features` to `"4.7"` in `project.godot`; the project target stays
4.2.x, so revert that one-line change before committing.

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
3. writes the log to `testing/results/tests.log`.

Exit code is `0` only when every test passes.

## Validated run

The suite was run headless on 2026-12-27 with `nix shell nixpkgs#godot` (Godot
`4.7.2.stable.nixpkgs`): **27/27 test cases passed, exit code 0** (test suites
`test_geometry.gd` and `test_osm.gd`). No test exercises network, file or scene
access, so the run is deterministic. The earlier run also surfaced a genuine
Godot 3 leftover in `addons/openstreetmap/global/geometry.gd`
(`PackedInt32Array.remove` → `remove_at` in `triangulate_polygon`), which was
fixed so the suite passes.

The project target remains Godot 4.2.x; a confirmation run on that version is
still pending (see TODO T16).

## What is covered

- `tests/test_geometry.gd` — polygon helpers of the `geometry` autoload:
  `polygon_area`, `reverse_polygon`, `fix_polygon`, `polygon_is_convex`,
  `triangulate_polygon`, `triangles_area`, `clamp_polygon`,
  `create_straight_skeleton`, `is_inside_edge`.
- `tests/test_osm.gd` — tiling math and item helpers of the `osm` autoload:
  `TILE_SIZE`, `TWM_ID`/`TWM_VERSION`, `pos2tile`/`tile2pos` round-trip,
  `way_center`, `add_item`.

These tests use only pure functions (no network, no file or scene access), so
they are safe under `--headless`.

## Conventions

- Test files live in `tests/`, named `test_*.gd` with `class_name` +
  `extends GdUnitTestSuite` (see `testing/tests/test_geometry.gd`).
- `testing/results/` is a runtime artifact and is ignored by Git.
