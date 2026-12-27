# Demos

Main scene: `res://openstreetmap_demos/menu.tscn` — a `CenterContainer` with
three buttons (`simple`, `car`, `third_person`) that call
`change_scene_to_file(path)`.

## Shared building blocks

### `demo_interface.tscn`

A `CanvasLayer` overlay shown in every demo:

- a **profiler label** updated every physics frame: `FPS | ms/frame | draw
  calls | nodes | static MB` (`Performance.TIME_FPS`, `TIME_PROCESS`,
  `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, `OBJECT_NODE_COUNT`, `MEMORY_STATIC`);
- a **back-to-menu** button (`_on_BackToMenu_pressed` → `menu.tscn`).

### `locations.tscn` (location picker)

A `GridContainer` with two `OptionButton`s (**Country**, **City**) and two
`LineEdit`s displaying **Latitude** / **Longitude**.

`locations.gd`:

1. reads `res://openstreetmap_demos/cities.json` at startup;
2. fills the Country list, then the City list for `cities[0]`;
3. on `Country.item_selected` → `select_country(i)` refills the City list;
4. on `City.item_selected` → `select_city(i)` shows lat/lon and emits
   `new_location(lat, lon)` (also emitted once at startup for the first city).

The Lat/Lon fields are **display-only**: only the Country/City dropdowns emit
`new_location`. The demo scene connects that signal to the actor/teleport.

`cities.json` format (single line JSON array):

```json
[ { "country": "France", "cities": [
    { "city": "Paris", "lat": 48.8, "lon": 2.3333333333333335 },
    { "city": "Valenciennes", "lat": 50.3579317, "lon": 3.5234846 }
] } ]
```

## Simple demo — `simple/test.tscn` (works)

Scene root script `simple/test.gd` (script also drives the other two demos'
root node):

- `_ready()` → `teleport(lat, lon)` — default start **Valenciennes**
  (50.3579317, 3.5234846); sets `map.reference_position` and centers the map;
- click on the `Ground` area (left button, < 200 ms press) → camera moves to
  the click point and `map.set_center(...)` scrolls the tiles;
- `Ground` is an `Area3D`, not a physics body (no collision).

Scene contents: `Camera`, `WorldEnvironment`, `Map` (with 8 `map_objects`),
a `DirectionalLight`, `UserInterface`, `Locations`.

Controls: mouse click to move. `Locations` → `new_location` → `teleport` on
the root.

## Vehicle demo — `car/test.tscn` (works)

`VehicleBody3D` (`vehicle.gd`):

- drive: `ui_left`/`ui_right` steer (`STEER_LIMIT = 0.4`), `ui_up`/`ui_down`
  engine force (`max_engine_force`, 1500 N in `car_base.tscn`),
  `ui_select` brake (+ back-lights);
- `map.set_center(position)` each physics frame — the map follows the car;
- `teleport(lat, lon)` only resets the car to the origin (positions/paths
  handled by the scene's `teleport` + the picker signal wiring).

The scene also mounts a `collider` tile renderer. The car body and wheels use
the Godot 4 `VehicleBody3D`/`VehicleWheel3D` properties and a `PhysicsMaterial`;
the splatmap ground renders through the inline `ShaderMaterial` on `house.tscn`.

## Third-person demo — `third_person/test.tscn` (works)

`CharacterBody3D` (`player.gd`):

- run speed `10.0`, gamepad axes + WASD (`ui_*`), jump on `jump` action;
- `map.set_center(position)` each physics frame;
- `teleport(lat, lon)` resets the character to the origin;
- animated model (`Run`/`Idle`), collider mounted.

The model's `AnimationPlayer` uses a Godot 4 `AnimationLibrary` with tracks on
`Skeleton3D` bones (six animations: `Die`, `Idle`, `Punch`, `Run`, `Walk`,
`Work`).

## Running a demo under Nix (graphical)

The demos work fine with the Godot build from `nixpkgs`, but that build
bundles its own Mesa/EGL stack, which cannot open a window against the host
GPU drivers (it crashes at startup with `fbc is null` /
`EGL_EXT_platform_base not found`, signal 11 in `EGLManager::initialize`).
Bridge it to the host GL stack with **nixGL** — the same trick documented for
the editor in `testing/README.md`:

```bash
GODOT_BIN="$(nix shell nixpkgs#godot --command which godot)"
nix run --impure github:guibou/nixGL#nixGLIntel -- \
	"$GODOT_BIN" --path . res://openstreetmap_demos/car/test.tscn
```

Notes:

- pick the `nixGL*` wrapper that matches your GPU (`nixGLIntel` on an Intel
  UHD 630, `nixGLNvidia`, `nixGLDefault`, …). `--impure` is required because
  the nixGL flake wraps binaries with impure store paths;
- `--path .` alone runs the main scene (`menu.tscn`); append a scene path to
  boot a demo directly — `res://openstreetmap_demos/{simple,car,third_person}/test.tscn`;
- the first view of an area downloads OSM tiles over the network; once cached
  under `user://tiles3d/` later runs are offline and instant;
- all demo output goes to stdout — redirect to a log file to inspect load
  times and warnings, e.g. `> /tmp/godot_live_car.log 2>&1`; closing the
  window exits cleanly (code 0).

Validated on 2026-12-27 with `nixpkgs#godot` 4.7.2 + `nixGLIntel`: the `car`,
`simple` and `third_person` demos boot to Vulkan 1.4.305 (Forward+) on an
Intel UHD 630 and load the 9 Valenciennes tiles from the local cache with no
script or shader errors.

## Signal wiring (`new_location`)

| Demo | Connection |
|---|---|
| simple | `Locations.new_location` → root `teleport` |
| car | `Locations.new_location` → `Car.teleport` **and** root `teleport` |
| third_person | `Locations.new_location` → `Player.teleport` **and** root `teleport` |

The car/player `teleport()` stubs only reset the actor position; recentering
the tile grid happens as they move (or through the root script's centered
`map.set_center(0,0)` — note the reference position set by the root keeps the
same world area).
