class_name TestOsm
extends GdUnitTestSuite

## Unit tests for the `osm` autoload (addons/openstreetmap/global/osm.gd).
## Tiling math and item helpers; temporary files are used for I/O tests.

# 2^ZOOM with ZOOM = 16 (powers-of-two tile grid)
const N := 65536


func test_tile_size_matches_formula() -> void:
	# TILE_SIZE = 256 * 156412.0 / (1 << ZOOM) = 256 * 156412.0 / 65536
	assert_float(osm.TILE_SIZE).is_equal_approx(256.0 * 156412.0 / float(N), 1e-3)


func test_twm_format_constants() -> void:
	assert_int(osm.TWM_ID).is_equal(7938)
	# Current .twm format version (bumped 6→13 "TWM v13", 13→15, 15→16, 16→17, 17→18, then 18→19, then 19→20, then 20→21, then 21→22, then 22→23, then 23→24, then 24→25, then 25→26, then 26→27).
	# Keep in sync with every TWM_VERSION bump in global/osm.gd.
	assert_int(osm.TWM_VERSION).is_equal(27)
	assert_int(osm.oneway_direction("yes")).is_equal(osm.ONEWAY_FORWARD)
	assert_int(osm.oneway_direction("no")).is_equal(osm.ONEWAY_BOTH_WAYS)
	assert_int(osm.oneway_direction("-1")).is_equal(osm.ONEWAY_BACKWARD)
	assert_int(osm.oneway_direction("reversible")).is_equal(osm.ONEWAY_BOTH_WAYS)


func test_tile_size_is_about_611_meters() -> void:
	# sanity: one OSM tile cell is ~611 m at zoom 16
	assert_float(osm.TILE_SIZE).is_equal_approx(611.0, 1.0)


func test_pos2tile_origin() -> void:
	var tile: Vector2 = osm.pos2tile(0.0, 0.0)
	assert_float(tile.x).is_equal_approx(N / 2.0, 1e-3)
	assert_float(tile.y).is_equal_approx(N / 2.0, 1e-3)


func test_tile2pos_top_left_corner() -> void:
	# tile (0,0) is the Web-Mercator top-left corner
	var pos: Vector2 = osm.tile2pos(0, 0)
	assert_float(pos.x).is_equal_approx(-180.0, 1e-4)
	assert_float(pos.y).is_equal_approx(85.0511287798, 1e-5)


func test_pos2tile_roundtrip() -> void:
	# pairs are (lon, lat), both within the Web-Mercator validity range
	for lon_lat in [[9.1008, 48.7419], [151.21, -33.86], [0.0, 0.0], [-74.0, 40.7128], [30.0, 60.0]]:
		var tile: Vector2 = osm.pos2tile(lon_lat[0], lon_lat[1])
		var back: Vector2 = osm.tile2pos(tile.x, tile.y)
		assert_float(back.x).is_equal_approx(lon_lat[0], 1e-3)
		assert_float(back.y).is_equal_approx(lon_lat[1], 1e-3)


func test_pos2local_matches_double_precision_projection() -> void:
	# Storing the absolute fractional tile coordinate (~33408) in a Vector2
	# would quantize it to float32 steps of ~0.004 tiles (~2.4 m); pos2local
	# must match the double-precision projection within a milli-unit.
	var lon := 3.5179988
	var lat := 50.3506426
	var local: Vector2 = osm.pos2local(lon, lat, 33409, 22123)
	var fx: Variant = N * (lon / 360.0 + 0.5)
	var a: Variant = lat * PI / 180.0
	var fy: Variant = N * (1 - (log(tan(a) + 1.0/cos(a)) / PI)) * 0.5
	var expected_x: Variant = (fx - 33409) * osm.TILE_SIZE
	var expected_y: Variant = (fy - 22123) * osm.TILE_SIZE
	assert_float(local.x).is_equal_approx(expected_x, 0.001)
	assert_float(local.y).is_equal_approx(expected_y, 0.001)


func test_segment_intersects_rect_crossing_with_endpoints_outside() -> void:
	var rect := Rect2(Vector2(0, 0), Vector2(osm.TILE_SIZE, osm.TILE_SIZE))
	assert_bool(osm.segment_intersects_rect(Vector2(-100, 100), Vector2(800, 100), rect)).is_true()
	assert_bool(osm.segment_intersects_rect(Vector2(-100, -100), Vector2(800, 800), rect)).is_true()
	assert_bool(osm.segment_intersects_rect(Vector2(-100, 100), Vector2(-50, 100), rect)).is_false()
	assert_bool(osm.segment_intersects_rect(Vector2(100, 100), Vector2(200, 200), rect)).is_true()


