class_name TestMap
extends GdUnitTestSuite

## Regression and behavior tests for `map.gd`.

const MAP_SCRIPT = preload("res://addons/openstreetmap/scripts/map.gd")
const MAP_SCENE = preload("res://addons/openstreetmap/map.tscn")
const USE_CUSTOM_USER_DIR = "application/config/use_custom_user_dir"
const CUSTOM_USER_DIR_NAME = "application/config/custom_user_dir_name"


class FakeTile extends Node3D:
	var x = 0
	var y = 0
	var data: Variant = {}
	var tile_coordinates = []
	var center_calls = []
	var ground_textures = []
	var callback_order: Array = []

	func set_tile(x, y):
		tile_coordinates.append(Vector2(x, y))
		name = "tile_3d_" + str(x) + "_" + str(y)

	func set_center(p):
		center_calls.append(p)

	func set_ground_texture(texture):
		ground_textures.append(texture)
		callback_order.append(self)


class FakeMapObject extends Node3D:
	pass


class HTTPProbe extends RefCounted:
	var cancel_count = 0

	func cancel() -> void:
		cancel_count += 1


class FakeDownloadTile extends "res://addons/openstreetmap/scripts/tile3d.gd":
	func update_tile(_twm_file_name, _osm_file_name) -> void:
		pass


func _packed_scene(root: Node) -> PackedScene:
	var scene := PackedScene.new()
	assert_int(scene.pack(root)).is_equal(OK)
	root.free()
	return scene


var _user_dir_settings: Dictionary = {}


func _isolate_user_dir(label: String) -> void:
	_user_dir_settings = {
		"use_custom": ProjectSettings.get_setting(USE_CUSTOM_USER_DIR, false),
		"custom_name": ProjectSettings.get_setting(CUSTOM_USER_DIR_NAME, ""),
	}
	ProjectSettings.set_setting(USE_CUSTOM_USER_DIR, true)
	ProjectSettings.set_setting(CUSTOM_USER_DIR_NAME, label + "_" + str(Time.get_ticks_usec()))
	_user_dir_settings.absolute_path = OS.get_user_data_dir()
	assert_int(DirAccess.make_dir_recursive_absolute(_user_dir_settings.absolute_path)).is_equal(OK)


func after_test() -> void:
	if _user_dir_settings.is_empty():
		return
	for directory in ["user://tiles3d/osm", "user://tiles3d/twm", "user://tiles3d"]:
		if DirAccess.dir_exists_absolute(directory):
			DirAccess.remove_absolute(directory)
	var absolute_path: String = _user_dir_settings.absolute_path
	if DirAccess.dir_exists_absolute(absolute_path):
		if DirAccess.get_files_at(absolute_path).is_empty() and DirAccess.get_directories_at(absolute_path).is_empty():
			DirAccess.remove_absolute(absolute_path)
	ProjectSettings.set_setting(CUSTOM_USER_DIR_NAME, _user_dir_settings.custom_name)
	ProjectSettings.set_setting(USE_CUSTOM_USER_DIR, _user_dir_settings.use_custom)
	_user_dir_settings.clear()


func test_tile_distance_handles_negative_offsets() -> void:
	var map = MAP_SCRIPT.new()
	map.x = 10
	map.y = 20

	assert_float(map.tile_distance({ x = 7, y = 20 })).is_equal(9.0)
	assert_float(map.tile_distance({ x = 7, y = 17 })).is_equal(18.0)
	assert_float(map.tile_distance({ x = 13, y = 24 })).is_equal(25.0)
	assert_bool(map.tile_order({ x = 7, y = 20 }, { x = 13, y = 24 })).is_true()

	map.free()


func test_tile_distance_is_zero_and_symmetric() -> void:
	var map = MAP_SCRIPT.new()
	map.x = 10
	map.y = 20

	assert_float(map.tile_distance({ x = 10, y = 20 })).is_equal(0.0)
	assert_float(map.tile_distance({ x = 7, y = 20 })).is_equal(
		map.tile_distance({ x = 13, y = 20 }))
	assert_float(map.tile_distance({ x = 10, y = 17 })).is_equal(
		map.tile_distance({ x = 10, y = 23 }))

	map.free()


func test_tile_order_sorts_tiles_by_distance() -> void:
	var map = MAP_SCRIPT.new()
	map.x = 10
	map.y = 20
	var tiles = [
		{ x = 13, y = 24 },
		{ x = 7, y = 20 },
		{ x = 10, y = 20 },
		{ x = 11, y = 21 },
	]

	tiles.sort_custom(map.tile_order)

	assert_int(tiles[0].x).is_equal(10)
	assert_int(tiles[0].y).is_equal(20)
	assert_int(tiles[1].x).is_equal(11)
	assert_int(tiles[1].y).is_equal(21)
	assert_int(tiles[2].x).is_equal(7)
	assert_int(tiles[3].x).is_equal(13)
	assert_int(tiles[3].y).is_equal(24)

	map.free()


