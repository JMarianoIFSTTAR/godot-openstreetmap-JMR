# Demos

Main scene: `res://openstreetmap_demos/menu.tscn` — a `CenterContainer` with
visible `simple` and `car` buttons that call `change_scene_to_file(path)`, plus
`Quit`. The `third_person` button is hidden and disabled; its scene remains
available for direct launches at `res://openstreetmap_demos/third_person/test.tscn`.

## Shared building blocks

### Building materials

`third_person` keeps the untextured wall and roof materials from
`openstreetmap_demos/materials/`. The aligned `car` and `simple` demos share
`car/buildings.tscn`, whose local subresources use the measured OSM colours
`#D9D0C9` for walls and `#C3B5AA` for roofs. Both house and large-building
surfaces use these materials; geometry and roof shape remain shared.

### Shared sky

All three demos use `openstreetmap_demos/materials/demo_sky.tres`, the blue
procedural sky formerly configured in the `car` scene. Ambient lighting and
other environment settings remain demo-specific.

### Shared visual map

`car` and `simple` use the same 20 ordered visual `map_objects` and the `car`
splatmap ground. Roads are drawn explicitly rather than painted into that
splatmap. Both `Map` nodes enable `osm_palette`; the car-local
`openstreetmap_demos/shaders/osm_ground.gdshader` displays the measured OSM
colours directly without scene lighting; roads and road sides are also
unshaded, while buildings and objects remain lit for 3D depth. `third_person`
and the addon defaults do not enable this palette. `car` alone adds the physics `collider`;
`simple` retains its `Ground` `Area3D` for click input.

### `demo_interface.tscn`

A `CanvasLayer` overlay shown in every demo:

