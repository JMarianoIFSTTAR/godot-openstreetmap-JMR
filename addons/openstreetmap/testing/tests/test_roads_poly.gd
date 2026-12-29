extends GdUnitTestSuite

## Headless geometry tests for roads_poly.gd.

const ROADS_SCRIPT = preload("res://addons/openstreetmap/roads_poly.gd")


func test_closed_ring_detection_distinguishes_open_and_closed_lines() -> void:
	var roads = ROADS_SCRIPT.new()
	var open = PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2)])
	var closed = open.duplicate()
	closed.append(open[0])
	assert_bool(roads.is_closed_ring(open)).is_false()
	assert_bool(roads.is_closed_ring(closed)).is_true()
	roads.free()


func test_smooth_closed_ring_subdivides_and_closes() -> void:
	var roads = ROADS_SCRIPT.new()
	var ring = PackedVector2Array([
		Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2), Vector2(0, 0),
	])
	var smoothed = roads.smooth_closed_ring(ring)
	assert_int(smoothed.size()).is_equal(13)
	assert_vector(smoothed[0]).is_equal(smoothed[smoothed.size() - 1])
	roads.free()


func test_append_ribbon_builds_flat_strip_with_up_normals() -> void:
	var roads = ROADS_SCRIPT.new()
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	roads.append_ribbon(
		vertices, normals,
		PackedVector2Array([Vector2(0, 0), Vector2(10, 0)]),
		2.0, 1.0,
	)
	assert_int(vertices.size()).is_equal(6)
	assert_int(normals.size()).is_equal(6)
	for vertex in vertices:
		assert_float(vertex.y).is_equal_approx(1.0, 1e-6)
	for normal in normals:
		assert_vector(normal).is_equal(Vector3(0, 1, 0))

	var mesh = ArrayMesh.new()
	var material = StandardMaterial3D.new()
	roads.add_ribbon_surface(mesh, vertices, normals, material)
	assert_int(mesh.get_surface_count()).is_equal(1)
	assert_bool(mesh.surface_get_material(0) == material).is_true()
	roads.free()


func test_cycleway_ribbon_is_one_quarter_of_regular_road_width() -> void:
	var roads = ROADS_SCRIPT.new()
	add_child(roads)
	roads.material = StandardMaterial3D.new()
	roads.cycleway_material = StandardMaterial3D.new()
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	roads.update_data({
		"roads": [
			{"width": 1.0, "points": line, "road_type": osm.ROAD_TYPE_NORMAL},
			{"width": 1.0, "points": line, "road_type": osm.ROAD_TYPE_CYCLEWAY},
		],
	})
	await get_tree().process_frame

	var mesh: ArrayMesh = roads.mesh
	assert_int(mesh.get_surface_count()).is_equal(2)
	var road_vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var cycleway_vertices: PackedVector3Array = mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var road_width := _z_width(road_vertices)
	var cycleway_width := _z_width(cycleway_vertices)
	assert_float(cycleway_width / road_width).is_equal_approx(0.25, 1e-6)
	roads.free()


func test_offset_polyline_places_lane_beside_road() -> void:
	var roads = ROADS_SCRIPT.new()
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var offset: PackedVector2Array = roads.offset_polyline(line, 3.0)
	assert_float(offset[0].x).is_equal_approx(0.0, 1e-6)
	assert_float(offset[0].y).is_equal_approx(3.0, 1e-6)
	assert_float(offset[1].x).is_equal_approx(10.0, 1e-6)
	assert_float(offset[1].y).is_equal_approx(3.0, 1e-6)
	roads.free()