func test_set_center_forwards_local_center_without_reloading() -> void:
	var map = MAP_SCRIPT.new()
	map.reference_position = Vector2(10, 20)
	map.x = 12
	map.y = 23
	var first = FakeTile.new()
	first.position = Vector3(4, 0, 5)
	var second = FakeTile.new()
	second.position = Vector3(-2, 0, 7)
	map.add_child(first)
	map.add_child(second)
	map.tiles = [first, second]
	var center_offset = Vector2(2 * osm.TILE_SIZE, 3 * osm.TILE_SIZE)

	map.set_center(center_offset)

	assert_vector(map.center_offset).is_equal(center_offset)
	assert_bool(first.tile_coordinates.is_empty()).is_true()
	assert_bool(second.tile_coordinates.is_empty()).is_true()
	assert_int(first.center_calls.size()).is_equal(1)
	assert_int(second.center_calls.size()).is_equal(1)
	assert_vector(first.center_calls[0]).is_equal(
		center_offset - Vector2(first.position.x, first.position.z))
	assert_vector(second.center_calls[0]).is_equal(
		center_offset - Vector2(second.position.x, second.position.z))

	map.free()


func test_set_center_reuses_hidden_tiles_for_new_grid() -> void:
	# The suite performs no network requests. Do not cancel an active download.
	if http.downloading or http.retry_pending or not http.queue.is_empty():
		assert_bool(false).is_true()
		return

	var map = MAP_SCRIPT.new()
	map.size = 1
	map.reference_position = Vector2(10, 20)
	map.x = 9
	map.y = 20
	for i in range(9):
		var tile = FakeTile.new()
		tile.name = "old_%d" % i
		map.add_child(tile)
		map.tiles.append(tile)

	map.set_center(Vector2.ZERO)

	assert_int(map.x).is_equal(10)
	assert_int(map.y).is_equal(20)
	assert_int(map.tiles.size()).is_equal(9)
	assert_int(map.get_child_count()).is_equal(9)
	var names = {}
	for tile in map.tiles:
		assert_bool(tile.is_visible()).is_true()
		assert_int(tile.tile_coordinates.size()).is_equal(1)
		assert_int(tile.center_calls.size()).is_equal(1)
		names[tile.name] = true
	for tile_x in range(9, 12):
		for tile_y in range(19, 22):
			assert_bool(names.has("tile_3d_%d_%d" % [tile_x, tile_y])).is_true()

	map.free()


func test_download_failure_notification_shows_error_and_cache_fallback() -> void:
	if http.downloading or http.retry_pending or not http.queue.is_empty():
		assert_bool(false).is_true()
		return
	var tile = FakeDownloadTile.new()
	var tile_scene = PackedScene.new()
	assert_int(tile_scene.pack(tile)).is_equal(OK)
	tile.free()
	var map = MAP_SCENE.instantiate()
	map.tile_class = tile_scene
	map.size = 0
	map.reference_position = Vector2(12, 23)
	var label = map.get_node("DownloadNotification/Label")
	assert_bool(label.visible).is_false()

	map.set_center(Vector2.ZERO)
	assert_int(map.tiles.size()).is_equal(1)
	var downloaded_tile = map.tiles[0]
	downloaded_tile.download_failed.emit(downloaded_tile, "HTTP status 503", false)
	assert_bool(label.visible).is_true()
	assert_bool(label.text.contains("Tile 12_23")).is_true()
	assert_bool(label.text.contains("HTTP status 503")).is_true()
	assert_bool(label.text.contains("No usable cached data")).is_true()

	downloaded_tile.download_failed.emit(downloaded_tile, "offline", true)
	assert_bool(label.text.contains("Using cached data")).is_true()
	map.free()


func test_ready_creates_missing_cache_directories_and_accepts_existing_ones() -> void:
	_isolate_user_dir("map_ready")
	assert_bool(OS.get_user_data_dir().contains("map_ready_")).is_true()
	var map = MAP_SCRIPT.new()
	map._ready()

	for directory in ["user://tiles3d", "user://tiles3d/osm", "user://tiles3d/twm"]:
		assert_bool(DirAccess.dir_exists_absolute(directory)).is_true()

	map._ready()
	map.free()