- a **profiler label** updated every physics frame: `FPS | ms/frame | draw
  calls | nodes | static MiB`. `TIME_PROCESS` is converted from seconds to
  milliseconds and `MEMORY_STATIC` from bytes to MiB; the other values come from
  `TIME_FPS`, `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, and `OBJECT_NODE_COUNT`;
- **back-to-menu** and **restart** buttons;
- a **Simple demo / Vehicle demo** switch button, configured only in those two
  scenes and hidden in `third_person`;
- a camera-linked **compass** in the top-right corner;
- a **camera zoom and scale indicator** directly below the compass.

#### Camera zoom and scale indicator

`scale_indicator.tscn` is a 160×48 px overlay placed 4 px below the compass.
It reads the active camera every frame. The simple demo rig joins the
`map_zoom_provider` group and exposes `get_zoom()` with values in `[1, 10]`,
starting at `10` and changed by the mouse wheel; the label shows that value
with two decimals. Only a grouped camera ancestor with this method satisfies
the contract. The car and third-person follow cameras do not join the group,
so they show `Camera zoom: N/A` rather than a stale or unrelated value.

The scale calculation intersects two camera rays, 32 px apart, with the ground
plane at `y = 0`. It samples the viewport center first, then 65% and 80% of the
viewport height if the center rays miss the ground. A rounded 1/2/5 × 10^n
distance is chosen to fit within a 96 px target bar and is labeled in metres or
kilometres. If no sampled ray hits the ground, the indicator shows `Scale: N/A`.

The calculation uses the project's world-unit-as-metre convention at the first
valid reference point. It is a local approximation: perspective projection and
Web Mercator do not have a uniform scale across the view, and no latitude
correction or survey-grade accuracy is claimed. The indicator and all its
children ignore mouse input. Headless tests cover formatting, ground math,
zoom changes, live tilt and viewport-resize updates, provider-group and
follow-camera fallback, and layout at 1280×720, 800×600, and 640×360; Vulkan
captures provide an additional renderer-capable visual check.

#### Demo switch

`demo_switch.gd` implements a direct **Simple ↔ Vehicle** scene change with an
in-memory handoff. On the first visit to a mode, the target starts at the
source location, exact map center, and viewpoint with its own default camera or
vehicle settings. Later switches restore that mode's own saved state, so a
Simple → Vehicle → Simple round trip also restores the original Simple camera.

The handoff preserves the picker selection and coordinates, `Map.reference_position`
and exact `center_offset`, the Simple rig position/target/motion/zoom/rotations,
and the car transform, velocities, steering, engine/brake values and
FollowCamera offset/basis. Physics resumes after restoration, and the car's
wrong-way timer is reset. Mouse-drag state is not carried over.

The state is retained only in memory under `Demo/Switch`; `game_state` excludes
all `Demo/*` keys from disk reads and writes. **Back to menu** and **Restart**
clear it. Ground-texture generation is cancelled when a map leaves the scene
tree, preventing callbacks into a freed demo during a switch.

Root `test_demo_ui.gd` covers first visits, exact round trips, and the
invalid-state fallback. `testing/smoke/demo_switch_smoke.gd` exercises real
button signals, `SceneTree.change_scene_to_file()`, **Restart**, and **Back to
menu** with isolated offline fixtures. The root runner also fails on Godot
error or warning lines in the smoke log.

### `locations.tscn` (location picker)

A `GridContainer` with two `OptionButton`s (**Country**, **City**) and two
`LineEdit`s displaying **Latitude** / **Longitude**. In every demo it is hosted
under the `UserInterface` `CanvasLayer`, anchored to the bottom-left with 16 px
margins. The project uses `canvas_items` stretch with `expand` aspect so the UI
scales while the logical viewport grows to fit different window aspects. The
latitude/longitude labels and fields share an opaque dark `StyleBoxFlat` with
4 px corners, matching the dropdowns and keeping the text readable over map
imagery.

#### Headless layout verification

Godot 4.7.2 headless measurements on 2026-12-28 produced these logical rectangles
(position followed by size):

| Window | Logical viewport | Selector | Main menu |
|---|---|---|---|
| 1280×720 | 1280×720 | `(16, 560)` — 460×144 | 1280×720 |
| 640×360 | 1280×720 | `(16, 560)` — 460×144 | 1280×720 |
| 800×600 | 1280×960 | `(16, 800)` — 460×144 | 1280×960 |

The selector remains inside the logical viewport and the menu fills it at all
three sizes. Separate Vulkan captures on 2026-12-29 at 1280×720 and 640×360
confirmed the opaque text backgrounds and the unchanged 460×144 selector size;
these supplement the headless measurements.

`locations.gd`:

1. reads `res://openstreetmap_demos/cities.json` at startup;
2. fills the Country list and selects the default **France / Valenciennes**
   (falling back to the first entry if those names are absent);
3. on `Country.item_selected` → `select_country(i)` refills the City list and
   selects its first city;
4. on `City.item_selected` → `select_city(i)` shows lat/lon and emits
   `new_location(lat, lon)` (also emitted once at startup for the default city).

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

Scene contents: `Camera`, `WorldEnvironment`, `Map` (with the same 20 visual
`map_objects` as `car`), a `DirectionalLight`, and `UserInterface` with
`Locations` nested below it.

Controls: mouse click to move, mouse wheel to zoom within `[1, 10]`, mouse
drag to rotate, and arrow keys to pan. `Locations` → `new_location` →
`teleport` on the root.

## Vehicle demo — `car/test.tscn` (works)

`VehicleBody3D` (`vehicle.gd`):

- drive: `ui_left`/`ui_right` steer (`STEER_LIMIT = 0.6`, about 34°), `ui_up`/`ui_down`
  engine force (`max_engine_force`, 1500 N in `car_base.tscn`),
  `ui_select` brake (+ back-lights). Steering is still reduced at speed; with the
  2.76 m wheelbase, the low-speed theoretical turning radius is about 4.03 m;
- `map.set_center(position)` each physics frame — the map follows the car;
- explicit `oneway=yes`/`-1` road data is checked in tile-local coordinates.
  Double-sens roads, unsupported direction tags, standalone cycleways, speeds
  below 0.5 m/s, and off-road driving remain unconstrained. At an intersection,
  any nearby segment allowing the current movement suppresses the alert;
- a `WrongWayWarning` label appears after 0.25 s of wrong-way movement. After
  0.75 s, an automatic brake grows by 40 per second up to 80, engine force is
  cut while that brake is active, and the back-lights illuminate. The user
  brake remains available and the larger of the two brake values is applied.
  The timer and brake decay twice as fast when the violation ends;
- `teleport(lat, lon)` resets the car to the origin and clears the wrong-way
  timer, brake, and label (positions/paths
  handled by the scene's `teleport` + the picker signal wiring).

This is a first-version alert and progressive-braking aid, not lane keeping or
a hard guarantee against wrong-way driving. Only explicit `oneway=yes`, `no`,
and `-1` tags are interpreted; reversible, time-conditional, lane-specific,
and implicit directions remain double-sens. The check uses nearby road ribbons,
not a complete routable lane graph.

The scene also mounts a `collider` tile renderer. The car body and wheels use
the Godot 4 `VehicleBody3D`/`VehicleWheel3D` properties and a `PhysicsMaterial`;
the splatmap ground renders through the `ShaderMaterial` in `car/ground.tscn`
and the demo-local `osm_ground.gdshader`.

## Third-person demo — `third_person/test.tscn` (works)

This demo is disabled in the main menu but remains functional when its scene is
launched directly.

`CharacterBody3D` (`player.gd`):

- run speed `10.0`, gamepad axes + WASD (`ui_*`), jump on `jump` action;
- `map.set_center(position)` each physics frame;
- `teleport(lat, lon)` resets the character to the origin;
- animated model (`Run`/`Idle`), collider mounted.

The model's `AnimationPlayer` uses a Godot 4 `AnimationLibrary` with tracks on
`Skeleton3D` bones (six animations: `Die`, `Idle`, `Punch`, `Run`, `Walk`,
`Work`).

## Running a demo graphically

See [Nix and nixGL](nix.md#graphical-applications-editor-and-demos) for the
nixpkgs/nixGL setup, demo launch commands, and validation notes.

## Signal wiring (`new_location`)

| Demo | Connection |
|---|---|
| simple | `UserInterface/Locations.new_location` → root `teleport` |
| car | `UserInterface/Locations.new_location` → `Car.teleport` **and** root `teleport` |
| third_person | `UserInterface/Locations.new_location` → `Player.teleport` **and** root `teleport` |

The car/player `teleport()` stubs reset the actor position; the car also clears
its wrong-way alert and automatic brake. Recentering
the tile grid happens as they move (or through the root script's centered
`map.set_center(0,0)` — note the reference position set by the root keeps the
same world area).
