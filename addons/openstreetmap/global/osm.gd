## OpenStreetMap XML parsing, tile coordinate conversion and TWM serialization.
##
## Tile coordinates use the Web Mercator slippy-map grid at `ZOOM`. TWM geometry
## is stored in tile-local world units, with X east and Y south.
extends Node

const GEOMETRY = preload("res://addons/openstreetmap/global/geometry.gd")
const ZOOM = 16
const TILE_SIZE = 256 * 156412.0 / (1 << ZOOM)

const TWM_ID      = 7938
const TWM_VERSION = 27

const ONEWAY_BOTH_WAYS = 0
const ONEWAY_FORWARD = 1
const ONEWAY_BACKWARD = -1
const ONEWAY_BACKWARD_TWM = 2
const ROAD_TYPE_NORMAL = 0
const ROAD_TYPE_CYCLEWAY = 1
const ROAD_TYPE_CYCLE_LANE = 2

# Road width classes carried per road in the TWM, derived from the OSM
# `highway` value. The renderer maps each class to a width multiplier.
const ROAD_CLASS_NORMAL = 0  # secondary, tertiary, residential, unclassified, unknown
const ROAD_CLASS_MAJOR = 1   # motorway, trunk
const ROAD_CLASS_PRIMARY = 2 # primary
const ROAD_CLASS_MINOR = 3   # service, living_street, pedestrian

# Storey height used to convert the OSM `height` tag (in metres) to levels.
const STOREY_HEIGHT_M = 3.0

# `surface` tag ids carried per sport polygon in the TWM (0 = unknown/none).
const SURFACE_CLAY = 1
const SURFACE_ACRYLIC = 2
const SURFACE_ASPHALT = 3
const SURFACE_ARTIFICIAL_TURF = 4
const SURFACE_GRASS = 5

# `railway` track class ids carried in the TWM.
const RAILWAY_RAIL = 1
const RAILWAY_LIGHT_RAIL = 2
const RAILWAY_SUBWAY = 3
const RAILWAY_TRAM = 4
const RAILWAY_NARROW_GAUGE = 5

# Default physical track gauges in metres. The TWM stores only the railway
# class id, so narrow gauge falls back to the common metric gauge.
const STANDARD_GAUGE_M = 1.435
const NARROW_GAUGE_M = 1.0

# Minimum spacing used for point-of-interest deduplication, in world units.
const SMALL_POINT_MIN_DIST = 0.05
const LARGE_POINT_MIN_DIST = 0.5
const MIN_GRID_CELL_SIZE = 0.000001

## Spatial hash used to avoid scanning every existing point for each insertion.
class PointGrid:
	var cell_size: float
	var cells: Dictionary = {}

	func _init(p_cell_size: float, points: Array = []) -> void:
		cell_size = maxf(p_cell_size, MIN_GRID_CELL_SIZE)
		for index in range(points.size()):
			_insert(points[index], index)

	func _key(point: Vector2) -> Vector2i:
		return Vector2i(
			floori(point.x / cell_size),
			floori(point.y / cell_size)
		)

	func _insert(point: Vector2, index: int) -> void:
		var key := _key(point)
		if not cells.has(key):
			cells[key] = []
		cells[key].append(index)

	func _cell_has_close_point(key: Vector2i, point: Vector2, points: Array, min_dist: float) -> bool:
		if not cells.has(key):
			return false
		for index in cells[key]:
			if (points[index] - point).length() < min_dist:
				return true
		return false

	func has_close_point(point: Vector2, points: Array, min_dist: float) -> bool:
		var center := _key(point)
		var radius := int(ceil(min_dist / cell_size))
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				var key := Vector2i(center.x + dx, center.y + dy)
				if _cell_has_close_point(key, point, points, min_dist):
					return true
		return false

	func append(point: Vector2, points: Array) -> void:
		var index := points.size()
		points.append(point)
		_insert(point, index)

## Converts longitude and latitude in degrees to fractional tile coordinates.
##
## Returns `Vector2(x, y)`, where X increases east and Y increases south at the
## configured `ZOOM`.
## Traceability: TILE-COORDS.
static func pos2tile(lon, lat):
	var n := 1 << ZOOM
	var x: Variant = n * (lon / 360.0 + 0.5)
	var a: Variant = lat * PI / 180.0
	var y := n * (1 - (log(tan(a) + 1.0/cos(a)) / PI)) * 0.5
	return Vector2(x, y)

