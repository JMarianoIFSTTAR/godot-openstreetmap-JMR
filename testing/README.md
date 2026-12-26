# testing/

Headless unit-test suite for the godot-openstreetmap project, built on the
**gdUnit4** framework (addon vendored in `addons/gdUnit4/`, version 6.2.3).

## Run the suite

Godot 4.2.x is required (the project targets Godot 4.2 — see `project.godot`).
The suite runs headless, no display needed:

```bash
./testing/run_tests.sh
```

If Godot is not on `PATH`, point the runner to a binary:

```bash
GODOT_BIN=/opt/godot4/godot4.2 ./testing/run_tests.sh
```

The runner:

1. runs a Godot `--import` pass so the `.godot` cache and the global script
   class list are built (needed to resolve `extends GdUnitTestSuite` headless);
2. launches `addons/gdUnit4/bin/GdUnitCmdTool.gd` on `res://testing/tests`
   with `-c` (run the full suite) and `--ignoreHeadlessMode`;
3. writes the log to `testing/results/tests.log`.

Exit code is `0` only when every test passes.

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
