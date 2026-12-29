# Improving line and branch coverage for headless tests

Status: implemented — coverage tooling and CI are configured; current
functional results, the current Godot 4.7.2 coverage measurement, and historical
LCOV snapshots are distinguished in
[`testing/COVERAGE.md`](../../testing/COVERAGE.md).

## Purpose

The coverage matrix records whether a module has a dedicated suite, partial or
indirect coverage, or no dedicated test. The coverage plugin measures executed
lines, functions, and taken branches. This draft records the implementation,
the current measurement and historical baselines, and the remaining work
without losing the headless test workflow.

Detailed inventories are split by ownership:

- [Addon test inventory](../../addons/openstreetmap/testing/TESTS.md) —
  `addons/openstreetmap/testing/tests/`, 207 gdUnit4 cases and 2 Python cases.
- [Root integration inventory](../../testing/TESTS.md) — `testing/tests/`,
  23 gdUnit4 cases and 8 Python cases.
- [Root test guide](../../testing/README.md) and
  [addon test guide](../../addons/openstreetmap/testing/README.md) — separate
  and combined commands, logs, and results.

## Current limitations

- A dedicated suite can exercise only helpers or object state, not the complete
  behavior of a script.
- Headless Godot does not validate visual output, GPU particles, shaders,
  SubViewport capture, or reliable MultiMesh transform readback.
- Addon HTTP tests use an overridden transport. Redirects, response codes,
  retries, and cancellation are covered deterministically; native
  `HTTPRequest` integration and chunked transfers remain. The root
  `test_host_tls.gd` checks host CA configuration, not native TLS transport.
- `game_state.gd` persistence tests use an isolated configurable save path;
  tests must not touch the real `user://savedata.bin` file.
- `tile3d.gd` has direct download-recovery tests plus background and pipeline
  integration. Real renderer children, effective ground textures, and malformed
  TWM payloads remain.

## Measurement tooling

The normal regression command from the repository root is:

```bash
GODOT_BIN=/path/to/godot-4.7.2 testing/run_tests.sh
```

The root runner runs both gdUnit4 paths: the addon suite and the root
integration suite. It does not run Python discovery and does not produce line
or branch coverage by itself. The project target remains Godot 4.7.2.