## Converts longitude and latitude in degrees to tile-local world units
## relative to tile (`tx`, `ty`).
##
## The projection, the origin subtraction and the scaling are computed in
## double precision before the `Vector2` is built. Storing the absolute
## fractional tile coordinate (about 2^15 at `ZOOM` 16) in a `Vector2`
## would quantize it to float32 steps of about 0.004 tiles (2.4 m) and
## shift every node by up to ~1 m; local coordinates are small enough to
## be stored exactly.
static func pos2local(lon, lat, tx, ty):
	var n := 1 << ZOOM
	var fx: Variant = n * (lon / 360.0 + 0.5)
	var a: Variant = lat * PI / 180.0
	var fy: Variant = n * (1 - (log(tan(a) + 1.0/cos(a)) / PI)) * 0.5
	return Vector2((fx - tx) * TILE_SIZE, (fy - ty) * TILE_SIZE)

## Converts fractional tile coordinates to longitude and latitude in degrees.
##
## This is the inverse of `pos2tile` within the Web Mercator valid range.
static func tile2pos(x, y):
	var n := 1 << ZOOM
	var lon_deg: Variant = x * 360.0 / n - 180.0
	var lat_rad := atan(sinh(PI * (1.0 - 2.0 * y / n)))
	var lat_deg := lat_rad * 180.0 / PI
	return Vector2(lon_deg, lat_deg)

## Checks whether an OSM XML file exists and contains an `<osm>` element.
##
## Returns false for a missing file or invalid content. For an existing invalid
## file, reports an error and deletes it.
## Traceability: OSM-VALIDATE.
func is_valid(f):
	if !FileAccess.file_exists(f):
		return false
	var parser := XMLParser.new()
	parser.open(f)
	while parser.read() == 0:
		var type: Variant = parser.get_node_type()
		if type == XMLParser.NODE_ELEMENT:
			var name := parser.get_node_name()
			if name == "html":
				break
			elif name == "osm":
				return true
	push_error("Incorrect OSM file "+f)
	DirAccess.remove_absolute(f)
	return false

