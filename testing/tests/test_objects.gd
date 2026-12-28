class_name TestObjects
extends GdUnitTestSuite

## Regression tests for pooled object transforms and pool bounds.

const OBJECTS_SCRIPT = preload("res://addons/openstreetmap/objects.gd")

var renderer
var object_scene: PackedScene


func before_test() -> void:
	var template = Node3D.new()
	object_scene = PackedScene.new()
	assert_int(object_scene.pack(template)).is_equal(OK)
	template.free()
	renderer = OBJECTS_SCRIPT.new()
	renderer.scenes = [object_scene]
	add_child(renderer)


func after_test() -> void:
	if renderer != null:
		renderer.free()
		renderer = null
	object_scene = null


func test_reused_instances_reset_transform_and_bound_pool() -> void:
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
