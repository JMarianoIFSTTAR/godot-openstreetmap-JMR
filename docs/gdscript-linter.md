# GDScript Linter report

- Snapshot: 2026-12-28 (UTC)
- Engine: Godot 4.7.2
- Addon: GDScript Linter 3.3.0
- Status: historical report; the current project target is Godot 4.8.
  Reproduction commands below record the original 4.7.2 environment, not
  current validation instructions.

## Reproduction

From the repository root, with Godot 4.7.2 available as `godot` or through
`GODOT_BIN`:

```sh
# Default project scan; addons/ is excluded.
GODOT_BIN=/path/to/godot-4.7.2 tools/lint_gdscript.sh --json

# Explicit OpenStreetMap addon scan.
GODOT_BIN=/path/to/godot-4.7.2 tools/lint_gdscript.sh --json res://addons/openstreetmap/
```

The wrapper runs the addon's `analyze-cli.gd` in headless mode. The JSON report
is preceded by Godot's engine banner.

## Issue #44 disposition — latest scoped rerun

Command:

```sh
GODOT_BIN=/path/to/godot-4.7.2 tools/lint_gdscript.sh --json res://addons/openstreetmap/
```

Latest result after the `map.gd` coverage change: **27 files, 4238 lines,
306 issues: 14 critical, 58 warnings, and 234 info**. Exit code `2` reports the
remaining critical findings; the linter ran successfully. The changes introduce
no additional critical findings. Extracting `_cancel_downloads()` kept
`set_center()` at its historical complexity of 14. The earlier P2 refactor
reduced the critical count from 15 to 14; `draw_ground.gd:_draw` no longer has a critical complexity finding
after its area layers and road geometry were extracted into focused helpers. Its
four tests cover degenerate roads, unchanged normal road geometry, and every
area/sport-surface layer.

### Disposition of the 14 remaining critical findings

| Finding | Assessment | Evidence and rationale |
|---|---|---|
| `global/meshes.gd:101` — `Walls.add`, 77 lines | Accepted | Cohesive wall-strip generation with UV/normal handling; dedicated wall tests are in `test_meshes.gd`. Split only with a behavior-preserving geometry refactor. |
| `global/osm.gd:1` — 787 lines | Accepted | Projection, XML conversion, and TWM serialization currently share one module. Conversion and end-to-end pipeline tests cover it; classification/serialization extraction remains future work. |
| `global/osm.gd:139` — `is_valid` length 649 and complexity 165 | False positive | Manual inspection shows `is_valid` is approximately 16 lines, ending before `gen_twm`. The linter attributes following static functions to it. |
| `global/geometry.gd:1` — 450 lines | Accepted | Cohesive polygon, triangulation, and skeleton algorithms with dedicated geometry tests; file length alone does not establish a runtime defect. |
| `global/geometry.gd:109` — `triangulate_polygon` length 115 and complexity 21 | False positive | The ear-clipping function is approximately 36 lines; subsequent static functions are included incorrectly in the metric. |
| `global/geometry.gd:238` — inner `PointList.remove` length 213 and complexity 54 | False positive | The inner-class method is approximately 13 lines and only handles singleton/unlink cases. The metric spans unrelated outer-scope functions. |
| `roads_poly.gd:58` — `update_data` complexity 17 | Accepted | Slightly above the threshold; ribbon and offset calculations are already helpers and eight dedicated tests cover normal, cycleway, aisle, and class-scaled paths. |
| `buildings.gd:41` — `update_data`, 79 lines | Accepted | Wall/roof selection is cohesive and mesh builders are separate. Dedicated building tests and the end-to-end pipeline cover flat roofs and renderer integration. |
| `scripts/tile3d.gd:1` — 390 lines | Accepted | Tile lifecycle, download recovery, and TWM loading remain in one scene script. A reader-module extraction is possible but is not required to correct a demonstrated defect. |
| `scripts/tile3d.gd:198` — `load_twm` length 159 and complexity 29 | Accepted | Sequential binary-section reading mirrors `docs/twm-format.md`. Background, download-recovery, and full conversion/rendering integration tests cover it; section-reader extraction remains future work. |

“Accepted” means the finding is explicitly acknowledged with current test
coverage, not that the code is ideal. False positives were checked against the
actual function boundaries rather than discarded from the report.

## Previous snapshot

### Default project scan

