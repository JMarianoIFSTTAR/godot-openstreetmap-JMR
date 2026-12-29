# `.twm` binary format

Custom binary tile format produced by `osm.gen_twm()` and consumed by
`tile3d.gd:load_twm()`.

```
magic   u16 = 7938        (TWM_ID)
version u8  = 27          (TWM_VERSION)
```

Cache revalidation history: v11 and v12 shared the same byte layout (v12
revalidated caches after `railway=tram` ways were folded into the `roads`
section); v13 added multipolygon buildings, parkings, sports surfaces and
road ribbons while keeping the layout; v14 does not change the layout either
but revalidates caches after `building` was made to win over
`leisure`/`parking`/`highway` in the tag chain (a `building=*` way keeps its
`type = "building"` no matter the tag order).
v15 added a dedicated railway section after roads and separated supported
`railway=*` ways from the road section. v16 adds a per-road type byte to
distinguish ordinary roads, standalone cycleways, and roads with cycle lanes,
plus railway infrastructure point sections for stations, halts, and tram
stops after railway polylines. v17 adds a railway platform polygon section
between railway polylines and the railway point sections. v18 adds a
catenary mast point section (`power=catenary_mast`) after the tram stops.
v19 adds a per-building inner ring (courtyard hole) section: each building
record now ends with a hole count followed by the hole rings. v20 revalidates
caches without changing the layout: multipolygon member ways are now assembled
into closed rings before extrusion (a ring split into several ways previously
produced one bogus building per segment). v21 revalidates caches without
changing the layout: way thinning never drops a ring's closing node,
`add_building()` no longer mutates the shared member-way geometry, and ways
that are members of a building multipolygon relation are no longer extruded as
standalone buildings (they would fill their courtyard twice). v22 revalidates
caches without changing the layout: node positions are projected in double
precision before being stored (the absolute fractional tile coordinate was
quantized to float32 steps of ~2.4 m in `Vector2`, shifting nodes by up to ~1 m),
and road/railway visibility is tested by segment-rectangle intersection so a line
crossing a tile is converted even when every simplified vertex lies outside it.
v23 adds a per-road width class byte (`road_class`, derived from the OSM
`highway` value: 0 normal, 1 major motorway/trunk, 2 primary, 3 minor
service/living_street/pedestrian) so the renderer can apply per-class width
multipliers (1.0 / 1.5 / 1.25 / 0.5). v24 appends a linear waterway section
after the general point lists: open `waterway=*` ways are stored as polylines,
while closed waterway polygons remain in the existing `water` section. v25
adds a per-road `lane_markings` byte after `road_class`; the reader exposes
both `lane_count` and `lane_markings` so the renderer can apply its documented
multi-lane marking approximation. v26 revalidates caches without changing the
layout: explicitly underground OSM features are omitted during conversion,
while `layer` alone and mixed-level features are retained as documented in
`data-pipeline.md`. v27 adds a per-road direction byte after
`lane_markings_flag`: 0 means double-sens, 1 follows the OSM point order, and
2 reverses it. The reader exposes these as `oneway` values 0, 1, and -1.

All integers are little-endian, written with `FileAccess.store_*`; all
coordinates are `f32` pairs `(x, y)` in **tile-local world units** (x east,
y south).

## Sections (in order)

