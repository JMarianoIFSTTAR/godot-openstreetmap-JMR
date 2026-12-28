class_name TestMap
extends GdUnitTestSuite

## Regression and behavior tests for `map.gd`.

const MAP_SCRIPT = preload("res://addons/openstreetmap/scripts/map.gd")
const MAP_SCENE = preload("res://addons/openstreetmap/map.tscn")


class FakeTile extends Node3D:
	var x = 0
	var y = 0
	var tile_coordinates = []
	var center_calls = []

	func set_tile(x, y):
		tile_coordinates.append(Vector2(x, y))
		name = "tile_3d_" + str(x) + "_" + str(y)

	func set_center(p):
		center_calls.append(p)


class FakeDownloadTile extends "res://addons/openstreetmap/scripts/tile3d.gd":
	func update_tile(_twm_file_name, _osm_file_name) -> void:
		pass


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
