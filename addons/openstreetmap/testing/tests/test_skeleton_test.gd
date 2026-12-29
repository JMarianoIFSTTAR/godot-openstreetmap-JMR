extends GdUnitTestSuite

## Headless tests for the skeleton diagnostic node state.

const SKELETON_TOOL_SCRIPT = preload("res://addons/openstreetmap/tools/skeleton_test.gd")


func test_polygon_and_show_polygons_are_preserved() -> void:
	var tool = SKELETON_TOOL_SCRIPT.new()
	var polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(2, 0), Vector2(0, 2),
	])
	tool.polygon = polygon
	tool.set_show_polygons(false)
	assert_int(tool.polygon.size()).is_equal(3)
	assert_vector(tool.polygon[1]).is_equal(Vector2(2, 0))
	assert_bool(tool.show_polygons).is_false()
	tool.set_show_polygons(true)
	assert_bool(tool.show_polygons).is_true()
	tool.free()
