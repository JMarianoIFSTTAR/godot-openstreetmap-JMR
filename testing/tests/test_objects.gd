class_name TestObjects
extends GdUnitTestSuite

## Regression and behavior tests for pooled object instances.

const OBJECTS_SCRIPT = preload("res://addons/openstreetmap/objects.gd")
const CAR_TREE_SCENES = [
	preload("res://openstreetmap_demos/car/objects/foliage/tree_maple.tscn"),
	preload("res://openstreetmap_demos/car/objects/foliage/tree_oak.tscn"),
	preload("res://openstreetmap_demos/car/objects/foliage/tree_pine.tscn"),
]

var renderer
var object_scene: PackedScene
var second_object_scene: PackedScene


func before_test() -> void:
	object_scene = _make_scene()
	second_object_scene = _make_scene()


func _make_scene() -> PackedScene:
	var template = Node3D.new()
	var scene = PackedScene.new()
	assert_int(scene.pack(template)).is_equal(OK)
	template.free()
	return scene


func _create_renderer(scenes: Array) -> void:
	renderer = OBJECTS_SCRIPT.new()
	renderer.scenes = scenes
	add_child(renderer)


func after_test() -> void:
	if renderer != null:
		renderer.free()
		renderer = null
	object_scene = null
	second_object_scene = null


func test_reused_instances_reset_transform_and_bound_pool() -> void:
	_create_renderer([object_scene])
	renderer.update_data({
		"trees": PackedVector2Array([Vector2(1, 2), Vector2(3, 4)])
	})
	assert_int(renderer.get_child_count()).is_equal(2)
	assert_int(renderer.objects[0].size()).is_equal(2)
	var reused = renderer.objects[0][0]

	# Simulate stale state from an earlier tile before reusing the instance.
	reused.position = Vector3(100, 100, 100)
	reused.rotation = Vector3(0.2, 0.3, 0.4)
	reused.scale = Vector3(2, 2, 2)
	var next_data = {"trees": PackedVector2Array([Vector2(0, 0)])}
	renderer.update_data(next_data)

	assert_int(renderer.get_child_count()).is_equal(1)
	assert_int(renderer.objects[0].size()).is_equal(1)
	assert_vector(reused.position).is_equal(Vector3.ZERO)
	assert_vector(reused.scale).is_equal(Vector3.ONE)
	assert_float(reused.rotation.x).is_equal_approx(0.0, 1e-5)
	assert_float(reused.rotation.z).is_equal_approx(0.0, 1e-5)
	assert_float(reused.rotation.y).is_equal_approx(0.0, 1e-5)

	# Repeating the same update must not accumulate translation or rotation.
	renderer.update_data(next_data)
	assert_vector(reused.position).is_equal(Vector3.ZERO)
	assert_float(reused.rotation.y).is_equal_approx(0.0, 1e-5)

	renderer.update_data({"trees": PackedVector2Array()})
	assert_int(renderer.get_child_count()).is_equal(0)
	assert_int(renderer.objects[0].size()).is_equal(0)


func test_scene_selection_and_pool_bounds() -> void:
	_create_renderer([object_scene, second_object_scene])
	renderer.update_data({
		"trees": PackedVector2Array([
			Vector2(1, 1), # scene 0
			Vector2(2, 1), # scene 1
			Vector2(3, 1), # scene 0
			Vector2(4, 1), # scene 1
		])
	})

	assert_int(renderer.get_child_count()).is_equal(4)
	assert_int(renderer.objects[0].size()).is_equal(2)
	assert_int(renderer.objects[1].size()).is_equal(2)
	assert_bool(renderer.get_child(0) == renderer.objects[0][0]).is_true()
	assert_bool(renderer.get_child(1) == renderer.objects[1][0]).is_true()
	assert_bool(renderer.get_child(2) == renderer.objects[0][1]).is_true()
	assert_bool(renderer.get_child(3) == renderer.objects[1][1]).is_true()

	# Only scene 0 is needed now; scene 1's unused pool must be released.
	renderer.update_data({
		"trees": PackedVector2Array([Vector2(1, 1), Vector2(3, 1)])
	})
	assert_int(renderer.get_child_count()).is_equal(2)
	assert_int(renderer.objects[0].size()).is_equal(2)
	assert_int(renderer.objects[1].size()).is_equal(0)


func test_object_type_uses_matching_data_key() -> void:
	_create_renderer([object_scene])
	renderer.object_type = 5 # street_lamps
	renderer.update_data({
		"trees": PackedVector2Array([Vector2(100, 100)]),
		"street_lamps": PackedVector2Array([Vector2(1, 2), Vector2(3, 4)]),
	})

	assert_int(renderer.get_child_count()).is_equal(2)
	assert_int(renderer.objects[0].size()).is_equal(2)
	assert_vector(renderer.get_child(0).position).is_equal(Vector3(1, 0, 2))
	assert_vector(renderer.get_child(1).position).is_equal(Vector3(3, 0, 4))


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