## Converts an OSM XML file into a binary TWM tile.
##
## `in_file` and `out_file` are paths. `x` and `y` identify the tile origin;
## OSM nodes are projected relative to that origin and scaled by `TILE_SIZE`.
## The output starts with `TWM_ID` and `TWM_VERSION`, followed by the sections
## described in `docs/twm-format.md`.
## Traceability: OSM-CONVERT, TWM-WRITE, OSM-POINTS, OSM-AREAS, OSM-LINEAR.
## Wiki registry: OSM-CONVERT, OSM-POINTS, OSM-AREAS, OSM-LINEAR.
static func gen_twm(in_file, out_file, x, y):
	var parser := XMLParser.new()
	var open_error := parser.open(in_file)
	if open_error != OK:
		push_error("Cannot open OSM file " + in_file)
		return false
	var nodes := { }
	var ways := { }
	var buildings := [ ]
	var houses := [ ]
	var grasslands := [ ]
	var water := [ ]
	var waterways := [ ]
	var parkings := [ ]
	var sports := [ ]
	var roads := [ ]
	var railways := [ ]
	var platforms := [ ]
	var railway_stations := [ ]
	var railway_halts := [ ]
	var railway_tram_stops := [ ]
	var catenary_masts := [ ]
	var trees := [ ]
	var rocks := [ ]
	var post_boxes := [ ]
	var fountains := [ ]
	var bus_stops := [ ]
	var street_lamps := [ ]
	var benches := [ ]
	var trees_grid := PointGrid.new(SMALL_POINT_MIN_DIST)
	var rocks_grid := PointGrid.new(SMALL_POINT_MIN_DIST)
	var post_boxes_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	var fountains_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	var bus_stops_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	var street_lamps_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	var benches_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	var railway_stations_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	var railway_halts_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	var railway_tram_stops_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	var catenary_masts_grid := PointGrid.new(LARGE_POINT_MIN_DIST)
	# Way geometry kept by id so that multipolygon relations (which come after
	# the ways and reference them) can assemble their outer rings.
	var way_points := { }
	# Way ids that are members of a building multipolygon relation: their
	# standalone building records are dropped because the relation represents
	# them (a tagged member way would otherwise fill its courtyard twice).
	var building_relation_members := { }
	var stack := [ ]
	var count := 0
	var last_node: Variant
	var last_node2: Variant
	var rect := Rect2(Vector2(0, 0), Vector2(TILE_SIZE, TILE_SIZE))
	while parser.read() == 0:
		var pop_item := false
		var type: Variant = parser.get_node_type()
		if type == XMLParser.NODE_ELEMENT:
			if parser.is_empty():
				pop_item = true
			var name := parser.get_node_name()
			stack.append( { name = name, tags = {} } )
			# Operations that must be executed when entering an XML node
			if name == "node":
				stack.back().pending_points = []
				var pos: Vector2 = pos2local(
					float(parser.get_named_attribute_value("lon")),
					float(parser.get_named_attribute_value("lat")),
					x, y
				)
				var id := parser.get_named_attribute_value("id")
				if nodes.has(id):
					push_warning("tile "+str(x)+"_"+str(y)+": duplicate node "+id)
				nodes[id] = pos
				stack.back().pos = pos
			elif name == "way":
				stack.back().id = parser.get_named_attribute_value("id")
				stack.back().nodes = [ ]
				stack.back().type = "none"
				last_node = null
				last_node2 = null
			elif name == "relation":
				stack.back().id = parser.get_named_attribute_value("id")
				stack.back().members = [ ]
				stack.back().type = "none"
				last_node = null
				last_node2 = null
			elif name == "member":
				# Members belong to the enclosing relation element.
				stack[stack.size()-2].members.append({
					type = parser.get_named_attribute_value("type"),
					ref = parser.get_named_attribute_value("ref"),
					role = parser.get_named_attribute_value("role")
				})
			elif name == "nd":
				var ref: Variant = parser.get_named_attribute_value("ref")
				if nodes.has(ref):
					var node: Variant = nodes[ref]
					# A node equal to the first collected one closes the ring:
					# always keep it so thinning cannot open the ring.
					var way_nodes: Variant = stack[stack.size()-2].nodes
					var ring_closing: Variant = not way_nodes.is_empty() && node == way_nodes[0]
					if last_node == null || (node-last_node).length() > 2 || ring_closing:
						if not ring_closing && last_node2 != null && abs((last_node - last_node2).angle_to(node-last_node)) < 0.1:
							way_nodes.pop_back()
						else:
							last_node2 = last_node
						last_node = node
						way_nodes.append(node)
			elif name == "tag":
				var stack_size := stack.size()
				var k := parser.get_named_attribute_value("k")
				var v := parser.get_named_attribute_value("v")
				stack[stack_size-2].tags[k] = v
				if stack[stack_size-2].has("pos"):
					var pos: Variant = stack[stack_size-2].pos
					if rect.has_point(pos):
						if k == "natural" && v == "tree":
							queue_point(stack[stack_size-2], trees, trees_grid, pos, SMALL_POINT_MIN_DIST)
						elif (k == "crossing" && v == "traffic_signals") || (k == "highway" && v == "traffic_signals"):
							queue_point(stack[stack_size-2], rocks, rocks_grid, pos, SMALL_POINT_MIN_DIST)
						elif k == "amenity":
							if v == "post_box":
								queue_point(stack[stack_size-2], post_boxes, post_boxes_grid, pos, LARGE_POINT_MIN_DIST)
							elif v == "fountain" || v == "drinking_water":
								queue_point(stack[stack_size-2], fountains, fountains_grid, pos, LARGE_POINT_MIN_DIST)
							elif v == "bench":
								queue_point(stack[stack_size-2], benches, benches_grid, pos, LARGE_POINT_MIN_DIST)
						elif k == "highway":
							if v == "bus_stop":
								queue_point(stack[stack_size-2], bus_stops, bus_stops_grid, pos, LARGE_POINT_MIN_DIST)
							elif v == "street_lamp":
								queue_point(stack[stack_size-2], street_lamps, street_lamps_grid, pos, LARGE_POINT_MIN_DIST)
						elif k == "railway":
							if v == "station":
								queue_point(stack[stack_size-2], railway_stations, railway_stations_grid, pos, LARGE_POINT_MIN_DIST)
							elif v == "halt":
								queue_point(stack[stack_size-2], railway_halts, railway_halts_grid, pos, LARGE_POINT_MIN_DIST)
							elif v == "tram_stop":
								queue_point(stack[stack_size-2], railway_tram_stops, railway_tram_stops_grid, pos, LARGE_POINT_MIN_DIST)
						elif k == "power" && v == "catenary_mast":
							queue_point(stack[stack_size-2], catenary_masts, catenary_masts_grid, pos, LARGE_POINT_MIN_DIST)
				if k == "building":
					stack[stack.size()-2].type = "building"
				elif (k == "landuse" && v == "grass") || (k == "natural" && v == "grassland"):
					if stack[stack_size-2].get("type", "none") != "building":
						stack[stack_size-2].type = "grassland"
				elif (k == "natural" && v == "water") || k == "waterway" || k == "water":
					if stack[stack_size-2].get("type", "none") != "building":
						stack[stack_size-2].type = "water"
					if k == "waterway":
						stack[stack_size-2].waterway = v
				elif k == "amenity" && v == "parking":
					if stack[stack_size-2].get("type", "none") != "building":
						stack[stack_size-2].type = "parking"
				elif (k == "leisure" && (v == "stadium" || v == "pitch" || v == "sports_centre" || v == "sports_hall")):
					if stack[stack_size-2].get("type", "none") != "building":
						stack[stack_size-2].type = "sport"
				elif k == "highway":
					stack[stack_size-2].highway = v
					var current_type: String = stack[stack_size-2].get("type", "none")
					if v == "platform":
						if current_type != "building" && current_type != "railway":
							stack[stack_size-2].type = "platform"
					elif (v != "footway" && v != "path") && current_type != "building" && current_type != "railway" && current_type != "platform":
						stack[stack_size-2].type = "road"
				elif k == "cycleway":
					stack[stack_size-2].cycleway = v
				elif k == "railway":
					var railway_class := railway_id(v)
					var current_type: String = stack[stack_size-2].get("type", "none")
					if railway_class != 0 && current_type != "building":
						stack[stack_size-2].type = "railway"
						stack[stack_size-2].railway_class = railway_class
					elif v == "platform" && current_type != "building":
						stack[stack_size-2].type = "platform"
				elif k == "public_transport":
					var current_type: String = stack[stack_size-2].get("type", "none")
					if v == "platform" && current_type != "building" && current_type != "railway":
						stack[stack_size-2].type = "platform"
				elif k == "service":
					stack[stack.size()-2].service = v
				elif k == "surface":
					stack[stack.size()-2].surface = v
				elif k == "lanes":
					stack[stack.size()-2].lanes = int(v)
				elif k == "lane_markings":
					stack[stack.size()-2].lane_markings = v
				elif k == "oneway":
					stack[stack.size()-2].oneway = oneway_direction(v)
				elif k == "building:levels":
					stack[stack.size()-2].height = int(v)
				elif k == "height" && v.is_valid_float():
					stack[stack.size()-2].height_m = float(v)
		elif type == XMLParser.NODE_ELEMENT_END:
			pop_item = true
		if pop_item:
			# Operations that must be executed when exiting an XML node
			if stack.back().name == "node":
				if not is_underground_tags(stack.back().get("tags", {})):
					for pending in stack.back().get("pending_points", []):
						add_item(pending.points, pending.position, pending.min_dist, pending.grid)
			elif stack.back().name == "way":
				var way_nodes: Variant = stack.back().nodes
				var way_type: String = stack.back().type
				if way_type == "water" && stack.back().has("waterway"):
					if way_nodes.size() >= 2 && way_nodes.front() != way_nodes.back():
						way_type = "waterway"
				# Keep the (processed) geometry for multipolygon relations.
				if way_nodes.size() >= 2:
					way_points[stack.back().id] = way_nodes
				var valid_geometry: bool = way_nodes.size() >= 2
				if way_type in ["building", "grassland", "water", "parking", "sport", "platform"]:
					valid_geometry = way_nodes.size() >= 4 && way_nodes.front() == way_nodes.back()
				if not valid_geometry:
					stack.pop_back()
					continue
				if is_underground_tags(stack.back().get("tags", {})):
					stack.pop_back()
					continue
				if way_type == "building":
					add_building(buildings, rect, way_nodes, stack.back().get("height", 0), stack.back().get("height_m", 0.0), [ ], stack.back().id)
				elif way_type == "grassland":
					var grassland_nodes: Variant = GEOMETRY.fix_polygon(way_nodes)
					if GEOMETRY.polygon_has_problems(grassland_nodes) == 0:
						grasslands.append(grassland_nodes)
					else:
						push_warning("tile "+str(x)+"_"+str(y)+": grassland polygon has problems")
				elif way_type == "waterway":
					if polyline_crosses_rect(way_nodes, rect):
						waterways.append({ nodes = way_nodes })
				elif way_type == "water":
					var water_nodes: Variant = stack.back().nodes
					if water_nodes.front() == water_nodes.back():
						water_nodes = GEOMETRY.clamp_polygon(water_nodes, rect)
						if water_nodes.size() > 0:
							water.append(water_nodes)
				elif way_type == "parking":
					var parking_nodes: Variant = GEOMETRY.fix_polygon(way_nodes)
					if GEOMETRY.polygon_has_problems(parking_nodes) == 0:
						parkings.append(parking_nodes)
					else:
						push_warning("tile "+str(x)+"_"+str(y)+": parking polygon has problems")
				elif way_type == "sport":
					var sport_nodes: Variant = GEOMETRY.fix_polygon(way_nodes)
					if GEOMETRY.polygon_has_problems(sport_nodes) == 0:
						sports.append({
							points = sport_nodes,
							surface = surface_id(stack.back().get("surface", ""))
						})
					else:
						push_warning("tile "+str(x)+"_"+str(y)+": sport polygon has problems")
				elif way_type == "road":
					var road_nodes := way_nodes
					if polyline_crosses_rect(road_nodes, rect):
						var lanes: Variant = 1
						if stack.back().has("lanes"):
							lanes = stack.back().lanes
						var aisle: Variant = stack.back().get("service", "") == "parking_aisle"
						var road_type := ROAD_TYPE_NORMAL
						if stack.back().get("highway", "") == "cycleway":
							road_type = ROAD_TYPE_CYCLEWAY
						elif stack.back().get("cycleway", "") == "lane" || stack.back().get("cycleway", "") == "track":
							road_type = ROAD_TYPE_CYCLE_LANE
						roads.append({
							nodes = road_nodes,
							lanes = lanes,
							parking_aisle = aisle,
							road_type = road_type,
							road_class = road_class_id(stack.back().get("highway", "")),
							lane_markings = stack.back().get("lane_markings", "") == "yes",
							oneway = stack.back().get("oneway", ONEWAY_BOTH_WAYS)
						})
				elif way_type == "railway":
					var railway_nodes := way_nodes
					if polyline_crosses_rect(railway_nodes, rect):
						railways.append({
							nodes = railway_nodes,
							railway_class = stack.back().get("railway_class", RAILWAY_RAIL)
						})
				elif way_type == "platform":
					if way_nodes.size() >= 4 && way_nodes.front() == way_nodes.back():
						var platform_nodes: Variant = GEOMETRY.fix_polygon(way_nodes.duplicate())
						if platform_nodes.size() >= 3 && rect.has_point(way_center(platform_nodes)):
							if GEOMETRY.polygon_has_problems(platform_nodes) == 0:
								platforms.append(platform_nodes)
							else:
								push_warning("tile "+str(x)+"_"+str(y)+": platform polygon has problems")
			elif stack.back().name == "relation":
				# Multipolygon relations with a `building` tag: assemble the
				# `outer` member ways into closed rings (a ring is often split
				# into several ways), extrude each as a building and attach the
				# assembled `inner` rings contained in it as courtyard holes.
				# This covers stadiums, hospitals, schools, courtyarded blocks,
				# etc. whose footprint lives on a relation instead of a plain way.
				if stack.back().type == "building":
					for m in stack.back().members:
						if m.type == "way":
							building_relation_members[m.ref] = true
					if is_underground_tags(stack.back().get("tags", {})):
						stack.pop_back()
						continue
					var outer_ways := [ ]
					var inner_ways := [ ]
					for m in stack.back().members:
						if m.type != "way" || !way_points.has(m.ref):
							# Member way outside this tile: skip the ring.
							continue
						if m.role == "outer":
							outer_ways.append(way_points[m.ref])
						elif m.role == "inner":
							inner_ways.append(way_points[m.ref])
					var outers: Variant = assemble_rings(outer_ways)
					var inners: Variant = assemble_rings(inner_ways)
					for outer in outers:
						var holes := [ ]
						for inner in inners:
							if inner.size() >= 3 && Geometry2D.is_point_in_polygon(inner[0], outer):
								holes.append(inner)
						add_building(buildings, rect, outer.duplicate(),
								stack.back().get("height", 0), stack.back().get("height_m", 0.0), holes)
			stack.pop_back()
	var out := FileAccess.open(out_file, FileAccess.WRITE)
	if out == null:
		push_error("Cannot write TWM file " + out_file)
		return false
	out.store_16(TWM_ID)
	out.store_8(TWM_VERSION)
	var out_buildings := [ ]
	for b in buildings:
		if not building_relation_members.has(b.get("source_way", "")):
			out_buildings.append(b)
	out.store_16(out_buildings.size())
	for b in out_buildings:
		out.store_8(b.height)
		out.store_16(b.polygon.size())
		for v in b.polygon:
			out.store_float(v.x)
			out.store_float(v.y)
		out.store_8(b.holes.size())
		for h in b.holes:
			out.store_16(h.size())
			for v in h:
				out.store_float(v.x)
				out.store_float(v.y)
	out.store_16(grasslands.size())
	for g in grasslands:
		out.store_16(g.size())
		for v in g:
			out.store_float(v.x)
			out.store_float(v.y)
	out.store_16(water.size())
	for w in water:
		out.store_16(w.size())
		for v in w:
			out.store_float(v.x)
			out.store_float(v.y)
	out.store_16(parkings.size())
	for p in parkings:
		out.store_16(p.size())
		for v in p:
			out.store_float(v.x)
			out.store_float(v.y)
	out.store_16(sports.size())
	for s in sports:
		out.store_8(s.surface)
		out.store_16(s.points.size())
		for v in s.points:
			out.store_float(v.x)
			out.store_float(v.y)
	out.store_16(roads.size())
	for r in roads:
		out.store_8(r.lanes)
		out.store_8(1 if r.parking_aisle else 0)
		out.store_8(r.road_type)
		out.store_8(r.road_class)
		out.store_8(1 if r.lane_markings else 0)
		out.store_8(ONEWAY_BACKWARD_TWM if r.oneway == ONEWAY_BACKWARD else r.oneway)
		out.store_16(r.nodes.size())
		for v in r.nodes:
			out.store_float(v.x)
			out.store_float(v.y)
	out.store_16(railways.size())
	for r in railways:
		out.store_8(r.railway_class)
		out.store_16(r.nodes.size())
		for v in r.nodes:
			out.store_float(v.x)
			out.store_float(v.y)
	out.store_16(platforms.size())
	for p in platforms:
		out.store_16(p.size())
		for v in p:
			out.store_float(v.x)
			out.store_float(v.y)
	store_list(out, railway_stations)
	store_list(out, railway_halts)
	store_list(out, railway_tram_stops)
	store_list(out, catenary_masts)
	store_list(out, trees)
	store_list(out, rocks)
	store_list(out, post_boxes)
	store_list(out, fountains)
	store_list(out, bus_stops)
	store_list(out, street_lamps)
	store_list(out, benches)
	out.store_16(waterways.size())
	for waterway in waterways:
		out.store_16(waterway.nodes.size())
		for v in waterway.nodes:
			out.store_float(v.x)
			out.store_float(v.y)
	out.close()
	return true