func test_tagged_cycle_lanes_draw_on_both_road_edges() -> void:
	var roads = ROADS_SCRIPT.new()
	add_child(roads)
	roads.material = StandardMaterial3D.new()
	roads.cycleway_material = StandardMaterial3D.new()
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	roads.update_data({
		"roads": [
			{"width": 1.0, "points": line, "road_type": osm.ROAD_TYPE_CYCLE_LANE},
		],
	})
	await get_tree().process_frame

	var mesh: ArrayMesh = roads.mesh
	assert_int(mesh.get_surface_count()).is_equal(2)
	var cycleway_vertices: PackedVector3Array = mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	assert_int(cycleway_vertices.size()).is_equal(12)
	var z_bounds := _z_bounds(cycleway_vertices)
	assert_float(z_bounds.x).is_equal_approx(-1.5, 1e-6)
	assert_float(z_bounds.y).is_equal_approx(1.5, 1e-6)
	roads.free()


func test_lane_markings_are_dashed_and_require_multi_lane_opt_in() -> void:
	var roads = ROADS_SCRIPT.new()
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	roads.append_dashed_center_line(
		vertices, normals,
		PackedVector2Array([Vector2(0, 0), Vector2(10, 0)]), 0.125,
	)
	assert_int(vertices.size()).is_equal(12)
	assert_int(normals.size()).is_equal(12)
	for vertex in vertices:
		assert_float(vertex.y).is_equal_approx(0.125, 1e-6)
		assert_bool(vertex.x <= 4.000001 or vertex.x >= 7.999999).is_true()
	for normal in normals:
		assert_vector(normal).is_equal(Vector3(0, 1, 0))
	var bounds := _z_bounds(vertices)
	assert_float(bounds.x).is_equal_approx(-2.0, 1e-6)
	assert_float(bounds.y).is_equal_approx(2.0, 1e-6)

	add_child(roads)
	roads.material = StandardMaterial3D.new()
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var cases := [
		{"road": {"lane_count": 2, "lane_markings": true}, "render": true, "expected": 2},
		{"road": {"lane_count": 2, "lane_markings": false}, "render": true, "expected": 1},
		{"road": {"lane_count": 2}, "render": true, "expected": 1},
		{"road": {"lane_count": 1, "lane_markings": true}, "render": true, "expected": 1},
		{"road": {"lane_count": 2, "lane_markings": true}, "render": false, "expected": 1},
	]
	for case in cases:
		var road: Dictionary = case["road"].duplicate()
		road["width"] = 1.0
		road["points"] = line
		road["road_type"] = osm.ROAD_TYPE_NORMAL
		roads.render_lane_markings = case["render"]
		roads.update_data({"roads": [road]})
		await get_tree().process_frame
		assert_int(roads.mesh.get_surface_count()).is_equal(case["expected"])
		if case["expected"] == 2:
			var marking_vertices: PackedVector3Array = roads.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
			assert_int(marking_vertices.size()).is_greater(0)
			var marking_material := roads.mesh.surface_get_material(1) as StandardMaterial3D
			assert_bool(marking_material != null).is_true()
			if marking_material != null:
				assert_float(marking_material.albedo_color.r).is_equal_approx(0.95, 1e-6)
				assert_float(marking_material.albedo_color.g).is_equal_approx(0.95, 1e-6)
				assert_float(marking_material.albedo_color.b).is_equal_approx(0.95, 1e-6)
				assert_int(marking_material.shading_mode).is_equal(BaseMaterial3D.SHADING_MODE_UNSHADED)
				assert_int(marking_material.cull_mode).is_equal(BaseMaterial3D.CULL_DISABLED)
	roads.free()


func _z_width(vertices: PackedVector3Array) -> float:
	var bounds := _z_bounds(vertices)
	return bounds.y - bounds.x


func _z_bounds(vertices: PackedVector3Array) -> Vector2:
	var min_z := INF
	var max_z := -INF
	for vertex in vertices:
		min_z = minf(min_z, vertex.z)
		max_z = maxf(max_z, vertex.z)
	return Vector2(min_z, max_z)


