extends GdUnitTestSuite

## Headless geometry tests for railways_poly.gd.

const RAILWAYS_SCRIPT = preload("res://addons/openstreetmap/railways_poly.gd")


class FakeTile:
	extends Node3D
	var x: int
	var y: int


func _make_renderer(rail_material: Material, ballast_material: Material = null):
	var railways = RAILWAYS_SCRIPT.new()
	add_child(railways)
	railways.material = rail_material
	railways.ballast_material = ballast_material
	return railways


func _surface_vertices(railways, material: Material) -> PackedVector3Array:
	var mesh: ArrayMesh = railways.mesh
	for surface_index in range(mesh.get_surface_count()):
		if mesh.surface_get_material(surface_index) == material:
			return mesh.surface_get_arrays(surface_index)[Mesh.ARRAY_VERTEX]
	return PackedVector3Array()


func _line_width(vertices: PackedVector3Array) -> float:
	var min_z := INF
	var max_z := -INF
	for vertex in vertices:
		min_z = minf(min_z, vertex.z)
		max_z = maxf(max_z, vertex.z)
	return max_z - min_z


func test_update_data_builds_ballast_and_rail_surfaces_with_shared_materials() -> void:
	var rail_material = StandardMaterial3D.new()
	var ballast_material = StandardMaterial3D.new()
	var railways = _make_renderer(rail_material, ballast_material)
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	railways.update_data({
		"railways": [
			{"railway_class": osm.RAILWAY_RAIL, "points": line},
			{"railway_class": osm.RAILWAY_TRAM, "points": line},
		],
	})
	await get_tree().process_frame

	var mesh: ArrayMesh = railways.mesh
	assert_int(mesh.get_surface_count()).is_equal(2)
	assert_bool(mesh.surface_get_material(0) == ballast_material).is_true()
	assert_bool(mesh.surface_get_material(1) == rail_material).is_true()
	var ballast_vertices := _surface_vertices(railways, ballast_material)
	var rail_vertices := _surface_vertices(railways, rail_material)
	assert_int(ballast_vertices.size()).is_equal(12)
	assert_int(rail_vertices.size()).is_equal(24)
	for vertex in ballast_vertices:
		assert_float(vertex.y).is_equal_approx(railways.railway_height, 1e-6)
	for vertex in rail_vertices:
		assert_float(vertex.y).is_equal_approx(railways.railway_height + railways.rail_height_offset, 1e-6)
	railways.free()


func test_standard_gauge_ballast_and_rails_at_equator() -> void:
	var rail_material = StandardMaterial3D.new()
	var ballast_material = StandardMaterial3D.new()
	var railways = _make_renderer(rail_material, ballast_material)
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	railways.update_data({"railways": [{"railway_class": osm.RAILWAY_RAIL, "points": line}]})
	await get_tree().process_frame

	var ballast_width := _line_width(_surface_vertices(railways, ballast_material))
	var rail_outer_width := _line_width(_surface_vertices(railways, rail_material))
	assert_float(ballast_width).is_equal_approx(
		osm.STANDARD_GAUGE_M + 2.0 * railways.ballast_shoulder_m, 1e-5)
	assert_float(rail_outer_width).is_equal_approx(
		osm.STANDARD_GAUGE_M + railways.minimum_rail_width, 1e-5)
	assert_bool(rail_outer_width < ballast_width).is_true()
	railways.free()


func test_narrow_gauge_is_narrower_than_standard() -> void:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	var standard_rail = StandardMaterial3D.new()
	var standard_ballast = StandardMaterial3D.new()
	var standard = _make_renderer(standard_rail, standard_ballast)
	standard.update_data({"railways": [{"railway_class": osm.RAILWAY_TRAM, "points": line}]})
	var narrow_rail = StandardMaterial3D.new()
	var narrow_ballast = StandardMaterial3D.new()
	var narrow = _make_renderer(narrow_rail, narrow_ballast)
	narrow.update_data({"railways": [{"railway_class": osm.RAILWAY_NARROW_GAUGE, "points": line}]})
	await get_tree().process_frame

	assert_float(osm.railway_gauge_m(osm.RAILWAY_RAIL)).is_equal_approx(osm.STANDARD_GAUGE_M, 1e-6)
	assert_float(osm.railway_gauge_m(osm.RAILWAY_NARROW_GAUGE)).is_equal_approx(osm.NARROW_GAUGE_M, 1e-6)
	var standard_rail_width := _line_width(_surface_vertices(standard, standard_rail))
	var narrow_rail_width := _line_width(_surface_vertices(narrow, narrow_rail))
	assert_float(narrow_rail_width - standard_rail_width).is_equal_approx(
		osm.NARROW_GAUGE_M - osm.STANDARD_GAUGE_M, 1e-5)
	assert_bool(_line_width(_surface_vertices(narrow, narrow_ballast))
		< _line_width(_surface_vertices(standard, standard_ballast))).is_true()
	standard.free()
	narrow.free()


func test_standard_gauge_scales_with_tile_latitude() -> void:
	var tile := FakeTile.new()
	tile.x = 33409
	tile.y = 22124
	add_child(tile)
	var rail_material = StandardMaterial3D.new()
	var ballast_material = StandardMaterial3D.new()
	var railways = RAILWAYS_SCRIPT.new()
	railways.material = rail_material
	railways.ballast_material = ballast_material
	tile.add_child(railways)
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	railways.update_data({"railways": [{"railway_class": osm.RAILWAY_RAIL, "points": line}]})
	await get_tree().process_frame

	var center_latitude: float = osm.tile2pos(tile.x + 0.5, tile.y + 0.5).y
	var world_units_per_meter: float = 1.0 / cos(deg_to_rad(center_latitude))
	var ballast_width := _line_width(_surface_vertices(railways, ballast_material))
	var rail_outer_width := _line_width(_surface_vertices(railways, rail_material))
	assert_float(ballast_width).is_equal_approx(
		(osm.STANDARD_GAUGE_M + 2.0 * railways.ballast_shoulder_m) * world_units_per_meter, 1e-5)
	assert_float(rail_outer_width).is_equal_approx(
		osm.STANDARD_GAUGE_M * world_units_per_meter + railways.minimum_rail_width, 1e-5)
	assert_float(rail_outer_width - railways.minimum_rail_width).is_equal_approx(2.24924, 1e-4)
	assert_bool(rail_outer_width < ballast_width).is_true()
	tile.free()


func test_rail_width_uses_physical_width_above_minimum() -> void:
	var rail_material = StandardMaterial3D.new()
	var ballast_material = StandardMaterial3D.new()
	var railways = _make_renderer(rail_material, ballast_material)
	railways.minimum_rail_width = 0.0
	railways.rail_width_m = 0.1
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	railways.update_data({"railways": [{"railway_class": osm.RAILWAY_RAIL, "points": line}]})
	await get_tree().process_frame

	assert_float(_line_width(_surface_vertices(railways, rail_material))).is_equal_approx(
		osm.STANDARD_GAUGE_M + railways.rail_width_m, 1e-5)
	railways.free()


func test_update_data_without_railways_leaves_mesh_empty() -> void:
	var railways = _make_renderer(StandardMaterial3D.new())
	railways.update_data({"railways": []})
	await get_tree().process_frame
	var mesh: ArrayMesh = railways.mesh
	assert_bool(mesh == null || mesh.get_surface_count() == 0).is_true()
	railways.free()