func test_polyline_crosses_rect_keeps_simplified_line_crossing_tile() -> void:
	# Both kept vertices are outside the tile but the segment crosses it.
	var rect := Rect2(Vector2(0, 0), Vector2(osm.TILE_SIZE, osm.TILE_SIZE))
	var line := [Vector2(-222, 11), Vector2(727, 11)]
	assert_bool(osm.polyline_crosses_rect(line, rect)).is_true()
	assert_bool(osm.polyline_crosses_rect([Vector2(-222, 11), Vector2(-50, 11)], rect)).is_false()
	assert_bool(osm.polyline_crosses_rect([Vector2(100, 100)], rect)).is_true()


func test_way_center_is_average() -> void:
	var pts := [Vector2(0, 0), Vector2(2, 0), Vector2(2, 2)]
	var c: Vector2 = osm.way_center(pts)
	assert_float(c.x).is_equal_approx(4.0 / 3.0, 1e-6)
	assert_float(c.y).is_equal_approx(2.0 / 3.0, 1e-6)


func test_add_item_drops_close_points() -> void:
	var list := []
	osm.add_item(list, Vector2(1, 1), 0.5)
	osm.add_item(list, Vector2(1.2, 1.0), 0.5)  # distance 0.2 < 0.5 -> dropped
	assert_int(list.size()).is_equal(1)


func test_add_item_keeps_far_points() -> void:
	var list := []
	osm.add_item(list, Vector2(0, 0), 0.5)
	osm.add_item(list, Vector2(5, 5), 0.5)
	assert_int(list.size()).is_equal(2)


func test_building_levels_height_tag_takes_priority() -> void:
	# height=12 m -> 4 storeys, even when building:levels says 2
	assert_int(osm.building_levels(2, 12.0, 96.0)).is_equal(4)


func test_building_levels_falls_back_to_levels_tag() -> void:
	assert_int(osm.building_levels(3, 0.0, 96.0)).is_equal(3)


func test_building_levels_area_fallback() -> void:
	# 96 m² footprint -> floor(0.75*sqrt(sqrt(96))) = 2 levels
	assert_int(osm.building_levels(0, 0.0, 96.0)).is_equal(2)


func test_building_levels_zero_without_height() -> void:
	# no tags -> area fallback, which may be 0 for tiny footprints
	assert_int(osm.building_levels(0, 0.0, 1.0)).is_equal(0)


func test_surface_id_maps_supported_surfaces() -> void:
	assert_int(osm.surface_id("clay")).is_equal(1)
	assert_int(osm.surface_id("acrylic")).is_equal(2)
	assert_int(osm.surface_id("asphalt")).is_equal(3)
	assert_int(osm.surface_id("artificial_turf")).is_equal(4)
	assert_int(osm.surface_id("grass")).is_equal(5)


func test_surface_id_returns_zero_for_unknown_surface() -> void:
	assert_int(osm.surface_id("unknown")).is_equal(0)


func test_railway_id_maps_supported_classes() -> void:
	assert_int(osm.railway_id("rail")).is_equal(1)
	assert_int(osm.railway_id("light_rail")).is_equal(2)
	assert_int(osm.railway_id("subway")).is_equal(3)
	assert_int(osm.railway_id("tram")).is_equal(4)
	assert_int(osm.railway_id("narrow_gauge")).is_equal(5)


func test_railway_id_returns_zero_for_unsupported_value() -> void:
	assert_int(osm.railway_id("construction")).is_equal(0)


func test_road_class_id_maps_highway_values() -> void:
	assert_int(osm.road_class_id("motorway")).is_equal(osm.ROAD_CLASS_MAJOR)
	assert_int(osm.road_class_id("trunk")).is_equal(osm.ROAD_CLASS_MAJOR)
	assert_int(osm.road_class_id("primary")).is_equal(osm.ROAD_CLASS_PRIMARY)
	assert_int(osm.road_class_id("service")).is_equal(osm.ROAD_CLASS_MINOR)
	assert_int(osm.road_class_id("living_street")).is_equal(osm.ROAD_CLASS_MINOR)
	assert_int(osm.road_class_id("pedestrian")).is_equal(osm.ROAD_CLASS_MINOR)
	for normal in ["secondary", "tertiary", "residential", "unclassified", "cycleway", "unknown"]:
		assert_int(osm.road_class_id(normal)).is_equal(osm.ROAD_CLASS_NORMAL)


