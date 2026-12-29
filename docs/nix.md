# Nix and nixGL

This document centralizes the Nix-specific setup for the project's Godot
4.7.2 target. Unless noted otherwise, run the commands from the repository
root.

## Headless tests

Use the Godot package from `nixpkgs` when Godot is not installed system-wide:

```bash
nix shell nixpkgs#godot --command bash -c 'GODOT_BIN=godot ./testing/run_tests.sh'
```

The root `testing/run_tests.sh` runner runs **both gdUnit4 suites**: first
`res://addons/openstreetmap/testing/tests`, then `res://testing/tests`. It
accepts a direct Godot binary through `GODOT_BIN` (default
`/snap/bin/godot-4`, overridable by CI). Python tests are separate discovery
commands:

```bash
python3 -m unittest discover -s addons/openstreetmap/testing/tests -p 'test_*.py'
python3 -m unittest discover -s testing/tests -p 'test_*.py'
```

See the [root test guide](../testing/README.md) and
[addon test guide](../addons/openstreetmap/testing/README.md) for separate
runners, inventories, and output paths.

## Graphical applications: editor and demos

The Godot build from `nixpkgs` bundles its own Mesa/EGL stack. On machines
where that stack does not match the host GPU drivers, the editor or a demo can
crash at startup with `fbc is null`, `EGL_EXT_platform_base not found`, or
signal 11 in `EGLManager::initialize`.

Use **nixGL** to bridge the nixpkgs Godot binary to the host graphics stack.

### Editor

```bash
GODOT_BIN="$(nix shell nixpkgs#godot --command which godot)"
nix run --impure github:guibou/nixGL#nixGLIntel -- "$GODOT_BIN" -e --path .
```

### Demo

```bash
GODOT_BIN="$(nix shell nixpkgs#godot --command which godot)"
nix run --impure github:guibou/nixGL#nixGLIntel -- \
	"$GODOT_BIN" --path . res://openstreetmap_demos/car/test.tscn
```

Choose the `nixGL*` wrapper that matches your GPU: for example,
`nixGLIntel` on an Intel UHD 630, `nixGLNvidia`, or `nixGLDefault`. The
`--impure` flag is required because the nixGL flake wraps binaries with impure
store paths.

`--path .` alone runs the main scene (`menu.tscn`). Append a scene path to boot
a demo directly, using one of:

```text
res://openstreetmap_demos/simple/test.tscn
res://openstreetmap_demos/car/test.tscn
res://openstreetmap_demos/third_person/test.tscn
```

The first view of an area downloads OSM tiles over the network. Once cached
under `user://tiles3d/`, later runs are offline and instant. Demo output goes
to stdout; redirect it to a log file to inspect load times and warnings, for
example `> /tmp/godot_live_car.log 2>&1`. Closing the window exits cleanly with
code 0.

## Validated configurations

- The editor workflow was tested with `nixGLIntel` on an Intel UHD 630.
- On 2026-12-27, `nixpkgs#godot` 4.7.2 with `nixGLIntel` was validated on an
  Intel UHD 630. The `car`, `simple`, and `third_person` demos booted to Vulkan
  1.4.305 (Forward+) and loaded the nine Valenciennes tiles from the local
  cache without script or shader errors.
- The historical T16 test entry records a 27/27 gdUnit4 run with the Nix binary
  `4.7.2.stable.nixpkgs.ed1daf0bf`.
- On 2026-12-29, Snap `4.8.stable.mono.official.6b1d9928d` rendered the scale
  indicator at 1280×720 with Vulkan 1.4.329 (Forward+) on an NVIDIA GeForce GTX
  1650. Captures covered simple zoom 10 (`100 m`), zoom 5 (`50 m`), and
  third-person follow (`Camera zoom: N/A`, `2.0 m`); the 160×48 indicator stayed
  4 px below the compass without overlap. The capture log and PNGs are local
  ignored artifacts under `testing/logs/issue79-capture.log` and
  `testing/results/issue79-scale-*.png`.

## Host Nix Mesa/EGL for diagnostic tools

On the host Nix setup that lacks system-wide GL/EGL, the diagnostic tools may
require the host Mesa library path and the associated `-M`/`LD_LIBRARY_PATH`
settings. The tools documentation used this environment-specific placeholder:

```sh
M=/nix/store/<...>-mesa-26.3.2/lib
```

Replace the placeholder with the path from your own Nix environment. These
settings are only needed for that host setup; on a normal desktop installation,
plain `godot` works.