| Metric | Value |
|---|---:|
| Files analyzed | 45 |
| Total issues | 923 |
| Critical | 0 |
| Warnings | 64 |
| Info | 859 |
| Exit code | 1 (warnings found) |

### OpenStreetMap addon scan

| Metric | Value |
|---|---:|
| Files analyzed | 24 |
| Total issues | 247 |
| Critical | 12 |
| Warnings | 49 |
| Info | 186 |
| Exit code | 2 (critical issues found) |

Exit code `1` means that warnings were found; exit code `2` means that critical
issues were found. Neither code means that the linter failed to start.

## Historical critical findings

### Default project scan

No critical findings were reported in this scan.

### OpenStreetMap addon scan

| Location | Rule | Details |
|---|---|---|
| `addons/openstreetmap/buildings.gd:36` (`update_data`) | `long-function` | 63 lines; critical threshold is 60. |
| `addons/openstreetmap/draw_ground.gd:26` (`_draw`) | `long-function` | 68 lines; critical threshold is 60. |
| `addons/openstreetmap/draw_ground.gd:26` (`_draw`) | `high-complexity` | Complexity 21; maximum is 15. |
| `addons/openstreetmap/global/geometry.gd:1` | `file-length` | 355 lines; critical threshold is 300. |
| `addons/openstreetmap/global/geometry.gd:143` (`remove`) | `long-function` | 213 lines; critical threshold is 60. |
| `addons/openstreetmap/global/geometry.gd:143` (`remove`) | `high-complexity` | Complexity 54; maximum is 15. |
| `addons/openstreetmap/global/meshes.gd:88` (`add`) | `long-function` | 77 lines; critical threshold is 60. |
| `addons/openstreetmap/global/osm.gd:1` | `file-length` | 420 lines; critical threshold is 300. |
| `addons/openstreetmap/global/osm.gd:49` (`is_valid`) | `long-function` | 372 lines; critical threshold is 60. |
| `addons/openstreetmap/global/osm.gd:49` (`is_valid`) | `high-complexity` | Complexity 102; maximum is 15. |
| `addons/openstreetmap/scripts/tile3d.gd:141` (`load_twm`) | `long-function` | 103 lines; critical threshold is 60. |
| `addons/openstreetmap/scripts/tile3d.gd:141` (`load_twm`) | `high-complexity` | Complexity 19; maximum is 15. |

## Historical issues by rule

### Default project scan

| Rule | Count |
|---|---:|
| `missing-type-hint` | 455 |
| `magic-number` | 364 |
| `print-statement` | 33 |
| `missing-return-type` | 22 |
| `long-function` | 14 |
| `long-line` | 6 |
| `unused-parameter` | 5 |
| `unused-variable` | 4 |
| `naming-function` | 4 |
| `file-length` | 3 |
| `deep-nesting` | 3 |
| `high-complexity` | 3 |
| `too-many-params` | 2 |
| `god-class-functions` | 2 |
| `empty-function` | 1 |
| `commented-code` | 1 |
| `todo-comment` | 1 |
| **Total** | **923** |

### OpenStreetMap addon scan

| Rule | Count |
|---|---:|
| `missing-type-hint` | 0 |
| `magic-number` | 99 |
| `missing-return-type` | 76 |
| `unused-variable` | 17 |
| `long-function` | 12 |
| `too-many-params` | 7 |
| `high-complexity` | 7 |
| `deep-nesting` | 7 |
| `long-line` | 6 |
| `print-statement` | 6 |
| `file-length` | 5 |
| `unused-parameter` | 2 |
| `naming-function` | 1 |
| `commented-code` | 1 |
| `todo-comment` | 1 |
| **Total** | **247** |

## Scope and interpretation

- The default configuration was used; no project-specific `gdlint.json` was
  present during the runs.
- The default scan analyzes 45 files outside `addons/`, including generated
  GDScript probe files currently present in the ignored `testing/logs/`
  directory. It does not include `addons/openstreetmap`, `addons/gdUnit4`, or
  `addons/gdscript-linter`.
- The explicit `res://addons/openstreetmap/` scan analyzes exactly the 24
  first-party addon files and overrides the default addon exclusion.
- Logs: `testing/logs/gdscript-linter-full-after-type-hints.log` and
  `testing/logs/gdscript-linter-openstreetmap-after-type-hints.log`.
- These counts are a snapshot. Rerun both commands after changing GDScript
  sources to obtain an updated report.
