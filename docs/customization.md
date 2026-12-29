# Customization

Practical recipes for adapting the demos without touching the addon internals.

## Change the default start location

All three demos use the shared location picker. Its default is defined by name
in `openstreetmap_demos/locations.gd`:

```gdscript
const DEFAULT_COUNTRY = "France"
const DEFAULT_CITY = "Valenciennes"
```

Replace these values with a country and city present in `cities.json`. The
picker selects the matching entries, displays their coordinates, and emits
`new_location` once at startup so the demo re-centers there. If either name is
not found, the picker falls back to the first country or city.

## Add a city to the picker

Edit `openstreetmap_demos/cities.json` (one-line JSON array):

```json
{ "country": "France", "cities": [
    { "city": "Paris", "lat": 48.8, "lon": 2.3333333333333335 },
    { "city": "Valenciennes", "lat": 50.3579317, "lon": 3.5234846 }
] }
```

- degrees, decimal: `lat` first, `lon` second;
- the file is read on scene start — restart the demo to see new entries.

## Map size / tile grid

Select the `Map` node in a demo scene and set **`size`** (0–4): the covered
area is `(2·size+1)²` tiles of ~611 m (see
[`tiles-and-coordinates.md`](tiles-and-coordinates.md)). Larger sizes download
more tiles on first view; cached tiles make later visits instant.

## Swap the content of tiles (`map_objects`)

`Map >> map_objects` is a list of scenes instantiated **inside every new
tile**. The demo scenes put their renderers there (buildings, ground, trees,
roads, water, grass, objects, collider…). To add a renderer:

1. create a scene whose script implements `update_data(data)` (see
   [`rendering.md`](rendering.md));
2. add the scene to `map_objects`.

The same `map_objects` instance is added to every tile, so per-tile state must
live in clones — `map.gd` instantiates each entry per tile automatically
(`o.instantiate()`).

## Replace the tile template

`Map >> tile_model` defaults to `res://addons/openstreetmap/tile3d.tscn`.
Point it to your own scene if you need a different lifecycle (e.g. different
`State` sprites) — it must implement the same methods
(`set_tile`, `set_center`, `set_ground_texture`, `update_data` dispatch).

## Constants that change behavior

| Constant | File | Effect |
|---|---|---|
| `ZOOM = 16` | `addons/openstreetmap/global/osm.gd` | Tile zoom; changing it changes `TILE_SIZE` and the download bbox. |
| `OSM_SIZE = 1` | `addons/openstreetmap/scripts/tile3d.gd` | 3D tiles per OSM tile (1 here); the TWM/OSM cache keys follow it. |
| `SPLAT_SIZE = 512` | `addons/openstreetmap/scripts/tile3d.gd` | Road width factor (`width = SPLAT_SIZE·lanes/128`) and splatmap resolution. |
| `WATER_HEIGHT / ROAD_HEIGHT / GRASS_HEIGHT` | `addons/openstreetmap/scripts/tile3d.gd` | Relative heights of the flat layers. |
| `MULTIMESH_COUNT` | `addons/openstreetmap/scripts/tile3d.gd` | MultiMesh instancing mode (0 = off). |

## Materials and textures

All materials live in the demo folders (`simple/materials/`, `car/materials/`)
and `addons/openstreetmap/materials/`; renderers take them as exported
resources (`buildings.gd`, `roads_poly.gd`, `zones_poly.gd`…). Replace the
`.tres` in the demo scene or override in your own `map_objects`.

All materials are stored as Godot 4 resources (`format=3`); several keep
legacy UID hints in their `ext_resource` lines, so the engine logs fallback
warnings and resolves them by text path.

## Cache management

- Cache root: `user://tiles3d/` → `osm/` (raw XML) and `twm/` (binary).
- Delete the folder to force a full re-download (e.g. after changing `ZOOM`,
  since cache keys embed the zoom).
- `map.gd` creates these directories on `_ready()`.
- Downloads use `https://` against `api.openstreetmap.org` with no custom
  `User-Agent`. For heavier use, review the OSM
  [usage policy](https://operations.osmfoundation.org/policies/api/) and consider
  a descriptive `User-Agent`.
- The [tile cache and TLS certificate renewal procedure](../README.md#tile-cache-and-tls-certificates)
  is documented in the main README.

## Save data

- `game_state.set_var()` updates the in-memory dictionary; call `write()` to
  persist it to `user://savedata.bin`. Keys starting with `Demo/`, including
  the demo-switch handoff, are transient and excluded from disk reads/writes.
- Set `game_state.variables_file_name` before `read()` or `write()` to use a
  different save path. Tests use an isolated path rather than the real user save.

## Known non-customizable (for now)

- Lat/Lon fields of the location picker do not emit `new_location` (display
  only) — editing them has no effect until you connect a signal.