func test_set_center_instantiates_map_objects_and_reuses_overlapping_grid() -> void:
	var map = MAP_SCRIPT.new()
	var http_probe = HTTPProbe.new()
	map.http_client = http_probe
	map.tile_class = _packed_scene(FakeTile.new())
	map.map_objects = [_packed_scene(FakeMapObject.new())]
	map.size = 1
	map.reference_position = Vector2(10, 20)

	map.set_center(Vector2.ZERO)

	assert_int(http_probe.cancel_count).is_equal(1)
	assert_int(map.tiles.size()).is_equal(9)
	for tile in map.tiles:
		assert_int(tile.get_child_count()).is_equal(1)
		assert_bool(tile.get_child(0) is FakeMapObject).is_true()
		assert_int(tile.tile_coordinates.size()).is_equal(1)
		assert_bool(tile.is_visible()).is_true()
	for tile_x in range(9, 12):
		for tile_y in range(19, 22):
			assert_bool(map.has_node("tile_3d_%d_%d" % [tile_x, tile_y])).is_true()

	var overlapping = map.get_node("tile_3d_10_20")
	var retired = map.get_node("tile_3d_9_20")
	map.set_center(Vector2(osm.TILE_SIZE, 0))

	assert_int(http_probe.cancel_count).is_equal(2)
	assert_int(map.tiles.size()).is_equal(9)
	assert_bool(map.get_node("tile_3d_10_20") == overlapping).is_true()
	assert_bool(str(retired.name).begins_with("tile_3d_12_")).is_true()
	for tile in map.tiles:
		assert_int(tile.get_child_count()).is_equal(1)
		assert_bool(tile.is_visible()).is_true()
	for tile_x in range(10, 13):
		for tile_y in range(19, 22):
			assert_bool(map.has_node("tile_3d_%d_%d" % [tile_x, tile_y])).is_true()

	map.free()


func test_download_failure_without_notification_label_is_ignored() -> void:
	var map = MAP_SCRIPT.new()
	var tile = FakeTile.new()
	tile.x = 4
	tile.y = 7
	map._on_tile_download_failed(tile, "offline", false)
	map.free()
	tile.free()


func test_texture_from_image_handles_valid_and_missing_images() -> void:
	var map = MAP_SCRIPT.new()
	var image := Image.create(2, 3, false, Image.FORMAT_RGBA8)
	image.fill(Color.RED)
	var texture := map._texture_from_image(image)
	var fallback := map._texture_from_image(null)

	assert_bool(texture is ImageTexture).is_true()
	assert_int(texture.get_width()).is_equal(2)
	assert_int(texture.get_height()).is_equal(3)
	assert_bool(fallback is ImageTexture).is_true()
	assert_int(fallback.get_width()).is_equal(1)
	assert_int(fallback.get_height()).is_equal(1)
	map.free()


func test_generate_ground_texture_processes_queued_tiles_in_order() -> void:
	_isolate_user_dir("map_ground_texture")
	var map = MAP_SCENE.instantiate()
	add_child(map)
	map.draw_roads = false
	assert_bool(map.osm_palette).is_false()
	map.osm_palette = true
	var first = FakeTile.new()
	first.x = 1
	first.y = 2
	first.data = {"water": []}
	var second = FakeTile.new()
	second.x = 3
	second.y = 4
	second.data = {"grass": []}
	var callback_order: Array = []
	first.callback_order = callback_order
	second.callback_order = callback_order
	map.add_child(first)
	map.add_child(second)

	map.generate_ground_texture(first)
	map.generate_ground_texture(second)
	for i in range(200):
		await get_tree().process_frame
		if first.ground_textures.size() == 1 and second.ground_textures.size() == 1 and map.ground_texture_queue.is_empty():
			break

	assert_int(first.ground_textures.size()).is_equal(1)
	assert_int(second.ground_textures.size()).is_equal(1)
	assert_bool(first.ground_textures[0] is ImageTexture).is_true()
	assert_bool(second.ground_textures[0] is ImageTexture).is_true()
	assert_int(callback_order.size()).is_equal(2)
	assert_bool(callback_order[0] == first).is_true()
	assert_bool(callback_order[1] == second).is_true()
	assert_bool(map.ground_texture_queue.is_empty()).is_true()
	assert_int(map.get_node("GroundTextureGenerator").render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	assert_bool(map.get_node("GroundTextureGenerator/DrawGround").data == second.data).is_true()
	assert_bool(map.get_node("GroundTextureGenerator/DrawGround").draw_roads).is_false()
	assert_bool(map.get_node("GroundTextureGenerator/DrawGround").osm_palette).is_true()
	var pending = FakeTile.new()
	pending.data = {"grass": []}
	map.add_child(pending)
	map.generate_ground_texture(pending)
	remove_child(map)
	map.generate_ground_texture(pending)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(map.ground_texture_queue.is_empty()).is_true()
	assert_int(pending.ground_textures.size()).is_equal(0)
	map.free()

	var freed_map = MAP_SCENE.instantiate()
	add_child(freed_map)
	var freed_pending = FakeTile.new()
	freed_pending.data = {"grass": []}
	freed_map.generate_ground_texture(freed_pending)
	await get_tree().process_frame
	freed_map.free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(is_instance_valid(freed_map)).is_false()
	assert_int(freed_pending.ground_textures.size()).is_equal(0)
	freed_pending.free()
