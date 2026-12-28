# Improving line and branch coverage for headless tests

Status: implemented — coverage tooling and CI are active; current results are in
`testing/COVERAGE.md`

## Purpose

The current test-coverage matrix in `testing/COVERAGE.md` records whether a
module has a dedicated suite, partial/indirect coverage, or no dedicated test.
The coverage plugin now measures executed lines, functions and taken branches.
This draft records the local implementation, the measured baseline, and the
remaining work without losing the headless test workflow.

Detailed file and test inventories remain in `testing/COVERAGE.md` and
`testing/TESTS.md`; this draft keeps only the coverage snapshot needed to track
progress.

## Current limitations

- A dedicated suite can exercise only helpers or object state, not the complete
  behavior of a script.
- Headless Godot does not validate visual output, GPU particles, shaders,
  SubViewport capture, or reliable MultiMesh transform readback.
- HTTP tests use an overridden transport. Redirects, response codes, retries and
  cancellation are covered deterministically; native `HTTPRequest` integration
  and chunked transfers remain.
- `game_state.gd` persistence tests use an isolated configurable save path;
  tests must not touch the real `user://savedata.bin` file.
- `tile3d.gd` has direct download-recovery tests plus background and pipeline
  integration. Real renderer children, effective ground textures and malformed
  TWM payloads remain.

## Measurement tooling

The normal command remains useful for regression testing:

```bash
GODOT_BIN=/path/to/godot-4.7.2 testing/run_tests.sh
```

It does not produce line or branch coverage by itself. The repository now
vendors [gdUnit4 Coverage](https://github.com/godot-gdunit-labs/gdUnit4-coverage)
**1.0.1** in `addons/gdunit4_coverage/` and enables it in `project.godot`. The
plugin provides line, function, and branch reports and LCOV export. A matching
`gdcov` runner is required; the runner is a patched Godot build, so setup must
use the plugin's version-matching mechanism rather than replacing the engine
binary blindly. The project uses Godot 4.7.2 and gdUnit4 6.2.3.

With a matching `gdcov` on `PATH`, the coverage command is:

```bash
gdcov --headless --path . -s -d --ignore-error-breaks \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://testing/tests/ \
  -rd res://testing/results --ignoreHeadlessMode -- --gdunit4-coverage
```

The generated LCOV and reports are written under `testing/results/` and are
ignored by Git.

## Workflow

1. **Install and configure coverage**
   - Install gdUnit4 Coverage and run its Coverage Runner setup for Godot 4.7.
   - Track first-party code under `addons/openstreetmap/`,
     `openstreetmap_demos/`, and `tools/`.
   - Exclude gdUnit4, GDScript Linter, other vendored addons, and
     `testing/tests/` from the report.
   - Export LCOV to an ignored location such as `testing/results/coverage.lcov`.

2. **Create a baseline**
   - Run the complete suite with coverage.
   - Record line, function, and branch percentages per file and function.
   - Use the report to prioritize uncovered branches, not to chase a global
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
   - Run coverage in CI on pushes and pull requests.
   - Publish the LCOV report as an artifact and track changes over time.
   - Use thresholds for critical modules rather than relying only on a global
     coverage percentage.

## Suggested test matrix

| Area | Important branch cases |
|---|---|
| HTTP queue | Empty/nonempty queue, start failure, HTTP failure, coalescing, cancellation, late completion, missing/truncated buffer, failed rename |
| OSM conversion | Valid/invalid XML, missing node references, empty geometry, relations, water, parking, sports, roads, and POIs |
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
and the current `map.gd` headless paths are already implemented.

## Definition of done

- A reproducible LCOV baseline exists.
- Critical branches have tests for both outcomes.
- The normal headless suite remains green and uses no external network or real
  user save file.
- CI publishes coverage reports and highlights regressions.
- Visual behavior is checked separately in a renderer-capable environment.

## Implemented locally

- gdUnit4 Coverage 1.0.1 is vendored in `addons/gdunit4_coverage/`, enabled in
  `project.godot`, and configured to export `testing/results/coverage.lcov`.
- A matching `gdcov` 4.7.2 runner was installed outside the repository and its
  SHA256 checksum was verified.
- The current local 212-test run measures **2553/3565 lines (71.6%)**,
  **554/913 branches (60.7%)**, and **206/281 functions (73.3%)** across 43
  first-party files. Addon-only coverage is **2390/2648 lines (90.3%)**,
  **537/693 branches (77.5%)**, and **192/205 functions (93.7%)**. See
  `testing/COVERAGE.md` for the per-file snapshot and uncovered paths.
- The earlier post-merge 206-test run measured **2502/3566 lines (70.2%)**,
  **554/913 branches (60.7%)**, and **200/280 functions (71.4%)**. It is retained
  as historical context rather than as the current result.
- Historical baselines are retained for comparison: the initial run measured
  **1446/2737 lines (52.8%)**, **259/678 branches (38.2%)**, and **123/213
  functions (57.7%)**; the earlier 127-test run measured **1536/2768 lines
  (55.5%)**, **282/690 branches (40.9%)**, and **129/215 functions (60.0%)**.
  Changes in file scope mean these are not like-for-like targets.
- Tests now cover isolated persistence, flat/convex/courtyard-hole buildings,
  renderer-computed collision heights, car tree ground collisions, ground
  readiness and drawing logic, deterministic HTTP retries/failures, OSM
  relations and split rings, tile-download recovery, current headless map paths,
  demo overlay units, location selection/layout, and standalone shader paths.
- `.github/workflows/coverage.yml` downloads and checksum-verifies the matching
  runner, runs the verified headless coverage command, uploads LCOV, and
  generates a Markdown summary. Earlier post-merge test run `52399680144` and
  coverage run `52399680120` both passed on 2026-12-28 (UTC).

## Remaining work

- Inspect future LCOV artifacts for regressions and keep `testing/COVERAGE.md`
  synchronized with the current test inventory.
- Add the remaining high-value line/branch tests listed above, especially native
  HTTP integration, renderer-capable drawing/tile checks, and malformed TWM
  payloads.
