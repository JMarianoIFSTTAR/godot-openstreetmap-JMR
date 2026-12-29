# Rendering

Every tile node (`tile3d.tscn`) receives the parsed `data` dictionary
(`update_data(data)`) from `load_twm()` and passes it to the renderer children
listed in the `Map >> map_objects` export of the demo scene. Renderers must
implement `update_data(data)`; ground-aware renderers add
`set_ground_texture(texture)` and view-dependent ones `set_center(p)`.

The `car` and `simple` demos mount the same 20 ordered visual scenes. `car`
additionally mounts its physics `collider`; `third_person` keeps its own
configuration:

| Demo | map_objects |
|---|---|
| simple | Same visual scenes and order as `car`, without the physics collider |
| car | buildings, ground (splatmap), trees, fountains, post_boxes, roads, road_sides, grass (details), cycleways, traffic lights, bus stops, street lamps, benches, railways, platforms, catenary masts, railway stations/halts/tram stops, waterways, plus collider |
| third_person | buildings, ground, trees (multi_mesh), fountain, post_boxes, roads, road_sides, grass, water, traffic lights, bus stops, street lamps, benches, collider, railways, platforms, catenary masts, waterways |

## Ground (splatmap texture)

`GroundTextureGenerator` is a 1024×1024 `SubViewport` in `map.tscn` whose
`DrawGround` node (`draw_ground.gd`) is a `Node2D` painter:

- `scale ≈ 1.676 px/unit` so the 1024 px texture covers exactly `TILE_SIZE`;
- by default, it stamps the legacy splatmask colours: **water** blue, **grass**
  green, **buildings** black, and **roads** red when `draw_roads` is enabled
  (`width = max(1, road.width)*0.5+1`). `osm_palette = true` selects the measured
  OpenStreetMap demo colours instead;
- `map.gd:generate_ground_texture(tile)` serializes one tile at a time
  (`await` two frames), renders the viewport and converts it to an
  `ImageTexture`, then calls `tile.set_ground_texture(texture)`, which
  forwards it to every child implementing the method.

Use: `ground.gd` applies it either as `albedo_texture` (`StandardMaterial3D`)
or as the `splatmap` shader parameter (`ShaderMaterial`); `details.gd` uses it
as the particle-placement splatmap. `car` and `simple` both use
`car/ground.tscn` with the splatmap enabled. Their `Map` nodes set
`draw_roads = false` and `osm_palette = true`: `car/roads.tscn` draws road
ribbons explicitly, while water, grass, parking and sport remain painted into
the splatmap by `draw_ground.gd`. The former simple perlin ground and separate
zone meshes are no longer mounted by `simple/test.tscn`.

The car-local `openstreetmap_demos/shaders/osm_ground.gdshader` displays the
splatmap RGB directly with `render_mode unshaded`, instead of interpreting it as
realistic texture masks or darkening the cartographic colours with scene light.
Buildings, trees, and street objects remain lit to preserve the 3D depth cue.
The addon's original ground shader and `third_person` materials are unchanged;
`osm_palette` defaults to `false`.

### Measured OSM demo palette