## Resolve a `surface` tag (of a sport way) to a TWM surface id.
## 0 = unknown/none (rendered with the default sport material).
static func surface_id(surface: String) -> int:
	match surface:
		"clay":
			return SURFACE_CLAY
		"acrylic":
			return SURFACE_ACRYLIC
		"asphalt":
			return SURFACE_ASPHALT
		"artificial_turf":
			return SURFACE_ARTIFICIAL_TURF
		"grass":
			return SURFACE_GRASS
	return 0

## Resolve a supported `railway` way value to a compact TWM railway class id.
## Unsupported or lifecycle-only values (for example `construction`) return 0.
static func railway_id(railway: String) -> int:
	match railway:
		"rail":
			return RAILWAY_RAIL
		"light_rail":
			return RAILWAY_LIGHT_RAIL
		"subway":
			return RAILWAY_SUBWAY
		"tram":
			return RAILWAY_TRAM
		"narrow_gauge":
			return RAILWAY_NARROW_GAUGE
	return 0

## Maps the supported OSM oneway values to a direction along the way points.
## Unsupported and conditional values conservatively remain double-sens.
static func oneway_direction(value: String) -> int:
	match value.strip_edges().to_lower():
		"yes":
			return ONEWAY_FORWARD
		"-1":
			return ONEWAY_BACKWARD
		_:
			return ONEWAY_BOTH_WAYS


