## Transient, in-memory state handoff between the Simple and Vehicle demos.
## No function in this script writes to the game_state save file.
## Traceability: DEMO-SWITCH.
extends RefCounted

const STATE_KEY = "Demo/Switch"
const LOCATIONS_PATH = "UserInterface/Locations"


static func _read_state(state_node: Variant) -> Dictionary:
	var value: Variant = state_node.get_var(STATE_KEY, {})
	if value is Dictionary:
		return value.duplicate(true)
	return {}


## Returns a pending handoff only when it targets `target_scene`.
static func pending(state_node: Variant, target_scene: String) -> Dictionary:
	if target_scene.is_empty():
		return {}
	var state: Dictionary = _read_state(state_node)
	if str(state.get("pending_target", "")) != target_scene:
		return {}
	return state


## Clears both the pending handoff and the per-demo states retained in memory.
static func clear(state_node: Variant) -> void:
	state_node.set_var(STATE_KEY, {})


static func scene_path(root: Node) -> String:
	var locations: Variant = root.get_node_or_null(LOCATIONS_PATH)
	if locations != null:
		var configured: String = str(locations.get("demo_scene_path"))
		if not configured.is_empty():
			return configured
	return root.scene_file_path


## Captures the current demo and prepares a one-time handoff to `target_scene`.
## Previously captured state for the other demo is retained for a round trip.
static func prepare_switch(root: Node, state_node: Variant, target_scene: String) -> Dictionary:
	var source_scene: String = scene_path(root)
	var current: Dictionary = capture_current(root)
	var previous: Dictionary = _read_state(state_node)
	var states: Dictionary = {}
	var previous_states: Variant = previous.get("states", {})
	if previous_states is Dictionary:
		states = previous_states.duplicate(true)
	states[source_scene] = current
	var location: Dictionary = current.get("location", {}).duplicate(true)
	var saved_target: Variant = states.get(target_scene, null)
	if saved_target is Dictionary and saved_target.has("location"):
		location = saved_target["location"].duplicate(true)
	var state: Dictionary = {
		"pending_target": target_scene,
		"source_scene": source_scene,
		"source_state": current,
		"states": states,
		"location": location,
	}
	state_node.set_var(STATE_KEY, state)
	return state


## Captures and changes scene. The caller can report a non-OK returned error.
static func switch_to(root: Node, tree: SceneTree, state_node: Variant, target_scene: String) -> Error:
	if target_scene.is_empty() or scene_path(root).is_empty():
		return ERR_INVALID_PARAMETER
	prepare_switch(root, state_node, target_scene)
	var error: Error = tree.change_scene_to_file(target_scene)
	if error != OK:
		clear(state_node)
	return error


## Captures the common location/map state and the active demo-specific state.
static func capture_current(root: Node) -> Dictionary:
	var state: Dictionary = {
		"location": _capture_location(root),
		"map": _capture_map(root),
		"viewpoint": Vector3.ZERO,
	}
	var car: Variant = root.get_node_or_null("Car")
	if car != null:
		state["car"] = _capture_car(car)
		state["follow_camera"] = _capture_follow(car)
		state["viewpoint"] = car.position
		return state
	var rig: Variant = root.get_node_or_null("Camera")
	if rig != null and rig.has_method("get_zoom") and rig.has_node("RotateY"):
		state["simple_camera"] = _capture_simple_camera(rig)
		state["viewpoint"] = rig.position
		return state
	var map: Variant = root.get_node_or_null("Map")
	if map != null:
		var offset: Vector2 = map.center_offset
		state["viewpoint"] = Vector3(offset.x, 0.0, offset.y)
	return state


static func _capture_location(root: Node) -> Dictionary:
	var locations: Variant = root.get_node_or_null(LOCATIONS_PATH)
	if locations == null or locations.cities == null:
		return {}
	var city: OptionButton = locations.get_node("City") as OptionButton
	return {
		"country_index": int(locations.country_index),
		"city_index": city.selected,
		"lat": float(locations.get_node("Latitude").text),
		"lon": float(locations.get_node("Longitude").text),
	}


