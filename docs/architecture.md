# Architecture

## Project layout

```
project.godot                Godot 4 project; main scene = menu.tscn;
                             6 autoloads (osm, geometry, meshes, http, game_state, background)
addons/openstreetmap/        Autonomous addon subproject; own README + LICENSE;
                             separate-publication candidate
  global/                    Autoload scripts (singletons, see below)
  scripts/                   map.gd (tile grid), tile3d.gd (per-tile lifecycle),
                             render_ground.gd (ground texture painting)
  map.tscn / tile3d.tscn     The two reusable scene templates
  buildings / roads_poly / railways_poly / platforms_poly / catenary_masts / zones_poly / ground / objects / multi_mesh /
  details / collider / draw_ground        Per-tile renderer nodes (.gd + .tscn)
  shaders/                   Addon particle and ground shaders
  materials/ textures/ objects/           Shared assets (materials, textures,
                             tree/street-lamp/fountain scenes, download sprites)
  tools/                     Debug scenes: polygon_clamp_test, skeleton_test,
                             map2polygons
openstreetmap_demos/         Demo consumer: menu.tscn, locations.tscn, cities.json,
                             demo_interface.tscn, and simple/ car/ third_person/
  shaders/                   Demo-specific ground and building shaders
ca-certificates.crt          Shipped TLS bundle for HTTPS downloads
LICENSE                      MIT, © 2017 Rodolphe Suescun
```

The addon is the primary subproject and has its own README and LICENSE for
separate distribution. All runtime resources it references live below
`res://addons/openstreetmap/`; the demos consume those resources rather than
supplying hidden dependencies. The host `project.godot` provides explicit
installation configuration (autoloads and TLS trust), not demo resource paths.
See [the subproject guide](addon-subproject.md) for the distribution boundary.

The [tile cache and TLS certificate renewal procedure](../README.md#tile-cache-and-tls-certificates)
is documented in the main README.

## Host autoloads (`project.godot`)

| Autoload | Script | Role |
|---|---|---|
| `osm` | `global/osm.gd` | OSM XML → `.twm` conversion (`gen_twm`), tile math (`pos2tile`, `tile2pos`), format constants (`ZOOM`, `TILE_SIZE`, `TWM_ID`, `TWM_VERSION`). |
| `geometry` | `global/geometry.gd` | Polygon utilities: `fix_polygon`, `polygon_is_convex`, `polygon_has_problems`, `polygon_area`, `reverse_polygon`, `clamp_polygon`, `create_straight_skeleton` (roofs). |
| `meshes` | `global/meshes.gd` | ArrayMesh builders used by the renderers: `BaseMesh`, `Polygons`, `Walls`, `Roofs`, `ConvexRoofs`… |
| `http` | `global/http.gd` | Serial HTTP download queue (`download`, `cancel`, `process_queue`). |
| `game_state` | `global/game_state.gd` | In-memory dictionary with explicit `write()`/`read()`/`reset()` persistence to `user://savedata.bin`; `set_var()` does not write automatically, and transient `Demo/*` keys are excluded from disk reads/writes. |
| `background` | `global/background.gd` | Runs pure callables on one worker thread and defers completion callbacks to the main thread. Used for TWM conversion. |

`factory.gd` is not registered and is not referenced at runtime; it is an
object pool. `background.gd` is registered and called by `tile3d.gd` when a
missing or stale TWM must be converted.

## Anatomy of a demo scene

Every demo scene follows the same skeleton:

```
Node3D                     scene script (simple/test.gd or equivalent)
├── Camera                 camera rig
├── WorldEnvironment
├── Map                    instance of addons/openstreetmap/map.tscn
│   ├── GroundTextureGenerator   SubViewport 1024×1024 (offscreen)
│   │   └── DrawGround           Node2D painter (draw_ground.gd)
│   └── tile_3d_<x>_<y>          instances of tile3d.tscn, one per visible tile
│       ├── State                compact billboards: Downloading/Converting/Loading/Waiting
│       └── <renderers>          instances of the map_objects list (buildings,
│                                ground, roads, water, grass, objects, collider…)
├── DirectionalLight
└── UserInterface           demo_interface.tscn: CanvasLayer with FPS + buttons
    └── Locations           locations.tscn: bottom-left country/city picker + lat/lon display
```

The addon's own `map.tscn` contains the `Map` node (script `map.gd`), the
`GroundTextureGenerator` sub-viewport, and a `DownloadNotification` CanvasLayer
for terminal tile-download errors. Everything that renders a tile is provided
**by the demo** through the `map_objects` export.

## Data flow (one tile)

```
tile needed (map.gd: set_center)
  │
  ▼
tile3d.gd: set_tile(x, y)
  │  local position := (x,y) − reference_position × TILE_SIZE
  ▼
twm cache hit ?  ──yes──▶  load_twm() → render
  │ no
osm cache hit ?  ──yes──▶  background.run(osm.gen_twm) → deferred finish_update() → load_twm()
  │ no
http.download(url)  ──▶  api.openstreetmap.org/api/0.6/map?bbox=…
  │                         (bounded retries for transient failures)
  ▼
OSM XML saved → finish_download() → validate (osm.is_valid)
  │                                      │
  │                                      ├─valid──▶ background conversion → load_twm()
  │                                      │
  └─terminal failure ─▶ valid cache? ─yes─▶ load cached TWM/OSM
                         │ no
                         └───────▶ Error indicator + map notification
```

The `.twm` binary holds all geometry for one tile; the renderer children
(`map_objects`) consume it through `update_data(data)` and build their meshes.
Procedural ground texture is generated afterwards by the sub-viewport and
broadcast via `set_ground_texture(texture)`. Headless runs use a transparent 1×1
fallback instead of native viewport image readback; renderer-capable pixel
readback remains a separate visual test gap.

Details: [`data-pipeline.md`](data-pipeline.md), [`twm-format.md`](twm-format.md),
[`rendering.md`](rendering.md).