## Resolve an OSM `highway` way value to a TWM road width class id.
## Values not listed above fall back to ROAD_CLASS_NORMAL.
static func road_class_id(highway: String) -> int:
	match highway:
		"motorway", "trunk":
			return ROAD_CLASS_MAJOR
		"primary":
			return ROAD_CLASS_PRIMARY
		"service", "living_street", "pedestrian":
			return ROAD_CLASS_MINOR
	return ROAD_CLASS_NORMAL

## Width multiplier applied to a road of the given class at render time,
## after the regular lane-based width calculation. Parking aisles and
## cycleways keep their own scales and do not use this multiplier.
static func road_width_scale(road_class: int) -> float:
	match road_class:
		ROAD_CLASS_MAJOR:
			return 1.5
		ROAD_CLASS_PRIMARY:
			return 1.25
		ROAD_CLASS_MINOR:
			return 0.5
	return 1.0

## Default physical track gauge in metres for a TWM railway class id.
##
## Most classes use the standard gauge; `narrow_gauge` falls back to 1.0 m
## because the TWM does not store the OSM `gauge` tag.
static func railway_gauge_m(railway_class: int) -> float:
	if railway_class == RAILWAY_NARROW_GAUGE:
		return NARROW_GAUGE_M
	return STANDARD_GAUGE_M

