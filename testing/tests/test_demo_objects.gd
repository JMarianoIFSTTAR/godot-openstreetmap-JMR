class_name TestDemoObjects
extends GdUnitTestSuite

## Integration tests for object scenes supplied by the demo consumer.

const OBJECTS_SCRIPT = preload("res://addons/openstreetmap/objects.gd")
const CAR_TREE_SCENES = [
	preload("res://openstreetmap_demos/car/objects/foliage/tree_maple.tscn"),
	preload("res://openstreetmap_demos/car/objects/foliage/tree_oak.tscn"),
	preload("res://openstreetmap_demos/car/objects/foliage/tree_pine.tscn"),
]


func test_car_tree_scenes_have_ground_level_collision() -> void:
	var root = Node3D.new()
	add_child(root)
	var tree_renderer = OBJECTS_SCRIPT.new()
	tree_renderer.scenes = CAR_TREE_SCENES
	root.add_child(tree_renderer)
	var positions = PackedVector2Array([
		Vector2(0, 0), Vector2(10, 0), Vector2(20, 0),
	])
	tree_renderer.update_data({"trees": positions})
	await get_tree().physics_frame
	await get_tree().physics_frame

	for i in range(positions.size()):
		var origin = Vector3(positions[i].x, 0, positions[i].y)
		var query = PhysicsRayQueryParameters3D.create(
			origin + Vector3(-2, 0.5, 0), origin + Vector3(2, 0.5, 0)
		)
		var hit = root.get_world_3d().direct_space_state.intersect_ray(query)
		assert_bool(not hit.is_empty()).is_true()
	root.free()
