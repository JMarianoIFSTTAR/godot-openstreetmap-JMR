class_name TestOsmTraceability
extends GdUnitTestSuite

## Traceability: OSM-POINTS, OSM-AREAS, TWM-WRITE, TWM-LOAD.

const TILE_SCENE = preload("res://addons/openstreetmap/tile3d.tscn")
const AREA_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0002' lat='-0.0001'/>
  <node id='3' lon='0.0002' lat='-0.0002'/>
  <node id='4' lon='0.0001' lat='-0.0002'/>
  <way id='10'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='landuse' v='grass'/></way>
  <way id='11'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='natural' v='grassland'/></way>
  <way id='12'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='natural' v='water'/></way>
  <way id='13'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='waterway' v='river'/></way>
  <way id='14'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='water' v='lake'/></way>
  <way id='15'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='amenity' v='parking'/></way>
  <way id='16'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='leisure' v='stadium'/><tag k='surface' v='clay'/></way>
  <way id='17'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='leisure' v='pitch'/><tag k='surface' v='acrylic'/></way>
  <way id='18'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='leisure' v='sports_centre'/><tag k='surface' v='asphalt'/></way>
  <way id='19'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='leisure' v='sports_hall'/><tag k='surface' v='artificial_turf'/></way>
  <way id='20'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='leisure' v='pitch'/><tag k='surface' v='grass'/></way>
  <way id='21'><nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/><tag k='leisure' v='pitch'/></way>
