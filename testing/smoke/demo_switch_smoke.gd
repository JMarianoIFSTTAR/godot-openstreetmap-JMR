## SceneTree smoke for real Simple/Car button-driven scene changes.
## Uses an isolated user directory and offline OSM fixtures; no network or cache is needed.
## Traceability: DEMO-SWITCH.
extends SceneTree

const DEMO_SWITCH = preload("res://openstreetmap_demos/demo_switch.gd")
const SIMPLE_PATH = "res://openstreetmap_demos/simple/test.tscn"
const CAR_PATH = "res://openstreetmap_demos/car/test.tscn"
const MENU_PATH = "res://openstreetmap_demos/menu.tscn"
const USE_CUSTOM_USER_DIR = "application/config/use_custom_user_dir"
const CUSTOM_USER_DIR_NAME = "application/config/custom_user_dir_name"


class OfflineHTTP extends "res://addons/openstreetmap/global/http.gd":
	var requested_urls: Array[String] = []

	func download(
		url, file, object, method, args, failure_method = "",
		failure_args = [], _max_attempts = 1, _retry_delay = 1.0
	) -> void:
		requested_urls.append(url)
		var output := FileAccess.open(file, FileAccess.WRITE)
		if output == null:
			if not failure_method.is_empty():
				var updated_failure_args: Array = failure_args.duplicate()
				updated_failure_args.append("Cannot write offline fixture " + file)
				object.callv(failure_method, updated_failure_args)
			return
		output.store_string("<osm></osm>")
		output.close()
		object.callv(method, args)


var failures := 0
var offline_http: Variant
var user_dir := ""


func _init() -> void:
	ProjectSettings.set_setting(USE_CUSTOM_USER_DIR, true)
	ProjectSettings.set_setting(
		CUSTOM_USER_DIR_NAME,
		"demo-switch-smoke-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	)
	user_dir = OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(user_dir)
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)


func _path(scene: Node) -> String:
	if scene == null:
		return ""
	var locations: Variant = scene.get_node_or_null("UserInterface/Locations")
	if locations == null:
		return ""
	return str(locations.demo_scene_path)


func _wait_for_scene(path: String, previous_instance_id: int = 0) -> Node:
	for frame in range(240):
		await process_frame
		if current_scene != null and current_scene.is_node_ready():
			var actual_path := _path(current_scene)
			if actual_path.is_empty():
				actual_path = current_scene.scene_file_path
			if actual_path == path and current_scene.get_instance_id() != previous_instance_id:
				return current_scene
	_check(false, "scene did not become ready: " + path)
	return null


func _wait_for_map_idle(scene: Node) -> bool:
	var map: Variant = scene.get_node_or_null("Map")
	if map == null:
		return true
	for frame in range(240):
		var loading := false
		for tile in map.tiles:
			if not tile.data.has("waterways"):
				loading = true
				break
		if not loading and map.ground_texture_queue.is_empty():
			return true
		await process_frame
	_check(false, "map did not become idle")
	return false


func _assert_vector2(actual: Vector2, expected: Vector2, label: String) -> void:
	_check(actual.distance_to(expected) < 0.01, label + " actual=" + str(actual) + " expected=" + str(expected))


func _assert_vector3(actual: Vector3, expected: Vector3, label: String) -> void:
	_check(actual.distance_to(expected) < 0.01, label + " actual=" + str(actual) + " expected=" + str(expected))


func _remove_recursive(path: String) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	for file in directory.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	for child in directory.get_directories():
		_remove_recursive(path.path_join(child))
	DirAccess.remove_absolute(path)


func _finish() -> void:
	if current_scene != null and is_instance_valid(current_scene):
		await _wait_for_map_idle(current_scene)
		current_scene.free()
		await process_frame
		await process_frame
	_check(offline_http.requested_urls.size() > 0, "offline HTTP fixture was used")
	print("[switch-smoke] offline_requests=", offline_http.requested_urls.size())
	_remove_recursive(user_dir)
	print("[switch-smoke] failures=", failures)
	quit(1 if failures else 0)


