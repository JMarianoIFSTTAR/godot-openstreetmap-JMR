# Tiles and coordinates

## Zoom and tile size

All rendering happens at a fixed zoom level:

```gdscript
const ZOOM = 16
const TILE_SIZE = 256 * 156412.0 / (1 << ZOOM)   # ≈ 610.98
```

`osm.gd` (autoload) prints `TILE_SIZE` at startup: `610.984375`. One tile at
zoom 16 is ~611 units wide (~611 m), i.e. the standard Web-Mercator tile math
scaled so that zoom 0 would give one tile per `256 × 156412` m.

## World ↔ tile conversions (`osm.gd`)

```gdscript
pos2tile(lon, lat)  # degrees → floating tile coordinates (Vector2) at ZOOM
tile2pos(x, y)      # tile coordinates → degrees (Vector2(lon, lat))
```

- Web-Mercator projection, tile index space (`x` east, `y` south).
- `pos2tile` matches the standard slippy-map formula at zoom 16.
- `tile2pos` is the inverse (used to build the OSM `bbox` for downloads).

## Local tile coordinates

During OSM→TWM conversion, each OSM node is projected and expressed **relative
to its tile**, scaled to world units:

```gdscript
pos = pos2tile(lon, lat) - Vector2(x, y)   # tile-local tile indices
pos *= osm.TILE_SIZE                        # world units, origin at tile corner
```

So inside a tile: `x` points **east**, `y` points **south**; on the rendered
`Node3D` a 2D point `Vector2(x, y)` becomes `Vector3(x, 0, -y)` (z grows north).

Tile nodes are positioned by `tile3d.gd:set_tile()`:

```gdscript
set_position(osm.TILE_SIZE * Vector3(x - rp.x, 0, y - rp.y))
```

where `rp` is the map's `reference_position` (the tile holding the origin),
set by the demo's `teleport(lat, lon)`.

## The Map grid

`map.gd` owns the tile grid.

| Export | Default | Effect |
|---|---|---|
| `tile_model` | `res://addons/openstreetmap/tile3d.tscn` | Scene instantiated for each tile. |
| `size` (0–4) | `1` | Half-width of the square grid: `(2·size+1)²` tiles. |
| `map_objects` | `[]` | Scenes instantiated inside every new tile (buildings, ground, roads…). |

| `size` | Grid | Covered area (≈) |
|---|---|---|
| 0 | 1×1 | 0.6 km |
| 1 | 3×3 | 1.8 km |
| 2 | 5×5 | 3.1 km |
| 3 | 7×7 | 4.3 km |
| 4 | 9×9 | 5.5 km |

### Recentering (`set_center(p)`)

- `p` is a position in **map/world coordinates** (e.g. camera click point or
  the player/car position).
- The current tile is `reference_position + p / TILE_SIZE`, rounded down.
- When the tile changes: in-flight HTTP requests are cancelled (`http.cancel()`),
  all current tiles are hidden, the needed `(2·size+1)²` squares are computed,
  existing tile nodes are reused from a pool, missing ones are instantiated,
  then `set_tile()` runs on each.
- Finally every tile gets `set_center(p − tile.position)` to let renderers cull
  or move culled content (see [`rendering.md`](rendering.md)).
