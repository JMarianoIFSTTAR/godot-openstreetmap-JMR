# Improving line and branch coverage for headless tests

Status: in progress — coverage tooling implemented; latest changes are pending CI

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
- HTTP tests use an overridden transport. They cover queue logic but not native
  `HTTPRequest` integration, redirects, response codes, or chunked transfers.
- `game_state.gd` persistence tests use an isolated configurable save path;
  tests must not touch the real `user://savedata.bin` file.
- `tile3d.gd` still has only indirect integration coverage through the
  background tests.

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

1. Native HTTP integration and remaining HTTP edge cases.
2. `draw_ground.gd` drawing branches and the `tile3d.gd` tile pipeline.
3. Complete OSM XML fixtures and the remaining `map.gd` pipeline.
4. Renderer-capable tests for MultiMesh, ground textures, shaders, and drawing.
5. Smoke tests for demo entry points and conversion/diagnostic tools.

Isolated persistence tests for `game_state.gd` are already implemented.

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
- The initial LCOV baseline was **1446/2737 lines (52.8%)**, **259/678 branches
  (38.2%)**, and **123/213 functions (57.7%)**.
- The earlier 127-test run measures **1536/2768 lines (55.5%)**,
  **282/690 branches (40.9%)**, and **129/215 functions (60.0%)**. Both standard
  and coverage runs pass with exit code 0.
- New tests cover isolated persistence, flat/convex buildings, renderer-computed
  collision heights, car tree ground collisions, ground readiness, deterministic
  HTTP queue behavior, and OSM conversion error paths.
- `.github/workflows/coverage.yml` downloads and checksum-verifies the matching
  runner, runs the verified headless coverage command, uploads LCOV, and
  generates a Markdown summary. The workflow passed in GitHub Actions for commit
  `600974c`; subsequent changes are validated locally until they are pushed.

## Remaining work

- Run the coverage workflow for the latest changes and inspect the uploaded report.
- Add the remaining high-value line/branch tests listed above, especially
  native HTTP integration, `draw_ground.gd`, and `tile3d.gd`.
