## Loads one OpenStreetMap tile and coordinates its renderer children.
##
## `x` and `y` are integer slippy-map tile coordinates at `osm.ZOOM`. Tile
## geometry uses tile-local world units, with Vector2 X mapped to world X and
## Vector2 Y mapped to world Z; one tile spans `osm.TILE_SIZE` world units.
## The `State` node exposes Downloading, Converting, Waiting, Loading, and Error
## indicators for the fetch, conversion, and loading lifecycle. `tile3d.tscn`
## has no Ready child, so `set_state("Ready")` hides all existing indicators.
extends Node3D

signal download_failed(tile: Node3D, message: String, cache_used: bool)

const OSM_SCRIPT = preload("res://addons/openstreetmap/global/osm.gd")
const DOWNLOAD_MAX_TRIES = 3
const DOWNLOAD_RETRY_DELAY = 1.0

var x: Variant
var y: Variant
var osm_x: Variant
var osm_y: Variant

var data: Variant = {}
var http_client: Variant = null
var last_error := ""
var last_error_cache_used := false

var render_to_texture: Variant

var trees_positions := []

const WATER_HEIGHT  = 0.02
const ROAD_HEIGHT  = 0.04
const GRASS_HEIGHT = 0.06

const OSM_SIZE = 1

const SPLAT_GROUND = true
const SPLAT_SIZE   = 512

const MULTIMESH_COUNT = 0

## Defers a state change until deferred calls are processed.
## [param s] Name of the child of `State` to show; all other state children are hidden.
func set_state(s):
	call_deferred("do_set_state", s)

## Shows the state child named `s` and hides every other state child.
## Requires a `State` node with named children.
## [param s] Name of the state child to make visible.
func do_set_state(s):
	for c in get_node("State").get_children():
		if s == c.get_name():
			c.show()
		else:
			c.hide()

## Assigns slippy-map tile coordinates and starts the tile load lifecycle.
##
## Does nothing if the coordinates are unchanged. Otherwise updates the tile's
## position relative to the parent's `reference_position`, renames the node to
## `tile_3d_<x>_<y>`, builds the OSM/TWM cache paths, and calls `update_tile()`.
## [param _x] Integer tile X coordinate at `osm.ZOOM`.
## [param _y] Integer tile Y coordinate at `osm.ZOOM`.
func set_tile(_x, _y):
	if x == _x && y == _y:
		return
	last_error = ""
	last_error_cache_used = false
	x = _x
	y = _y
	osm_x = int(x/OSM_SIZE)*OSM_SIZE
	osm_y = int(y/OSM_SIZE)*OSM_SIZE
	var rp: Variant = get_parent().reference_position
	set_position(osm.TILE_SIZE*Vector3(x-rp.x, 0, y-rp.y))
	set_name("tile_3d_"+str(x)+"_"+str(y))
	var twm_file_name := "user://tiles3d/twm/"+"tile_"+str(osm.ZOOM)+"_"+str(x)+"_"+str(y)+".twm"
	var osm_file_name := "user://tiles3d/osm/"+"tile_"+str(osm.ZOOM)+"_"+str(osm_x)+"_"+str(osm_y)+".osm"
	update_tile(twm_file_name, osm_file_name)

## Ensures cached OSM XML and TWM data exist, then loads the tile.
##
## If neither a valid TWM nor valid OSM XML is cached, requests the OSM bounding
## box with bounded retries and a terminal failure callback. Otherwise converts
## in the background when needed and loads the tile on the main thread.
## [param twm_file_name] Path of the binary TWM cache file.
## [param osm_file_name] Path of the source OSM XML cache file.
## Traceability: PIPELINE-E2E, TILE-RECOVERY.
func update_tile(twm_file_name, osm_file_name) -> void:
	if _has_valid_twm(twm_file_name) or osm.is_valid(osm_file_name):
		_load_cached_tile(twm_file_name, osm_file_name)
		return
	_request_download(twm_file_name, osm_file_name)