</osm>
"""


class TileParent extends Node3D:
	var ground_calls := 0

	func generate_ground_texture(_tile):
		ground_calls += 1


func _point_fixture() -> String:
	var tags := [
		["natural", "tree"],
		["crossing", "traffic_signals"],
		["highway", "traffic_signals"],
		["amenity", "post_box"],
		["amenity", "fountain"],
		["amenity", "drinking_water"],
		["amenity", "bench"],
		["highway", "bus_stop"],
		["highway", "street_lamp"],
		["railway", "station"],
		["railway", "halt"],
		["railway", "tram_stop"],
		["power", "catenary_mast"],
	]
	var xml := "<osm>\n"
	for i in range(tags.size()):
		var tag: Array = tags[i]
		xml += "<node id='%d' lon='%.7f' lat='%.7f'><tag k='%s' v='%s'/></node>\n" % [
			i + 1,
			0.0001 + i * 0.00001,
			-0.0001 - i * 0.00001,
			tag[0],
			tag[1],
		]
	return xml + "</osm>\n"


func _convert_and_load(xml: String, stale_twm: bool = false) -> Dictionary:
	var temp_dir := create_temp_dir("osm_traceability")
	var osm_path := temp_dir + "/fixture.osm"
	var twm_path := temp_dir + "/fixture.twm"
	var input := FileAccess.open(osm_path, FileAccess.WRITE)
	assert_bool(input != null).is_true()
	if input == null:
		return {}
	input.store_string(xml)
	input.close()
	var converted: bool = osm.gen_twm(osm_path, twm_path, 32768, 32768)
	assert_bool(converted).is_true()
	if not converted:
		return {}
	if stale_twm:
		var stale := FileAccess.open(twm_path, FileAccess.WRITE)
		assert_bool(stale != null).is_true()
		if stale == null:
			return {}
		stale.store_16(0)
		stale.store_8(0)
		stale.close()

	var parent := TileParent.new()
	add_child(parent)
	var tile = TILE_SCENE.instantiate()
	parent.add_child(tile)
	tile.x = 32768
	tile.y = 32768
	tile.osm_x = 32768
	tile.osm_y = 32768
	tile.load_twm(twm_path, osm_path)
	await get_tree().process_frame
	await get_tree().process_frame
	var data: Dictionary = tile.data.duplicate(true)
	assert_int(parent.ground_calls).is_equal(1)
	parent.free()
	return data


func test_all_documented_point_features_are_converted_and_loaded() -> void:
	var data: Dictionary = await _convert_and_load(_point_fixture())
	var expected := {
		"trees": 1,
		"traffic_lights": 2,
		"postboxes": 1,
		"fountains": 2,
		"benches": 1,
		"bus_stops": 1,
		"street_lamps": 1,
		"railway_stations": 1,
		"railway_halts": 1,
		"railway_tram_stops": 1,
		"catenary_masts": 1,
	}
	for key in expected:
		assert_int(data[key].size()).is_equal(expected[key])


func test_all_documented_area_variants_and_sport_surfaces_are_loaded() -> void:
	var data: Dictionary = await _convert_and_load(AREA_FIXTURE)
	assert_int(data.grass.size()).is_equal(2)
	assert_int(data.water.size()).is_equal(3)
	assert_int(data.parking.size()).is_equal(1)
	assert_int(data.sport.size()).is_equal(6)
	var expected_surfaces := [
		osm.SURFACE_CLAY,
		osm.SURFACE_ACRYLIC,
		osm.SURFACE_ASPHALT,
		osm.SURFACE_ARTIFICIAL_TURF,
		osm.SURFACE_GRASS,
		0,
	]
	assert_int(data.sport_surface.size()).is_equal(expected_surfaces.size())
	for i in range(expected_surfaces.size()):
		assert_int(data.sport_surface[i]).is_equal(expected_surfaces[i])


## Traceability: TWM-LOAD.
func test_load_twm_rebuilds_stale_header() -> void:
	var data: Dictionary = await _convert_and_load(AREA_FIXTURE, true)
	assert_int(data.grass.size()).is_equal(2)
	assert_int(data.water.size()).is_equal(3)
	assert_int(data.sport.size()).is_equal(6)


## Traceability: OSM-CONVERT, TWM-WRITE, TWM-LOAD.
func test_explicit_underground_features_are_filtered_without_losing_surface_features() -> void:
	# layer alone is relative ordering, not proof of underground elevation.
	assert_bool(osm.is_underground_tags({"layer": "-1"})).is_false()
	assert_bool(osm.is_underground_tags({"level": "-1;0"})).is_false()
	assert_bool(osm.is_underground_tags({"level": "-2;-1"})).is_true()
	assert_bool(osm.is_underground_tags({"tunnel": "no"})).is_false()
	assert_bool(osm.is_underground_tags({"location": "overground;underground"})).is_false()
	var xml := """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'><tag k='natural' v='tree'/></node>
  <node id='2' lon='0.0002' lat='-0.0001'><tag k='natural' v='tree'/><tag k='location' v='underground'/></node>
  <node id='3' lon='0.0003' lat='-0.0001'><tag k='location' v='underground'/><tag k='natural' v='tree'/></node>
  <node id='4' lon='0.0004' lat='-0.0001'><tag k='natural' v='tree'/><tag k='layer' v='-1'/></node>
  <node id='5' lon='0.0005' lat='-0.0001'><tag k='natural' v='tree'/><tag k='level' v='-1;0'/></node>
  <node id='6' lon='0.0006' lat='-0.0001'><tag k='natural' v='tree'/><tag k='level' v='-1'/></node>
  <node id='7' lon='0.0007' lat='-0.0001'><tag k='natural' v='tree'/><tag k='location' v='basement'/></node>
  <node id='8' lon='0.0008' lat='-0.0001'><tag k='natural' v='tree'/><tag k='tunnel' v='no'/></node>
  <node id='100' lon='0.0001' lat='-0.0002'/>
  <node id='101' lon='0.0002' lat='-0.0002'/>
  <way id='200'><nd ref='100'/><nd ref='101'/><tag k='highway' v='residential'/></way>
  <way id='201'><nd ref='100'/><nd ref='101'/><tag k='highway' v='residential'/><tag k='tunnel' v='yes'/></way>
  <way id='202'><nd ref='100'/><nd ref='101'/><tag k='highway' v='residential'/><tag k='layer' v='-1'/></way>
  <way id='203'><nd ref='100'/><nd ref='101'/><tag k='highway' v='residential'/><tag k='level' v='-1;0'/></way>
  <way id='204'><nd ref='100'/><nd ref='101'/><tag k='highway' v='residential'/><tag k='level' v='-1'/></way>
  <way id='205'><nd ref='100'/><nd ref='101'/><tag k='highway' v='residential'/><tag k='tunnel' v='no'/></way>
  <way id='206'><nd ref='100'/><nd ref='101'/><tag k='waterway' v='stream'/><tag k='location' v='underground'/></way>
  <way id='207'><nd ref='100'/><nd ref='101'/><tag k='railway' v='rail'/><tag k='tunnel' v='yes'/></way>
  <way id='208'><nd ref='100'/><nd ref='101'/><tag k='railway' v='rail'/><tag k='location' v='basement'/></way>
  <way id='209'><nd ref='100'/><nd ref='101'/><tag k='railway' v='rail'/><tag k='level' v='-1;-2'/></way>
  <way id='210'><nd ref='100'/><nd ref='101'/><tag k='railway' v='rail'/><tag k='level' v='-1;0'/></way>
  <node id='300' lon='0.0001' lat='-0.0003'/>
  <node id='301' lon='0.0003' lat='-0.0003'/>
  <node id='302' lon='0.0003' lat='-0.0005'/>
  <node id='303' lon='0.0001' lat='-0.0005'/>
  <way id='300'><nd ref='300'/><nd ref='301'/><nd ref='302'/><nd ref='303'/><nd ref='300'/><tag k='building' v='yes'/><tag k='building:levels' v='2'/></way>
  <relation id='400'><member type='way' ref='300' role='outer'/><tag k='building' v='yes'/><tag k='location' v='underground'/></relation>
  <node id='310' lon='0.0004' lat='-0.0003'/>
  <node id='311' lon='0.0006' lat='-0.0003'/>
  <node id='312' lon='0.0006' lat='-0.0005'/>
  <node id='313' lon='0.0004' lat='-0.0005'/>
  <way id='310'><nd ref='310'/><nd ref='311'/><nd ref='312'/><nd ref='313'/><nd ref='310'/><tag k='building' v='yes'/><tag k='building:levels' v='2'/></way>
  <node id='320' lon='0.0007' lat='-0.0003'/>
  <node id='321' lon='0.0009' lat='-0.0003'/>
  <node id='322' lon='0.0009' lat='-0.0005'/>
  <node id='323' lon='0.0007' lat='-0.0005'/>
  <way id='320'><nd ref='320'/><nd ref='321'/><nd ref='322'/><nd ref='323'/><nd ref='320'/><tag k='building' v='yes'/><tag k='building:levels' v='2'/><tag k='level' v='-1'/></way>
</osm>
"""
	var data: Dictionary = await _convert_and_load(xml)
	assert_int(data.trees.size()).is_equal(4) # 1, 4, 5 and 8 remain.
	assert_int(data.roads.size()).is_equal(4) # 200, 202, 203 and 205 remain.
	assert_int(data.railways.size()).is_equal(1) # Mixed-level way 210 remains.
	assert_int(data.waterways.size()).is_equal(0)
	assert_int(data.buildings.size()).is_equal(1) # Only surface way 310 remains.
