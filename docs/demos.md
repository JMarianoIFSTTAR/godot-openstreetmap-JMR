# Demos

Main scene: `res://openstreetmap_demos/menu.tscn` — a `CenterContainer` with
three buttons (`simple`, `car`, `third_person`) that call
`change_scene_to_file(path)`.

## Shared building blocks

### Building materials

The `simple`, `car`, and `third_person` demos share the same untextured wall
and roof materials from `openstreetmap_demos/materials/`. The wall material
matches the former `simple` demo; both house and large-building surfaces use
the shared materials, while geometry and roof shape remain demo-specific.

### Shared sky

All three demos use `openstreetmap_demos/materials/demo_sky.tres`, the blue
procedural sky formerly configured in the `car` scene. Ambient lighting and
other environment settings remain demo-specific.

### `demo_interface.tscn`

A `CanvasLayer` overlay shown in every demo:

- a **profiler label** updated every physics frame: `FPS | ms/frame | draw
  calls | nodes | static MiB`. `TIME_PROCESS` is converted from seconds to
  milliseconds and `MEMORY_STATIC` from bytes to MiB; the other values come from
  `TIME_FPS`, `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, and `OBJECT_NODE_COUNT`;
- **back-to-menu** and **restart** buttons;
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

Scene contents: `Camera`, `WorldEnvironment`, `Map` (with 8 `map_objects`),
a `DirectionalLight`, and `UserInterface` with `Locations` nested below it.

Controls: mouse click to move, mouse wheel to zoom within `[1, 10]`, mouse
drag to rotate, and arrow keys to pan. `Locations` → `new_location` →
`teleport` on the root.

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

## Running a demo graphically

See [Nix and nixGL](nix.md#graphical-applications-editor-and-demos) for the
nixpkgs/nixGL setup, demo launch commands, and validation notes.

## Signal wiring (`new_location`)

| Demo | Connection |
|---|---|
| simple | `UserInterface/Locations.new_location` → root `teleport` |
| car | `UserInterface/Locations.new_location` → `Car.teleport` **and** root `teleport` |
| third_person | `UserInterface/Locations.new_location` → `Player.teleport` **and** root `teleport` |

The car/player `teleport()` stubs only reset the actor position; recentering
the tile grid happens as they move (or through the root script's centered
`map.set_center(0,0)` — note the reference position set by the root keeps the
same world area).
