class_name TestDemoUi
extends GdUnitTestSuite

const DEMO_INTERFACE_SCRIPT = preload("res://openstreetmap_demos/demo_interface.gd")
const DEMO_INTERFACE_SCENE = preload("res://openstreetmap_demos/demo_interface.tscn")
const LOCATIONS_SCENE = preload("res://openstreetmap_demos/locations.tscn")
const MENU_SCENE = preload("res://openstreetmap_demos/menu.tscn")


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
