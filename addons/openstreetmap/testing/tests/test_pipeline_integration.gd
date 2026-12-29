class_name TestPipelineIntegration
extends GdUnitTestSuite

## Traceability: PIPELINE-E2E.

const RESULT_SUCCESS = 0
const TILE_SCENE = preload("res://addons/openstreetmap/tile3d.tscn")
const BUILDINGS_SCRIPT = preload("res://addons/openstreetmap/buildings.gd")
const ROADS_SCRIPT = preload("res://addons/openstreetmap/roads_poly.gd")
const OSM_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0002' lat='-0.0001'/>
  <node id='3' lon='0.0002' lat='-0.0002'/>
  <node id='4' lon='0.0001' lat='-0.0002'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/>
    <tag k='building' v='yes'/><tag k='building:levels' v='5'/>
  </way>
  <way id='11'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='highway' v='residential'/><tag k='lanes' v='2'/><tag k='lane_markings' v='yes'/><tag k='oneway' v='-1'/>
  </way>
</osm>
"""


class PipelineHTTP extends "res://addons/openstreetmap/global/http.gd":
	var payload := ""
	var requested_urls := []

	func _request(url: String) -> Error:
		requested_urls.append(url)
		var file := FileAccess.open(download_buffer_path, FileAccess.WRITE)
		if file == null:
			return ERR_CANT_OPEN
		file.store_string(payload)
		file.close()
		return OK


class TileParent extends Node3D:
	var reference_position := Vector2(32768, 32768)
	var ground_thread := -1
	var ground_tile = null

	func generate_ground_texture(tile):
		ground_thread = OS.get_thread_caller_id()
		ground_tile = tile


var client
var parent


func before_test() -> void:
	client = null
	parent = null


func after_test() -> void:
	if client != null and is_instance_valid(client):
		client.cancel()
		client.free()
	if parent != null and is_instance_valid(parent):
		parent.free()


func test_download_conversion_and_rendering_pipeline() -> void:
	var main_thread := OS.get_thread_caller_id()
	var temp_dir := create_temp_dir("pipeline_integration")
	var osm_path := temp_dir + "/tile.osm"
	var twm_path := temp_dir + "/tile.twm"

	parent = TileParent.new()
	add_child(parent)
	var tile = TILE_SCENE.instantiate()
	parent.add_child(tile)
	tile.x = 32768
	tile.y = 32768
	tile.osm_x = 32768
	tile.osm_y = 32768

	var building_renderer = BUILDINGS_SCRIPT.new()
	building_renderer.building_wall_material = StandardMaterial3D.new()
	building_renderer.building_roof_material = StandardMaterial3D.new()
	tile.add_child(building_renderer)
	var road_renderer = ROADS_SCRIPT.new()
	road_renderer.material = StandardMaterial3D.new()
	tile.add_child(road_renderer)

	client = PipelineHTTP.new()
	client.payload = OSM_FIXTURE
	client.download_buffer_path = temp_dir + "/buffer.bin"
	add_child(client)
	await get_tree().process_frame

	client.download("https://fake/tile", osm_path, tile, "finish_download", [twm_path, osm_path])
	assert_int(client.requested_urls.size()).is_equal(1)
	assert_str(client.requested_urls[0]).is_equal("https://fake/tile")
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.downloading).is_true()

	var headers := {"Content-Length": str(OSM_FIXTURE.to_utf8_buffer().size())}
	client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, headers, "")

	assert_bool(FileAccess.file_exists(osm_path)).is_true()
	assert_bool(not FileAccess.file_exists(client.download_buffer_path)).is_true()
	assert_int(client.queue.size()).is_equal(0)
	assert_bool(client.downloading).is_false()

	for i in range(200):
		await get_tree().process_frame
		if parent.ground_tile == tile and building_renderer.mesh != null and road_renderer.mesh != null:
			break
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(parent.ground_tile == tile).is_true()
	assert_int(parent.ground_thread).is_equal(main_thread)
	assert_bool(FileAccess.file_exists(twm_path)).is_true()
	var building_count = tile.data.get("buildings", []).size()
	var road_count = tile.data.get("roads", []).size()
	assert_int(building_count).is_equal(1)
	assert_int(road_count).is_equal(1)
	assert_bool(tile.data.roads[0].get("lane_markings", false)).is_true()
	assert_int(tile.data.roads[0].get("lane_count", 0)).is_equal(2)
	assert_int(tile.data.roads[0].get("oneway", 0)).is_equal(osm.ONEWAY_BACKWARD)

	var twm := FileAccess.open(twm_path, FileAccess.READ)
	assert_bool(twm != null).is_true()
	if twm != null:
		assert_int(twm.get_16()).is_equal(osm.TWM_ID)
		assert_int(twm.get_8()).is_equal(osm.TWM_VERSION)
		twm.close()

	var building_surface_count := -1
	var building_vertex_count := 0
	if building_renderer.mesh is ArrayMesh:
		building_surface_count = building_renderer.mesh.get_surface_count()
		if building_surface_count > 0:
			building_vertex_count = building_renderer.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	assert_int(building_surface_count).is_equal(2)
	assert_int(building_vertex_count).is_greater(0)

	var road_surface_count := -1
	var road_vertex_count := 0
	var marking_vertex_count := 0
	if road_renderer.mesh is ArrayMesh:
		road_surface_count = road_renderer.mesh.get_surface_count()
		if road_surface_count > 0:
			road_vertex_count = road_renderer.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
		if road_surface_count > 1:
			marking_vertex_count = road_renderer.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX].size()
	assert_int(road_surface_count).is_equal(2)
	assert_int(road_vertex_count).is_greater(0)
	assert_int(marking_vertex_count).is_greater(0)

	assert_bool(tile.get_node("State/Downloading").visible).is_false()
	assert_bool(tile.get_node("State/Converting").visible).is_false()
	assert_bool(tile.get_node("State/Loading").visible).is_false()
	assert_bool(tile.get_node("State/Waiting").visible).is_false()
