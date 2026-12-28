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
The temporary download buffer is `user://http_download`. For cache maintenance
and CA bundle renewal, see [Tile cache and TLS certificates](../README.md#tile-cache-and-tls-certificates).

## Step 1 — download (`update_tile`)

If neither the TWM nor a valid OSM file exists, the tile is downloaded:

```
https://api.openstreetmap.org/api/0.6/map?bbox=minlon,minlat,maxlon,maxlat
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
- **classification** by tags — the full mapping, spatial rules and the
  elements that are *not* represented live in
  [OSM element coverage](#osm-element-coverage) below.
- buildings get a jittered copy of the footprint (deterministic pseudo-random
  seed offset) before skeleton generation.

The result is written as a `.twm` file — binary layout in
[`twm-format.md`](twm-format.md).

### OSM element coverage

Only `node` and `way` elements are read; OSM **relations** (e.g.
`multipolygon`) are ignored. Everything is laid out on a **flat ground
plane**: there is no terrain elevation / DEM input. Elements are kept only
when they intersect the tile (per-feature rules below).

#### Point features (node tags)

| OSM tag | `.twm` section (`data.*`) | Godot output |
|---|---|---|
| `natural=tree` | `trees` | trees |
| `crossing=traffic_signals` **or** `highway=traffic_signals` | `traffic_lights` (stored as "rocks" internally) | traffic lights |
| `amenity=post_box` | `postboxes` | postboxes |
| `amenity=fountain` **or** `amenity=drinking_water` | `fountains` | fountains |
| `highway=bus_stop` | `bus_stops` | bus stops |
| `highway=street_lamp` | `street_lamps` | street lamps |
| `amenity=bench` | `benches` | benches |
| `railway=station` | `railway_stations` | railway stations |
| `railway=halt` | `railway_halts` | railway halts |
| `railway=tram_stop` | `railway_tram_stops` | tram stops |
| `power=catenary_mast` | `catenary_masts` | solid catenary masts |

A point is kept only if it lies inside the tile rect, and `add_item` drops
points closer than a minimum distance: `0.05` tile units for trees and
traffic lights, `0.5` for all the other point features (postboxes,
fountains, bus stops, street lamps, benches, railway infrastructure points,
and catenary masts).

#### Way features (way tags)

| OSM tags | `.twm` section (`data.*`) | Godot output |
|---|---|---|
| `building` (any value) | `buildings` | extruded volume + roof |
| `landuse=grass` **or** `natural=grassland` | `grass` | flat grass zone |
| `natural=water`, `waterway=*` **or** `water=*` | `water` | flat water plane |
| `amenity=parking` (closed way) | `parking` | flat parking-lot surface |
| `leisure=stadium`, `pitch`, `sports_centre` **or** `sports_hall` | `sport` | flat sports surface |
| `highway=*` (except `footway`, `path`) | `roads` | road ribbon along the polyline |
| `highway=cycleway` | `roads` with cycleway type | light ribbon at 25% of regular road width |
| `cycleway=lane` or `cycleway=track` on a road | `roads` with cycle-lane type | two light ribbons offset to the road edges |
| `railway=platform`, `public_transport=platform`, or `highway=platform` (closed way) | `platforms` | raised concrete platform slab |

Pedestrian paths are deliberately **not represented**: `highway=footway` and
`highway=path` ways are skipped (they were previously drawn as thin road
ribbons). `highway=pedestrian`, `steps`, `track`, … are still kept.
Standalone cycleways and roads tagged with `cycleway=lane` or `cycleway=track`
are rendered as narrower, lighter ribbons.

Supported railway alignments (`railway=rail`, `light_rail`, `subway`, `tram`,
and `narrow_gauge`) are stored in a dedicated `railways` section of the TWM.
They are kept separate from `roads`, with a compact railway class id in each
record. Closed ways tagged `railway=platform`, `public_transport=platform`, or
`highway=platform` are stored as polygons in the `platforms` section; open
platform lines are skipped. Platform classification takes precedence over
`highway=*` road classification, while supported railway tracks take
precedence over platform tags. For a way tagged as both a supported railway and a highway, the
railway classification takes precedence regardless of tag order; `building`
classification still takes precedence over both. Linear geometry is retained
in OSM node order when any node lies inside the tile, matching the existing
road visibility rule. The OSM `gauge` tag is not stored: rendering uses 1.435 m
for standard-gauge classes and 1.0 m as the `narrow_gauge` fallback. Stations,
halts, tram stops, and `power=catenary_mast` nodes are stored in dedicated
point sections; other railway attributes such as `electrified` are not stored
(see [`rendering.md`](rendering.md)).

Supporting attributes:

- `lanes` on a highway sets the road width (`SPLAT_SIZE·lanes/128`, default
  1 lane);
- `service=parking_aisle` on a `highway=service` marks the road
  (`data.roads[].parking_aisle`): renderers may draw it narrower and with a
  distinct material (see [`rendering.md`](rendering.md));
- `surface` on a sport way (clay, acrylic, asphalt, artificial turf, grass)
  sets the per-polygon surface id (`data.sport_surface[]`), used to paint the
  court with a surface-specific colour;
- `height` (metres) sets the building height, converted to levels
  (`round(height / 3)`); it takes priority over `building:levels`;
- `building:levels` sets the building height in levels; when absent or `< 1`,
  the height is derived from the footprint area
  (`floor(0.75·sqrt(sqrt(area)))`, minimum 1 level).

Spatial rules:

- building: kept when its centroid is inside the tile;
- road: kept when at least one of its nodes is inside the tile;
- water: the polygon is clamped to the tile rect;
- grassland, parking, sport: kept unconditionally.

#### Rendering choices (see [`rendering.md`](rendering.md))

- building height `< 4` levels → treated as a small house with a **sloped**
  gable/hip roof; otherwise a **flat roof** with
  `building_level_height = 6` per level;
- the roof silhouette comes from the straight skeleton computed at conversion
  time (up to 10 jitter retries when the triangulation fails);
- deterministic colors: the building hue derives from its first footprint
  vertex.

#### Not represented

- relations / multipolygons (holes, multi-part areas);
- terrain elevation — everything sits on the flat ground plane;
- labels and names (streets, places) — no text rendering;
- POIs other than the point feature types above;
- the `details` particles (grass blades, stones) are procedural decorations
  seeded by the ground splatmap, not OSM data;
- the `WATER_HEIGHT` / `ROAD_HEIGHT` / `GRASS_HEIGHT` constants declared in
  `tile3d.gd` are currently **unused** — the flat layers use per-renderer
  heights.

## Step 4 — loading (`load_twm`)

`tile3d.gd:load_twm()` reads the `.twm`, checks `TWM_ID`/`TWM_VERSION` (on
mismatch the file is deleted and the download re-run), exposes it as the
`data` dictionary and:

1. fills: `data.buildings`, `data.grass`, `data.water`, `data.roads`, `data.railways`,
   `data.platforms`, `data.railway_stations`, `data.railway_halts`,
   `data.railway_tram_stops`, `data.catenary_masts`, `data.trees`,
   `data.traffic_lights`, `data.postboxes`, `data.fountains`, `data.bus_stops`,
   `data.street_lamps`, `data.benches`;
2. calls `update_data(data)` on every child that has the method (the
   `map_objects`);
3. kicks off ground-texture generation through `map.generate_ground_texture(self)`;
4. sets state `Ready`.

> `update_tile()` sends `osm.gen_twm` to the `background` worker when the TWM
> is missing or stale. Its completion callback, `finish_update()`, is deferred
> to the main thread before `load_twm()` updates scene nodes. A direct call to
> `load_twm()` with an invalid TWM retains a synchronous fallback conversion.
