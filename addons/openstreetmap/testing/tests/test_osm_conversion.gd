extends GdUnitTestSuite

## Integration tests for osm.gen_twm() using temporary OSM XML fixtures.

const TILE_X = 32768
const TILE_Y = 32768

const BUILDING_FIXTURE = """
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
</osm>
"""

const MISSING_NODE_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <way id='10'>
    <nd ref='1'/><nd ref='999'/>
  </way>
</osm>
"""

const RELATION_BUILDING_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0004' lat='-0.0001'/>
  <node id='3' lon='0.0004' lat='-0.0004'/>
  <node id='4' lon='0.0001' lat='-0.0004'/>
  <node id='5' lon='0.0002' lat='-0.0002'/>
  <node id='6' lon='0.0003' lat='-0.0002'/>
  <node id='7' lon='0.0003' lat='-0.0003'/>
  <node id='8' lon='0.0002' lat='-0.0003'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/>
  </way>
  <way id='11'>
    <nd ref='5'/><nd ref='6'/><nd ref='7'/><nd ref='8'/><nd ref='5'/>
  </way>
  <relation id='20'>
    <member type='way' ref='10' role='outer'/>
    <member type='way' ref='11' role='inner'/>
    <tag k='building' v='yes'/>
    <tag k='building:levels' v='5'/>
  </relation>
</osm>
"""

const RAILWAY_FIXTURE = """
<osm>
  <node id='20' lon='0.0001' lat='-0.0001'/>
  <node id='21' lon='0.0002' lat='-0.0001'/>
  <node id='22' lon='0.0003' lat='-0.0001'/>
  <node id='50' lon='-0.0001' lat='-0.0001'/>
  <node id='51' lon='0.0001' lat='-0.0002'/>
  <node id='52' lon='0.0003' lat='-0.0001'/>
  <node id='60' lon='0.00015' lat='-0.00015'><tag k='railway' v='station'/></node>
  <node id='61' lon='0.00016' lat='-0.00016'><tag k='railway' v='halt'/></node>
  <node id='62' lon='0.00017' lat='-0.00017'><tag k='railway' v='tram_stop'/></node>
  <node id='63' lon='0.00018' lat='-0.00018'><tag k='power' v='catenary_mast'/></node>
  <node id='64' lon='0.0001805' lat='-0.00018'><tag k='power' v='catenary_mast'/></node>
  <node id='65' lon='0.0002' lat='-0.0002'><tag k='power' v='pole'/></node>
  <node id='66' lon='-0.0001' lat='-0.0001'><tag k='power' v='catenary_mast'/></node>
  <node id='70' lon='0.0001' lat='-0.0002'/>
  <node id='71' lon='0.0003' lat='-0.0002'/>
  <node id='72' lon='0.0003' lat='-0.0003'/>
  <node id='73' lon='0.0001' lat='-0.0003'/>
  <way id='30'>
    <nd ref='20'/><nd ref='21'/><nd ref='22'/>
    <tag k='railway' v='rail'/>
  </way>
  <way id='31'>
    <nd ref='20'/><nd ref='21'/>
    <tag k='railway' v='tram'/>
  </way>
  <way id='32'>
    <nd ref='20'/><nd ref='21'/>
    <tag k='highway' v='service'/><tag k='railway' v='light_rail'/>
  </way>
  <way id='33'>
    <nd ref='20'/><nd ref='21'/>
    <tag k='railway' v='subway'/><tag k='highway' v='service'/>
  </way>
  <way id='34'>
    <nd ref='50'/><nd ref='51'/><nd ref='52'/>
    <tag k='railway' v='narrow_gauge'/>
  </way>
  <way id='35'>
    <nd ref='20'/><nd ref='21'/>
    <tag k='highway' v='service'/>
  </way>
  <way id='40'>
    <nd ref='70'/><nd ref='71'/><nd ref='72'/><nd ref='73'/><nd ref='70'/>
    <tag k='railway' v='platform'/><tag k='public_transport' v='platform'/><tag k='area' v='yes'/>
  </way>
  <way id='41'>
    <nd ref='70'/><nd ref='71'/><nd ref='72'/><nd ref='73'/><nd ref='70'/>
    <tag k='highway' v='platform'/><tag k='public_transport' v='platform'/>
  </way>
  <way id='42'>
    <nd ref='70'/><nd ref='71'/>
    <tag k='railway' v='platform'/>
  </way>
  <way id='43'>
    <nd ref='70'/><nd ref='71'/><nd ref='72'/><nd ref='73'/><nd ref='70'/>
    <tag k='public_transport' v='platform'/><tag k='highway' v='platform'/>
  </way>
</osm>
"""


