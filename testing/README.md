# testing/

Headless test workflows for the godot-openstreetmap monorepo. There are two
gdUnit4 test paths, two Python discovery roots, and one separate SceneTree
smoke script; they are related but are not one undifferentiated suite.

## Suites and ownership

| Suite | Source path | Current inventory | Runner / output |
|---|---|---:|---|
| Addon gdUnit4 | `addons/openstreetmap/testing/tests/` | 31 suites, 207 cases | `addons/openstreetmap/testing/run_tests.sh`; `addons/openstreetmap/testing/{logs,results}/` |
| Root demo/host/tools integration gdUnit4 | `testing/tests/` | 4 suites, 28 cases | root runner below; `testing/{logs,results}/` |
| Addon Python | `addons/openstreetmap/testing/tests/test_addon_subproject.py` | 2 cases | separate `unittest` discovery |
| Root Python | `testing/tests/test_purge_cache.py`, `testing/tests/test_shader_organization.py` | 6 + 2 = 8 cases | separate `unittest` discovery |
| Demo-switch SceneTree smoke | `testing/smoke/demo_switch_smoke.gd` | 1 separate script | root runner below; `testing/logs/demo-switch-smoke.log` |

The combined total is **235 gdUnit4 cases across 35 suites** and **10 Python
cases**, plus **1 separate SceneTree smoke script** (not a gdUnit4 case). See the [addon test guide](../addons/openstreetmap/testing/README.md)
and [addon inventory](../addons/openstreetmap/testing/TESTS.md), or the
[root integration inventory](TESTS.md), for exact test names. The static and
historical coverage matrix is in [COVERAGE.md](COVERAGE.md).

`test_pipeline_integration.gd` is addon-owned despite its name. The former
car collision and oneway cases are root `testing/tests/test_demo_objects.gd`; the host
CA configuration case is root `testing/tests/test_host_tls.gd`.

## Requirements and verified version

The project targets **Godot 4.8**. gdUnit4 is a development dependency
at `addons/gdUnit4/`; the addon guide lists the host autoloads needed by a
standalone installation.

The runners default `GODOT_BIN` to `/snap/bin/godot-4`. CI and local callers
can override that variable. The current functional verification used
`/snap/bin/godot-4` version `4.8.stable.mono.official.6b1d9928d` and ran each
suite separately:

| Check | Verified result |
|---|---:|
| Addon gdUnit4 | **207/207** |
| Root integration gdUnit4 | **28/28** |
| Addon Python | **2/2** |
| Root Python | **8/8** |
| Demo-switch SceneTree smoke | **passed**, `failures=0` |
| Combined | **235 gdUnit4 cases / 35 suites; 10 Python cases** |

These are functional test results for the Godot 4.8 target, not new coverage
percentages.

## Run from the repository root

### Combined root runner

```bash
./testing/run_tests.sh
```

The root runner first invokes `addons/openstreetmap/testing/run_tests.sh` for
`res://addons/openstreetmap/testing/tests`, then runs `res://testing/tests` and
`res://testing/smoke/demo_switch_smoke.gd`. It returns non-zero if either
gdUnit4 suite or the smoke fails. The smoke log is also scanned for `SCRIPT
ERROR`, `ERROR:`, and `WARNING:` because Godot can exit 0 after a script error.
The runner does not discover Python tests.

To select another binary:

```bash
GODOT_BIN=/path/to/godot-4 ./testing/run_tests.sh
```

### Separate gdUnit4 runs

Run only the addon suite with its own runner:

```bash
./addons/openstreetmap/testing/run_tests.sh
```

Run only the root integration suite by invoking gdUnit4 directly (the import
pass builds the script class cache first):

```bash
GODOT_BIN="${GODOT_BIN:-/snap/bin/godot-4}"
"$GODOT_BIN" --headless --import --path .
"$GODOT_BIN" --headless --path . \
  -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://testing/tests \
  -rd res://testing/results \
  -c --ignoreHeadlessMode
```

The addon runner writes `addons/openstreetmap/testing/logs/tests.log` and
reports under `addons/openstreetmap/testing/results/`. Root integration output
belongs in `testing/logs/` and `testing/results/`; the combined runner tees the
root gdUnit4 output to `testing/logs/tests.log`.

### Python discovery

Run both Python suites independently from the repository root:

```bash
python3 -m unittest discover -s addons/openstreetmap/testing/tests -p 'test_*.py'
python3 -m unittest discover -s testing/tests -p 'test_*.py'
```

The first command discovers the addon's 2 cases; the second discovers the
root's 8 cases. Run both commands for the combined 10-case Python check.

For Nix/nixGL setup, see [Nix and nixGL](../docs/nix.md#headless-tests).

## Coverage commands and artifacts

Coverage uses the vendored **gdUnit4 Coverage 1.0.1** plugin and a matching
`gdcov` runner; do not substitute an arbitrary Godot binary. The project
coverage configuration exports to `res://testing/results/coverage.lcov` and
excludes both `res://addons/openstreetmap/testing/` and `res://testing/tests/`
from production coverage.

CI runs the two gdUnit4 paths separately. With `gdcov` on `PATH`, the commands
are:

```bash
mkdir -p testing/results addons/openstreetmap/testing/results

# Addon suite
gdcov --headless --path . -s -d --ignore-error-breaks \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://addons/openstreetmap/testing/tests/ \
  -rd res://addons/openstreetmap/testing/results \
  --ignoreHeadlessMode -- --gdunit4-coverage
cp testing/results/coverage.lcov addon-coverage.lcov
rm testing/results/coverage.lcov

# Root demo/host/tools integration suite
gdcov --headless --path . -s -d --ignore-error-breaks \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://testing/tests/ \
  -rd res://testing/results \
  --ignoreHeadlessMode -- --gdunit4-coverage
cp testing/results/coverage.lcov integration-coverage.lcov
```

CI uploads the separate **`addon-coverage.lcov`** and
**`integration-coverage.lcov`** artifacts and generates a report for each. The
test workflow uses Godot 4.8 stable. Coverage CI currently uses
`gdcov-4.8-rc1` because no stable 4.8 runner is published; its reports must be
identified as RC results.
[COVERAGE.md](COVERAGE.md) records the historical 2026-12-29 measurement with
`gdcov 4.7.2`: 207 addon cases, 23 integration cases, and the union of both
tracefiles. It predates the current 28-case integration inventory; older
212-test tables also remain explicitly historical. The Snap
4.8 results above are functional verification only, not a coverage run.
Implementation notes are in
[`docs/drafts/line-branch-coverage.md`](../docs/drafts/line-branch-coverage.md).

## Conventions

- Addon test files live in `addons/openstreetmap/testing/tests/`; root
  integration files live in `testing/tests/`. Both use `test_*` naming.
- Generated logs and results under either `testing/` directory are ignored by
  Git and must not be included in publications.
- File-based tests use temporary fixtures and HTTP tests use fake transports;
  the suites do not require external network access or a graphical renderer.
