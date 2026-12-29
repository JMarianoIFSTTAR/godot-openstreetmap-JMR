class_name TestDemoObjects
extends GdUnitTestSuite

## Integration tests for object scenes supplied by the demo consumer.

const OBJECTS_SCRIPT = preload("res://addons/openstreetmap/objects.gd")
const CAR_TREE_SCENES = [
	preload("res://openstreetmap_demos/car/objects/foliage/tree_maple.tscn"),
	preload("res://openstreetmap_demos/car/objects/foliage/tree_oak.tscn"),
	preload("res://openstreetmap_demos/car/objects/foliage/tree_pine.tscn"),
]
const STREET_LAMP_SCENE = preload("res://openstreetmap_demos/simple/objects/street_lamp.tscn")
const ROAD_POSITIONING = preload("res://addons/openstreetmap/object_positioning.gd")
const VEHICLE_SCRIPT = preload("res://openstreetmap_demos/car/vehicle.gd")


class FakeMap extends Node3D:
	var tiles: Array = []

	func set_center(_center: Vector2) -> void:
		pass


class FakeTile extends Node3D:
	var data: Dictionary = {}


func _direction_road(oneway: int, road_type: int = 0) -> Dictionary:
	return {
		"width": 4.0,
		"points": PackedVector2Array([Vector2(0, 0), Vector2(20, 0)]),
		"oneway": oneway,
		"road_type": road_type,
	}


func _make_car(root: Node) -> Variant:
	var ui := Node.new()
	ui.name = "UserInterface"
	root.add_child(ui)
	var warning := Label.new()
	warning.name = "WrongWayWarning"
	ui.add_child(warning)
	var car: Variant = VehicleBody3D.new()
	car.set_script(VEHICLE_SCRIPT)
	var back_lights := Node3D.new()
	back_lights.name = "BackLights"
	car.add_child(back_lights)
	root.add_child(car)
	car.set_physics_process(false)
	car.reset_wrong_way()
	return car


func test_demo_object_scenes_have_ground_level_collision() -> void:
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

	var lamp_model: Node = STREET_LAMP_SCENE.instantiate()
	var pole := lamp_model.get_node("Pole") as MeshInstance3D
	var pole_mesh := pole.mesh as CylinderMesh
	assert_float(pole_mesh.height).is_equal_approx(6.0, 0.001)
	assert_float(pole.position.y).is_equal_approx(3.0, 0.001)
	var head := lamp_model.get_node("Head") as MeshInstance3D
	assert_float(head.position.y).is_equal_approx(6.06, 0.001)
	var collision := lamp_model.get_node("CollisionShape") as CollisionShape3D
	var cylinder := collision.shape as CylinderShape3D
	assert_float(cylinder.height).is_equal_approx(6.0, 0.001)
	assert_float(collision.position.y).is_equal_approx(3.0, 0.001)
	lamp_model.free()

	var lamp_renderer = OBJECTS_SCRIPT.new()
	lamp_renderer.object_type = 5
	lamp_renderer.scenes = [STREET_LAMP_SCENE]
	root.add_child(lamp_renderer)
	lamp_renderer.update_data({"street_lamps": PackedVector2Array([Vector2(30, 0)])})
	await get_tree().physics_frame
	await get_tree().physics_frame
	var lamp_query = PhysicsRayQueryParameters3D.create(
		Vector3(28, 0.5, 0), Vector3(32, 0.5, 0)
	)
	lamp_query.collision_mask = 1
	var lamp_hit = root.get_world_3d().direct_space_state.intersect_ray(lamp_query)
	assert_bool(not lamp_hit.is_empty()).is_true()
	assert_bool(lamp_hit.get("collider") is StaticBody3D).is_true()
	root.free()


func test_driving_status_respects_oneway_and_road_edges() -> void:
	var forward: Array = [_direction_road(1)]
	var backward: Array = [_direction_road(-1)]
	var double_sens: Array = [_direction_road(0)]
	var point := Vector2(10, 0)
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(1, 0), forward, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_ALLOWED)
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(-1, 0), forward, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_WRONG_WAY)
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(-1, 0), backward, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_ALLOWED)
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(1, 0), backward, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_WRONG_WAY)
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(-1, 0), double_sens, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_ALLOWED)
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(0, 1), forward, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_ALLOWED)
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(-0.1, 0), forward, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_OFF_ROAD)
	assert_int(ROAD_POSITIONING.driving_status(Vector2(10, 20), Vector2(-1, 0), forward, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_OFF_ROAD)

	var cycleways: Array = [_direction_road(1, ROAD_POSITIONING.OSM.ROAD_TYPE_CYCLEWAY)]
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(-1, 0), cycleways, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_OFF_ROAD)
	var unsupported: Array = [_direction_road(99)]
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(-1, 0), unsupported, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_ALLOWED)
	var crossing := _direction_road(-1)
	crossing["points"] = PackedVector2Array([Vector2(10, -10), Vector2(10, 10)])
	var intersection: Array = [_direction_road(1), crossing]
	assert_int(ROAD_POSITIONING.driving_status(point, Vector2(-1, 0), intersection, 1.2, 0.0)).is_equal(ROAD_POSITIONING.DIRECTION_ALLOWED)