func _write_fixture(name: String, content: String) -> String:
	var path = create_temp_dir("osm_conversion") + "/" + name
	var file = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file != null).is_true()
	if file == null:
		return path
	file.store_string(content)
	file.close()
	return path


func _convert(input_path: String, output_path: String):
	return osm.gen_twm(input_path, output_path, TILE_X, TILE_Y)


func _skip_points(file: FileAccess) -> void:
	var count := file.get_16()
	for i in range(count):
		file.get_float()
		file.get_float()


func _skip_rings(file: FileAccess) -> void:
	var count := file.get_16()
	for i in range(count):
		_skip_points(file)


## Skips all sections preceding the appended waterways section and returns
## the number of polygon water records encountered along the way.
func _skip_to_waterways(file: FileAccess) -> int:
	var building_count := file.get_16()
	for i in range(building_count):
		file.get_8()
		_skip_points(file)
		var hole_count := file.get_8()
		for h in range(hole_count):
			_skip_points(file)
	_skip_rings(file) # grassland
	var water_count := file.get_16()
	for i in range(water_count):
		_skip_points(file)
	_skip_rings(file) # parking
	var sport_count := file.get_16()
	for i in range(sport_count):
		file.get_8()
		_skip_points(file)
	var road_count := file.get_16()
	for i in range(road_count):
		for b in range(6):
			file.get_8()
		_skip_points(file)
	var railway_count := file.get_16()
	for i in range(railway_count):
		file.get_8()
		_skip_points(file)
	_skip_rings(file) # platforms
	for i in range(11): # railway infrastructure and general point lists
		_skip_points(file)
	return water_count