func _request_download(twm_file_name, osm_file_name) -> void:
	var pos1: Variant = osm.tile2pos(osm_x, osm_y)
	var pos2: Variant = osm.tile2pos(osm_x+OSM_SIZE, osm_y+OSM_SIZE)
	set_state("Downloading")
	var client: Variant = http_client if http_client != null else http
	client.download(
		"https://api.openstreetmap.org/api/0.6/map?bbox="+str(pos1.x)+","+str(pos2.y)+","+str(pos2.x)+","+str(pos1.y),
		osm_file_name,
		self,
		"finish_download",
		[twm_file_name, osm_file_name],
		"handle_download_failure",
		[twm_file_name, osm_file_name],
		DOWNLOAD_MAX_TRIES,
		DOWNLOAD_RETRY_DELAY
	)


func finish_download(twm_file_name, osm_file_name) -> void:
	if _has_valid_twm(twm_file_name) or osm.is_valid(osm_file_name):
		_load_cached_tile(twm_file_name, osm_file_name)
		return
	handle_download_failure(twm_file_name, osm_file_name, "Downloaded data for tile %d_%d is not valid OSM XML" % [x, y])


## Uses a valid cache after a terminal download failure, or exposes an Error
## state and notifies the parent map when no cached data can be used.
## Traceability: TILE-RECOVERY.
func handle_download_failure(twm_file_name, osm_file_name, message: String) -> void:
	last_error = message
	last_error_cache_used = _has_valid_twm(twm_file_name)
	if not last_error_cache_used:
		last_error_cache_used = osm.is_valid(osm_file_name)
	if last_error_cache_used:
		download_failed.emit(self, message, true)
		_load_cached_tile(twm_file_name, osm_file_name)
		return
	var error_label := get_node_or_null("State/Error") as Label3D
	if error_label != null:
		error_label.text = "Tile %d_%d\nDownload failed\nNo usable cached data" % [x, y]
	set_state("Error")
	download_failed.emit(self, message, false)


func _load_cached_tile(twm_file_name, osm_file_name) -> void:
	set_state("Waiting")
	var request := {twm_file_name = twm_file_name, osm_file_name = osm_file_name}
	if _has_valid_twm(twm_file_name):
		do_update_tile(request)
		return
	var conversion := Callable(OSM_SCRIPT, "gen_twm").bind(osm_file_name, twm_file_name, x, y)
	var completed := Callable(self, "finish_update").bind(twm_file_name, osm_file_name)
	background.run(conversion, completed)