static func _capture_map(root: Node) -> Dictionary:
	var map: Variant = root.get_node_or_null("Map")
	if map == null:
		return {}
	return {
		"reference_position": map.reference_position,
		"center_offset": map.center_offset,
	}


static func _capture_simple_camera(rig: Variant) -> Dictionary:
	var rotate_y: Node3D = rig.get_node("RotateY") as Node3D
	var rotate_x: Node3D = rig.get_node("RotateY/RotateX") as Node3D
	return {
		"position": rig.position,
		"target_pos": rig.target_pos,
		"moving": rig.moving,
		"zoom": rig.get_zoom(),
		"rotate_y": rotate_y.rotation,
		"rotate_x": rotate_x.rotation,
	}


static func _capture_car(car: Variant) -> Dictionary:
	return {
		"transform": car.transform,
		"linear_velocity": car.linear_velocity,
		"angular_velocity": car.angular_velocity,
		"steer_angle": car.steer_angle,
		"steer_target": car.steer_target,
		"engine_force": car.engine_force,
		"brake": car.brake,
	}


static func _capture_follow(car: Variant) -> Dictionary:
	var cambase: Node3D = car.get_node_or_null("cambase") as Node3D
	var follow: Camera3D = car.get_node_or_null("cambase/Camera") as Camera3D
	if cambase == null or follow == null:
		return {}
	return {
		"offset": follow.global_position - cambase.global_position,
		"basis": follow.global_transform.basis,
	}


## Restores a pending target state. Returns false when no handoff exists or
## when the target has no usable map state, allowing the normal startup path.
static func restore(root: Node, state_node: Variant) -> bool:
	var target_scene: String = scene_path(root)
	var pending_state: Dictionary = pending(state_node, target_scene)
	if pending_state.is_empty():
		return false
	var states: Dictionary = {}
	var stored_states: Variant = pending_state.get("states", {})
	if stored_states is Dictionary:
		states = stored_states.duplicate(true)
	var saved_target: Variant = states.get(target_scene, null)
	var target_state: Dictionary = {}
	if saved_target is Dictionary:
		target_state = saved_target.duplicate(true)
	else:
		target_state = capture_current(root)
		var source_state: Variant = pending_state.get("source_state", {})
		if source_state is Dictionary:
			_derive_target_state(target_state, source_state)
	if not _apply_state(root, target_state):
		state_node.set_var(STATE_KEY, {"pending_target": "", "states": states})
		return false
	states[target_scene] = capture_current(root)
	state_node.set_var(STATE_KEY, {"pending_target": "", "states": states})
	return true


## First visit to a mode starts at the source viewpoint with that mode's
## default camera/vehicle settings. Later visits use their own saved state.
static func _derive_target_state(target_state: Dictionary, source_state: Dictionary) -> void:
	var location: Variant = source_state.get("location", {})
	if location is Dictionary:
		target_state["location"] = location.duplicate(true)
	var map_state: Variant = source_state.get("map", {})
	if map_state is Dictionary:
		target_state["map"] = map_state.duplicate(true)
	var viewpoint: Vector3 = source_state.get("viewpoint", Vector3.ZERO)
	var car_state: Variant = target_state.get("car", null)
	if car_state is Dictionary:
		var updated_car: Dictionary = car_state.duplicate(true)
		var xform: Transform3D = updated_car.get("transform", Transform3D.IDENTITY)
		xform.origin.x = viewpoint.x
		xform.origin.z = viewpoint.z
		updated_car["transform"] = xform
		target_state["car"] = updated_car
		target_state["viewpoint"] = xform.origin
		return
	var camera_state: Variant = target_state.get("simple_camera", null)
	if camera_state is Dictionary:
		var updated_camera: Dictionary = camera_state.duplicate(true)
		var camera_position: Vector3 = updated_camera.get("position", Vector3.ZERO)
		camera_position.x = viewpoint.x
		camera_position.z = viewpoint.z
		updated_camera["position"] = camera_position
		updated_camera["target_pos"] = camera_position
		updated_camera["moving"] = false
		target_state["simple_camera"] = updated_camera
		target_state["viewpoint"] = camera_position


