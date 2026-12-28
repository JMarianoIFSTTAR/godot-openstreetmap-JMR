extends GdUnitTestSuite

## Headless collision-shape tests for collider.gd.

const COLLIDER_SCENE = preload("res://addons/openstreetmap/collider.tscn")
const BUILDINGS_SCRIPT = preload("res://addons/openstreetmap/buildings.gd")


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
	collider.update_data({"buildings": [{"height": 2, "points": polygon}]})
	await get_tree().process_frame
	await get_tree().process_frame
	var wall_shape = collider.get_node("Walls").shape as ConcavePolygonShape3D
	assert_bool(wall_shape != null).is_true()
	if wall_shape != null:
		assert_int(wall_shape.get_faces().size()).is_equal(24)
		var max_height = 0.0
		for face in wall_shape.get_faces():
			max_height = max(max_height, face.y)
		assert_float(max_height).is_equal(6.0)
	collider.free()


func test_collider_uses_heights_computed_by_buildings_renderer() -> void:
	var root = Node3D.new()
	add_child(root)
	var collider = COLLIDER_SCENE.instantiate()
	root.add_child(collider)
	var buildings = BUILDINGS_SCRIPT.new()
	buildings.building_level_height = 4.0
	buildings.house_level_height = 2.0
	var material = StandardMaterial3D.new()
	buildings.building_wall_material = material
	buildings.building_roof_material = material
	buildings.house_wall_material = material
	buildings.house_roof_material = material
	root.add_child(buildings)

	var large_polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2),
	])
	var house_polygon = PackedVector2Array([
		Vector2(10, 0), Vector2(12, 0), Vector2(12, 2), Vector2(10, 2),
	])
	var data = {"buildings": [
		{"height": 5, "points": large_polygon},
		{"height": 2, "points": house_polygon},
	]}

	# Update the collider first to exercise the deferred, order-independent path.
	collider.update_data(data)
	buildings.update_data(data)
	await get_tree().process_frame
	await get_tree().process_frame

	var wall_shape = collider.get_node("Walls").shape as ConcavePolygonShape3D
	assert_bool(wall_shape != null).is_true()
	if wall_shape != null:
		var heights = {}
		for face in wall_shape.get_faces():
			heights[face.y] = true
		assert_bool(heights.has(20.0)).is_true()
		assert_bool(heights.has(4.0)).is_true()
		assert_bool(not heights.has(10.0)).is_true()
	root.free()
