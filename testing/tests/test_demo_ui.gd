class_name TestDemoUi
extends GdUnitTestSuite

const DEMO_INTERFACE_SCRIPT = preload("res://openstreetmap_demos/demo_interface.gd")
const DEMO_INTERFACE_SCENE = preload("res://openstreetmap_demos/demo_interface.tscn")
const LOCATIONS_SCENE = preload("res://openstreetmap_demos/locations.tscn")
const MENU_SCENE = preload("res://openstreetmap_demos/menu.tscn")
const COMPASS_SCENE = preload("res://openstreetmap_demos/compass.tscn")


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
		assert_float(float(locations.get_node("Latitude").text)).is_equal_approx(36.833333333333336, 0.00001)
		assert_float(float(locations.get_node("Longitude").text)).is_equal_approx(3.0, 0.00001)
		_assert_map_matches_displayed_location(scene, map)

		locations.get_node("Country").select(1)
		locations.select_country(1)
		locations.get_node("City").select(1)
		locations.select_city(1)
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
	assert_int(locations.get_node("City").item_count).is_equal(1)
	assert_str(locations.get_node("City").get_item_text(0)).is_equal("Algiers")
	assert_int(emissions.size()).is_equal(1)
	assert_float(emissions[0].x).is_equal_approx(36.833333333333336, 0.00001)
	assert_float(emissions[0].y).is_equal_approx(3.0, 0.00001)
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
