class_name TestBackground
extends GdUnitTestSuite

## Integration tests for the worker/main-thread boundary used by tile loading.

const TILE_SCENE = preload("res://addons/openstreetmap/tile3d.tscn")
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
  <way id='11'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='highway' v='residential'/><tag k='lanes' v='2'/>
  </way>
  <way id='12'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='highway' v='cycleway'/>
  </way>
  <way id='13'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='highway' v='residential'/><tag k='cycleway' v='track'/>
  </way>
  <way id='14'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='highway' v='residential'/><tag k='cycleway' v='lane'/>
  </way>
  <way id='15'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/>
    <tag k='railway' v='platform'/>
  </way>
  <way id='16'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/>
    <tag k='waterway' v='stream'/>
  </way>
</osm>
"""


class ActionProbe extends RefCounted:
	var thread_id = -1

	func run() -> bool:
		thread_id = OS.get_thread_caller_id()
		return true


class TileParent extends Node3D:
	var reference_position = Vector2(32768, 32768)
	var ground_thread = -1
	var ground_tile = null

	func generate_ground_texture(tile):
		ground_thread = OS.get_thread_caller_id()
		ground_tile = tile


class TileChild extends Node:
	var update_thread = -1

	func update_data(data):
		update_thread = OS.get_thread_caller_id()


var _action_callback_done = false
var _action_callback_result = false
var _action_worker_thread = -1
var _action_callback_thread = -1


func _record_action_callback(result: bool, action: ActionProbe) -> void:
	_action_worker_thread = action.thread_id
	_action_callback_thread = OS.get_thread_caller_id()
	_action_callback_result = result
	_action_callback_done = true


func test_background_action_runs_off_main_thread_and_defers_callback() -> void:
	_action_callback_done = false
	_action_callback_result = false
	_action_worker_thread = -1
	_action_callback_thread = -1
	var main_thread = OS.get_thread_caller_id()
	var action = ActionProbe.new()
	background.run(Callable(action, "run"), Callable(self, "_record_action_callback").bind(action))

	for i in range(200):
		await get_tree().process_frame
		if _action_callback_done:
			break
	await get_tree().process_frame

	assert_bool(_action_callback_done).is_true()
	assert_bool(_action_callback_result).is_true()
	assert_bool(_action_worker_thread != main_thread).is_true()
	assert_bool(_action_callback_thread == main_thread).is_true()


func test_missing_twm_is_converted_and_loaded_on_main_thread() -> void:
	var main_thread = OS.get_thread_caller_id()
	var temp_dir = create_temp_dir("background_coverage")
	var osm_path = temp_dir + "/tile.osm"
	var twm_path = temp_dir + "/tile.twm"
	var input = FileAccess.open(osm_path, FileAccess.WRITE)
	assert_bool(input != null).is_true()
	if input == null:
		return
	input.store_string(OSM_FIXTURE)
	input.close()

	var parent = TileParent.new()
	add_child(parent)
	var tile = TILE_SCENE.instantiate()
	parent.add_child(tile)
	var child = TileChild.new()
	tile.add_child(child)
	tile.x = 32768
	tile.y = 32768
	tile.osm_x = 32768
	tile.osm_y = 32768
	tile.update_tile(twm_path, osm_path)

	for i in range(200):
		await get_tree().process_frame
		if parent.ground_thread != -1:
			break
	await get_tree().process_frame
	await get_tree().process_frame

	var ground_thread = parent.ground_thread
	var child_update_thread = child.update_thread
	var ground_tile_loaded = parent.ground_tile == tile
	var building_count = tile.data.buildings.size()
	var road_count = tile.data.roads.size()
	var platform_count = tile.data.platforms.size()
	var waterway_count = tile.data.waterways.size()
	var expected_road_types := [
		osm.ROAD_TYPE_NORMAL,
		osm.ROAD_TYPE_CYCLEWAY,
		osm.ROAD_TYPE_CYCLE_LANE,
		osm.ROAD_TYPE_CYCLE_LANE,
	]
	var actual_road_types: Array = []
	for road in tile.data.roads:
		actual_road_types.append(road.road_type)
	var twm_exists = FileAccess.file_exists(twm_path)
	parent.free()

	assert_bool(ground_thread == main_thread).is_true()
	assert_bool(child_update_thread == main_thread).is_true()
	assert_bool(ground_tile_loaded).is_true()
	assert_int(building_count).is_equal(1)
	assert_int(road_count).is_equal(4)
	assert_int(platform_count).is_equal(1)
	assert_int(waterway_count).is_equal(1)
	for i in range(expected_road_types.size()):
		assert_int(actual_road_types[i]).is_equal(expected_road_types[i])
	assert_bool(twm_exists).is_true()
