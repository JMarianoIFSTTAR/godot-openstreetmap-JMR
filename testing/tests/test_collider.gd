extends GdUnitTestSuite

## Headless collision-shape tests for collider.gd.

const COLLIDER_SCENE = preload("res://addons/openstreetmap/collider.tscn")


func test_ready_creates_ground_shape_and_update_creates_wall_faces() -> void:
	var collider = COLLIDER_SCENE.instantiate()
	add_child(collider)
	var ground_shape = collider.get_node("Ground").shape as BoxShape3D
	assert_bool(ground_shape != null).is_true()
	if ground_shape != null:
		assert_vector(ground_shape.size).is_equal(Vector3(osm.TILE_SIZE, 2.0, osm.TILE_SIZE))
		assert_vector(collider.get_node("Ground").position).is_equal(
			Vector3(0.5 * osm.TILE_SIZE, -1.0, 0.5 * osm.TILE_SIZE))

	var polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2),
	])
	collider.update_data({"buildings": [{"points": polygon}]})
	var wall_shape = collider.get_node("Walls").shape as ConcavePolygonShape3D
	assert_bool(wall_shape != null).is_true()
	if wall_shape != null:
		assert_int(wall_shape.get_faces().size()).is_equal(24)
	collider.free()
