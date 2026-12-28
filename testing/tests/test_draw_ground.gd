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


var _viewports: Array = []


func after_test() -> void:
	for viewport in _viewports:
		if is_instance_valid(viewport):
			viewport.free()
	_viewports.clear()


func _road_record(points: PackedVector2Array) -> Dictionary:
	return {
		"width": 4.0,
		"points": points,
		"road_type": osm.ROAD_TYPE_NORMAL,
	}


func test_draw_ignores_degenerate_road_records() -> void:
	var degenerates := [
		PackedVector2Array(),
		PackedVector2Array([Vector2(1, 1)]),
	]
	for points in degenerates:
		var viewport := SubViewport.new()
		viewport.size = Vector2i(64, 64)
		_viewports.append(viewport)
		add_child(viewport)
		var renderer = DRAW_GROUND_SCRIPT.new()
		viewport.add_child(renderer)
		renderer.set_data({"roads": [_road_record(points)]})
		await get_tree().process_frame
		await get_tree().process_frame
		var geometry: Dictionary = renderer.build_road_geometry(_road_record(points))
		assert_int(geometry.polygons.size()).is_equal(0)
		assert_int(geometry.caps.size()).is_equal(0)


func test_normal_road_geometry_is_unchanged() -> void:
	var renderer = DRAW_GROUND_SCRIPT.new()
	var points := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var geometry: Dictionary = renderer.build_road_geometry(_road_record(points))

	assert_float(geometry.width).is_equal_approx(3.0, 1e-6)
	assert_int(geometry.polygons.size()).is_equal(1)
	assert_int(geometry.caps.size()).is_equal(2)
	assert_vector(geometry.caps[0]).is_equal(Vector2(0, 0))
	assert_vector(geometry.caps[1]).is_equal(Vector2(10, 0))
	var expected := PackedVector2Array([
		Vector2(10, -3),
		Vector2(10, 3),
		Vector2(0, 3),
		Vector2(0, -3),
	])
	for i in range(expected.size()):
		assert_float(geometry.polygons[0][i].x).is_equal_approx(expected[i].x, 1e-6)
		assert_float(geometry.polygons[0][i].y).is_equal_approx(expected[i].y, 1e-6)
	renderer.free()


func test_draw_accepts_all_area_layers_and_sport_surfaces() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(64, 64)
	_viewports.append(viewport)
	add_child(viewport)
	var renderer = DRAW_GROUND_SCRIPT.new()
	viewport.add_child(renderer)
	var polygon := PackedVector2Array([
		Vector2(1, 1),
		Vector2(10, 1),
		Vector2(10, 10),
		Vector2(1, 10),
	])
	var data := {
		"water": [polygon],
		"grass": [polygon],
		"parking": [polygon],
		"sport": [polygon, polygon, polygon, polygon, polygon],
		"sport_surface": [
			osm.SURFACE_CLAY,
			osm.SURFACE_ACRYLIC,
			osm.SURFACE_ASPHALT,
			osm.SURFACE_ARTIFICIAL_TURF,
			osm.SURFACE_GRASS,
		],
		"buildings": [{"points": polygon}],
		"roads": [],
	}
	renderer.set_data(data)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(renderer.data == data).is_true()