func test_wrong_way_warning_and_brake_are_progressive() -> void:
	var root := Node3D.new()
	add_child(root)
	var car: Variant = _make_car(root)
	var warning := root.get_node("UserInterface/WrongWayWarning") as Label
	car.update_wrong_way(0.1, true)
	car.update_wrong_way(0.1, true)
	var early_hidden: bool = not warning.visible
	var early_brake: float = car.wrong_way_brake
	car.update_wrong_way(0.1, true)
	var alert_visible: bool = warning.visible
	var alert_brake: float = car.wrong_way_brake
	car.update_wrong_way(0.5, true)
	var first_brake: float = car.wrong_way_brake
	car.update_wrong_way(0.1, true)
	var second_brake: float = car.wrong_way_brake
	car.update_wrong_way(0.1, false)
	var decayed_time: float = car.wrong_way_time
	var decayed_brake: float = car.wrong_way_brake
	car.update_wrong_way(10.0, true)
	var capped_brake: float = car.wrong_way_brake
	car.reset_wrong_way()
	var reset_hidden: bool = not warning.visible
	var reset_time: float = car.wrong_way_time
	var reset_brake: float = car.wrong_way_brake
	root.free()

	assert_bool(early_hidden).is_true()
	assert_float(early_brake).is_equal_approx(0.0, 0.0001)
	assert_bool(alert_visible).is_true()
	assert_float(alert_brake).is_equal_approx(0.0, 0.0001)
	assert_float(first_brake).is_greater(0.0)
	assert_bool(second_brake > first_brake).is_true()
	assert_bool(decayed_time < 0.9).is_true()
	assert_float(decayed_brake).is_equal_approx(0.0, 0.0001)
	assert_float(capped_brake).is_equal_approx(80.0, 0.001)
	assert_bool(reset_hidden).is_true()
	assert_float(reset_time).is_equal_approx(0.0, 0.0001)
	assert_float(reset_brake).is_equal_approx(0.0, 0.0001)


func test_vehicle_brakes_only_for_wrong_way_on_map() -> void:
	var root := Node3D.new()
	add_child(root)
	var fake_map := FakeMap.new()
	root.add_child(fake_map)
	var tile := FakeTile.new()
	tile.position = Vector3(100, 0, 50)
	tile.data = {"roads": [_direction_road(1)]}
	fake_map.add_child(tile)
	fake_map.tiles = [tile]
	var car: Variant = _make_car(root)
	car.map = fake_map
	car.global_position = Vector3(110, 0, 50)
	var expected_engine: float = car.max_engine_force

	Input.action_release("ui_up")
	Input.action_release("ui_select")
	car.linear_velocity = Vector3(-1, 0, 0)
	car.wrong_way_time = 1.0
	Input.action_press("ui_up")
	car._physics_process(0.1)
	var wrong_detected: bool = car.is_wrong_way()
	var wrong_engine: float = car.engine_force
	var wrong_brake: float = car.brake
	var wrong_visible: bool = car.wrong_way_warning.visible

	car.reset_wrong_way()
	car.linear_velocity = Vector3(1, 0, 0)
	car._physics_process(0.1)
	var allowed_detected: bool = car.is_wrong_way()
	var allowed_engine: float = car.engine_force
	var allowed_brake: float = car.brake
	var allowed_visible: bool = car.wrong_way_warning.visible
	Input.action_release("ui_up")
	root.free()

	assert_bool(wrong_detected).is_true()
	assert_float(wrong_engine).is_equal_approx(0.0, 0.001)
	assert_float(wrong_brake).is_greater(0.0)
	assert_bool(wrong_visible).is_true()
	assert_bool(allowed_detected).is_false()
	assert_float(allowed_engine).is_equal_approx(expected_engine, 0.001)
	assert_float(allowed_brake).is_equal_approx(0.0, 0.001)
	assert_bool(allowed_visible).is_false()
