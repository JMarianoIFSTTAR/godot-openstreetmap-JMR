class_name TestDemoUi
extends GdUnitTestSuite

const DEMO_INTERFACE_SCRIPT = preload("res://openstreetmap_demos/demo_interface.gd")
const DEMO_INTERFACE_SCENE = preload("res://openstreetmap_demos/demo_interface.tscn")
const LOCATIONS_SCENE = preload("res://openstreetmap_demos/locations.tscn")
const MENU_SCENE = preload("res://openstreetmap_demos/menu.tscn")
const COMPASS_SCENE = preload("res://openstreetmap_demos/compass.tscn")
const SCALE_INDICATOR_SCENE = preload("res://openstreetmap_demos/scale_indicator.tscn")
const SCALE_INDICATOR_SCRIPT = preload("res://openstreetmap_demos/scale_indicator.gd")
const SIMPLE_CAMERA_SCENE = preload("res://openstreetmap_demos/simple/camera.tscn")


class RecordingMap:
	extends Node3D

	var reference_position := Vector2.ZERO
	var center_calls: Array = []

	func set_center(p):
		center_calls.append(p)


func _install_recording_map(scene):
	var previous_map = scene.get_node("Map")
	var map_index = previous_map.get_index()
	scene.remove_child(previous_map)
	previous_map.free()
	var map = RecordingMap.new()
	map.name = "Map"
	scene.add_child(map)
	scene.move_child(map, map_index)
	return map


func _assert_map_matches_displayed_location(scene, map) -> void:
	var locations = scene.get_node("UserInterface/Locations")
	var lat := float(locations.get_node("Latitude").text)
	var lon := float(locations.get_node("Longitude").text)
	var expected: Vector2 = osm.pos2tile(lon, lat)
	assert_vector(map.reference_position).is_equal(expected)


func test_demo_map_matches_displayed_city_at_startup_and_after_selection() -> void:
	for path in [
		"res://openstreetmap_demos/simple/test.tscn",
		"res://openstreetmap_demos/car/test.tscn",
		"res://openstreetmap_demos/third_person/test.tscn",
	]:
		var scene = load(path).instantiate()
		var map = _install_recording_map(scene)
		scene.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(scene)
		await get_tree().process_frame
		await get_tree().process_frame
		var locations = scene.get_node("UserInterface/Locations")
		assert_float(float(locations.get_node("Latitude").text)).is_equal_approx(50.3579317, 0.00001)
		assert_float(float(locations.get_node("Longitude").text)).is_equal_approx(3.5234846, 0.00001)
		_assert_map_matches_displayed_location(scene, map)

		locations.get_node("Country").item_selected.emit(1)
		locations.get_node("City").item_selected.emit(1)
		var city = locations.get_node("City")
		assert_str(city.get_item_text(city.selected)).is_equal("Córdoba")
		_assert_map_matches_displayed_location(scene, map)
		scene.free()


func test_overlay_format_converts_seconds_and_bytes() -> void:
	var text = DEMO_INTERFACE_SCRIPT.format_overlay_text(60, 0.0125, 42, 123, 8388608.0)
	assert_str(text).is_equal("60 FPS |  12.5 ms/frame | 42 draw calls | 123 nodes | 8.0 MiB")


func test_overlay_label_uses_consistent_units() -> void:
	var overlay = DEMO_INTERFACE_SCENE.instantiate()
	add_child(overlay)
	overlay._physics_process(0.0)
	var text = overlay.get_node("FPS").text
	assert_str(text).contains("ms/frame")
	assert_str(text).contains("MiB")
	assert_bool(text.contains(" MB")).is_false()
	overlay.free()