The repository vendors [gdUnit4 Coverage](https://github.com/godot-gdunit-labs/gdUnit4-coverage)
**1.0.1** in `addons/gdunit4_coverage/` and enables it in `project.godot`.
A matching `gdcov` runner is required; it is a patched Godot build, so setup
must use the plugin's version-matching mechanism rather than replacing the
engine binary blindly. The coverage configuration exports to
`res://testing/results/coverage.lcov`.

Production coverage includes first-party code under `addons/openstreetmap/`,
`openstreetmap_demos/`, and `tools/`, but excludes both test directories:

- `res://addons/openstreetmap/testing/`
- `res://testing/tests/`

Vendored gdUnit4, GDScript Linter, and gdUnit4 Coverage files are excluded as
well. Coverage CI runs the two gdUnit4 paths separately. With a matching
`gdcov` on `PATH`, the commands and artifact hand-off are:

```bash
mkdir -p testing/results addons/openstreetmap/testing/results

# Addon gdUnit4 path
gdcov --headless --path . -s -d --ignore-error-breaks \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://addons/openstreetmap/testing/tests/ \
  -rd res://addons/openstreetmap/testing/results \
  --ignoreHeadlessMode -- --gdunit4-coverage
cp testing/results/coverage.lcov addon-coverage.lcov
rm testing/results/coverage.lcov

# Root demo/host/tools integration gdUnit4 path
gdcov --headless --path . -s -d --ignore-error-breaks \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://testing/tests/ \
  -rd res://testing/results \
  --ignoreHeadlessMode -- --gdunit4-coverage
cp testing/results/coverage.lcov integration-coverage.lcov
```

CI uploads separate **`addon-coverage.lcov`** and
**`integration-coverage.lcov`** artifacts and generates a report for each.
The generated reports and tracefiles are ignored by Git. These are separate
measurements; do not add their percentages together or describe them as a
single combined coverage run.

## Workflow

1. **Install and configure coverage**
   - Install gdUnit4 Coverage and run its Coverage Runner setup for the
     project-target Godot 4.7.2.
   - Track first-party code under `addons/openstreetmap/`,
     `openstreetmap_demos/`, and `tools/`.
   - Exclude gdUnit4, GDScript Linter, other vendored addons, and both
     `addons/openstreetmap/testing/` and `testing/tests/` from the report.
   - Export each run's LCOV to the configured ignored location, then preserve
     it under the appropriate addon or integration artifact name.

2. **Create a baseline**
   - Run each gdUnit4 path with coverage independently.
   - Record line, function, and branch percentages per file and function for
     that path.
   - Use the reports to prioritize uncovered branches, not to chase a global
     percentage target.

3. **Add branch-focused tests**
   - For every important condition, test both outcomes: empty/nonempty,
     success/failure, valid/invalid, present/missing, and active/inactive.
   - Include boundary values, empty collections, null resources, malformed
     input, asynchronous completion, and callback behavior.
   - Use fake transports and temporary files for deterministic headless tests.
   - Keep renderer-capable or manual visual tests separate from logic tests.

4. **Check test sensitivity with mutations**
   - Temporarily invert a condition or remove a guard.
   - If the suite still passes, add a test for the affected branch.
   - Revert every intentional mutation before committing.

5. **Automate and track**
   - Run both coverage paths in CI on pushes and pull requests.
   - Publish the two LCOV artifacts and track changes over time.
   - Use thresholds for critical modules rather than relying only on a global
     coverage percentage.

## Suggested test matrix

| Area | Important branch cases |
|---|---|
| HTTP queue | Empty/nonempty queue, start failure, HTTP failure, coalescing, cancellation, late completion, missing/truncated buffer, failed rename |
| OSM conversion | Valid/invalid XML, missing node references, empty geometry, relations, water, waterways, parking, sports, roads, and POIs |
| Map and tiles | Tile creation/reuse, recentering, ground texture generation, malformed TWM input, real renderer children |
| Persistence | Missing save, invalid save, read/write failure, reset, using an isolated temporary path |
| Geometry and meshes | Empty/degenerate polygons, winding, invalid input, pool bounds, roof and wall edge cases |
| Rendering | MultiMesh transforms, SubViewport capture, shaders, GPU particles, and visual output in a renderer-capable environment |

## Priority order

1. Native HTTP integration and chunked transfers.
2. Renderer-capable pixel capture for `draw_ground.gd` and real renderer children
   for `tile3d.gd`.
3. Malformed/truncated TWM payloads and less common OSM feature/tag combinations.
4. Renderer-capable tests for MultiMesh, ground textures, shaders, and drawing.
5. Smoke tests for demo entry points and conversion/diagnostic tools.

Isolated persistence tests for `game_state.gd`, relation/split-ring OSM fixtures,
waterway conversion/rendering cases, and the current `map.gd` headless paths are
already implemented.

## Definition of done

- A reproducible LCOV baseline exists for each test path.
- Critical branches have tests for both outcomes.
- The normal headless suites remain green and use no external network or real
  user save file.
- CI publishes both coverage reports and highlights regressions.
- Visual behavior is checked separately in a renderer-capable environment.

## Implemented and verified

- gdUnit4 Coverage 1.0.1 is vendored in `addons/gdunit4_coverage/`, enabled in
  `project.godot`, and configured to export
  `testing/results/coverage.lcov` while excluding both test directories.
- `.github/workflows/coverage.yml` downloads and checksum-verifies the matching
  runner, runs both gdUnit4 paths, and uploads `addon-coverage.lcov` and
  `integration-coverage.lcov` separately.
- **Current coverage measurement (2026-12-29, Godot 4.7.2):**
  `gdcov 4.7.2.stable.custom_build.ed1daf0bf` passed both suites, 207 addon
  cases and 23 integration cases. Their tracefile union covers **3066/4036
  lines (76.0%)**, **698/1077 branches (64.8%)**, and **253/314 functions
  (80.6%)** across 48 first-party files. Addon-only coverage is **2635/2909
  lines (90.6%)**, **613/795 branches (77.1%)**, and **204/217 functions
  (94.0%)** across 29 files. See [`testing/COVERAGE.md`](../../testing/COVERAGE.md)
  for both separate sessions and the union method. No stable `gdcov 4.8`
  runner was available.
- **Current functional verification (not coverage):** separate runs with
  `/snap/bin/godot-4` version `4.8.stable.mono.official.6b1d9928d` passed
  addon **207/207 gdUnit4 cases** and **2/2 Python cases**, plus root
  integration **23/23 gdUnit4 cases** and **8/8 Python cases**. The combined
  functional total is 230 gdUnit4 cases across 35 suites and 10 Python cases.
  The project still targets Godot 4.7.2; these Snap 4.8 results are not a
  coverage run. The current coverage measurement above uses Godot 4.7.2.
- Tests now cover isolated persistence, flat/convex/courtyard-hole buildings,
  renderer-computed collision heights, root car-tree ground collisions, ground
  readiness and drawing logic, deterministic HTTP retries/failures, OSM
  relations and split rings, open/closed water conversion, lane-marking
  conversion/rendering, traffic-light roadside placement, explicit underground
  filtering, tile-download recovery, current headless map paths,
  demo overlay units, location selection/layout, compass and scale/zoom behavior,
  and standalone shader paths.

## Historical measurements — older test inventories

All percentages in this section are retained solely as historical context.
They were measured with older test inventories and Godot 4.7.2 tooling; file
scope changed between runs, so they are not like-for-like targets or the
current 230-test measurement.

- **Historical 212-test local snapshot:** **2553/3565 lines (71.6%)**,
  **554/913 branches (60.7%)**, and **206/281 functions (73.3%)** across the
  then-current 43 first-party files. Addon-only coverage was
  **2390/2648 lines (90.3%)**, **537/693 branches (77.5%)**, and
  **192/205 functions (93.7%)** across 27 files. See
  [`testing/COVERAGE.md`](../../testing/COVERAGE.md) for the retained per-file
  snapshot.
- **Historical post-merge 206-test snapshot:** **2502/3566 lines (70.2%)**,
  **554/913 branches (60.7%)**, and **200/280 functions (71.4%)**. Earlier
  post-merge test run `52399680144` and coverage run `52399680120` passed on
  2026-12-28 (UTC); these are historical CI records, not current 4.8 results.
- **Historical initial baseline:** **1446/2737 lines (52.8%)**,
  **259/678 branches (38.2%)**, and **123/213 functions (57.7%)**.
- **Historical 127-test snapshot:** **1536/2768 lines (55.5%)**,
  **282/690 branches (40.9%)**, and **129/215 functions (60.0%)**.

## Remaining work

- Inspect both future LCOV artifacts independently for regressions and keep
  [`testing/COVERAGE.md`](../../testing/COVERAGE.md) synchronized with both
  current test inventories.
- Add the remaining high-value line/branch tests listed above, especially
  native HTTP integration, renderer-capable drawing/tile checks, and malformed
  TWM payloads.
- Keep historical percentages labeled as historical when adding new measurements;
  do not present the functional 4.8 verification as a coverage run.
