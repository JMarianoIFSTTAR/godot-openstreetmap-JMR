class_name TestCheckRoofHoles
extends GdUnitTestSuite

## Unit tests for the standalone roof-hole diagnostic tool.
## Binary fixtures are generated in gdUnit4's temporary directory.

const BUILDING := [Vector2(0, 0), Vector2(30, 0), Vector2(30, 30), Vector2(0, 30)]
const PITCH := [Vector2(5, 5), Vector2(15, 5), Vector2(15, 15), Vector2(5, 15)]
const TURF := [Vector2(17, 17), Vector2(27, 17), Vector2(27, 27), Vector2(17, 27)]
const ASPHALT := [Vector2(5, 20), Vector2(15, 20), Vector2(15, 25), Vector2(5, 25)]
const EDGE_PITCH := [Vector2(0, 5), Vector2(10, 5), Vector2(10, 15), Vector2(0, 15)]
const SMALL_PITCH := [Vector2(1, 1), Vector2(3, 1), Vector2(3, 3), Vector2(1, 3)]
const PARTIAL_PITCH := [Vector2(20, 20), Vector2(40, 20), Vector2(40, 40), Vector2(20, 40)]

var _tool: Variant


func before_test() -> void:
	var script: GDScript = load("res://tools/check_roof_holes.gd")
	_tool = script.new()


func after_test() -> void:
	if _tool != null:
		_tool.free()
		_tool = null


func _ring(points: Array) -> PackedVector2Array:
	return PackedVector2Array(points)


func _write_ring(file: FileAccess, points: Array) -> void:
	file.store_16(points.size())
	for point in points:
		file.store_float(point.x)
		file.store_float(point.y)


func _write_fixture(path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_16(7938)
	file.store_8(19)
	file.store_16(1)
	file.store_8(7)
	_write_ring(file, BUILDING)
	file.store_8(0)
	# One grass polygon, then empty water and parking sections.
	file.store_16(1)
	_write_ring(file, [Vector2(0, 0), Vector2(2, 0), Vector2(0, 2)])
	file.store_16(0)
	file.store_16(0)
	# Two valid sport rings and one ring with too few points.
	file.store_16(3)
	file.store_8(5)
	_write_ring(file, PITCH)
	file.store_8(3)
	_write_ring(file, ASPHALT)
	file.store_8(5)
	_write_ring(file, [Vector2(0, 0), Vector2(1, 1)])
	file.close()


func _read_fixture() -> Dictionary:
	var path: String = create_temp_dir("check_roof_holes") + "/fixture.twm"
	_write_fixture(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var data: Dictionary = _tool._read_tile(file)
	assert_int(file.get_position()).is_equal(file.get_length())
	file.close()
	return data


func test_read_tile_reads_binary_sections() -> void:
	var data: Dictionary = _read_fixture()
	assert_int(data["version"]).is_equal(19)
	var buildings: Array = data["buildings"]
	assert_int(buildings.size()).is_equal(1)
	var building: Dictionary = buildings[0]
	assert_int(building["height"]).is_equal(7)
	var ring: PackedVector2Array = building["ring"]
	assert_int(ring.size()).is_equal(4)
	assert_vector(ring[2]).is_equal(Vector2(30, 30))
	var sport: Array = data["sport"]
	assert_int(sport.size()).is_equal(2)
	assert_int(data["sport_surface"][0]).is_equal(5)
	assert_int(data["sport_surface"][1]).is_equal(3)


func test_find_holes_accepts_grass_and_turf_but_not_asphalt() -> void:
	var data: Dictionary = {
		"sport": [_ring(PITCH), _ring(TURF), _ring(ASPHALT)],
		"sport_surface": [5, 4, 3],
	}
	var holes: Array = _tool._find_holes(_ring(BUILDING), 900.0, data)
	assert_int(holes.size()).is_equal(2)
	assert_int(holes[0]).is_equal(0)
	assert_int(holes[1]).is_equal(1)


func test_find_holes_rejects_small_and_partial_pitches() -> void:
	var data: Dictionary = {
		"sport": [_ring(SMALL_PITCH), _ring(PARTIAL_PITCH)],
		"sport_surface": [5, 5],
	}
	var holes: Array = _tool._find_holes(_ring(BUILDING), 900.0, data)
	assert_bool(holes.is_empty()).is_true()


func test_roof_stats_clips_edge_pitch_and_triangulates() -> void:
	var stats: Dictionary = _tool._roof_stats(_ring(BUILDING), [0], [_ring(EDGE_PITCH)])
	assert_int(stats["roofs"].size()).is_equal(1)
	assert_int(stats["bad"]).is_equal(0)
	assert_float(stats["holes_area"]).is_equal_approx(100.0, 0.001)
	var roof: PackedVector2Array = stats["roofs"][0]
	assert_float(abs(_tool._polygon_area(roof))).is_equal_approx(800.0, 0.001)


func test_roof_stats_stitches_interior_hole() -> void:
	var stats: Dictionary = _tool._roof_stats(_ring(BUILDING), [0], [_ring(PITCH)])
	assert_int(stats["roofs"].size()).is_equal(1)
	assert_float(stats["holes_area"]).is_equal_approx(100.0, 0.001)
	var roof: PackedVector2Array = stats["roofs"][0]
	assert_float(abs(_tool._polygon_area(roof))).is_equal_approx(800.0, 0.001)


func test_roof_stats_without_holes_keeps_building_roof() -> void:
	var stats: Dictionary = _tool._roof_stats(_ring(BUILDING), [], [_ring(PITCH)])
	assert_int(stats["roofs"].size()).is_equal(1)
	assert_int(stats["bad"]).is_equal(0)
	assert_float(stats["holes_area"]).is_equal_approx(0.0, 0.001)
	assert_bool(stats["roofs"][0] == _ring(BUILDING)).is_true()


func test_polygon_area_and_polys_area_use_absolute_areas() -> void:
	var ring: PackedVector2Array = _ring(BUILDING)
	assert_float(_tool._polygon_area(ring)).is_equal_approx(900.0, 0.001)
	ring.reverse()
	assert_float(_tool._polygon_area(ring)).is_equal_approx(-900.0, 0.001)
	assert_float(_tool._polys_area([ring, _ring(PITCH)])).is_equal_approx(1000.0, 0.001)
