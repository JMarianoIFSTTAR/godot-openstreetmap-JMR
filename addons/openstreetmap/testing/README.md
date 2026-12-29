# Addon testing

This guide covers the tests owned by the `addons/openstreetmap/` subproject.
They are intended to run in a standalone host project as well as in this
monorepo. The exact case inventory is in [TESTS.md](TESTS.md); demo, host, and
tools integration tests are documented separately in the
[root test guide](../../../testing/README.md) and
[root integration inventory](../../../testing/TESTS.md).

## Host project layout

Install the runtime addon and the test-only framework at these host paths:

```text
<host-project>/
├── project.godot                  # host autoloads and project settings
├── addons/
│   ├── gdUnit4/                   # development dependency, not runtime code
│   └── openstreetmap/
│       ├── ...                    # addon scripts, scenes, and assets
│       └── testing/
│           ├── run_tests.sh
│           ├── tests/             # 31 gdUnit4 suites + Python checks
│           ├── logs/              # generated logs
│           └── results/           # generated gdUnit4 reports
```

`gdUnit4` must be available at `addons/gdUnit4/` (the runner checks for
`addons/gdUnit4/bin/GdUnitCmdTool.gd`). It is a development dependency and is
not required by the addon at runtime. In the monorepo it is vendored at that
same path.

The addon tests do **not** need `openstreetmap_demos/` or the monorepo's
root-level `ca-certificates.crt`. They use addon resources, temporary fixtures,
and an overridden HTTP transport. The host TLS configuration check belongs to
the separate root integration suite.

## Host configuration

Register the autoloads shown in the
[addon user guide](../README.md#2-add-the-host-autoloads) in the host project's
`project.godot`:

```ini
[autoload]

osm="*res://addons/openstreetmap/global/osm.gd"
geometry="*res://addons/openstreetmap/global/geometry.gd"
game_state="*res://addons/openstreetmap/global/game_state.gd"
http="*res://addons/openstreetmap/global/http.gd"
meshes="*res://addons/openstreetmap/global/meshes.gd"
background="*res://addons/openstreetmap/global/background.gd"
```

The guide marks `game_state` as optional for rendering alone; include it for
the complete addon test configuration and persistence checks. Host TLS trust
and renderer configuration remain host responsibilities, as described in that
guide. The bundled project targets **Godot 4.8**.

## Run from the host or monorepo root

Run the addon gdUnit4 suite and its Python checks independently:

```bash
./addons/openstreetmap/testing/run_tests.sh
python3 -m unittest discover -s addons/openstreetmap/testing/tests -p 'test_*.py'
```

The runner defaults `GODOT_BIN` to `/snap/bin/godot-4`. Override it for another
Godot 4 installation or for CI:

```bash
GODOT_BIN=/path/to/godot-4 ./addons/openstreetmap/testing/run_tests.sh
```

The runner performs an import pass and then invokes gdUnit4 with
`-a res://addons/openstreetmap/testing/tests`. Its exit status is the gdUnit4
exit status. The Python discovery command is separate; the shell runner does
not run Python tests.

For a monorepo-wide gdUnit4 run, `./testing/run_tests.sh` invokes this addon
runner and then runs `res://testing/tests`. Python discovery for both
directories remains separate, as shown in the
[root test guide](../../../testing/README.md#run-from-the-repository-root).

## Logs and results

- `addons/openstreetmap/testing/logs/import.log` — import-pass output.
- `addons/openstreetmap/testing/logs/tests.log` — addon gdUnit4 output.
- `addons/openstreetmap/testing/results/` — addon gdUnit4 XML/HTML reports and
  other generated results.

These directories are generated artifacts and are ignored by Git. Always
exclude `testing/logs/` and `testing/results/` from source or runtime packages.

## Verified result

Verified separately with `/snap/bin/godot-4` version
`4.8.stable.mono.official.6b1d9928d`:

| Check | Result |
|---|---:|
| Addon gdUnit4 | **207/207 cases**, 31 suites |
| Addon Python (`test_addon_subproject.py`) | **2/2 cases** |
| Addon total | **209 cases** |

The Snap 4.8 run above contains functional test results for the Godot 4.8
target, not a coverage run. No external network access or graphical renderer
is required by these tests.

Coverage CI runs the addon gdUnit4 path separately with `gdcov-4.8-rc1`
until a stable 4.8 runner is published, and produces `addon-coverage.lcov`;
production coverage excludes both
`addons/openstreetmap/testing/` and `testing/tests/`. See
[testing/COVERAGE.md](../../../testing/COVERAGE.md) for the historical 2026-12-29
`gdcov 4.7.2` measurement, the union with the integration tracefile, historical
LCOV snapshots, and the separate functional verification.
