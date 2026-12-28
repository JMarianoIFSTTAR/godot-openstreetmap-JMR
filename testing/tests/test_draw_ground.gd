extends GdUnitTestSuite

## Headless tests for the draw_ground.gd data setter.

const DRAW_GROUND_SCRIPT = preload("res://addons/openstreetmap/draw_ground.gd")


func test_set_data_stores_tile_dictionary() -> void:
	var renderer = DRAW_GROUND_SCRIPT.new()
	var data = {
		"grass": [PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])],
		"roads": [],
	}
	renderer.set_data(data)
	assert_bool(renderer.data == data).is_true()
	renderer.set_data(null)
	assert_bool(renderer.data == null).is_true()
	renderer.free()