func _assert_controls_ignore_mouse(node: Node) -> void:
	if node is Control:
		assert_int(node.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	for child in node.get_children():
		_assert_controls_ignore_mouse(child)


func test_compass_cardinal_points_are_positioned_and_click_through() -> void:
	var compass := COMPASS_SCENE.instantiate() as Control
	add_child(compass)
	await get_tree().process_frame
	await get_tree().process_frame
	var center := compass.get_global_rect().get_center()
	var expectations := [
		{"node": "North", "text": "N", "direction": Vector2(0, -1)},
		{"node": "East", "text": "E", "direction": Vector2(1, 0)},
		{"node": "South", "text": "S", "direction": Vector2(0, 1)},
		{"node": "West", "text": "W", "direction": Vector2(-1, 0)},
	]
	for expectation in expectations:
		var label := compass.get_node("CardinalPoints/" + str(expectation.node)) as Label
		var direction: Vector2 = expectation.direction
		var offset := label.get_global_rect().get_center() - center
		assert_str(label.text).is_equal(expectation.text)
		assert_bool(offset.length() > 0.0 and offset.normalized().dot(direction) > 0.99).is_true()
	_assert_controls_ignore_mouse(compass)
	compass.free()


func test_compass_follows_active_camera_and_keeps_labels_upright() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	var compass = COMPASS_SCENE.instantiate()
	add_child(compass)
	await get_tree().process_frame
	await get_tree().process_frame
	var cases := [
		{"position": Vector3(0, 10, 10), "heading": 0.0, "north": Vector2(0, -1)},
		{"position": Vector3(10, 10, 0), "heading": PI * 0.5, "north": Vector2(1, 0)},
		{"position": Vector3(0, 10, -10), "heading": PI, "north": Vector2(0, 1)},
		{"position": Vector3(-10, 10, 0), "heading": -PI * 0.5, "north": Vector2(-1, 0)},
	]
	for expectation in cases:
		camera.position = expectation.position
		camera.look_at(Vector3.ZERO, Vector3.UP)
		compass._process(0.0)
		var expected_heading: float = expectation.heading
		assert_float(wrapf(compass.heading - expected_heading, -PI, PI)).is_equal_approx(0.0, 0.0001)

		var center: Vector2 = compass.get_global_rect().get_center()
		var north_label := compass.get_node("CardinalPoints/North") as Label
		var offset := north_label.get_global_rect().get_center() - center
		var expected_north: Vector2 = expectation.north
		assert_bool(offset.normalized().dot(expected_north) > 0.99).is_true()
		for label_name in ["North", "East", "South", "West"]:
			var label := compass.get_node("CardinalPoints/" + label_name) as Label
			var global_rotation := label.get_global_transform().get_rotation()
			assert_float(wrapf(global_rotation, -PI, PI)).is_equal_approx(0.0, 0.0001)
	compass.free()
	camera.free()


func test_compass_stays_top_right_without_overlapping_controls() -> void:
	var window = get_tree().root
	var previous_size = window.size
	var previous_mode = window.content_scale_mode
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var overlay = DEMO_INTERFACE_SCENE.instantiate()
	add_child(overlay)
	for window_size in [Vector2i(1280, 720), Vector2i(800, 600), Vector2i(640, 360)]:
		window.size = window_size
		await get_tree().process_frame
		await get_tree().process_frame
		var visible_rect = window.get_visible_rect()
		var compass := overlay.get_node("Compass") as Control
		var rect := compass.get_global_rect()
		assert_bool(rect.position.x >= visible_rect.position.x).is_true()
		assert_bool(rect.position.y >= visible_rect.position.y).is_true()
		assert_bool(rect.end.x <= visible_rect.end.x).is_true()
		assert_bool(rect.end.y <= visible_rect.end.y).is_true()
		assert_float(rect.end.x).is_equal_approx(visible_rect.end.x - 16.0, 0.001)
		assert_float(rect.position.y).is_equal_approx(visible_rect.position.y + 16.0, 0.001)
		for control_name in ["BackToMenu", "Restart", "FPS"]:
			var other := overlay.get_node(control_name) as Control
			assert_bool(rect.intersects(other.get_global_rect())).is_false()
	overlay.free()
	window.content_scale_mode = previous_mode
	window.size = previous_size
	await get_tree().process_frame


func test_scale_indicator_formats_zoom_and_distances() -> void:
	assert_str(SCALE_INDICATOR_SCRIPT.format_zoom(null)).is_equal("Camera zoom: N/A")
	assert_str(SCALE_INDICATOR_SCRIPT.format_zoom(10.0)).is_equal("Camera zoom: 10.00")
	assert_str(SCALE_INDICATOR_SCRIPT.format_zoom(1.234)).is_equal("Camera zoom: 1.23")
	assert_float(SCALE_INDICATOR_SCRIPT.nice_scale_distance(72.9)).is_equal_approx(50.0, 0.0001)
	assert_float(SCALE_INDICATOR_SCRIPT.nice_scale_distance(7.29)).is_equal_approx(5.0, 0.0001)
	assert_float(SCALE_INDICATOR_SCRIPT.nice_scale_distance(1.26)).is_equal_approx(1.0, 0.0001)
	assert_float(SCALE_INDICATOR_SCRIPT.nice_scale_distance(1000.0)).is_equal_approx(1000.0, 0.0001)
	assert_float(SCALE_INDICATOR_SCRIPT.nice_scale_distance(0.0)).is_equal_approx(0.0, 0.0001)
	assert_str(SCALE_INDICATOR_SCRIPT.format_scale_distance(50.0)).is_equal("50 m")
	assert_str(SCALE_INDICATOR_SCRIPT.format_scale_distance(5.0)).is_equal("5.0 m")
	assert_str(SCALE_INDICATOR_SCRIPT.format_scale_distance(0.5)).is_equal("0.50 m")
	assert_str(SCALE_INDICATOR_SCRIPT.format_scale_distance(1000.0)).is_equal("1.0 km")
	assert_str(SCALE_INDICATOR_SCRIPT.format_scale_distance(0.0)).is_equal("N/A")


func test_scale_indicator_computes_ground_scale_and_handles_horizon() -> void:
	var window = get_tree().root
	var previous_size = window.size
	var previous_mode = window.content_scale_mode
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(1280, 720)
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 60.0
	camera.position = Vector3(0.0, 100.0, 0.0)
	camera.look_at(Vector3.ZERO, Vector3.FORWARD)
	await get_tree().process_frame
	var viewport_size := Vector2(1280.0, 720.0)
	var meters_per_pixel: float = SCALE_INDICATOR_SCRIPT.ground_meters_per_pixel(camera)
	var expected := 2.0 * 100.0 * tan(deg_to_rad(30.0)) / viewport_size.y
	assert_float(meters_per_pixel).is_equal_approx(expected, 0.0001)

	camera.position = Vector3(0.0, 200.0, 0.0)
	camera.look_at(Vector3.ZERO, Vector3.FORWARD)
	await get_tree().process_frame
	var higher_meters_per_pixel: float = SCALE_INDICATOR_SCRIPT.ground_meters_per_pixel(camera)
	assert_float(higher_meters_per_pixel).is_equal_approx(meters_per_pixel * 2.0, 0.0001)

	camera.position = Vector3(0.0, 100.0, 0.0)
	camera.look_at(Vector3.ZERO, Vector3.FORWARD)
	window.size = Vector2i(640, 360)
	await get_tree().process_frame
	var resized_meters_per_pixel: float = SCALE_INDICATOR_SCRIPT.ground_meters_per_pixel(camera)
	assert_float(resized_meters_per_pixel).is_equal_approx(meters_per_pixel * 2.0, 0.0001)

	camera.look_at(Vector3(0.0, 200.0, 100.0), Vector3.UP)
	await get_tree().process_frame
	var horizon_meters_per_pixel: float = SCALE_INDICATOR_SCRIPT.ground_meters_per_pixel(camera)
	assert_float(horizon_meters_per_pixel).is_equal_approx(0.0, 0.00001)
	camera.free()
	window.content_scale_mode = previous_mode
	window.size = previous_size
	await get_tree().process_frame


func test_scale_indicator_tracks_simple_zoom_and_follow_cameras() -> void:
	var rig = SIMPLE_CAMERA_SCENE.instantiate()
	add_child(rig)
	var indicator = SCALE_INDICATOR_SCENE.instantiate()
	add_child(indicator)
	await get_tree().process_frame
	await get_tree().process_frame
	indicator._process(0.0)
	assert_str(indicator.get_node("VBox/ZoomLabel").text).is_equal("Camera zoom: 10.00")
	assert_float(indicator.meters_per_pixel).is_greater(0.0)
	assert_bool(indicator.get_node("VBox/ScaleLabel").text.contains("N/A")).is_false()
	var initial_meters_per_pixel: float = indicator.meters_per_pixel

	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	rig._input(wheel)
	indicator._process(0.0)
	assert_str(indicator.get_node("VBox/ZoomLabel").text).is_equal("Camera zoom: 10.00")
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	rig._input(wheel)
	indicator._process(0.0)
	assert_str(indicator.get_node("VBox/ZoomLabel").text).is_equal("Camera zoom: 9.52")
	assert_bool(indicator.meters_per_pixel < initial_meters_per_pixel).is_true()

	rig.set_zoom(5.0)
	indicator._process(0.0)
	assert_str(indicator.get_node("VBox/ZoomLabel").text).is_equal("Camera zoom: 5.00")
	assert_bool(indicator.meters_per_pixel < initial_meters_per_pixel).is_true()
	assert_float(indicator.scale_distance).is_greater(0.0)

	var before_tilt: float = indicator.meters_per_pixel
	rig.rotate_camera(-100.0, 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(absf(indicator.meters_per_pixel - before_tilt) > 0.000001).is_true()
	assert_str(indicator.get_node("VBox/ZoomLabel").text).is_equal("Camera zoom: 5.00")

	for path in [
		"res://openstreetmap_demos/car/car_base.tscn",
		"res://openstreetmap_demos/third_person/camera.tscn",
	]:
		var follow = load(path).instantiate()
		follow.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(follow)
		await get_tree().process_frame
		await get_tree().process_frame
		indicator._process(0.0)
		assert_str(indicator.get_node("VBox/ZoomLabel").text).is_equal("Camera zoom: N/A")
		assert_float(indicator.meters_per_pixel).is_greater(0.0)
		assert_bool(indicator.get_node("VBox/ScaleLabel").text.contains("N/A")).is_false()
		follow.free()
		await get_tree().process_frame

	var simple_camera := rig.get_node("RotateY/RotateX/Camera") as Camera3D
	simple_camera.current = true
	rig.remove_from_group("map_zoom_provider")
	await get_tree().process_frame
	await get_tree().process_frame
	indicator._process(0.0)
	assert_str(indicator.get_node("VBox/ZoomLabel").text).is_equal("Camera zoom: N/A")

	indicator.free()
	rig.free()


func test_scale_indicator_stays_below_compass_without_overlapping_controls() -> void:
	var window = get_tree().root
	var previous_size = window.size
	var previous_mode = window.content_scale_mode
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var rig = SIMPLE_CAMERA_SCENE.instantiate()
	add_child(rig)
	var overlay = DEMO_INTERFACE_SCENE.instantiate()
	add_child(overlay)
	var locations = LOCATIONS_SCENE.instantiate()
	overlay.add_child(locations)
	var previous_mpp := -1.0
	var previous_height := 0.0
	for window_size in [Vector2i(1280, 720), Vector2i(800, 600), Vector2i(640, 360)]:
		window.size = window_size
		await get_tree().process_frame
		await get_tree().process_frame
		var visible_rect = window.get_visible_rect()
		var compass := overlay.get_node("Compass") as Control
		var compass_rect := compass.get_global_rect()
		var indicator := overlay.get_node("ScaleIndicator") as Control
		var indicator_rect := indicator.get_global_rect()
		assert_bool(indicator_rect.position.x >= visible_rect.position.x).is_true()
		assert_bool(indicator_rect.position.y >= visible_rect.position.y).is_true()
		assert_bool(indicator_rect.end.x <= visible_rect.end.x).is_true()
		assert_bool(indicator_rect.end.y <= visible_rect.end.y).is_true()
		assert_float(indicator_rect.end.x).is_equal_approx(visible_rect.end.x - 16.0, 0.001)
		assert_float(indicator_rect.position.y).is_equal_approx(compass_rect.end.y + 4.0, 0.001)
		assert_bool(indicator_rect.size.x >= indicator.custom_minimum_size.x).is_true()
		assert_bool(indicator_rect.size.y >= indicator.custom_minimum_size.y).is_true()
		assert_bool(indicator.get_node("VBox/ZoomLabel").text.contains("N/A")).is_false()
		assert_bool(indicator.get_node("VBox/ScaleLabel").text.contains("N/A")).is_false()
		var current_mpp: float = indicator.get("meters_per_pixel")
		if previous_mpp > 0.0:
			var expected_mpp: float = previous_mpp * previous_height / visible_rect.size.y
			assert_float(current_mpp).is_equal_approx(expected_mpp, 0.0001)
		previous_mpp = current_mpp
		previous_height = visible_rect.size.y
		for control_name in ["BackToMenu", "Restart", "FPS", "Locations"]:
			var other := overlay.get_node(control_name) as Control
			assert_bool(indicator_rect.intersects(other.get_global_rect())).is_false()
		_assert_controls_ignore_mouse(indicator)
	overlay.free()
	rig.free()
	window.content_scale_mode = previous_mode
	window.size = previous_size
	await get_tree().process_frame


func test_locations_are_hosted_under_user_interface() -> void:
	var scenarios = [
		["res://openstreetmap_demos/simple/test.tscn", 1],
		["res://openstreetmap_demos/car/test.tscn", 2],
		["res://openstreetmap_demos/third_person/test.tscn", 2],
	]
	for scenario in scenarios:
		var scene = load(scenario[0]).instantiate()
		var locations = scene.get_node_or_null("UserInterface/Locations")
		assert_bool(locations != null).is_true()
		assert_bool(scene.get_node_or_null("Locations") == null).is_true()
		assert_bool(scene.get_node_or_null("UserInterface/Compass") != null).is_true()
		if locations != null:
			var connections = locations.get_signal_connection_list("new_location")
			assert_int(connections.size()).is_equal(scenario[1])
			for connection in connections:
				assert_str(connection["callable"].get_method()).is_equal("teleport")
		scene.free()


func test_locations_loads_cities_and_emits_selected_coordinates() -> void:
	var locations = LOCATIONS_SCENE.instantiate()
	var emissions: Array = []
	locations.new_location.connect(func(lat, lon): emissions.append(Vector2(lat, lon)))
	add_child(locations)
	await get_tree().process_frame
	assert_int(locations.get_node("Country").item_count).is_equal(locations.cities.size())
	assert_str(locations.get_node("Country").get_item_text(0)).is_equal("Algeria")
	assert_str(locations.get_node("Country").get_item_text(locations.get_node("Country").selected)).is_equal("France")
	assert_int(locations.get_node("City").item_count).is_equal(5)
	assert_str(locations.get_node("City").get_item_text(0)).is_equal("Bordeaux")
	assert_str(locations.get_node("City").get_item_text(locations.get_node("City").selected)).is_equal("Valenciennes")
	assert_int(emissions.size()).is_equal(1)
	assert_float(emissions[0].x).is_equal_approx(50.3579317, 0.00001)
	assert_float(emissions[0].y).is_equal_approx(3.5234846, 0.00001)
	locations.select_country(1)
	assert_int(locations.get_node("City").item_count).is_equal(2)
	assert_str(locations.get_node("City").get_item_text(0)).is_equal("Buenos Aires")
	assert_int(emissions.size()).is_equal(2)
	locations.select_city(1)
	assert_str(locations.get_node("City").get_item_text(1)).is_equal("Córdoba")
	assert_int(emissions.size()).is_equal(3)
	assert_float(emissions[2].x).is_equal_approx(-31.466666666666665, 0.00001)
	assert_float(emissions[2].y).is_equal_approx(-64.16666666666667, 0.00001)
	locations.free()


func test_locations_layout_stays_inside_viewport() -> void:
	var window = get_tree().root
	var previous_size = window.size
	var previous_mode = window.content_scale_mode
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var layer = CanvasLayer.new()
	add_child(layer)
	var locations = LOCATIONS_SCENE.instantiate()
	layer.add_child(locations)
	var text_background := locations.get_node("Latitude").get_theme_stylebox("normal") as StyleBoxFlat
	assert_bool(text_background != null).is_true()
	for control_name in ["LatitudeLabel", "Latitude", "LongitudeLabel", "Longitude"]:
		var control := locations.get_node(control_name) as Control
		assert_bool(control.get_theme_stylebox("normal") == text_background).is_true()
	if text_background != null:
		assert_float(text_background.bg_color.a).is_equal_approx(1.0, 0.001)
		assert_int(text_background.corner_radius_top_left).is_equal(4)
	for window_size in [Vector2i(1280, 720), Vector2i(640, 360), Vector2i(800, 600)]:
		window.size = window_size
		await get_tree().process_frame
		await get_tree().process_frame
		var visible_rect = window.get_visible_rect()
		var rect = locations.get_global_rect()
		assert_bool(rect.position.x >= visible_rect.position.x).is_true()
		assert_bool(rect.position.y >= visible_rect.position.y).is_true()
		assert_bool(rect.end.x <= visible_rect.end.x).is_true()
		assert_bool(rect.end.y <= visible_rect.end.y).is_true()
		assert_float(rect.position.x).is_equal_approx(visible_rect.position.x + 16.0, 0.001)
		assert_float(rect.end.y).is_equal_approx(visible_rect.end.y - 16.0, 0.001)
	locations.free()
	layer.free()
	window.content_scale_mode = previous_mode
	window.size = previous_size
	await get_tree().process_frame


func test_stretch_settings_keep_menu_full_rect() -> void:
	assert_str(ProjectSettings.get_setting("display/window/stretch/mode", "")).is_equal("canvas_items")
	assert_str(ProjectSettings.get_setting("display/window/stretch/aspect", "")).is_equal("expand")
	var menu = MENU_SCENE.instantiate()
	add_child(menu)
	await get_tree().process_frame
	assert_float(menu.anchor_right).is_equal_approx(1.0, 0.001)
	assert_float(menu.anchor_bottom).is_equal_approx(1.0, 0.001)
	assert_float(menu.size.x).is_equal_approx(menu.get_parent_area_size().x, 0.001)
	assert_float(menu.size.y).is_equal_approx(menu.get_parent_area_size().y, 0.001)
	menu.free()
