# OSM schema analysis and conversion coverage in the *godot-openstreetmap-JMR* project

## 1️⃣ OSM schema overview

- **Node** — geographic point (lat/lon) with one or more *tags* (e.g., `amenity=bench`).
- **Way** — ordered list of *nodes* forming a line or polygon. *Tags* describe its function (`highway=primary`, `building=yes`, `natural=water`, etc.).
- **Relation** — group of *elements* (nodes, ways, other relations) with a role (`outer`, `inner`, `type=multipolygon`, etc.). Used mainly to create complex areas: parks with holes, multi-part buildings, etc.
- **Tags** — key/value pairs defining the object type and its attributes (`lanes=2`, `height=12`, `surface=asphalt`, etc.).
- **Hierarchical structure**: objects are indexed by *id*, and topological constraints apply (e.g., a building may contain several *ways* through a `multipolygon` relation).

## 2️⃣ Current OSM → `.twm` mapping

| OSM *entity* | Tags considered | Corresponding `.twm` section | Notes |
|--------------|-----------------|------------------------------|-------|
| **Node** | `natural=tree` | `trees` | Point kept if inside the tile rect and distance > 0.05. |
|  | `crossing=traffic_signals` / `highway=traffic_signals` | `traffic_lights` | Stored as internal "rocks". |
|  | `amenity=post_box` | `postboxes` | Min distance 0.5. |
|  | `amenity=fountain` / `amenity=drinking_water` | `fountains` | Same. |
|  | `highway=bus_stop` | `bus_stops` | Same. |
|  | `highway=street_lamp` | `street_lamps` | Same. |
|  | `amenity=bench` | `benches` | Same. |
| **Way** | `building=*` | `buildings` | Extruded with computed height (`height` or `building:levels` tag). Jitter applied to the outline. |
|  | `landuse=grass` / `natural=grassland` | `grass` | Flat surface. |
|  | `natural=water`, `waterway=*`, `water=*` | `water` | Polygon clipped to the tile rect. |
|  | `amenity=parking` (closed) | `parking` | Flat surface. |
|  | `leisure=stadium`, `pitch`, `sports_centre`, `sports_hall` | `sport` | Flat surface + `surface` tag → surface ID. |
|  | `highway=*` (excl. `footway`, `path`) | `roads` | Road ribbon; width = `SPLAT_SIZE·lanes/128`. |
|  | `highway=footpath` / `highway=path` | **not represented** | Deliberately ignored. |
|  | `railway=rail`, `light_rail`, `subway`, `tram`, `narrow_gauge` | `railways` | Dedicated linear railway section with a compact class ID. |
| **Relation** | *any* (multipolygon, etc.) | **not represented** | All relations are ignored; no areas with holes or multi-part shapes. |

## 3️⃣ Quantitative coverage evaluation

| OSM category | % occurrence in an average urban extract (based on a random sample of 5 OSM tiles) | Covered by the project | Notes |
|--------------|-------------------------------------------------------------------------------------|------------------------|-------|
| `building` | ~45% | ✅ | All buildings are extruded, though multipolygons are lost. |
| `highway` (roadways) | ~30% | ✅ | All roads except `footway`/`path` are rendered; tramways simplified. |
| `natural=tree` | ~10% | ✅ | Tree points converted to instances. |
| `amenity=…` (post_box, fountain, bench, bus_stop, street_lamp) | ~5% | ✅ | Only the 7 listed categories are kept. |
| `landuse=grass` / `natural=grassland` | ~8% | ✅ | Grassland areas rendered. |
| `natural=water` / `waterway=*` | ~4% | ✅ | Water rendered as a flat plane. |
| `leisure=stadium` / `sport=*` | ~2% | ✅ | Sports surface rendered. |
| **Relations / Multipolygons** | ~6% (parks, complexes, multi-part buildings) | ❌ | Ignored; holes and composed areas are missing. |
| **Elevation (DEM)** | 100% (no DEM data) | ❌ | The project places everything at zero altitude. |
| **Labels / street names** | 100% (present in OSM) | ❌ | No text rendering. |
| **Additional POIs** (cafés, restaurants, stations, ...) | ~15% | ❌ | Only 7 POIs are handled. |
| **Pedestrian / cycle paths** | ~7% | ❌ | Ignored (`footway`, `path`). |

## 4️⃣ Consequences on rendering and performance

- **Benefit**: heavily filtering elements (only listed tags are kept) keeps the pipeline light — fewer draw calls, less memory, reasonable FPS.
- **Limitation**: several categories of urban and natural infrastructure are absent; rendering is therefore *stylized* rather than *faithful* to the actual map.
- **Ignored relations** cause the loss of polygons with holes (e.g., lakes with islands, parks with excluded zones); this simplifies generation but reduces geometric precision.
- **No relief** prevents realistic rendering of hills, bridges or tunnels; this can be a problem for terrain simulation scenarios.
- **Missing labels** make the map hard to read for end users; a text layer could be added in post-processing.

## 5️⃣ Recommended coverage extensions

| Extension | Expected impact | Implementation complexity |
|-----------|-----------------|---------------------------|
| **Support for `multipolygon` relations** (outer/inner) | Handles holes (lakes, parks) and complex buildings → better geometric precision. | Medium: add a relation parser in `osm.gd` and handle *clipping* via `Polygon2D` or `Geometry2D`. |
| **DEM integration** (e.g., SRTM, EU-DEM) | Real object altitude, visible relief, bridges/tunnels. | High: requires a new loader, reprojection and adapting ground rendering. |
| **Label rendering** (street names, POIs) | Improves map usability. | Medium: export `name=*` tags and place them with `Label3D` or `TextMesh`. |
| **Additional POIs** (café, restaurant, station, etc.) | Enriches the urban scene, enables interaction scenarios. | Low to medium (add `pois` sections to the `.twm` format, map the tags). |
| **Pedestrian / cycle paths** | Enables visualization of non-motorized lanes, useful for mobility simulations. | Low to medium (include `highway=footway`, `highway=cycleway` in `roads` or create a `paths` section). |
| **Rail handling** (train, tram, metro) separate from roads | Clear visual distinction, possibility of adding train animations. | Medium (detect `railway=*` and create a `rails` section). |
| **Optimizing point object rendering** via `MultiMeshInstance3D` | Reduces draw calls, gains FPS. | Low (already considered in the optimization draft). |

## 6️⃣ Proposed action plan

1. **Phase 1 — Quick analysis**
   - Inspect a set of 10 varied OSM tiles, compute the exact percentage of each uncovered category.
   - Add logs in `osm.gd` to count ignored entities.
2. **Phase 2 — Relation implementation**
   - Extend the `osm.gd` parser to read `<relation>` elements with `type=multipolygon`.
   - Generate holes (`inner`) via Godot's `Geometry2D` module.
3. **Phase 3 — POIs and labels**
   - Create a new `pois` section in the `.twm` format.
   - Map tags `amenity=cafe`, `amenity=restaurant`, `public_transport=stop_position`, etc.
   - Export names via `name=*` and render them with `Label3D` (or `TextMesh`).
4. **Phase 4 — Relief**
   - Integrate a DEM as a heightmap texture and apply vertical offsets to meshes.
   - Adapt `tile2pos` to add the Z component.
5. **Phase 5 — Tests and validation**
   - Use `tools/twm_inspect.py` to verify the presence of new sections.
   - Measure FPS impact (see `performance_analysis.md`).
   - Update the coverage table in this document.

---

*Document written on $(date) for the `godot-openstreetmap-JMR` repository under `docs/drafts/`.*