func _run() -> void:
	print("[switch-smoke] user_dir=", user_dir)
	offline_http = root.get_node("http")
	offline_http.set_script(OfflineHTTP)
	var state_node: Variant = root.get_node("game_state")
	state_node.variables = {}
	DEMO_SWITCH.clear(state_node)
	var error: Error = change_scene_to_file(SIMPLE_PATH)
	_check(error == OK, "initial Simple scene change")
	var simple: Node = await _wait_for_scene(SIMPLE_PATH)
	if simple == null:
		await _finish()
		return
	simple.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait_for_map_idle(simple)
	var button: Button = simple.get_node("UserInterface/SwitchDemo") as Button
	_check(button.is_visible_in_tree(), "Simple switch button visible")
	_check(button.text == "Vehicle demo", "Simple switch button target label")
	var rig: Variant = simple.get_node("Camera")
	rig.position = Vector3(12, 0, -7)
	rig.target_pos = rig.position
	rig.moving = false
	rig.get_node("RotateY").rotation = Vector3(0, 0.37, 0)
	rig.get_node("RotateY/RotateX").rotation = Vector3(0.42, 0, 0)
	rig.set_zoom(4.2)
	var map: Variant = simple.get_node("Map")
	map.set_center(Vector2(12, -7))
	await _wait_for_map_idle(simple)
	var expected_simple: Dictionary = DEMO_SWITCH.capture_current(simple)
	button.pressed.emit()
	_check(button.disabled, "Simple switch button disabled during handoff")

	var car_scene: Node = await _wait_for_scene(CAR_PATH)
	if car_scene == null:
		await _finish()
		return
	car_scene.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait_for_map_idle(car_scene)
	var car: Variant = car_scene.get_node("Car")
	var car_map: Variant = car_scene.get_node("Map")
	var viewpoint: Vector3 = expected_simple["viewpoint"]
	_check(absf(car.position.x - viewpoint.x) < 0.01, "derived car X")
	_check(absf(car.position.z - viewpoint.z) < 0.01, "derived car Z")
	_assert_vector2(car_map.reference_position, expected_simple["map"]["reference_position"], "car map reference")
	_assert_vector2(car_map.center_offset, expected_simple["map"]["center_offset"], "car map center")
	button = car_scene.get_node("UserInterface/SwitchDemo") as Button
	_check(button.text == "Simple demo", "Car switch button target label")

	var expected_transform := Transform3D(Basis(Vector3(0, 1, 0), 0.23), Vector3(21, 0.222867, -11))
	car.transform = expected_transform
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car_map.set_center(Vector2(21, -11))
	await _wait_for_map_idle(car_scene)
	var cambase: Node3D = car.get_node("cambase") as Node3D
	var follow: Camera3D = car.get_node("cambase/Camera") as Camera3D
	follow.global_transform = Transform3D(
		Basis(Vector3(0, 1, 0), 0.31), cambase.global_position + Vector3(2.0, 1.5, -2.0)
	)
	var expected_car: Dictionary = DEMO_SWITCH.capture_current(car_scene)
	button.pressed.emit()
	_check(button.disabled, "Car switch button disabled during handoff")

	var simple_return: Node = await _wait_for_scene(SIMPLE_PATH)
	if simple_return == null:
		await _finish()
		return
	simple_return.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait_for_map_idle(simple_return)
	var returned_rig: Variant = simple_return.get_node("Camera")
	var return_map: Variant = simple_return.get_node("Map")
	_assert_vector3(returned_rig.position, expected_simple["simple_camera"]["position"], "returned Simple position")
	_assert_vector3(returned_rig.get_node("RotateY").rotation, expected_simple["simple_camera"]["rotate_y"], "returned Simple Y rotation")
	_assert_vector3(returned_rig.get_node("RotateY/RotateX").rotation, expected_simple["simple_camera"]["rotate_x"], "returned Simple X rotation")
	_check(absf(returned_rig.get_zoom() - 4.2) < 0.0001, "returned Simple zoom")
	_assert_vector2(return_map.reference_position, expected_simple["map"]["reference_position"], "returned map reference")
	_assert_vector2(return_map.center_offset, expected_simple["map"]["center_offset"], "returned map center")
	button = simple_return.get_node("UserInterface/SwitchDemo") as Button
	button.pressed.emit()

	var car_return: Node = await _wait_for_scene(CAR_PATH)
	if car_return == null:
		await _finish()
		return
	car_return.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait_for_map_idle(car_return)
	var returned_car: Variant = car_return.get_node("Car")
	var expected_basis: Basis = expected_car["car"]["transform"].basis
	var actual_basis: Basis = returned_car.transform.basis
	_check(
		actual_basis.x.distance_to(expected_basis.x) < 0.01
		and actual_basis.y.distance_to(expected_basis.y) < 0.01
		and actual_basis.z.distance_to(expected_basis.z) < 0.01,
		"returned car rotation"
	)
	_check(returned_car.position.distance_to(expected_car["car"]["transform"].origin) < 0.03, "returned car position")
	var final_map: Variant = car_return.get_node("Map")
	_assert_vector2(final_map.reference_position, expected_car["map"]["reference_position"], "returned car map reference")
	_assert_vector2(final_map.center_offset, expected_car["map"]["center_offset"], "returned car map center")
	var final_state: Dictionary = state_node.get_var(DEMO_SWITCH.STATE_KEY, {})
	_check(str(final_state.get("pending_target", "")) == "", "pending handoff cleared")

	var previous_car_id := car_return.get_instance_id()
	DEMO_SWITCH.prepare_switch(car_return, state_node, SIMPLE_PATH)
	var restart_button: Button = car_return.get_node("UserInterface/Restart") as Button
	restart_button.pressed.emit()
	var restarted_car: Node = await _wait_for_scene(CAR_PATH, previous_car_id)
	if restarted_car == null:
		await _finish()
		return
	restarted_car.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait_for_map_idle(restarted_car)
	_check(state_node.get_var(DEMO_SWITCH.STATE_KEY, {}).is_empty(), "Restart clears switch state")
	button = restarted_car.get_node("UserInterface/SwitchDemo") as Button
	_check(not button.disabled, "Restart enables the switch button")

	var previous_restarted_id := restarted_car.get_instance_id()
	DEMO_SWITCH.prepare_switch(restarted_car, state_node, SIMPLE_PATH)
	var back_button: Button = restarted_car.get_node("UserInterface/BackToMenu") as Button
	back_button.pressed.emit()
	var menu: Node = await _wait_for_scene(MENU_PATH, previous_restarted_id)
	if menu == null:
		await _finish()
		return
	_check(state_node.get_var(DEMO_SWITCH.STATE_KEY, {}).is_empty(), "Back to menu clears switch state")
	await _finish()
