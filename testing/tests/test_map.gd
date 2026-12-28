class_name TestMap
extends GdUnitTestSuite

## Regression tests for tile ordering in `map.gd`.

const MAP_SCRIPT = preload("res://addons/openstreetmap/scripts/map.gd")


func test_tile_distance_handles_negative_offsets() -> void:
	var map = MAP_SCRIPT.new()
	map.x = 10
	map.y = 20

	assert_float(map.tile_distance({ x = 7, y = 20 })).is_equal(9.0)
	assert_float(map.tile_distance({ x = 7, y = 17 })).is_equal(18.0)
	assert_float(map.tile_distance({ x = 13, y = 24 })).is_equal(25.0)
	assert_bool(map.tile_order({ x = 7, y = 20 }, { x = 13, y = 24 })).is_true()

	map.free()