func _has_valid_twm(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var valid := file.get_16() == OSM_SCRIPT.TWM_ID && file.get_8() == OSM_SCRIPT.TWM_VERSION
	file.close()
	return valid

## Starts TWM loading with the supplied cache paths.
## [param data] Dictionary containing `twm_file_name` and `osm_file_name`.
func do_update_tile(data):
	load_twm(data.twm_file_name, data.osm_file_name)

## Completes a background conversion and loads the tile on the main thread.
## [param success] Whether the worker produced a valid TWM file.
func finish_update(success: bool, twm_file_name: String, osm_file_name: String) -> void:
	if not success:
		push_error("TWM conversion failed for tile %d_%d" % [x, y])
		set_state("Waiting")
		return
	do_update_tile({twm_file_name = twm_file_name, osm_file_name = osm_file_name})

## Loads tile geometry from TWM, converting OSM XML when necessary.
##
## The header must match `osm.TWM_ID` and `osm.TWM_VERSION`. A missing or stale
## TWM is regenerated from `osm_file_name` with `osm.gen_twm()` when necessary.
## Background conversion uses a static callable; this method performs any fallback
## conversion and all scene updates on the main thread. The OSM path must contain
## valid XML.
##
## Binary sections are read in this order: buildings (outer ring plus inner
## courtyard hole rings); grass, water, and parking
## polygons; sports polygons with inline surface IDs on disk; road polylines;
## railway polylines with inline railway class IDs; railway platform polygons;
## railway stations, halts, tram stops, and catenary masts; then point lists
## for trees, traffic lights, postboxes, fountains, bus stops, street lamps,
## and benches; linear waterway polylines are appended after those lists.
## Loaded sport polygons and surface IDs are exposed
## as parallel `data.sport` and `data.sport_surface` arrays. Coordinates are
## tile-local world-unit Vector2 values (X east, Y south). Road width is
## `SPLAT_SIZE * lanes / 128`; each road also carries a type, parking-aisle
## flag, lane count, and lane-markings flag. Grass, water, parking, and sport
## polygons with fewer than three points are skipped.
##
## Replaces `data` with the parsed arrays and dictionaries, calls
## `update_data(data)` on children that implement it, requests ground texture
## generation from the parent, and calls `set_state("Ready")`.
## [param twm_file_name] Path of the binary TWM cache file.
## [param osm_file_name] Path of the source OSM XML cache file.
## Traceability: TWM-LOAD.
func load_twm(twm_file_name, osm_file_name):
	data = {}
	if not _has_valid_twm(twm_file_name):
		set_state("Converting")
		var t_convert := Time.get_ticks_usec()
		if not OSM_SCRIPT.gen_twm(osm_file_name, twm_file_name, x, y):
			push_error("Unable to convert OSM file " + osm_file_name)
			return
		print("[osm] convert tile %d_%d in %.1f ms" % [x, y, (Time.get_ticks_usec()-t_convert)/1000.0])
	var file := FileAccess.open(twm_file_name, FileAccess.READ)
	if file == null:
		push_error("Unable to open TWM file " + twm_file_name)
		return
	file.get_16()
	file.get_8()
	var t_load := Time.get_ticks_usec()
	set_state("Loading")
	#
	# Read buildings
	#
	data.buildings = []
	var building_count := file.get_16()
	for i in range(building_count):
		var height := file.get_8()
		var point_count := file.get_16()
		var polygon := PackedVector2Array()
		var c := Vector2(0, 0)
		for j in range(point_count):
			var x: Variant = file.get_float()
			var y: Variant = file.get_float()
			var p := Vector2(x, y)
			polygon.append(p)
		var holes := [ ]
		var hole_count := file.get_8()
		for j in range(hole_count):
			var hole := PackedVector2Array()
			var hole_point_count := file.get_16()
			for k in range(hole_point_count):
				hole.append(Vector2(file.get_float(), file.get_float()))
			holes.append(hole)
		data.buildings.append({ height=height, points=polygon, holes=holes })
	#
	# Read grasslands, water and parking lots
	#
	for area in [ "grass", "water", "parking" ]:
		data[area] = []
		var count := file.get_16()
		for i in range(count):
			var polygon := PackedVector2Array()
			var point_count := file.get_16()
			for j in range(point_count):
				var x: Variant = file.get_float()
				var y: Variant = file.get_float()
				polygon.append(Vector2(x, y))
			if polygon.size() > 2:
				data[area].append(polygon)
	#
	# Read sports lots (with per-polygon `surface` id)
	#
	data.sport = []
	data.sport_surface = []
	var sport_count := file.get_16()
	for i in range(sport_count):
		var surf := file.get_8()
		var polygon := PackedVector2Array()
		var point_count := file.get_16()
		for j in range(point_count):
			var x: Variant = file.get_float()
			var y: Variant = file.get_float()
			polygon.append(Vector2(x, y))
		if polygon.size() > 2:
			data.sport.append(polygon)
			data.sport_surface.append(surf)
	#
	# Read and create roads
	#
	data.roads = []
	var roads_count := file.get_16()
	var roads_vertices := []
	var roads_normals := []
	for i in range(roads_count):
		var lanes := file.get_8()
		var is_parking_aisle := file.get_8() != 0
		var road_type := file.get_8()
		var road_class := file.get_8()
		var lane_markings := file.get_8() != 0
		var oneway_code := file.get_8()
		var oneway := OSM_SCRIPT.ONEWAY_BOTH_WAYS
		if oneway_code == OSM_SCRIPT.ONEWAY_FORWARD:
			oneway = OSM_SCRIPT.ONEWAY_FORWARD
		elif oneway_code == OSM_SCRIPT.ONEWAY_BACKWARD_TWM:
			oneway = OSM_SCRIPT.ONEWAY_BACKWARD
		var line := PackedVector2Array()
		var point_count := file.get_16()
		for j in range(point_count):
			var x: Variant = file.get_float()
			var y: Variant = file.get_float()
			var point := Vector2(x, y)
			line.append(point)
		data.roads.append({
			width = SPLAT_SIZE*lanes/128,
			points = line,
			parking_aisle = is_parking_aisle,
			road_type = road_type,
			road_class = road_class,
			lane_count = lanes,
			lane_markings = lane_markings,
			oneway = oneway
		})
	#
	# Read and create railways
	#
	data.railways = []
	var railways_count := file.get_16()
	for i in range(railways_count):
		var railway_class := file.get_8()
		var line := PackedVector2Array()
		var point_count := file.get_16()
		for j in range(point_count):
			var x: Variant = file.get_float()
			var y: Variant = file.get_float()
			line.append(Vector2(x, y))
		if line.size() > 1:
			data.railways.append({ railway_class = railway_class, points = line })
	#
	# Read railway platform polygons
	#
	data.platforms = []
	var platforms_count := file.get_16()
	for i in range(platforms_count):
		var platform := PackedVector2Array()
		var point_count := file.get_16()
		for j in range(point_count):
			var x: Variant = file.get_float()
			var y: Variant = file.get_float()
			platform.append(Vector2(x, y))
		if platform.size() > 2:
			data.platforms.append(platform)
	#
	# Read railway infrastructure points
	#
	for object_type in [ "railway_stations", "railway_halts", "railway_tram_stops", "catenary_masts" ]:
		var object_count := file.get_16()
		var positions_list := PackedVector2Array()
		for i in range(object_count):
			var ox := file.get_float()
			var oy := file.get_float()
			positions_list.append(Vector2(ox, oy))
		data[object_type] = positions_list
	#
	# Read and create trees, traffic_lights, postboxes and fountains
	#
	for object_type in [ "trees", "traffic_lights", "postboxes", "fountains", "bus_stops", "street_lamps", "benches" ]:
		var object_count := file.get_16()
		var positions_list := PackedVector2Array()
		for i in range(object_count):
			var ox := file.get_float()
			var oy := file.get_float()
			positions_list.append(Vector2(ox, oy))
		data[object_type] = positions_list
	# Read linear waterways appended in TWM v24.
	data.waterways = []
	var waterways_count := file.get_16()
	for i in range(waterways_count):
		var line := PackedVector2Array()
		var point_count := file.get_16()
		for j in range(point_count):
			line.append(Vector2(file.get_float(), file.get_float()))
		if line.size() > 1:
			data.waterways.append({ points = line })
	for c in get_children():
		if c.has_method("update_data"):
			c.update_data(data)
	get_parent().generate_ground_texture(self)
	print("[osm] load tile %d_%d in %.1f ms" % [x, y, (Time.get_ticks_usec()-t_load)/1000.0])
	set_state("Ready")

## Forwards a ground texture to children that implement `set_ground_texture`.
## [param t] Texture to assign, typically generated by the parent map.
func set_ground_texture(t):
	for c in get_children():
		if c.has_method("set_ground_texture"):
			c.set_ground_texture(t)

## Forwards a view-dependent center to children implementing `set_center`.
## [param p] Tile-local center in world units, as `Vector2(x, z)`.
func set_center(p):
	for c in get_children():
		if c.has_method("set_center"):
			c.set_center(p)

## Creates a MultiMeshInstance3D populated from instance positions.
##
## Each element supplies a Vector3 translation and is rotated around Y by its
## instance index in radians. The MultiMesh AABB spans one tile in X/Z and one
## world unit in Y.
## [param array] Array of Vector3 instance translations.
## [param parent] Node that will receive the new MultiMeshInstance3D.
## [param mesh] Mesh assigned to every instance.
func fill_multimesh(array, parent, mesh):
	var multimesh_instance := MultiMeshInstance3D.new()
	parent.add_child(multimesh_instance)
	var identity := Transform3D(Quaternion(Vector3(0, 1, 0), 0))
	var multimesh := MultiMesh.new()
	multimesh.set_mesh(mesh)
	multimesh.set_instance_count(array.size())
	for i in range(array.size()):
		var instance_transform := identity.translated(array[i]).rotated(Vector3(0, 1, 0), i)
		multimesh.set_instance_transform(i, instance_transform)
	multimesh.set_aabb(AABB(Vector3(0, 0, 0), Vector3(osm.TILE_SIZE, 1, osm.TILE_SIZE)))
	multimesh_instance.set_multimesh(multimesh)

