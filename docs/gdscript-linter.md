# GDScript Linter report

- Snapshot: 2026-12-27 (UTC)
- Engine: Godot 4.7.2
- Addon: GDScript Linter 3.3.0

## Reproduction

From the repository root, with Godot 4.7.2 available as `godot` or through
`GODOT_BIN`:

```sh
GODOT_BIN=/path/to/godot-4.7.2 tools/lint_gdscript.sh --json
```

The wrapper runs the addon's `analyze-cli.gd` in headless mode. The JSON report
is preceded by Godot's engine banner.

## Result

| Metric | Value |
|---|---:|
| Files analyzed | 18 |
| Total issues | 425 |
| Critical | 2 |
| Warnings | 37 |
| Info | 386 |
| Exit code | 2 (critical issues found) |

Exit code `2` means that the linter found critical issues; it does not mean
that the linter failed to start.

## Critical findings

| Location | Rule | Details |
|---|---|---|
| `tools/check_roof_holes.gd:50` (`_check`) | `long-function` | 73 lines; critical threshold is 60. |
| `tools/check_roof_holes.gd:50` (`_check`) | `high-complexity` | Complexity 21; maximum is 15. |

## Issues by rule

| Rule | Count |
|---|---:|
| `missing-type-hint` | 248 |
| `magic-number` | 111 |
| `print-statement` | 18 |
| `missing-return-type` | 14 |
| `long-function` | 7 |
| `unused-variable` | 5 |
| `high-complexity` | 4 |
| `unused-parameter` | 4 |
| `deep-nesting` | 3 |
| `naming-function` | 3 |
| `long-line` | 3 |
| `too-many-params` | 2 |
| `commented-code` | 1 |
| `empty-function` | 1 |
| `todo-comment` | 1 |
| **Total** | **425** |

## Scope and interpretation

- The default configuration was used; no project-specific `gdlint.json` was
  present during the run.
- `addons/` is excluded by default. The 18 analyzed files therefore do not
  include `addons/openstreetmap`, `addons/gdUnit4`, or
  `addons/gdscript-linter`.
- These counts are a snapshot. Rerun the command after changing GDScript
  sources to obtain an updated report.