## Resolve a building height in levels: prefer the OSM `height` tag (metres,
## converted with STOREY_HEIGHT_M), then `building:levels`, then a fallback
## derived from the footprint area. The fallback may return 0 for tiny
## footprints; callers skip those buildings (unchanged behaviour).
static func building_levels(levels: int, height_m: float, area: float) -> int:
	if height_m > 0.0:
		return int(round(height_m / STOREY_HEIGHT_M))
	if levels >= 1:
		return levels
	return int(floor(0.75 * sqrt(sqrt(area))))

## Returns the vertex-average center of a non-empty sequence of points.
##
## This is the arithmetic mean of the vertices, not an area centroid.
static func way_center(points):
	var c := Vector2(0, 0)
	for p in points:
		c += p
	return c / points.size()

## Liang-Barsky clip test: returns true when the segment `a`-`b` intersects
## the rectangle `rect`, including when it crosses it with both endpoints
## outside.
static func segment_intersects_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var dx := b.x - a.x
	var dy := b.y - a.y
	var p := [-dx, dx, -dy, dy]
	var q := [a.x - rect.position.x, rect.end.x - a.x, a.y - rect.position.y, rect.end.y - a.y]
	for i in range(4):
		if p[i] == 0:
			if q[i] < 0:
				return false
		else:
			var t: Variant = q[i] / p[i]
			if p[i] < 0:
				t0 = maxf(t0, t)
			else:
				t1 = minf(t1, t)
			if t0 > t1:
				return false
	return true

