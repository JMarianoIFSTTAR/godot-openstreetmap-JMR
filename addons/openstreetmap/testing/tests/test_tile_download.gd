class_name TestTileDownload
extends GdUnitTestSuite

## Traceability: TILE-RECOVERY.

const TILE_SCENE = preload("res://addons/openstreetmap/tile3d.tscn")
const OSM_SCRIPT = preload("res://addons/openstreetmap/global/osm.gd")
const RESULT_SUCCESS = 0
const RESULT_ERROR = 1
const OSM_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0002' lat='-0.0001'/>
  <node id='3' lon='0.0002' lat='-0.0002'/>
  <node id='4' lon='0.0001' lat='-0.0002'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/>
    <tag k='building' v='yes'/><tag k='building:levels' v='2'/>
  </way>
</osm>
"""


class FakeHTTP extends "res://addons/openstreetmap/global/http.gd":
	var requested_urls = []
	var retry_delays = []
	var pending_retry_serial = -1

	func _request(url: String) -> Error:
		requested_urls.append(url)
		return OK

	func _cancel_request() -> void:
		pass

	func _start_retry_timer(delay: float, serial: int) -> void:
		retry_delays.append(delay)
		pending_retry_serial = serial

	func fire_retry() -> void:
		var serial = pending_retry_serial
		pending_retry_serial = -1
		_on_retry_timeout(serial)


class TileParent extends Node3D:
	var reference_position := Vector2(32768, 32768)
	var ground_tile = null

	func generate_ground_texture(tile):
		ground_tile = tile


class FailureProbe extends RefCounted:
	var calls = []

	func record(tile, message, cache_used):
		calls.append({tile=tile, message=message, cache_used=cache_used})


static var _fixture_serial := 0

var client
var parent
var tile
var probe
var temp_dir: String


func before_test() -> void:
	client = null
	parent = null
	tile = null
	probe = null
	_fixture_serial += 1
	temp_dir = create_temp_dir("tile_download_%d" % _fixture_serial)


func after_test() -> void:
	if client != null and is_instance_valid(client):
		client.cancel()
	if parent != null and is_instance_valid(parent):
		parent.free()
	if client != null and is_instance_valid(client):
		client.free()
	client = null
	parent = null
	tile = null
	probe = null


func _make_fixture() -> void:
	parent = TileParent.new()
	add_child(parent)
	tile = TILE_SCENE.instantiate()
	parent.add_child(tile)
	tile.x = 32768
	tile.y = 32768
	tile.osm_x = 32768
	tile.osm_y = 32768
	probe = FailureProbe.new()
	tile.download_failed.connect(probe.record)
	client = FakeHTTP.new()
	client.download_buffer_path = temp_dir + "/buffer.bin"
	add_child(client)
	await get_tree().process_frame
	tile.http_client = client


func _write_file(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.store_string(content)
	file.close()


func _wait_for_ground() -> bool:
	for i in range(200):
		await get_tree().process_frame
		if parent.ground_tile == tile:
			await get_tree().process_frame
			await get_tree().process_frame
			return true
	return false


func _assert_compact_indicators() -> void:
	for state_name in ["Downloading", "Converting", "Loading", "Waiting"]:
		var indicator := tile.get_node("State/" + state_name) as Sprite3D
		assert_int(indicator.billboard).is_equal(1)
		assert_bool(indicator.flip_h).is_false()
		assert_int(indicator.texture.get_width()).is_equal(64)
		assert_int(indicator.texture.get_height()).is_equal(64)
		var world_width := indicator.pixel_size * indicator.texture.get_width() * indicator.get_global_transform().basis.get_scale().x
		assert_float(world_width).is_equal_approx(24.0, 0.001)


func test_update_tile_configures_bounded_retry_and_failure_callbacks() -> void:
	await _make_fixture()
	var twm_path := temp_dir + "/tile.twm"
	var osm_path := temp_dir + "/tile.osm"
	tile.update_tile(twm_path, osm_path)

	assert_int(client.requested_urls.size()).is_equal(1)
	assert_bool(client.requested_urls[0].begins_with("https://api.openstreetmap.org/api/0.6/map?bbox=")).is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_int(client.queue[0].max_attempts).is_equal(3)
	assert_float(client.queue[0].retry_delay).is_equal(1.0)
	assert_str(client.queue[0].actions[0].method).is_equal("finish_download")
	assert_str(client.queue[0].failure_actions[0].method).is_equal("handle_download_failure")
	await get_tree().process_frame
	assert_bool(tile.get_node("State/Downloading").visible).is_true()
	assert_bool(tile.get_node("State/Error").visible).is_false()
	_assert_compact_indicators()


func test_retry_then_valid_download_loads_tile() -> void:
	await _make_fixture()
	var twm_path := temp_dir + "/tile.twm"
	var osm_path := temp_dir + "/tile.osm"
	tile.update_tile(twm_path, osm_path)
	client._on_HTTPRequest_completed(RESULT_ERROR, 0, {}, "")
	assert_bool(client.retry_pending).is_true()
	assert_int(probe.calls.size()).is_equal(0)

	client.fire_retry()
	_write_file(client.download_buffer_path, OSM_FIXTURE)
	var headers := {"Content-Length": str(OSM_FIXTURE.to_utf8_buffer().size())}
	client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, headers, "")
	var loaded: bool = await _wait_for_ground()

	assert_bool(loaded).is_true()
	assert_int(client.requested_urls.size()).is_equal(2)
	assert_int(client.retry_delays.size()).is_equal(1)
	assert_int(probe.calls.size()).is_equal(0)
	assert_int(tile.data.buildings.size()).is_equal(1)
	assert_bool(FileAccess.file_exists(twm_path)).is_true()
	assert_bool(tile.get_node("State/Error").visible).is_false()
	assert_int(client.queue.size()).is_equal(0)


func test_terminal_transport_failure_shows_error_and_notifies() -> void:
	await _make_fixture()
	var twm_path := temp_dir + "/tile.twm"
	var osm_path := temp_dir + "/tile.osm"
	tile.update_tile(twm_path, osm_path)
	var url: String = client.requested_urls[0]
	client._on_HTTPRequest_completed(RESULT_ERROR, 0, {}, "")
	client.fire_retry()
	client._on_HTTPRequest_completed(RESULT_ERROR, 0, {}, "")
	client.fire_retry()

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_ERROR, 0, {}, "")
	).is_push_error("HTTP request for " + url + " failed (result 1, response 0)")
	await get_tree().process_frame
	await get_tree().process_frame

	assert_int(client.requested_urls.size()).is_equal(3)
	assert_int(client.retry_delays.size()).is_equal(2)
	assert_int(client.queue.size()).is_equal(0)
	assert_bool(client.retry_pending).is_false()
	assert_int(probe.calls.size()).is_equal(1)
	assert_bool(probe.calls[0].tile == tile).is_true()
	assert_bool(probe.calls[0].cache_used).is_false()
	assert_bool(probe.calls[0].message.contains(url)).is_true()
	assert_bool(tile.last_error.contains(url)).is_true()
	assert_bool(tile.last_error_cache_used).is_false()
	assert_bool(tile.get_node("State/Error").visible).is_true()
	assert_bool(tile.get_node("State/Downloading").visible).is_false()
	assert_bool(tile.get_node("State/Error").text.contains("No usable cached data")).is_true()
	assert_bool(not FileAccess.file_exists(osm_path)).is_true()


func test_invalid_downloaded_xml_does_not_start_another_download() -> void:
	await _make_fixture()
	var twm_path := temp_dir + "/tile.twm"
	var osm_path := temp_dir + "/tile.osm"
	_write_file(osm_path, "<html><body>temporarily unavailable</body></html>")

	await assert_error(
		func(): tile.finish_download(twm_path, osm_path)
	).is_push_error("Incorrect OSM file " + osm_path)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_int(client.requested_urls.size()).is_equal(0)
	assert_int(client.queue.size()).is_equal(0)
	assert_int(probe.calls.size()).is_equal(1)
	assert_bool(probe.calls[0].cache_used).is_false()
	assert_bool(tile.last_error.contains("not valid OSM XML")).is_true()
	assert_bool(not FileAccess.file_exists(osm_path)).is_true()
	assert_bool(tile.get_node("State/Error").visible).is_true()


func test_valid_osm_cache_is_used_after_download_failure() -> void:
	await _make_fixture()
	var twm_path := temp_dir + "/tile.twm"
	var osm_path := temp_dir + "/tile.osm"
	_write_file(osm_path, OSM_FIXTURE)
	tile.handle_download_failure(twm_path, osm_path, "offline")

	assert_int(probe.calls.size()).is_equal(1)
	assert_bool(probe.calls[0].cache_used).is_true()
	assert_bool(tile.last_error_cache_used).is_true()
	assert_str(tile.last_error).is_equal("offline")
	var loaded: bool = await _wait_for_ground()
	assert_bool(loaded).is_true()
	assert_int(client.requested_urls.size()).is_equal(0)
	assert_int(tile.data.buildings.size()).is_equal(1)
	assert_bool(FileAccess.file_exists(twm_path)).is_true()
	assert_bool(tile.get_node("State/Error").visible).is_false()


func test_valid_twm_cache_is_used_after_download_failure() -> void:
	await _make_fixture()
	var twm_path := temp_dir + "/tile.twm"
	var osm_path := temp_dir + "/tile.osm"
	_write_file(osm_path, OSM_FIXTURE)
	assert_bool(OSM_SCRIPT.gen_twm(osm_path, twm_path, 32768, 32768)).is_true()
	DirAccess.remove_absolute(osm_path)
	tile.handle_download_failure(twm_path, osm_path, "offline")
	await get_tree().process_frame
	await get_tree().process_frame

	assert_int(probe.calls.size()).is_equal(1)
	assert_bool(probe.calls[0].cache_used).is_true()
	assert_int(client.requested_urls.size()).is_equal(0)
	assert_int(tile.data.buildings.size()).is_equal(1)
	assert_bool(tile.get_node("State/Error").visible).is_false()
	assert_bool(parent.ground_tile == tile).is_true()