```
u16  building_count
  per building:
    u8   height                  (store_8: 0–255)
    u16  point_count             outer ring vertices
    f32  point_count × (x, y)    outer ring
    u8   hole_count              number of inner rings (courtyards)
  per hole:
    u16  point_count             inner ring vertices
    f32  point_count × (x, y)
u16  grassland_count
  per polygon: u16 point_count, then point_count × (x, y)
u16  water_count
  per polygon: u16 point_count, then point_count × (x, y)
u16  parking_count
  per polygon: u16 point_count, then point_count × (x, y)
u16  sport_count
  per polygon:
    u8   surface_id             (0 unknown/none, 1 clay, 2 acrylic,
                                 3 asphalt, 4 artificial turf, 5 grass)
    u16  point_count
    f32  point_count × (x, y)
u16  road_count
  per road:
    u8   lanes
    u8   parking_aisle_flag        (0 or 1, `service=parking_aisle`)
    u8   road_type                 (0 road, 1 cycleway, 2 cycle lane)
    u8   road_class                (0 normal, 1 major, 2 primary, 3 minor)
    u8   lane_markings_flag        (0 no/absent, 1 `lane_markings=yes`)
    u8   oneway_flag               (0 double-sens, 1 forward, 2 backward)
    u16  node_count
    f32  node_count × (x, y)
u16  railway_count
  per railway:
    u8   railway_class              (1 rail, 2 light_rail, 3 subway,
                                     4 tram, 5 narrow_gauge)
    u16  node_count
    f32  node_count × (x, y)
u16  platform_count
  per platform: u16 point_count, then point_count × (x, y)
u16  railway_station_count
  then count × (x, y)
u16  railway_halt_count
  then count × (x, y)
u16  railway_tram_stop_count
  then count × (x, y)
u16  catenary_mast_count
  then count × (x, y)
u16  trees_count
  then count × (x, y)
u16  traffic_lights_count          (listed "rocks" in osm.gd)
  then count × (x, y)
u16  postboxes_count
  then count × (x, y)
u16  fountains_count
  then count × (x, y)
u16  bus_stops_count
  then count × (x, y)
u16  street_lamps_count
  then count × (x, y)
u16  benches_count
  then count × (x, y)
u16  waterway_count
  per waterway: u16 node_count, then node_count × (x, y)
```

## Reading side

`load_twm()` reads sections in exactly this order and exposes the data as:

```gdscript
data.buildings       # [ { height: int, points: PackedVector2Array } ]
data.grass           # [ PackedVector2Array ]
data.water           # [ PackedVector2Array ]
data.parking         # [ PackedVector2Array ]
data.sport           # [ PackedVector2Array ]
data.sport_surface   # [ int ], parallel to data.sport: per-polygon surface
                     #   id (0 unknown, 1 clay, 2 acrylic, 3 asphalt,
                     #   4 artificial turf, 5 grass)
data.roads           # [ { width: float, points: PackedVector2Array,
                     #     parking_aisle: bool, road_type: int,
                     #     road_class: int, lane_count: int,
                     #     lane_markings: bool, oneway: int } ]
                     #   width = SPLAT_SIZE * lanes / 128  (SPLAT_SIZE = 512)
                     #   road_type: 0 normal, 1 cycleway, 2 cycle lane
                     #   road_class: 0 normal, 1 major, 2 primary, 3 minor
                     #     (render width multiplier 1.0 / 1.5 / 1.25 / 0.5)
                     #   lane_count: OSM lanes value (default 1)
                     #   lane_markings: true only for `lane_markings=yes`
                     #   oneway: 0 double-sens/unsupported, 1 forward along
                     #     the OSM points, -1 backward along those points
data.railways        # [ { railway_class: int, points: PackedVector2Array } ]
                     #   1 rail, 2 light_rail, 3 subway, 4 tram,
                     #   5 narrow_gauge
data.platforms       # [ PackedVector2Array ] closed transit platform polygons
data.railway_stations / data.railway_halts / data.railway_tram_stops /
data.catenary_masts
                     # PackedVector2Array of positions
data.trees / data.traffic_lights / data.postboxes / data.fountains /
data.bus_stops / data.street_lamps / data.benches
                     # PackedVector2Array of positions
data.waterways       # [ { points: PackedVector2Array } ] open waterway polylines
```

If `TWM_ID` or `TWM_VERSION` does not match, the file is treated as stale:
it is overwritten by conversion from the cached OSM when that cache is valid;
otherwise the tile goes back through download/convert. The stale TWM is not
deleted separately.