## Returns true when the polyline crosses or touches the rectangle `rect`:
## either a vertex lies inside it, or one of its segments intersects it. A
## simplified polyline can keep every vertex outside the tile while the line
## still crosses it; testing only vertices would drop such ways.
static func polyline_crosses_rect(points, rect: Rect2) -> bool:
	for p in points:
		if rect.has_point(p):
			return true
	for i in range(points.size() - 1):
		if segment_intersects_rect(points[i], points[i + 1], rect):
			return true
	return false

## Joins multipolygon member ways into closed rings.
##
## A ring is often split into several way segments that share endpoints; this
## connects the segments in any direction until each chain closes on itself.
## `ways` is an array of point sequences (open or already closed). Returns the
## closed rings, each with its closing point duplicated; chains that cannot be
## closed (incomplete data, member ways outside the tile) are dropped. The input
## sequences are not modified.
static func assemble_rings(ways):
	const JOIN_EPS = 0.001
	var rings := [ ]
	var remaining := [ ]
	for w in ways:
		remaining.append(Array(w))
	while not remaining.is_empty():
		var current: Variant = remaining.pop_back()
		var extended := true
		while extended:
			extended = false
			for i in range(remaining.size()):
				var w: Variant = remaining[i]
				var joined: Variant = [ ]
				if current[current.size()-1].distance_to(w[0]) < JOIN_EPS:
					joined = current + w.slice(1)
				elif current[current.size()-1].distance_to(w[w.size()-1]) < JOIN_EPS:
					var rw: Variant = w.duplicate()
					rw.reverse()
					joined = current + rw.slice(1)
				elif current[0].distance_to(w[w.size()-1]) < JOIN_EPS:
					joined = w.slice(0, w.size()-1) + current
				elif current[0].distance_to(w[0]) < JOIN_EPS:
					var rw2: Variant = w.duplicate()
					rw2.reverse()
					joined = rw2.slice(0, rw2.size()-1) + current
				else:
					continue
				current = joined
				remaining.remove_at(i)
				extended = true
				break
		if current.size() >= 4 && current[0].distance_to(current[current.size()-1]) < JOIN_EPS:
			rings.append(current)
	return rings

