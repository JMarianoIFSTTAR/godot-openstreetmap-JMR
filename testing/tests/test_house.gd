extends GdUnitTestSuite

## Headless tests for the procedural house generator.

const HOUSE_SCRIPT = preload("res://addons/openstreetmap/scripts/house.gd")


func _square() -> PackedVector2Array:
	var polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2),
	])
	# Match the normalized footprint orientation used by osm.add_building().
	polygon.reverse()
	return polygon


func test_setters_update_house_properties() -> void:
	var house = HOUSE_SCRIPT.new()
	house.set_height(3)
	house.set_level_height(3.0)
	house.set_window_width(4.0)
	house.set_roof_angle(30)
	house.set_roof_shape(1)
	assert_int(house.height).is_equal(3)
	assert_float(house.level_height).is_equal(3.0)
	assert_float(house.window_width).is_equal(4.0)
	assert_float(house.roof_angle).is_equal(30.0)
	assert_int(house.roof_shape).is_equal(1)
	house.free()


func test_force_update_builds_mesh_without_mutating_polygon() -> void:
	var house = HOUSE_SCRIPT.new()
	house.polygon = _square()
	house.roof_shape = 1
	house.height = 2
	house.level_height = 2.5
	house.roof_angle = 45
	house.force_update()
	assert_bool(house.mesh is ArrayMesh).is_true()
	assert_int(house.mesh.get_surface_count()).is_equal(2)
	assert_int(house.polygon.size()).is_equal(4)
	house.free()