func test_road_width_scale_per_class() -> void:
	assert_float(osm.road_width_scale(osm.ROAD_CLASS_NORMAL)).is_equal_approx(1.0, 1e-6)
	assert_float(osm.road_width_scale(osm.ROAD_CLASS_MAJOR)).is_equal_approx(1.5, 1e-6)
	assert_float(osm.road_width_scale(osm.ROAD_CLASS_PRIMARY)).is_equal_approx(1.25, 1e-6)
	assert_float(osm.road_width_scale(osm.ROAD_CLASS_MINOR)).is_equal_approx(0.5, 1e-6)
	assert_float(osm.road_width_scale(99)).is_equal_approx(1.0, 1e-6)


func test_building_levels_rounds_height_to_nearest_storey() -> void:
	assert_int(osm.building_levels(9, 4.5, 96.0)).is_equal(2)


func test_building_levels_area_fallback_for_larger_footprint() -> void:
	assert_int(osm.building_levels(0, 0.0, 256.0)).is_equal(3)


func test_way_center_single_point() -> void:
	var center: Vector2 = osm.way_center([Vector2(3, 4)])
	assert_float(center.x).is_equal_approx(3.0, 1e-6)
	assert_float(center.y).is_equal_approx(4.0, 1e-6)


func test_add_item_keeps_point_at_exact_minimum_distance() -> void:
	var list := [Vector2(0, 0)]
	osm.add_item(list, Vector2(0.5, 0), 0.5)
	assert_int(list.size()).is_equal(2)


func test_store_list_writes_points() -> void:
	var path: String = create_temp_dir("osm_coverage") + "/points.bin"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file != null).is_true()
	if file == null:
		return
	osm.store_list(file, [Vector2(1.5, 2.5), Vector2(-3, 4)])
	file.close()
	file = FileAccess.open(path, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	assert_int(file.get_16()).is_equal(2)
	assert_float(file.get_float()).is_equal_approx(1.5, 1e-6)
	assert_float(file.get_float()).is_equal_approx(2.5, 1e-6)
	assert_float(file.get_float()).is_equal_approx(-3.0, 1e-6)
	assert_float(file.get_float()).is_equal_approx(4.0, 1e-6)
	file.close()


func test_store_list_writes_empty_list() -> void:
	var path: String = create_temp_dir("osm_coverage") + "/empty.bin"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file != null).is_true()
	if file == null:
		return
	osm.store_list(file, [])
	file.close()
	file = FileAccess.open(path, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	assert_int(file.get_16()).is_equal(0)
	file.close()


func test_is_valid_accepts_osm_xml() -> void:
	var path: String = create_temp_dir("osm_coverage") + "/valid.osm"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.store_string("<osm><node id='1'/></osm>")
	file.close()
	assert_bool(osm.is_valid(path)).is_true()


func test_is_valid_returns_false_for_missing_file() -> void:
	var path: String = create_temp_dir("osm_coverage") + "/missing.osm"
	assert_bool(osm.is_valid(path)).is_false()


## Traceability: OSM-VALIDATE.
func test_is_valid_deletes_html_error_page() -> void:
	var path: String = create_temp_dir("osm_coverage") + "/invalid.osm"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.store_string("<html><body>API error</body></html>")
	file.close()
	await assert_error(
		func(): osm.is_valid(path)
	).is_push_error("Incorrect OSM file " + path)
	assert_bool(FileAccess.file_exists(path)).is_false()
	assert_bool(osm.is_valid(path)).is_false()


func test_add_building_does_not_modify_input_ring() -> void:
	var ring = [Vector2(10, 10), Vector2(20, 10), Vector2(20, 20), Vector2(10, 20), Vector2(10, 10)]
	var buildings = []
	var rect = Rect2(Vector2(0, 0), Vector2(osm.TILE_SIZE, osm.TILE_SIZE))
	osm.add_building(buildings, rect, ring, 3, 0.0)
	assert_int(buildings.size()).is_equal(1)
	assert_int(ring.size()).is_equal(5)
	assert_vector(ring[0]).is_equal(Vector2(10, 10))
	assert_vector(ring[1]).is_equal(Vector2(20, 10))
	assert_vector(ring[4]).is_equal(Vector2(10, 10))
