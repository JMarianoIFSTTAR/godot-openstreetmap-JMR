class_name TestObjects
extends GdUnitTestSuite

## Regression and behavior tests for pooled object instances.

const OBJECTS_SCRIPT = preload("res://addons/openstreetmap/objects.gd")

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
		"roads": [_straight_road()],
	})

	assert_int(renderer.get_child_count()).is_equal(2)
	assert_int(renderer.objects[0].size()).is_equal(2)
	assert_vector(renderer.get_child(0).position).is_equal(Vector3(1, 0, 2))
	assert_vector(renderer.get_child(1).position).is_equal(Vector3(3, 0, 4))


func _straight_road(road_class: int = 0) -> Dictionary:
	return {
		"width": 8.0,
		"points": PackedVector2Array([Vector2(0, 0), Vector2(20, 0)]),
		"road_type": 0,
		"road_class": road_class,
		"parking_aisle": false,
	}


func test_traffic_light_moves_to_deterministic_roadside() -> void:
	_create_renderer([object_scene])
	renderer.object_type = 1
	var data := {
		"traffic_lights": PackedVector2Array([Vector2(10, 0)]),
		"roads": [_straight_road()],
	}
	renderer.update_data(data)
	var first_position: Vector3 = renderer.get_child(0).position
	assert_float(first_position.x).is_equal_approx(10.0, 0.0001)
	assert_float(absf(first_position.z)).is_equal_approx(13.0, 0.0001)
	assert_bool(absf(first_position.z) > 12.0).is_true()
	assert_bool(data["traffic_lights"][0] == Vector2(10, 0)).is_true()

	# The same source point must produce the same side and distance on reload.
	renderer.update_data(data)
	assert_vector(renderer.get_child(0).position).is_equal(first_position)


func test_traffic_light_width_class_and_degenerate_geometry() -> void:
	_create_renderer([object_scene])
	renderer.object_type = 1
	renderer.traffic_light_lane_width = 1.2
	renderer.traffic_light_border_width = 0.8
	renderer.update_data({
		"traffic_lights": PackedVector2Array([Vector2(10, 0)]),
		"roads": [_straight_road(1)], # major: 1.5 width multiplier
	})
	var major_position: Vector3 = renderer.get_child(0).position
	assert_float(absf(major_position.z)).is_equal_approx(16.6, 0.0001)

	# A point already beyond the road envelope keeps its original position.
	renderer.update_data({
		"traffic_lights": PackedVector2Array([Vector2(10, 20)]),
		"roads": [_straight_road()],
	})
	assert_vector(renderer.get_child(0).position).is_equal(Vector3(10, 0, 20))

	# Zero-length segments cannot provide a direction and must not move a point.
	renderer.update_data({
		"traffic_lights": PackedVector2Array([Vector2(4, 5)]),
		"roads": [{
			"width": 8.0,
			"points": PackedVector2Array([Vector2(2, 2), Vector2(2, 2)]),
		}],
	})
	assert_vector(renderer.get_child(0).position).is_equal(Vector3(4, 0, 5))


func test_traffic_light_avoids_crossing_roads() -> void:
	_create_renderer([object_scene])
	renderer.object_type = 1
	var horizontal := _straight_road()
	horizontal["points"] = PackedVector2Array([Vector2(-20, 0), Vector2(20, 0)])
	var vertical := _straight_road()
	vertical["points"] = PackedVector2Array([Vector2(0, -20), Vector2(0, 20)])
	renderer.update_data({
		"traffic_lights": PackedVector2Array([Vector2(0, 0)]),
		"roads": [horizontal, vertical],
	})
	var position: Vector3 = renderer.get_child(0).position
	# Both perpendicular sides lie on the other road; the diagonal fallback
	# must clear both 12-unit half-widths.
	assert_bool(absf(position.x) > 12.0).is_true()
	assert_bool(absf(position.z) > 12.0).is_true()