## Prepares and appends a building record to `buildings` when it passes filtering.
##
## `ring` is a footprint in tile-local world units and `rect` is used for
## vertex-average center culling (not an area centroid). `height_storeys` and
## `height_m` are the OSM level and metre tags. The footprint is normalized and
## oriented, and its height is derived. When the height and polygon-problem
## checks pass, up to ten jittered copies are prepared. Skeleton triangulation
## is checked for empty output on `building_nodes`, not on each jittered
## `fixed_nodes` copy; the last `fixed_nodes` is appended regardless of the
## retry outcome. The input ring is not modified. `holes` is an array of inner
## rings (courtyards) contained in the footprint; each hole is normalized and
## kept only when it has at least three points and no self-intersections. Mesh
## extrusion is performed by the renderer. `source_way` optionally records the
## OSM way id the footprint comes from, so callers can filter records later.
static func add_building(buildings, rect, ring, height_storeys, height_m, holes = [ ], source_way = ""):
	var normalized: Variant = ring.duplicate()
	var building_nodes: Variant = GEOMETRY.fix_polygon(normalized)
	if !rect.has_point(way_center(building_nodes)):
		return
	var area: Variant = GEOMETRY.polygon_area(building_nodes)
	if area < 0:
		area = -area
	else:
		GEOMETRY.reverse_polygon(building_nodes)
	var height := building_levels(height_storeys, height_m, area)
	if height > 0 && GEOMETRY.polygon_has_problems(building_nodes) == 0:
		var fixed_holes := [ ]
		for hole in holes:
			if hole.size() < 3:
				continue
			var fixed_hole: Variant = GEOMETRY.fix_polygon(hole.duplicate())
			if fixed_hole.size() >= 3 && GEOMETRY.polygon_has_problems(fixed_hole) == 0:
				fixed_holes.append(fixed_hole)
		var fixed_nodes: Variant
		for _i in range(10):
			var retry := false
			fixed_nodes = [ ]
			for n in building_nodes:
				fixed_nodes.append(n+0.1*Vector2(randf(), randf()))
			var skeleton: Variant = GEOMETRY.create_straight_skeleton(building_nodes)
			for p in skeleton:
				if Geometry2D.triangulate_polygon(p).size() == 0:
					retry = true
			if !retry:
				break
		buildings.append({ height = height, polygon = fixed_nodes, holes = fixed_holes, source_way = source_way})

## Returns true only for features explicitly tagged as underground.
##
## `layer` is deliberately ignored: OSM uses it for relative vertical ordering,
## not as proof of absolute underground elevation. A `level` tag must contain
## only negative numeric values; mixed values such as `-1;0` are retained because
## the TWM has no per-segment level information. `location` accepts the explicit
## underground values `underground`, `basement`, and `in tunnel` when used alone.
static func is_underground_tags(tags: Dictionary) -> bool:
	var location := str(tags.get("location", "")).strip_edges()
	if location in ["underground", "basement", "in tunnel"]:
		return true
	var tunnel := str(tags.get("tunnel", "")).strip_edges()
	if not tunnel.is_empty() and tunnel != "no":
		return true
	if not tags.has("level"):
		return false
	var found_level := false
	for level in str(tags.get("level", "")).split(";", false):
		var value := str(level).strip_edges()
		if not value.is_valid_float() or float(value) >= 0.0:
			return false
		found_level = true
	return found_level

## Defers a point insertion until every tag of its OSM node has been read.
## The array and grid are references, so flushing preserves the original
## category order and de-duplication behavior for surface points.
static func queue_point(parent, points, grid, position, min_dist) -> void:
	if not parent.has("pending_points"):
		parent.pending_points = []
	parent.pending_points.append({
		"points": points,
		"grid": grid,
		"position": position,
		"min_dist": min_dist,
	})

## Appends `item` to `list` unless an existing point is closer than `min_dist`.
##
## The list is modified in place. A point exactly `min_dist` away is kept.
## When `grid` is supplied, it must be a `PointGrid` initialized for `list` and
## reused across calls. Without a grid, a linear scan with AABB rejection is used.
static func add_item(list, item, min_dist, grid = null):
	if grid != null:
		if min_dist <= 0.0:
			grid.append(item, list)
			return
		if grid.has_close_point(item, list, min_dist):
			return
		grid.append(item, list)
		return
	for existing in list:
		if (
			absf(existing.x - item.x) >= min_dist
			or absf(existing.y - item.y) >= min_dist
		):
			continue
		if (existing - item).length() < min_dist:
			return
	list.append(item)

## Writes a point list to an open binary `FileAccess`.
##
## Writes a 16-bit count followed by each point's X and Y as 32-bit floats.
static func store_list(out, l):
	out.store_16(l.size())
	for t in l:
		out.store_float(t.x)
		out.store_float(t.y)
