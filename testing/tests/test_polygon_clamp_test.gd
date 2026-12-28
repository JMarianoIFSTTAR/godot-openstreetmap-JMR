extends GdUnitTestSuite

## Headless tests for the polygon clamp diagnostic helpers.

const CLAMP_TOOL_SCRIPT = preload("res://addons/openstreetmap/tools/polygon_clamp_test.gd")


func test_half_plane_and_line_intersection() -> void:
	var tool = CLAMP_TOOL_SCRIPT.new()
	var edge = {"a": 1, "b": 0, "c": -1}
	assert_bool(tool.is_inside_edge(Vector2(2, 0), edge)).is_true()
	assert_bool(tool.is_inside_edge(Vector2(0, 0), edge)).is_false()
	var intersection = tool.intersect_line_with_edge(
		Vector2(0, 0), Vector2(2, 2), edge
	)
	assert_vector(intersection).is_equal(Vector2(1, 1))
	tool.free()


func test_show_polygons_setter_updates_flag() -> void:
	var tool = CLAMP_TOOL_SCRIPT.new()
	tool.set_show_polygons(false)
	assert_bool(tool.show_polygons).is_false()
	tool.set_show_polygons(true)
	assert_bool(tool.show_polygons).is_true()
	tool.free()
