# godot-openstreetmap addon

**Standalone subproject — separate-publication candidate.**

This directory is the primary addon subproject, with its own user guide,
[license](LICENSE), code, scenes, and runtime assets. It is organized to be
copied and published independently of the demo consumer. In the monorepo,
`openstreetmap_demos/` contains optional scenes that demonstrate how to integrate
and use this addon.

The addon downloads OSM data tile by tile, converts it to a local binary cache,
and builds 3D ground, roads, buildings, zones, points of interest, and optional
collision shapes.

## OpenStreetMap reference documentation

The reference documentation for OpenStreetMap data and tags is defined by the
[English-language OpenStreetMap wiki](https://wiki.openstreetmap.org/wiki/Map_Features).
The local guides describe this addon's implementation and coverage; they do not
replace that reference.

## OSM mapping reference registry

[`osm_wiki_references.json`](osm_wiki_references.json) is the canonical local
inventory of supported OSM conversion and rendering rules. Each entry has a
traceability ID, a list of supported rules, and canonical English `Key:` or
`Tag:` wiki references. Scripts point to an entry with a `Wiki registry: ID`
comment; conversion and rendering may share one entry to avoid duplicate drift.
The registry is documentation only and introduces no runtime network request.
Its format, unique IDs/rules, canonical URL format, and source pointers are
checked by `test_addon_subproject.py` in the addon Python suite.

The project is tested with **Godot 4.8**. It is a scene/script addon, not an
editor plugin: there is no `plugin.cfg` to enable in the Godot editor.

## Optional demo consumer

The monorepo includes demo scenes that exercise the addon and show its integration:

1. Open the project with Godot 4.8.
2. Press **F5** to open `openstreetmap_demos/menu.tscn`.
3. Choose **simple**, **car**, or **third_person**.
4. Use the **Locations** panel to choose a country and city. The first visit to
   an area requires an internet connection; subsequent visits can use the local
   cache.
5. Wait for the compact tile icons to disappear. Small camera-facing symbols
   show downloading, conversion, waiting, and loading states while a tile is
   prepared. If a download exhausts its retries, an **Error** indicator and a
   map notification explain whether valid cached data is being used.

The simple demo also supports clicking the ground to move the camera. The car
and third-person demos provide their own movement controls; see the
[demo guide](../../docs/demos.md) for the exact controls and scene wiring.

No editor-plugin activation is needed in the bundled project. Its
`project.godot` already declares the required autoloads.

## Install in another Godot project

### 1. Copy the addon

Copy this directory to:

```text
<your-project>/addons/openstreetmap/
```

Keep that path: the scenes and scripts use `res://addons/openstreetmap/...`
resource paths.

All runtime resources referenced by the included scenes are contained in this
directory, including the house preview, its wall and roof materials, and the
shared textures used by the demos. The `openstreetmap_demos/` folder is not
required, and no runtime reference targets `res://openstreetmap_demos/`.

A ready-to-run example and host template are included in `examples/`. Copy
`examples/host-project.godot` to the host project root as `project.godot`, or use
it as the configuration reference, then run
`res://addons/openstreetmap/examples/basic_map.tscn`.
The example contains a camera, light, map, geolocation script and a local ground
renderer; it does not require the demo consumer.

The base renderer scenes can still require you to assign materials, meshes, or
item scenes through `map_objects`, as described below. These are configuration
choices, not hidden dependencies on the monorepo.

### 2. Add the host autoloads

Add the following entries to the host project's `project.godot`. This is explicit
installation configuration, not a dependency on the monorepo. `game_state` is
optional for rendering alone, but is included here to match the bundled project.

```ini
[autoload]

osm="*res://addons/openstreetmap/global/osm.gd"
geometry="*res://addons/openstreetmap/global/geometry.gd"
game_state="*res://addons/openstreetmap/global/game_state.gd"
http="*res://addons/openstreetmap/global/http.gd"
meshes="*res://addons/openstreetmap/global/meshes.gd"
background="*res://addons/openstreetmap/global/background.gd"
```

| Autoload | Purpose |
|---|---|
| `osm` | Latitude/longitude conversion and OSM XML to TWM conversion. |
| `geometry` | Polygon and roof geometry helpers. |
| `http` | Serial HTTPS download queue with bounded retries and failure callbacks. |
| `meshes` | ArrayMesh builders used by the renderers. |
| `background` | Runs TWM conversion on a worker thread. |
| `game_state` | Optional dictionary persistence in `user://savedata.bin`. |

The downloader accepts only `https://` URLs, rejects non-2xx responses, and
disables automatic redirects to prevent HTTPS-to-HTTP downgrades. Tile downloads
make up to three attempts with a one-second delay for transient transport,
HTTP 408/429/5xx, and incomplete-buffer failures. Permanent HTTP errors,
redirects, and local file errors are not retried. TLS certificate validation uses
a current CA bundle supplied by the host project. The host can use the operating
system trust store or set `network/tls/certificate_bundle_override` to its own
bundle. The monorepo's root-level `ca-certificates.crt` is only an example and is
not an addon dependency. The supplied `examples/host-project.godot` uses the operating
system trust store by default. To use a custom bundle, set
`network/tls/certificate_bundle_override` to a host-owned PEM file; no monorepo
CA file is required.

After a terminal failure, the tile uses a valid cached TWM or OSM XML file when
available. Otherwise it leaves `Downloading`, shows `Error`, and displays the
error in the map's notification layer. Moving to another area or reloading the
demo starts a new attempt. Cancelling the map's HTTP queue also invalidates any
pending retry.

### 3. Create a map scene

The included `examples/basic_map.tscn` is a complete minimal scene with a camera,
light, map and local ground renderer. To create your own scene, use the same
structure:

```text
Node3D (root script)
├── Camera3D
├── DirectionalLight3D
├── WorldEnvironment (optional)
└── Map (instance of res://addons/openstreetmap/map.tscn)
    └── GroundTextureGenerator
        └── DrawGround
```

`GroundTextureGenerator` and `DrawGround` are already part of `map.tscn`; do
not add them a second time. Tiles are created dynamically below `Map`.

Select **Map** and configure:

| Property | What to do |
|---|---|
| `size` | Grid radius from 0 to 4. The grid contains `(2 × size + 1)²` tiles; the default `1` creates a 3×3 grid. |
| `tile_model` | Keep `res://addons/openstreetmap/tile3d.tscn`, or provide a compatible custom tile scene. |
| `map_objects` | Add the renderer scenes you want inside every tile. This list is empty by default. |

Set `map_objects` before running the scene. Existing tiles are reused when the
map moves; adding new renderer entries later does not rebuild those tiles.

### 4. Choose a geographic position

Attach a script to the scene root. This example centers the map on Paris:

```gdscript
extends Node3D

@onready var map = $Map

func _ready() -> void:
    go_to_lat_lon(48.8566, 2.3522) # latitude, longitude

func go_to_lat_lon(lat: float, lon: float) -> void:
    # pos2tile expects longitude first, then latitude.
    map.reference_position = osm.pos2tile(lon, lat)
    map.set_center(Vector2.ZERO)
```

`map.set_center()` takes a **world-space X/Z offset**, not latitude and
longitude. Use `go_to_lat_lon()` when you have geographic coordinates. The map
creates the cache directories and starts loading the required tiles.

## Renderer scenes

Add configured renderer scenes to **Map → map_objects**. The base scenes are
building blocks; several need materials, meshes, or item scenes assigned before
they produce the intended result.

| Scene | Purpose | Important settings |
|---|---|---|
| `buildings.tscn` | Building walls and flat or sloped roofs. | Assign wall/roof materials and adjust level heights and roof angle. |
| `ground.tscn` | Tile-sized ground plane and generated splatmap. | Assign a surface material. `use_splatmap` must be enabled to receive the generated texture. |
| `roads_poly.tscn` | Road ribbons and optional parking aisles. | Assign `material`; configure lane width, border, height, and optional aisle material/scale. |
| `railways_poly.tscn` | Railway ballast beds and twin rails. | Assign `material` (rails) and `ballast_material`; gauge and ballast widths are in metres and scale with tile latitude. |
| `waterways_poly.tscn` | Linear waterway ribbons. | Assign `material`; configure `width` and `height`. Consumes `data.waterways`. |
| `platforms_poly.tscn` | Raised transit platform slabs. | Assign `material`; adjust `platform_height_m` and `minimum_platform_height`. |
| `catenary_masts.tscn` | Solid catenary masts with cantilevers aimed at the nearest railway. | Assign `mast_scene` (defaults to `catenary_mast.tscn`); the scene scales with tile latitude and provides its own collision. |
| `zones_poly.tscn` | Grass, water, parking, and sports polygons. | Use one configured instance per zone; assign material and height. Sport surfaces can use `surface_materials`. |
| `objects.tscn` | Instances complete scenes at POI positions. | Set `object_type` and a non-empty `scenes` array. The base scene has no item scenes by default. For traffic lights, match `traffic_light_lane_width` and `traffic_light_border_width` to the road renderer and set `traffic_light_clearance`. |
| `multi_mesh.tscn` | Repeated mesh instances for POIs such as trees. | Set `object_type`, assign `mesh`, and adjust `size`. Traffic lights use the same roadside positioning exports as `objects.tscn`. |
| `collider.tscn` | Ground and building-wall physics shapes. | Add it to `map_objects` when a character or vehicle needs collision; `ground` and `walls` default to true. |
| `details.tscn` | Experimental GPU particle details. | Assign a mesh and configure the particle material. The current shader has some transform assignments commented out, so validate the result visually. |

`draw_ground.gd` is used internally by `Map` to generate the ground texture.
In headless mode, `Map` uses a transparent 1×1 fallback texture instead of
calling the native viewport image readback. `render_ground.gd` is a legacy painter and is not needed for the
standard map pipeline. The scenes in `tools/` are editor diagnostics, not
required runtime renderers.

### Custom renderer scenes

A custom scene added to `map_objects` can implement these methods:

```gdscript
extends Node3D

func update_data(data: Dictionary) -> void:
    # Required to receive the loaded tile data.
    pass

func set_ground_texture(texture: Texture2D) -> void:
    # Optional: called when the map generates a ground texture.
    pass

func set_center(offset: Vector2) -> void:
    # Optional: called with a tile-local view offset.
    pass
```

The data dictionary contains `buildings`, `grass`, `water`, `waterways`, `parking`, `sport`,
`sport_surface`, `roads`, `railways`, `platforms`, `railway_stations`,
`railway_halts`, `railway_tram_stops`, `catenary_masts`, `trees`,
`traffic_lights`, `postboxes`, `fountains`, `bus_stops`, `street_lamps`, and
`benches`. Polygon and point coordinates are `Vector2` values in tile-local
units: X points east and Y points south. The 3D renderers map that second
coordinate to world Z. `traffic_lights` retains these raw OSM coordinates in
the tile data; `object_positioning.gd` applies a deterministic roadside offset
only in the `objects.gd` and `multi_mesh.gd` renderers. Other point categories
are not moved. See the monorepo rendering guide for the width/clearance
settings and intersection fallback.

In the monorepo, see [Rendering](../../docs/rendering.md) for renderer-specific
materials and settings, and [Data pipeline](../../docs/data-pipeline.md) for the
OSM tag mapping.

## Cache and offline use

The addon uses the following user-data paths:

| Path | Contents |
|---|---|
| `user://tiles3d/osm/` | Downloaded OSM XML files. |
| `user://tiles3d/twm/` | Converted binary tile data used by the renderers. |
| `user://http_download` | Temporary download buffer while a request is active. |
| `user://savedata.bin` | Optional `game_state` dictionary; separate from the tile cache. |

A valid cached TWM file can be loaded without network access, and valid cached
OSM XML can be converted offline. Cache lookup happens before downloading and is
repeated after a terminal download failure. The included example supports the
same offline path: after a successful first download, subsequent runs can load
the cached tile without network access. To force a fresh download, close the
project and delete `user://tiles3d/`. Clearing the cache is also a good first step
after changing the zoom or TWM format version.

In the monorepo, the full cache layout and CA bundle renewal steps are documented
under [Tile cache and TLS certificates](../../README.md#tile-cache-and-tls-certificates).

Downloads are processed serially. The addon does not set a custom
`User-Agent`; review the [OSM API usage policy](https://operations.osmfoundation.org/policies/api/)
before using it for heavier or automated workloads.

## Optional save data

`game_state` is not required for map rendering. When it is enabled, values can
be changed in memory and explicitly written:

```gdscript
game_state.set_var("Player/Position/X", 1.0)
game_state.write()

var saved_x = game_state.get_var("Player/Position/X", 0.0)
```

`read()` runs automatically when the autoload is ready. `reset()` clears the
dictionary and writes it back to disk.

## Troubleshooting

| Symptom | Check |
|---|---|
| A tile shows **Error** or the map displays a download notification | Read the included HTTP/XML error and whether cached data is used. Check the connection, TLS bundle, and OSM API status; move to another area or reload to retry. |
| Tiles remain in **Downloading** temporarily | Wait for the bounded automatic retries and inspect the Godot Output panel for retry warnings. A terminal failure changes the tile to **Error**. |
| No buildings, roads, or objects appear | Confirm that `Map → map_objects` is populated and that each renderer has its required materials, meshes, or item scenes. |
| The ground has no generated texture | Keep `GroundTextureGenerator/DrawGround` in `map.tscn`, assign a ground surface material, and leave `use_splatmap` enabled. A custom tile scene must forward `set_ground_texture()`. |
| A character or vehicle falls through the ground | Add `collider.tscn` to `map_objects` and check its `ground` and `walls` settings and your physics layers. |
| HTTPS certificate errors | Configure a current CA bundle or adjust the project's TLS certificate setting. |
| Tiles look stale after code or format changes | Close the project and clear `user://tiles3d/` to rebuild the cache. |

## Known limitations

- The ground is flat; there is no elevation or DEM input.
- OSM coverage is not exhaustive. Street labels are not rendered, and
  `highway=footway` and `highway=path` ways are skipped.
- Complex multipolygon holes and general relation handling are limited. Some
  building outer ways from relations are supported, but not every OSM relation
  shape is represented.
- Particle details are experimental and should be checked in a graphical
  renderer-capable environment.
- First-time downloads require network access and can take time because the
  HTTP queue processes one request at a time.

## Testing

Addon-owned gdUnit4 and Python tests live in [`testing/`](testing/), with a
standalone-oriented [test guide](testing/README.md) and the exact
[addon test inventory](testing/TESTS.md). The guide documents the host layout,
the development-only gdUnit4 dependency at `addons/gdUnit4/`, required host
autoloads, commands, and generated logs/results. Addon tests do not require the
monorepo demo directory or its root CA certificate.

The monorepo's demo, host, and tools integration suites remain in root
`testing/`; see the [root test guide](../../testing/README.md) and
[root integration inventory](../../testing/TESTS.md).

## Separate publication

A source publication may include the complete contents of this directory,
including this guide, the local `LICENSE`, and `testing/` sources. If tests are
included, gdUnit4 is a development dependency installed at the host's
`addons/gdUnit4/`; it is not a runtime dependency. A runtime-only package may
exclude `testing/` entirely.

Always exclude `.godot/`, generated caches, `testing/logs/`,
`testing/results/`, and the demo consumer. Release notes must retain the host
requirements for autoloads, TLS trust, and renderer configuration. This remains
a runtime scene/script addon, not an editor plugin.

The monorepo's [subproject guide](../../docs/addon-subproject.md) describes the
distribution boundary and the clean-project validation procedure.

## More documentation in the monorepo

- [Demos and controls](../../docs/demos.md)
- [Customization recipes](../../docs/customization.md)
- [Data pipeline and OSM tag coverage](../../docs/data-pipeline.md)
- [Rendering details](../../docs/rendering.md)
- [Tile coordinates](../../docs/tiles-and-coordinates.md)
- [Addon test guide](testing/README.md)
- [Addon test inventory](testing/TESTS.md)
- [Root integration test guide](../../testing/README.md)
- [Root integration inventory](../../testing/TESTS.md)

## License

MIT License; see [LICENSE](LICENSE), included in this subproject for separate
distribution.