func test_road_class_scales_regular_road_width() -> void:
	var roads = ROADS_SCRIPT.new()
	add_child(roads)
	roads.material = StandardMaterial3D.new()
	roads.major_road_material = StandardMaterial3D.new()
	roads.primary_road_material = StandardMaterial3D.new()
	roads.minor_road_material = StandardMaterial3D.new()
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var widths := {}
	for entry in [[osm.ROAD_CLASS_NORMAL, "normal"], [osm.ROAD_CLASS_MINOR, "minor"],
			[osm.ROAD_CLASS_MAJOR, "major"], [osm.ROAD_CLASS_PRIMARY, "primary"]]:
		roads.update_data({"roads": [{
			"width": 1.0, "points": line,
			"road_type": osm.ROAD_TYPE_NORMAL, "road_class": entry[0],
		}]})
		await get_tree().process_frame
		var vertices: PackedVector3Array = roads.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		widths[entry[1]] = _z_width(vertices)
		var expected_material: Material = roads.material
		match entry[0]:
			osm.ROAD_CLASS_MAJOR:
				expected_material = roads.major_road_material
			osm.ROAD_CLASS_PRIMARY:
				expected_material = roads.primary_road_material
			osm.ROAD_CLASS_MINOR:
				expected_material = roads.minor_road_material
		assert_bool(roads.mesh.surface_get_material(0) == expected_material).is_true()
	assert_float(widths["minor"] / widths["normal"]).is_equal_approx(0.5, 1e-6)
	assert_float(widths["major"] / widths["normal"]).is_equal_approx(1.5, 1e-6)
	assert_float(widths["primary"] / widths["normal"]).is_equal_approx(1.25, 1e-6)

	var mixed_roads := [
		{
			"width": 1.0, "points": line, "road_type": osm.ROAD_TYPE_NORMAL,
			"road_class": osm.ROAD_CLASS_NORMAL,
		},
		{
			"width": 1.0, "points": line, "road_type": osm.ROAD_TYPE_NORMAL,
			"road_class": osm.ROAD_CLASS_MAJOR,
		},
	]
	roads.update_data({"roads": mixed_roads})
	await get_tree().process_frame
	assert_int(roads.mesh.get_surface_count()).is_equal(2)
	assert_bool(roads.mesh.surface_get_material(0) == roads.material).is_true()
	assert_bool(roads.mesh.surface_get_material(1) == roads.major_road_material).is_true()
	roads.major_road_material = null
	roads.primary_road_material = null
	roads.minor_road_material = null
	assert_bool(roads.material_for_road_class(osm.ROAD_CLASS_MAJOR) == roads.material).is_true()
	roads.update_data({"roads": mixed_roads})
	await get_tree().process_frame
	assert_int(roads.mesh.get_surface_count()).is_equal(1)
	assert_bool(roads.mesh.surface_get_material(0) == roads.material).is_true()
	roads.free()


func test_parking_aisle_keeps_its_scale_regardless_of_road_class() -> void:
	var roads = ROADS_SCRIPT.new()
	add_child(roads)
	roads.material = StandardMaterial3D.new()
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	# Aisle with MINOR class: only the aisle scale (0.5) applies, not class*aisle.
	roads.update_data({"roads": [{
		"width": 1.0, "points": line, "parking_aisle": true,
		"road_type": osm.ROAD_TYPE_NORMAL, "road_class": osm.ROAD_CLASS_MINOR,
	}]})
	await get_tree().process_frame
	var aisle_vertices: PackedVector3Array = roads.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var aisle_width := _z_width(aisle_vertices)
	roads.update_data({"roads": [{
		"width": 1.0, "points": line,
		"road_type": osm.ROAD_TYPE_NORMAL, "road_class": osm.ROAD_CLASS_NORMAL,
	}]})
	await get_tree().process_frame
	var road_vertices: PackedVector3Array = roads.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var road_width := _z_width(road_vertices)
	assert_float(aisle_width / road_width).is_equal_approx(0.5, 1e-6)
	roads.free()