static func _apply_state(root: Node, state: Dictionary) -> bool:
	var map_state: Variant = state.get("map", null)
	var map: Variant = root.get_node_or_null("Map")
	if not (map_state is Dictionary) or map == null:
		return false
	var location: Variant = state.get("location", {})
	if location is Dictionary:
		restore_location(root.get_node_or_null(LOCATIONS_PATH), location)
	map.reference_position = map_state.get("reference_position", Vector2.ZERO)
	map.set_center(map_state.get("center_offset", Vector2.ZERO))
	var camera_state: Variant = state.get("simple_camera", null)
	if camera_state is Dictionary:
		_apply_simple_camera(root, camera_state)
	if state.has("car"):
		_apply_car(root, state)
	return true


## Restores picker indices and fields without emitting `new_location`.
static func restore_location(locations: Variant, location: Dictionary) -> void:
	if locations == null or location.is_empty() or locations.cities == null:
		return
	var countries: Array = locations.cities
	if countries.is_empty():
		return
	var country_index: int = clampi(int(location.get("country_index", 0)), 0, countries.size() - 1)
	var cities: Array = countries[country_index].cities
	if cities.is_empty():
		return
	var city_index: int = clampi(int(location.get("city_index", 0)), 0, cities.size() - 1)
	locations.select_country(country_index, city_index, false)
	var latitude: Variant = locations.get_node("Latitude")
	var longitude: Variant = locations.get_node("Longitude")
	latitude.text = str(location.get("lat", latitude.text))
	longitude.text = str(location.get("lon", longitude.text))


static func _apply_simple_camera(root: Node, state: Dictionary) -> void:
	var rig: Variant = root.get_node_or_null("Camera")
	if rig == null or not rig.has_method("set_zoom"):
		return
	var rotate_y: Node3D = rig.get_node_or_null("RotateY") as Node3D
	var rotate_x: Node3D = rig.get_node_or_null("RotateY/RotateX") as Node3D
	var camera: Camera3D = rig.get_node_or_null("RotateY/RotateX/Camera") as Camera3D
	if rotate_y == null or rotate_x == null or camera == null:
		return
	rig.position = state.get("position", rig.position)
	rig.target_pos = state.get("target_pos", rig.target_pos)
	rig.moving = bool(state.get("moving", rig.moving))
	rotate_y.rotation = state.get("rotate_y", rotate_y.rotation)
	rotate_x.rotation = state.get("rotate_x", rotate_x.rotation)
	rig.set_zoom(float(state.get("zoom", rig.get_zoom())))
	camera.current = true


static func _apply_car(root: Node, state: Dictionary) -> void:
	var car: Variant = root.get_node_or_null("Car")
	var car_state: Variant = state.get("car", null)
	if car == null or not (car_state is Dictionary):
		return
	car.transform = car_state.get("transform", car.transform)
	car.linear_velocity = car_state.get("linear_velocity", car.linear_velocity)
	car.angular_velocity = car_state.get("angular_velocity", car.angular_velocity)
	car.steer_angle = float(car_state.get("steer_angle", car.steer_angle))
	car.steer_target = float(car_state.get("steer_target", car.steer_target))
	car.set_steering(car.steer_angle)
	car.set_engine_force(float(car_state.get("engine_force", car.engine_force)))
	car.set_brake(float(car_state.get("brake", car.brake)))
	car.map = root.get_node("Map")
	car.reset_wrong_way()
	var cambase: Node3D = car.get_node_or_null("cambase") as Node3D
	var follow: Camera3D = car.get_node_or_null("cambase/Camera") as Camera3D
	var follow_state: Variant = state.get("follow_camera", null)
	if cambase != null and follow != null and follow_state is Dictionary:
		var offset: Vector3 = follow_state.get("offset", Vector3.ZERO)
		var basis: Basis = follow_state.get("basis", Basis.IDENTITY)
		follow.global_transform = Transform3D(basis, cambase.global_position + offset)
	if follow != null:
		follow.current = true