The colours below were measured from the map image linked by
[Positrace's OpenStreetMap colors page](https://kb.positrace.com/open-street-map-colors)
and checked against the supplied Valenciennes OSM capture. They describe those
reference images, not a complete official OSM Carto style.

| Feature | Colour | Use in `car` / `simple` |
|---|---|---|
| Residential background | `#E0DFDF` | Ground background (approximation) |
| Parking / light grey | `#EEEEEE` | Parking polygons, aisles and asphalt sport surfaces |
| Park / vegetation | `#C8FACC` | Grass, parks and turf sport surfaces |
| Building fill | `#D9D0C9` | Building footprints and walls |
| Building outline tone | `#C3B5AA` | Building roofs |
| Major road | `#FCD6A4` | Major and primary road ribbons |
| Secondary road | `#F7FABF` | Normal road ribbons |
| Local road | `#FFFFFF` | Minor road ribbons |
| Pedestrian fill | `#F2EFE9` | Road sides and default land/pedestrian areas |
| Water | `#AAD3DF` | Water polygons and waterways |

The current TWM has no residential/commercial `landuse` sections. `#E0DFDF` as
the whole ground background is therefore an urban/residential approximation,
not an exact reconstruction of landuse polygons. `#F2EFE9` remains the default
land and pedestrian fill.

The Valenciennes capture shows local roads in `#FFFFFF`. `ROAD_CLASS_NORMAL`
also includes secondary roads, so its material remains `#F7FABF` for now:
changing it to white would improve local-road fidelity but would also make
secondary roads white. An exact split requires distinct road classes in the
TWM data.

The reference images do not label sport-surface colours: clay approximately
uses `#FCD6A4`, acrylic `#AAD3DF`, asphalt `#EEEEEE`, and
grass/artificial turf/default `#C8FACC`. Cycleways use an unshaded local white,
also an approximation because the references do not label them. Existing tree
and street-object models keep their materials.

Standalone addon shaders live in `addons/openstreetmap/shaders/`; demo-specific
shaders live in `openstreetmap_demos/shaders/`.

`render_ground.gd` (an older 256×256, 2-bit-per-pixel terrain painter) is not
referenced anywhere and is dead code.

## Roads

`roads_poly.gd` (MeshInstance3D) extrudes each polyline into a ribbon:

- `lane_width` (default 1.5) per lane + `border_width` (default 0);
- `road_height` 0.001 above ground;
- normals are averaged from adjacent segments for clean miter joins;
- closed rings (OSM `junction=roundabout`/`circular`) are smoothed with two
  Chaikin subdivision iterations so few-node roundabouts read as round; open
  polylines keep the exact OSM points.

The road width coming from the data is `SPLAT_SIZE · lanes / 128`
(512 → `4 · lanes` units) and is scaled down again for the flat colour stamp:
`max(1, r.width) * 0.5 + 1` px. `road_sides` scenes reuse `roads_poly` with a
different material. The shared `car`/`simple` scene uses the measured pedestrian
fill `#F2EFE9`, unshaded and without emission; `third_person` keeps its own material.

The regular road material is exported as `material`. Optional
`major_road_material`, `primary_road_material`, and `minor_road_material`
exports select class-specific surfaces and fall back to `material` when null.
If all three are null, regular roads still share one surface as before.
`simple/roads.tscn`, inherited by `car/roads.tscn`, assigns unshaded `#F7FABF`
to normal roads, `#FCD6A4` to major/primary roads, `#FFFFFF` to minor roads,
and `#EEEEEE` to parking aisles. Both current demos mount `car/roads.tscn`;
`third_person` retains its previous dark street materials and single-surface
fallback. The `simple` environment
(`test.tscn`) retains `ambient_light_energy = 0.5` with
`ambient_light_sky_contribution = 0`.

**Lane markings** are an intentional approximation of OSM
[`lane_markings=yes`](https://wiki.openstreetmap.org/wiki/Key:lane_markings),
not a reconstruction of the exact painted geometry. `roads_poly.gd` draws one
dashed center line only when `render_roads` and `render_lane_markings` are
enabled, the road is a normal road (not a parking aisle, standalone cycleway,
or cycle-lane road), `lane_markings` is true, and `lane_count > 1`. `no`, an
absent tag, and marked single-lane roads produce no marking surface.

The dash and gap lengths are both `4.0` world units, the ribbon half-width is
`2.0` (widened to remain visible at the maximum demo altitude), and the marking
height is `road_height + 0.001`. The default material
is very light grey (`Color(0.95, 0.95, 0.95, 1)`), unshaded, and double-sided;
`lane_marking_material` can override it. The phase continues across polyline
segments. The simple and third-person `road_sides.tscn` scenes and the car
`cycleways.tscn` scene explicitly set `render_lane_markings = false`, so road
sides and cycleway-only views do not acquire center lines.

**Oneway direction** is metadata rather than road-mesh geometry. The TWM reader
exposes `data.roads[].oneway` as 0 (double-sens), 1 (forward along the OSM
points), or -1 (backward). The car demo consumes it for its documented
wrong-way alert and progressive brake; ribbon generation is unchanged. See
[`demos.md`](demos.md#vehicle-demo--cartesttscn-works) for the limits.

**Railway alignments** are stored separately in `data.railways` (see
[`data-pipeline.md`](data-pipeline.md)). The TWM reader exposes each record as
a railway class id plus a polyline. `railways_poly.gd` (scene
`railways_poly.tscn`) renders each track as a semi-transparent gray ballast
ribbon at `railway_height = 0.06` (above roads and ground,
`materials/railway_ballast_material.tres`, alpha `0.35`) with two thin black
rail ribbons at `railway_height + rail_height_offset` (`0.065`,
`materials/railway_material.tres`). Set the ballast material alpha to `0` (or
make it opaque) to hide/show the bed without touching the rails.

Distances are converted from metres to Web Mercator tile world units at the
parent tile latitude:

`world_distance = metres / cos(latitude)`

Standard-gauge classes (`rail`, `light_rail`, `subway`, `tram`) use
`standard_gauge_m = 1.435`; `narrow_gauge` uses `narrow_gauge_m = 1.0` because
the TWM stores only the class id and not the OSM `gauge` tag. The two rails
are offset by `±gauge / 2`; the ballast bed extends `ballast_shoulder_m = 0.4`
on each side of the gauge. At Valenciennes (~50.36° N), 1.435 m corresponds to
about 2.25 world units. Because a real rail head (`rail_width_m = 0.07`) is
almost invisible at zoom 16, each rail ribbon is clamped to
`minimum_rail_width = 0.22` world units. The renderer is registered in the
`map_objects` of the simple, car, and third-person demos.

**Platforms** are stored as closed polygons in `data.platforms` (ways tagged
`railway=platform`, `public_transport=platform`, or `highway=platform`).
`platforms_poly.gd` (scene `platforms_poly.tscn`) extrudes each polygon as a
raised concrete slab: a flat top polygon plus vertical side walls sharing
`materials/platform_material.tres`. The slab height is
`platform_height_m = 0.55` metres converted with the same latitude scaling as
railway gauge, with a `minimum_platform_height = 0.12` world-unit floor for
low zoom levels. The renderer is registered in the `map_objects` of the
simple, car, and third-person demos.

**Railway infrastructure points** are loaded separately as
`data.railway_stations`, `data.railway_halts`, and
`data.railway_tram_stops`. The three demos instantiate simple dedicated
markers through `openstreetmap_demos/simple/railway_stations.tscn`,
`railway_halts.tscn`, and `railway_tram_stops.tscn`. These markers represent
point features; they do not reconstruct station footprints. Catenary masts
(`power=catenary_mast`) are stored in `data.catenary_masts` and rendered by
`catenary_masts.gd` (scene `catenary_masts.tscn`): each position instances
`catenary_mast.tscn` (steel mast, concrete footing, cantilever and dropper),
rotated around Y so the cantilever points toward the nearest `data.railways`
polyline. The mast scene is authored in metres and scaled with the tile
latitude; its `StaticBody3D` carries a `CylinderShape3D` matching the pole so
vehicles and characters cannot pass through it. The renderer is registered in
the `map_objects` of the simple, car, and third-person demos.

## Buildings and roofs

`buildings.gd` (MeshInstance3D) builds one mesh per tile:

- **walls** from the footprint (via `meshes.Walls`), per-level height
  `building_level_height = 6`;
- **flat roofs** via `meshes.Polygons` for tall buildings; **sloped roofs**
  (gable/hip) via `meshes.Roofs` / `meshes.ConvexRoofs` for houses
  (`house_level_height = 2.5`, `house_roof_angle = 20°`);
- the sloped-roof outline comes from the straight skeleton computed during
  conversion (`osm.gen_twm`, see `geometry.create_straight_skeleton`);
- deterministic colour variation from the footprint position is applied
  (`hue` from `polygon[0].x + polygon[0].y`);
- wall/roof materials are exported per scene.

The **car** and **simple** demos share `car/buildings.tscn`. Its local wall and
roof subresources use `#D9D0C9` and `#C3B5AA`, so the shared materials in
`openstreetmap_demos/materials/` remain unchanged for `third_person`. The older
`openstreetmap_demos/simple/buildings.gd` flat-slab renderer is not mounted by
the aligned `simple/test.tscn`.

## Water, grass, parking and sports lots

`zones_poly.gd` (MeshInstance3D) can triangulate the water/grass/parking/sport
polygons (`zone` export: `Grass`/`Water`/`Parking`/`Sport`) into a flat mesh at
the per-scene `height`. Configurations that mount these zone scenes retain that
path. In the aligned `car` and `simple` demos, separate zone meshes are not
mounted: `draw_ground.gd` paints water `#AAD3DF`, grass `#C8FACC`, parking
`#EEEEEE`, and sport surfaces into the direct-color ground splatmap.

Open `waterway=*` ways are exposed as `data.waterways` and rendered by
`waterways_poly.gd` as flat blue ribbons. The scene exports `material`, `width`
(default `2.0` world units) and `height` (default `0.03`); it is registered in
all three demos. Closed water polygons continue to use `zones_poly.gd`, and
`draw_ground.gd` also stamps the linear waterways into the ground splatmap.

Sports facilities (`leisure=stadium`, `pitch`, `sports_centre`,
`sports_hall`) are carried as `data.sport` and rendered either by a mounted
zone scene or by the ground splatmap. The aligned demos use the splatmap path.

**Court surfaces** are identified per polygon through the `surface` tag
(`data.sport_surface[]`, parallel to `data.sport`): tennis courts for instance
are tagged `sport=tennis` + `surface=clay|acrylic|asphalt`. `sport.tscn`
exposes `surface_materials` (indexed by surface id minus one). `DrawGround`
keeps its legacy colours by default and uses the following opt-in OSM demo
approximations when `osm_palette` is enabled:

| surface id | OSM `surface=` | legacy colour | OSM demo colour |
|---|---|---|---|
| 0 | — / unknown | default green | `#C8FACC` |
| 1 | `clay` | terracotta | `#FCD6A4` (approximation) |
| 2 | `acrylic` | blue | `#AAD3DF` (approximation) |
| 3 | `asphalt` | grey | `#EEEEEE` (approximation) |
| 4 | `artificial_turf` | dark green | `#C8FACC` |
| 5 | `grass` | light green | `#C8FACC` |

## Parking aisles

Roads tagged `service=parking_aisle` are carried through the TWM as
`data.roads[].parking_aisle`. `roads_poly.gd` renders them:

- **narrower** than regular roads of the same lane count
  (`parking_aisle_width_scale = 0.5`, default);
- with the **`parking_aisle_material`** export when set (the shared
  `car`/`simple` road scene provides `#EEEEEE`), otherwise the regular `material`.

## Street objects

`objects.gd` (Node3D) instantiates a fixed set of item scenes at the point
positions from the data:

- `object_type` export enum: `Trees`, `Traffic lights`, `Postboxes`,
  `Fountains`, `Bus stops`, `Street lamps`, `Benches`;
- scenes are selected deterministically: `(p.x + p.y) % scenes.size()`, with a
  deterministic `rotate_y((p.x + p.y) * 6.28)`;
- instances are reused across tiles per `objects`/`multi_mesh` pools.

`multi_mesh.gd` (MultiMeshInstance3D) renders the same object positions as a
MultiMesh — used by `trees.tscn` in several demos:

- `size` export (0.1–10, default 1.0) scales every instance uniformly around
  the exported value, with a deterministic per-instance variance of ±20%
  derived from the position, so the same trees keep their size on reload.
  Set it on the wrapper scene, e.g. `size = 2.0` doubles the trees.

**Traffic-light roadside approximation.** `object_positioning.gd` is shared by
both renderers and is applied only when `object_type` is `Traffic lights`.
The raw OSM node coordinates in `data.traffic_lights` and in the TWM are not
changed. For a light on or near a carriageway, the helper finds the closest
usable road segment and moves the rendered pole perpendicular to it by the
road ribbon half-width plus a clearance. The width calculation mirrors
`roads_poly.gd`, including road class and the default parking-aisle scale;
standalone cycleways are ignored. The exports `traffic_light_lane_width` (default 1.5),
`traffic_light_border_width` (default 0), and `traffic_light_clearance`
(default 1.0 world unit) must match the road renderer's width settings. The
shared demo scene uses `1.2`, `0.8`, and `1.0` respectively, covering its road
and sidewalk ribbons.

Placement is deterministic. A point already clear of all road envelopes stays
at its source position. Otherwise the preferred side is checked against every
road, then the opposite side, then diagonal candidates for intersections where
both perpendicular sides are blocked. This is a visual approximation, not a
reconstruction of OSM `traffic_signals:direction` or exact signal geometry;
other object categories retain their original positions.

## Detail particles

`details.gd` (GPUParticles3D) scatters small meshes (grass blades, stones…)
on the ground:

- `spacing` (default 1.0), `random` (0–1, default 1.0), `distance` (default
  50.0, visibility radius around the tile center);
- the splatmap texture gates placement through the `condition` /
  `condition_mask` shader parameters (`set_center` culls the emitter to
  `amount = 1` when the tile is out of range).

## Collision

`collider.gd` (StaticBody3D), used by the car/third-person demos:

- **ground**: a box (`BoxShape3D`) covering the tile, top at y = 0
  (extents `0.5·TILE_SIZE` × 1 × `0.5·TILE_SIZE`, positioned at y = −1);
- **walls**: a `ConcavePolygonShape3D` built from every building footprint and
  extruded to its final renderer-computed `collision_height` — lets
  vehicles/chars collide with buildings at their actual wall height;
- exports `ground` / `walls` to enable either part.

Catenary masts do not go through `collider.gd`: each instance of
`catenary_mast.tscn` is a `StaticBody3D` with its own `CylinderShape3D`
collision shape on layer 1, so mounted masts are solid in every demo where
physics is active.

Street lamps work the same way. Their shared
`openstreetmap_demos/simple/objects/street_lamp.tscn` scene is a `StaticBody3D`
on layer 1 with a `CylinderShape3D` around the 6 m pole: height 6.0, radius 0.15,
centered at y = 3.0. The visual head is positioned at y = 6.06. Vehicles and
characters therefore cannot drive or walk through the pole in `car`, `simple`,
or a directly launched `third_person` demo.
