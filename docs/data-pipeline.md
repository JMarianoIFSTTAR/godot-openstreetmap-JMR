# Data pipeline (per tile)

Lifecycle of one 3D tile, driven by `addons/openstreetmap/scripts/tile3d.gd`.

## Tile states

`tile3d.tscn` carries a `State` node with four billboard sprites; only one is
shown at a time (`set_state()`):

| State | Meaning |
|---|---|
| `Downloading` | OSM XML is being fetched from the network. |
| `Converting` | OSM XML is being parsed and written as `.twm` (`osm.gen_twm`). |
| `Loading` | The `.twm` file is being read and the tile meshes built. |
| `Waiting` | Queued upstream of a conversion; also the resting state. |
| (none / `Ready`) | Tile fully rendered. |

## Cache layout (`user://tiles3d/`)

Created by `map.gd:_ready()`:

```
user://tiles3d/twm/tile_16_<x>_<y>.twm     # binary geometry (final product)
user://tiles3d/osm/tile_16_<ox>_<oy>.osm   # raw OSM XML (intermediate)
```

Note the two file names use **different indices**: `OSM_SIZE = 1`, so each 3D
tile maps 1:1 to one OSM tile here, but the OSM file is keyed by
`osm_x = int(x/OSM_SIZE)*OSM_SIZE` while the TWM file is keyed by the tile `x, y`.

## Step 1 — download (`update_tile`)

If neither the TWM nor a valid OSM file exists, the tile is downloaded:

```
http://api.openstreetmap.org/api/0.6/map?bbox=minlon,minlat,maxlon,maxlat
```

- The bbox is computed from `osm.tile2pos(osm_x, osm_y)` and
  `osm.tile2pos(osm_x+1, osm_y+1)`.
- `tile3d.gd` reads `OSM_SIZE = 1`: one 3D tile = one OSM tile (~611 m wide),
  so the bbox is exactly one tile.

### The `http` autoload

`global/http.gd` is a serial queue on top of a single `HTTPRequest`:

- `download(url, file, object, method, args)` — enqueues; identical
  `(url, file)` pairs are de-duplicated by appending their `(object, method,
  args)` callback to the existing entry.
- Only one download runs at a time; the file is written to the temporary
  `user://http_download` and **renamed** to its final name on success (on
  failure the file is left and the tile stays in `Downloading` until queued
  again).
- On success, every registered callback (`method` on `object`, with `args`) is
  invoked — `tile3d.gd` re-enters `update_tile`, which then finds the file.
- `cancel()` aborts the current request and empties the queue (used by
  `map.set_center` when the camera jumps).

## Step 2 — validation (`osm.is_valid`)

Before converting, the OSM file is scanned with `XMLParser`:

- if the root element is `<osm>`, the file is considered valid;
- if the root is `<html>` (e.g. an API error page), the file is deleted and
  the tile stays pending.

## Step 3 — conversion (`osm.gen_twm`)

`global/osm.gd` parses the XML with `XMLParser` and builds the geometry:

- **nodes**: lat/lon → tile-local world coordinates (see
  [`tiles-and-coordinates.md`](tiles-and-coordinates.md));
- **ways**: node chains are de-duplicated and collinear intermediate points
  (> 2 px, angle < 0.1 rad) are dropped;
- **classification** by tags:
  - `building` → building, height from `building:levels` else
    `floor(0.75·sqrt(sqrt(area)))`, minimum 1 level, roofs via straight
    skeleton (up to 10 jitter retries when triangulation fails);
  - `landuse=grass` / `natural=grassland` → grass polygon;
  - `natural=water` / `waterway` / `water` → water polygon (clamped to the
    tile rect);
  - `highway` → road polyline with `lanes` (default 1);
  - point features inside the tile: `natural=tree`, `crossing=traffic_signals`
    (stored as "rocks"), `amenity=post_box`, `amenity=fountain|drinking_water`;
    points closer than a minimum distance are dropped.
- buildings get a jittered copy of the footprint (deterministic pseudo-random
  seed offset) before skeleton generation.

The result is written as a `.twm` file — binary layout in
[`twm-format.md`](twm-format.md).

## Step 4 — loading (`load_twm`)

`tile3d.gd:load_twm()` reads the `.twm`, checks `TWM_ID`/`TWM_VERSION` (on
mismatch the file is deleted and the download re-run), exposes it as the
`data` dictionary and:

1. fills: `data.buildings`, `data.grass`, `data.water`, `data.roads`,
   `data.trees`, `data.traffic_lights`, `data.postboxes`, `data.fountains`;
2. calls `update_data(data)` on every child that has the method (the
   `map_objects`);
3. kicks off ground-texture generation through `map.generate_ground_texture(self)`;
4. sets state `Ready`.

> Note: the conversion is currently run **synchronously**, on the calling
> thread. The `background.run(…)` worker call in `update_tile` is commented
> out, so a large tile briefly stalls the main loop.
