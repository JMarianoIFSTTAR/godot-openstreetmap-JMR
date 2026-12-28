extends GdUnitTestSuite

## Headless geometry tests for railways_poly.gd.

const RAILWAYS_SCRIPT = preload("res://addons/openstreetmap/railways_poly.gd")


class FakeTile:
	extends Node3D
	var x: int
	var y: int


func _make_renderer(material: Material):
	var railways = RAILWAYS_SCRIPT.new()
	add_child(railways)
	railways.material = material
	return railways


func _line_width(railways) -> float:
	var mesh: ArrayMesh = railways.mesh
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var min_z := INF
	var max_z := -INF
	for vertex in vertices:
		min_z = minf(min_z, vertex.z)
		max_z = maxf(max_z, vertex.z)
	return max_z - min_z


func test_update_data_builds_one_surface_with_shared_material() -> void:
	var material = StandardMaterial3D.new()
	var railways = _make_renderer(material)
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	railways.update_data({
		"railways": [
			{"railway_class": osm.RAILWAY_RAIL, "points": line},
			{"railway_class": osm.RAILWAY_TRAM, "points": line},
		],
	})
	await get_tree().process_frame

	var mesh: ArrayMesh = railways.mesh
	assert_int(mesh.get_surface_count()).is_equal(1)
	assert_bool(mesh.surface_get_material(0) == material).is_true()
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_int(vertices.size()).is_equal(12)
	for vertex in vertices:
		assert_float(vertex.y).is_equal_approx(railways.railway_height, 1e-6)
	railways.free()


func test_standard_gauge_width_at_equator() -> void:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var rail = _make_renderer(StandardMaterial3D.new())
	rail.update_data({"railways": [{"railway_class": osm.RAILWAY_RAIL, "points": line}]})
	await get_tree().process_frame

	assert_float(_line_width(rail)).is_equal_approx(osm.STANDARD_GAUGE_M, 1e-5)
	rail.free()


func test_narrow_gauge_is_narrower_than_standard() -> void:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var standard = _make_renderer(StandardMaterial3D.new())
	standard.update_data({"railways": [{"railway_class": osm.RAILWAY_TRAM, "points": line}]})
	var narrow = _make_renderer(StandardMaterial3D.new())
	narrow.update_data({"railways": [{"railway_class": osm.RAILWAY_NARROW_GAUGE, "points": line}]})
	await get_tree().process_frame

	assert_float(osm.railway_gauge_m(osm.RAILWAY_RAIL)).is_equal_approx(osm.STANDARD_GAUGE_M, 1e-6)
	assert_float(osm.railway_gauge_m(osm.RAILWAY_NARROW_GAUGE)).is_equal_approx(osm.NARROW_GAUGE_M, 1e-6)
	assert_float(_line_width(standard)).is_equal_approx(osm.STANDARD_GAUGE_M, 1e-5)
	assert_float(_line_width(narrow)).is_equal_approx(osm.NARROW_GAUGE_M, 1e-5)
	assert_bool(_line_width(narrow) < _line_width(standard)).is_true()
	standard.free()
	narrow.free()


func test_standard_gauge_scales_with_tile_latitude() -> void:
	var tile := FakeTile.new()
	tile.x = 33409
	tile.y = 22124
	add_child(tile)
	var railways = RAILWAYS_SCRIPT.new()
	railways.material = StandardMaterial3D.new()
	tile.add_child(railways)
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	railways.update_data({"railways": [{"railway_class": osm.RAILWAY_RAIL, "points": line}]})
	await get_tree().process_frame

	var center_latitude: float = osm.tile2pos(tile.x + 0.5, tile.y + 0.5).y
	var expected_width: float = osm.STANDARD_GAUGE_M / cos(deg_to_rad(center_latitude))
	assert_float(_line_width(railways)).is_equal_approx(expected_width, 1e-5)
	assert_float(_line_width(railways)).is_equal_approx(2.24924, 1e-4)
	tile.free()


func test_update_data_without_railways_leaves_mesh_empty() -> void:
	var railways = _make_renderer(StandardMaterial3D.new())
	railways.update_data({"railways": []})
	await get_tree().process_frame
	var mesh: ArrayMesh = railways.mesh
	assert_bool(mesh == null || mesh.get_surface_count() == 0).is_true()
	railways.free()
