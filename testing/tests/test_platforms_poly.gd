extends GdUnitTestSuite

## Headless geometry tests for platforms_poly.gd.

const PLATFORMS_SCRIPT = preload("res://addons/openstreetmap/platforms_poly.gd")


class FakeTile:
	extends Node3D
	var x: int
	var y: int


func _square() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0, 0), Vector2(10, 0), Vector2(10, 4), Vector2(0, 4),
	])


func _make_renderer(material: Material):
	var platforms = PLATFORMS_SCRIPT.new()
	platforms.material = material
	add_child(platforms)
	return platforms


func _y_bounds(vertices: PackedVector3Array) -> Vector2:
	var min_y := INF
	var max_y := -INF
	for vertex in vertices:
		min_y = minf(min_y, vertex.y)
		max_y = maxf(max_y, vertex.y)
	return Vector2(min_y, max_y)


func test_update_data_builds_top_and_side_surfaces() -> void:
	var material = StandardMaterial3D.new()
	var platforms = _make_renderer(material)
	platforms.update_data({"platforms": [_square()]})
	await get_tree().process_frame

	var mesh: ArrayMesh = platforms.mesh
	assert_int(mesh.get_surface_count()).is_equal(2)
	assert_bool(mesh.surface_get_material(0) == material).is_true()
	assert_bool(mesh.surface_get_material(1) == material).is_true()
	var top_vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var side_vertices: PackedVector3Array = mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	assert_int(top_vertices.size()).is_equal(6)
	var top_bounds := _y_bounds(top_vertices)
	assert_float(top_bounds.x).is_equal_approx(platforms.platform_height_m, 1e-5)
	assert_float(top_bounds.y).is_equal_approx(platforms.platform_height_m, 1e-5)
	var side_bounds := _y_bounds(side_vertices)
	assert_float(side_bounds.x).is_equal_approx(0.0, 1e-5)
	assert_float(side_bounds.y).is_equal_approx(platforms.platform_height_m, 1e-5)
	platforms.free()


func test_platform_height_scales_with_tile_latitude() -> void:
	var tile := FakeTile.new()
	tile.x = 33409
	tile.y = 22124
	add_child(tile)
	var platforms = PLATFORMS_SCRIPT.new()
	platforms.material = StandardMaterial3D.new()
	tile.add_child(platforms)
	platforms.update_data({"platforms": [_square()]})
	await get_tree().process_frame

	var center_latitude: float = osm.tile2pos(tile.x + 0.5, tile.y + 0.5).y
	var expected_height: float = platforms.platform_height_m / cos(deg_to_rad(center_latitude))
	var top_vertices: PackedVector3Array = platforms.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_float(_y_bounds(top_vertices).x).is_equal_approx(expected_height, 1e-5)
	tile.free()


func test_multiple_platforms_keep_separate_side_strips() -> void:
	var material = StandardMaterial3D.new()
	var platforms = _make_renderer(material)
	var second := PackedVector2Array([
		Vector2(20, 0), Vector2(30, 0), Vector2(30, 4), Vector2(20, 4),
	])
	platforms.update_data({"platforms": [_square(), second]})
	await get_tree().process_frame

	var mesh: ArrayMesh = platforms.mesh
	assert_int(mesh.get_surface_count()).is_equal(3)
	var top_vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_int(top_vertices.size()).is_equal(12)
	for surface_index in range(1, 3):
		var side_vertices: PackedVector3Array = mesh.surface_get_arrays(surface_index)[Mesh.ARRAY_VERTEX]
		assert_int(side_vertices.size()).is_equal(18)
	platforms.free()


func test_platform_height_uses_minimum_world_height() -> void:
	var platforms = _make_renderer(StandardMaterial3D.new())
	platforms.platform_height_m = 0.0
	platforms.minimum_platform_height = 0.33
	platforms.update_data({"platforms": [_square()]})
	await get_tree().process_frame

	var top_vertices: PackedVector3Array = platforms.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_float(_y_bounds(top_vertices).x).is_equal_approx(0.33, 1e-5)
	platforms.free()


func test_update_data_without_platforms_leaves_mesh_empty() -> void:
	var platforms = _make_renderer(StandardMaterial3D.new())
	platforms.update_data({"platforms": []})
	await get_tree().process_frame
	var mesh: ArrayMesh = platforms.mesh
	assert_bool(mesh == null || mesh.get_surface_count() == 0).is_true()
	platforms.free()