func test_gen_twm_converts_building_fixture() -> void:
	var input = _write_fixture("building.osm", BUILDING_FIXTURE)
	var output = input.get_base_dir() + "/building.twm"
	assert_bool(_convert(input, output)).is_true()
	assert_bool(FileAccess.file_exists(output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	assert_int(file.get_16()).is_equal(osm.TWM_ID)
	assert_int(file.get_8()).is_equal(osm.TWM_VERSION)
	assert_int(file.get_16()).is_equal(1)
	file.close()


func test_gen_twm_skips_missing_node_references() -> void:
	var input = _write_fixture("missing-node.osm", MISSING_NODE_FIXTURE)
	var output = input.get_base_dir() + "/missing-node.twm"
	assert_bool(_convert(input, output)).is_true()
	assert_bool(FileAccess.file_exists(output)).is_true()


func test_gen_twm_missing_input_reports_error() -> void:
	var input = create_temp_dir("osm_conversion") + "/does-not-exist.osm"
	var output = input.get_base_dir() + "/does-not-exist.twm"
	await assert_error(
		func(): _convert(input, output)
	).is_push_error("Cannot open OSM file " + input)
	assert_bool(not FileAccess.file_exists(output)).is_true()


func test_gen_twm_separates_railways_and_handles_combined_tags_and_tile_edges() -> void:
	var input = _write_fixture("railways.osm", RAILWAY_FIXTURE)
	var output = input.get_base_dir() + "/railways.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()

	var building_count := file.get_16()
	for i in range(building_count):
		file.get_8()
		var point_count := file.get_16()
		for j in range(point_count):
			file.get_float()
			file.get_float()
		var hole_count := file.get_8()
		for h in range(hole_count):
			var hole_point_count := file.get_16()
			for j in range(hole_point_count):
				file.get_float()
				file.get_float()
	for area in range(3):
		var count := file.get_16()
		for i in range(count):
			var point_count := file.get_16()
			for j in range(point_count):
				file.get_float()
				file.get_float()
	var sport_count := file.get_16()
	for i in range(sport_count):
		file.get_8()
		var point_count := file.get_16()
		for j in range(point_count):
			file.get_float()
			file.get_float()

	assert_int(file.get_16()).is_equal(1)
	assert_int(file.get_8()).is_equal(1) # lanes default
	assert_int(file.get_8()).is_equal(0) # not a parking aisle
	assert_int(file.get_8()).is_equal(osm.ROAD_TYPE_NORMAL)
	assert_int(file.get_8()).is_equal(osm.ROAD_CLASS_MINOR) # highway=service
	assert_int(file.get_8()).is_equal(0) # no lane markings
	assert_int(file.get_8()).is_equal(0) # double-sens
	var road_point_count := file.get_16()
	for j in range(road_point_count):
		file.get_float()
		file.get_float()
	var railway_count := file.get_16()
	assert_int(railway_count).is_equal(5)
	var classes := []
	var boundary_points := PackedVector2Array()
	for i in range(railway_count):
		classes.append(file.get_8())
		var point_count := file.get_16()
		var line := PackedVector2Array()
		for j in range(point_count):
			line.append(Vector2(file.get_float(), file.get_float()))
		if i == 4:
			boundary_points = line
	assert_int(classes[0]).is_equal(osm.RAILWAY_RAIL)
	assert_int(classes[1]).is_equal(osm.RAILWAY_TRAM)
	assert_int(classes[2]).is_equal(osm.RAILWAY_LIGHT_RAIL)
	assert_int(classes[3]).is_equal(osm.RAILWAY_SUBWAY)
	assert_int(classes[4]).is_equal(osm.RAILWAY_NARROW_GAUGE)
	assert_bool(boundary_points.size() >= 3).is_true()
	if boundary_points.size() >= 3:
		assert_bool(boundary_points[0].x < 0.0).is_true()
		assert_bool(boundary_points[0].x < boundary_points[1].x).is_true()
		assert_bool(boundary_points[1].x < boundary_points[2].x).is_true()

	var platform_count := file.get_16()
	assert_int(platform_count).is_equal(3)
	for i in range(platform_count):
		var platform_point_count := file.get_16()
		assert_int(platform_point_count).is_equal(4)
		for j in range(platform_point_count):
			file.get_float()
			file.get_float()

	assert_int(file.get_16()).is_equal(1)
	file.get_float()
	file.get_float()
	assert_int(file.get_16()).is_equal(1)
	file.get_float()
	file.get_float()
	assert_int(file.get_16()).is_equal(1)
	file.get_float()
	file.get_float()

	# Nearby catenary masts are deduplicated; power=pole and off-tile nodes are ignored.
	assert_int(file.get_16()).is_equal(1)
	var mast_x := file.get_float()
	var mast_y := file.get_float()
	assert_bool(mast_x > 0.0).is_true()
	assert_bool(mast_y > 0.0).is_true()
	assert_int(file.get_16()).is_equal(0) # trees
	file.close()


func test_gen_twm_relation_building_keeps_inner_ring_as_hole() -> void:
	var input = _write_fixture("relation-building.osm", RELATION_BUILDING_FIXTURE)
	var output = input.get_base_dir() + "/relation-building.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	assert_int(file.get_16()).is_equal(osm.TWM_ID)
	assert_int(file.get_8()).is_equal(osm.TWM_VERSION)
	assert_int(file.get_16()).is_equal(1)
	assert_int(file.get_8()).is_equal(5)
	var outer_count := file.get_16()
	assert_int(outer_count).is_equal(4)
	for j in range(outer_count):
		file.get_float()
		file.get_float()
	assert_int(file.get_8()).is_equal(1)
	var hole_point_count := file.get_16()
	assert_int(hole_point_count).is_equal(4)
	for j in range(hole_point_count):
		file.get_float()
		file.get_float()
	# The grass section follows the building records and is empty here.
	assert_int(file.get_16()).is_equal(0)
	file.close()


func test_gen_twm_plain_way_building_has_no_holes() -> void:
	var input = _write_fixture("building.osm", BUILDING_FIXTURE)
	var output = input.get_base_dir() + "/building.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()
	assert_int(file.get_16()).is_equal(1)
	file.get_8()
	var point_count := file.get_16()
	for j in range(point_count):
		file.get_float()
		file.get_float()
	assert_int(file.get_8()).is_equal(0)
	file.close()


const SPLIT_RING_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0004' lat='-0.0001'/>
  <node id='3' lon='0.0004' lat='-0.0004'/>
  <node id='4' lon='0.0001' lat='-0.0004'/>
  <node id='5' lon='0.0002' lat='-0.0002'/>
  <node id='6' lon='0.0003' lat='-0.0002'/>
  <node id='7' lon='0.0003' lat='-0.0003'/>
  <node id='8' lon='0.0002' lat='-0.0003'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/>
  </way>
  <way id='12'>
    <nd ref='3'/><nd ref='4'/><nd ref='1'/>
  </way>
  <way id='11'>
    <nd ref='5'/><nd ref='6'/><nd ref='7'/>
  </way>
  <way id='13'>
    <nd ref='7'/><nd ref='8'/><nd ref='5'/>
  </way>
  <relation id='20'>
    <member type='way' ref='10' role='outer'/>
    <member type='way' ref='12' role='outer'/>
    <member type='way' ref='11' role='inner'/>
    <member type='way' ref='13' role='inner'/>
    <tag k='building' v='yes'/>
    <tag k='building:levels' v='5'/>
  </relation>
</osm>
"""


func test_gen_twm_split_rings_are_assembled_into_one_building_with_hole() -> void:
	var input = _write_fixture("split-rings.osm", SPLIT_RING_FIXTURE)
	var output = input.get_base_dir() + "/split-rings.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()
	assert_int(file.get_16()).is_equal(1)
	assert_int(file.get_8()).is_equal(5)
	var outer_count := file.get_16()
	assert_int(outer_count).is_equal(4)
	for j in range(outer_count):
		file.get_float()
		file.get_float()
	assert_int(file.get_8()).is_equal(1)
	var hole_point_count := file.get_16()
	assert_int(hole_point_count).is_equal(4)
	for j in range(hole_point_count):
		file.get_float()
		file.get_float()
	assert_int(file.get_16()).is_equal(0)
	file.close()


const TAGGED_MEMBER_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0004' lat='-0.0001'/>
  <node id='3' lon='0.0004' lat='-0.0004'/>
  <node id='4' lon='0.0001' lat='-0.0004'/>
  <node id='5' lon='0.0002' lat='-0.0002'/>
  <node id='6' lon='0.0003' lat='-0.0002'/>
  <node id='7' lon='0.0003' lat='-0.0003'/>
  <node id='8' lon='0.00021' lat='-0.00021'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/><nd ref='4'/><nd ref='1'/>
  </way>
  <way id='11'>
    <nd ref='5'/><nd ref='6'/><nd ref='7'/><nd ref='8'/><nd ref='5'/>
    <tag k='building' v='yes'/>
  </way>
  <relation id='20'>
    <member type='way' ref='10' role='outer'/>
    <member type='way' ref='11' role='inner'/>
    <tag k='building' v='yes'/>
    <tag k='building:levels' v='5'/>
  </relation>
</osm>
"""


func test_gen_twm_tagged_member_way_keeps_relation_hole_and_is_not_duplicated() -> void:
	var input = _write_fixture("tagged-member.osm", TAGGED_MEMBER_FIXTURE)
	var output = input.get_base_dir() + "/tagged-member.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()
	# Only the relation building: the tagged member way must not produce
	# a standalone solid building filling the courtyard.
	assert_int(file.get_16()).is_equal(1)
	assert_int(file.get_8()).is_equal(5)
	var outer_count := file.get_16()
	assert_int(outer_count).is_equal(4)
	for j in range(outer_count):
		file.get_float()
		file.get_float()
	assert_int(file.get_8()).is_equal(1)
	var hole_point_count := file.get_16()
	assert_int(hole_point_count).is_equal(4)
	for j in range(hole_point_count):
		file.get_float()
		file.get_float()
	assert_int(file.get_16()).is_equal(0)
	file.close()


## Straight road crossing the whole tile at a constant latitude. The middle
## vertex lies inside the tile but collinear simplification removes it, so
## every kept vertex is outside: the road must still be converted because
## its polyline crosses the tile.
const CROSSING_ROAD_FIXTURE = """
<osm>
  <node id='1' lon='-0.002' lat='-0.0001'/>
  <node id='2' lon='0.0016' lat='-0.0001'/>
  <node id='3' lon='0.0065' lat='-0.0001'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/>
    <tag k='highway' v='residential'/>
  </way>
</osm>
"""


func test_gen_twm_keeps_road_crossing_tile_without_vertex_inside() -> void:
	var input = _write_fixture("crossing-road.osm", CROSSING_ROAD_FIXTURE)
	var output = input.get_base_dir() + "/crossing-road.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()
	# No building, grassland, water, parking or sport record in this fixture.
	for i in range(5):
		assert_int(file.get_16()).is_equal(0)
	assert_int(file.get_16()).is_equal(1)
	file.get_8()
	file.get_8()
	file.get_8()
	assert_int(file.get_8()).is_equal(osm.ROAD_CLASS_NORMAL) # highway=residential
	file.get_8() # lane markings flag
	file.get_8() # oneway flag
	# Collinear simplification keeps only the two endpoints, both outside.
	var point_count := file.get_16()
	assert_int(point_count).is_equal(2)
	var first := Vector2(file.get_float(), file.get_float())
	var last := Vector2(file.get_float(), file.get_float())
	assert_bool(first.x < 0.0).is_true()
	assert_bool(last.x > osm.TILE_SIZE).is_true()
	file.close()


## Road whose polyline stays entirely west of the tile: must stay dropped.
const OUTSIDE_ROAD_FIXTURE = """
<osm>
  <node id='1' lon='-0.002' lat='-0.0001'/>
  <node id='2' lon='-0.001' lat='-0.0001'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='highway' v='residential'/>
  </way>
</osm>
"""


func test_gen_twm_drops_road_fully_outside_tile() -> void:
	var input = _write_fixture("outside-road.osm", OUTSIDE_ROAD_FIXTURE)
	var output = input.get_base_dir() + "/outside-road.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()
	for i in range(5):
		assert_int(file.get_16()).is_equal(0)
	assert_int(file.get_16()).is_equal(0)
	file.close()


## A tree node whose absolute fractional tile coordinate is not representable
## in float32: the converted position must match the double-precision
## projection instead of the quantized one (off by ~0.6 m with the old code).
const PRECISION_FIXTURE = """
<osm>
  <node id='1' lon='0.0001234' lat='-0.0001234'><tag k='natural' v='tree'/></node>
</osm>
"""


func test_gen_twm_node_positions_are_not_quantized() -> void:
	var input = _write_fixture("precision.osm", PRECISION_FIXTURE)
	var output = input.get_base_dir() + "/precision.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()
	# 12 empty sections precede the trees section: buildings, grassland,
	# water, parking, sport, roads, railways, platforms, stations, halts,
	# tram stops, catenary masts.
	for i in range(12):
		assert_int(file.get_16()).is_equal(0)
	assert_int(file.get_16()).is_equal(1)
	var tree_x := file.get_float()
	var tree_y := file.get_float()
	file.close()
	var fx: Variant = 65536.0 * (0.0001234 / 360.0 + 0.5)
	var a: Variant = -0.0001234 * PI / 180.0
	var fy: Variant = 65536.0 * (1 - (log(tan(a) + 1.0/cos(a)) / PI)) * 0.5
	var expected_x: Variant = (fx - TILE_X) * osm.TILE_SIZE
	var expected_y: Variant = (fy - TILE_Y) * osm.TILE_SIZE
	assert_float(tree_x).is_equal_approx(expected_x, 0.01)
	assert_float(tree_y).is_equal_approx(expected_y, 0.01)


## One road per highway class, all fully inside the tile, in document order.
const ROAD_CLASS_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0002' lat='-0.0001'/>
  <node id='3' lon='0.0003' lat='-0.0001'/>
  <node id='4' lon='0.0004' lat='-0.0001'/>
  <node id='5' lon='0.0005' lat='-0.0001'/>
  <node id='6' lon='0.0006' lat='-0.0001'/>
  <node id='7' lon='0.0007' lat='-0.0001'/>
  <node id='8' lon='0.0008' lat='-0.0001'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='highway' v='motorway'/>
  </way>
  <way id='11'>
    <nd ref='3'/><nd ref='4'/>
    <tag k='highway' v='primary'/>
  </way>
  <way id='12'>
    <nd ref='5'/><nd ref='6'/>
    <tag k='highway' v='residential'/>
  </way>
  <way id='13'>
    <nd ref='7'/><nd ref='8'/>
    <tag k='highway' v='service'/>
  </way>
</osm>
"""


func test_gen_twm_stores_road_class_per_highway_value() -> void:
	var input = _write_fixture("road-classes.osm", ROAD_CLASS_FIXTURE)
	var output = input.get_base_dir() + "/road-classes.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()
	# No building, grassland, water, parking or sport record in this fixture.
	for i in range(5):
		assert_int(file.get_16()).is_equal(0)
	assert_int(file.get_16()).is_equal(4)
	var expected := [
		osm.ROAD_CLASS_MAJOR,
		osm.ROAD_CLASS_PRIMARY,
		osm.ROAD_CLASS_NORMAL,
		osm.ROAD_CLASS_MINOR,
	]
	for i in range(4):
		file.get_8() # lanes
		file.get_8() # parking aisle flag
		file.get_8() # road type
		assert_int(file.get_8()).is_equal(expected[i])
		file.get_8() # lane markings flag
		file.get_8() # oneway flag
		var point_count := file.get_16()
		for j in range(point_count):
			file.get_float()
			file.get_float()
	file.close()


const LANE_MARKINGS_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0002' lat='-0.0001'/>
  <node id='3' lon='0.0003' lat='-0.0001'/>
  <node id='4' lon='0.0004' lat='-0.0001'/>
  <node id='5' lon='0.0005' lat='-0.0001'/>
  <node id='6' lon='0.0006' lat='-0.0001'/>
  <node id='7' lon='0.0007' lat='-0.0001'/>
  <node id='8' lon='0.0008' lat='-0.0001'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='highway' v='residential'/><tag k='lanes' v='2'/><tag k='lane_markings' v='yes'/><tag k='oneway' v='yes'/>
  </way>
  <way id='11'>
    <nd ref='3'/><nd ref='4'/>
    <tag k='highway' v='residential'/><tag k='lanes' v='2'/><tag k='lane_markings' v='no'/><tag k='oneway' v='no'/>
  </way>
  <way id='12'>
    <nd ref='5'/><nd ref='6'/>
    <tag k='highway' v='residential'/><tag k='lanes' v='2'/><tag k='oneway' v='-1'/>
  </way>
  <way id='13'>
    <nd ref='7'/><nd ref='8'/>
    <tag k='highway' v='residential'/><tag k='lanes' v='1'/><tag k='lane_markings' v='yes'/>
  </way>
</osm>
"""


func test_gen_twm_stores_lane_markings_and_oneway_flags() -> void:
	var input = _write_fixture("lane-markings.osm", LANE_MARKINGS_FIXTURE)
	var output = input.get_base_dir() + "/lane-markings.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.get_16()
	file.get_8()
	for i in range(5):
		assert_int(file.get_16()).is_equal(0)
	assert_int(file.get_16()).is_equal(4)
	var expected_lanes := [2, 2, 2, 1]
	var expected_markings := [1, 0, 0, 1]
	var expected_oneway := [1, 0, 2, 0]
	for i in range(4):
		assert_int(file.get_8()).is_equal(expected_lanes[i])
		file.get_8() # parking aisle flag
		file.get_8() # road type
		file.get_8() # road class
		assert_int(file.get_8()).is_equal(expected_markings[i])
		assert_int(file.get_8()).is_equal(expected_oneway[i])
		var point_count := file.get_16()
		assert_int(point_count).is_equal(2)
		for j in range(point_count):
			file.get_float()
			file.get_float()
	file.close()


const INCOMPLETE_WAYS_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <way id='10'><nd ref='999'/><tag k='building' v='yes'/></way>
  <way id='11'><nd ref='999'/><tag k='natural' v='grassland'/></way>
  <way id='12'><nd ref='999'/><tag k='natural' v='water'/></way>
  <way id='13'><nd ref='999'/><tag k='amenity' v='parking'/></way>
  <way id='14'><nd ref='999'/><tag k='leisure' v='pitch'/></way>
  <way id='15'><nd ref='999'/><tag k='highway' v='residential'/></way>
  <way id='16'><nd ref='999'/><tag k='railway' v='rail'/></way>
  <way id='17'><nd ref='999'/><tag k='railway' v='platform'/></way>
  <way id='18'><nd ref='999'/></way>
  <way id='19'><nd ref='1'/><tag k='highway' v='residential'/></way>
  <way id='20'><nd ref='1'/><nd ref='1'/><tag k='natural' v='water'/></way>
  <relation id='30'>
    <member type='way' ref='18' role='outer'/>
    <tag k='building' v='yes'/>
    <tag k='building:levels' v='3'/>
  </relation>
</osm>
"""


func test_gen_twm_skips_ways_with_insufficient_geometry() -> void:
	var input = _write_fixture("incomplete-ways.osm", INCOMPLETE_WAYS_FIXTURE)
	var output = input.get_base_dir() + "/incomplete-ways.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	assert_int(file.get_16()).is_equal(osm.TWM_ID)
	assert_int(file.get_8()).is_equal(osm.TWM_VERSION)
	for i in range(20):
		assert_int(file.get_16()).is_equal(0)
	assert_int(file.get_position()).is_equal(file.get_length())
	file.close()


const WATERWAY_FIXTURE = """
<osm>
  <node id='1' lon='0.0001' lat='-0.0001'/>
  <node id='2' lon='0.0002' lat='-0.00015'/>
  <node id='3' lon='0.0003' lat='-0.0001'/>
  <node id='4' lon='0.0001' lat='-0.0002'/>
  <node id='5' lon='0.0003' lat='-0.0002'/>
  <node id='6' lon='0.0002' lat='-0.0003'/>
  <way id='10'>
    <nd ref='1'/><nd ref='2'/><nd ref='3'/>
    <tag k='waterway' v='stream'/>
  </way>
  <way id='11'>
    <nd ref='4'/><nd ref='5'/><nd ref='6'/><nd ref='4'/>
    <tag k='waterway' v='river'/>
  </way>
  <way id='12'>
    <nd ref='1'/><nd ref='2'/>
    <tag k='natural' v='water'/>
  </way>
</osm>
"""


func test_gen_twm_converts_open_waterways_and_preserves_closed_water() -> void:
	var input = _write_fixture("waterways.osm", WATERWAY_FIXTURE)
	var output = input.get_base_dir() + "/waterways.twm"
	assert_bool(_convert(input, output)).is_true()

	var file = FileAccess.open(output, FileAccess.READ)
	assert_bool(file != null).is_true()
	if file == null:
		return
	assert_int(file.get_16()).is_equal(osm.TWM_ID)
	assert_int(file.get_8()).is_equal(osm.TWM_VERSION)
	var water_count := _skip_to_waterways(file)
	assert_int(water_count).is_equal(1) # The closed river remains a polygon.
	assert_int(file.get_16()).is_equal(1) # One open waterway; open natural=water is skipped.
	var point_count := file.get_16()
	assert_int(point_count).is_equal(3)
	var line := PackedVector2Array()
	for i in range(point_count):
		line.append(Vector2(file.get_float(), file.get_float()))
	assert_bool(line[0].x < line[1].x).is_true()
	assert_bool(line[1].x < line[2].x).is_true()
	assert_int(file.get_position()).is_equal(file.get_length())
	file.close()
