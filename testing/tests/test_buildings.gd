extends GdUnitTestSuite

## Headless tests for the mesh helpers in buildings.gd.

const BUILDINGS_SCRIPT = preload("res://addons/openstreetmap/buildings.gd")


func test_hsv2rgb_preserves_requested_components() -> void:
	var buildings = BUILDINGS_SCRIPT.new()
	var color = buildings.hsv2rgb(0.25, 0.5, 0.8)
	assert_float(color.h).is_equal_approx(0.25, 1e-6)
	assert_float(color.s).is_equal_approx(0.5, 1e-6)
	assert_float(color.v).is_equal_approx(0.8, 1e-6)
	buildings.free()


func test_add_horizontal_triangles_creates_normals_uvs_and_material() -> void:
	var buildings = BUILDINGS_SCRIPT.new()
	var mesh = ArrayMesh.new()
	var material = StandardMaterial3D.new()
	var vertices = PackedVector3Array([
		Vector3(0, 2, 0), Vector3(1, 2, 0), Vector3(0, 2, 1),
	])
	buildings.add_horizontal_triangles(mesh, vertices, null, material)
	assert_int(mesh.get_surface_count()).is_equal(1)
	var arrays = mesh.surface_get_arrays(0)
	assert_int(arrays[Mesh.ARRAY_NORMAL].size()).is_equal(3)
	var normal = arrays[Mesh.ARRAY_NORMAL][0]
	assert_float(normal.x).is_equal_approx(0.0, 1e-4)
	assert_float(normal.y).is_equal_approx(1.0, 1e-4)
	assert_float(normal.z).is_equal_approx(0.0, 1e-4)
	assert_vector(arrays[Mesh.ARRAY_TEX_UV][1]).is_equal(Vector2(1, 0))
	assert_bool(mesh.surface_get_material(0) == material).is_true()
	buildings.free()


func test_add_primitive_creates_surface_with_constant_indexed_arrays() -> void:
	var buildings = BUILDINGS_SCRIPT.new()
	var mesh = ArrayMesh.new()
	var material = StandardMaterial3D.new()
	var vertices = PackedVector3Array([
		Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1),
	])
	var normals = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	var uvs = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	buildings.add_primitive(
		mesh, Mesh.PRIMITIVE_TRIANGLES, vertices, normals, null, uvs, null, material
	)
	assert_int(mesh.get_surface_count()).is_equal(1)
	var arrays = mesh.surface_get_arrays(0)
	assert_int(arrays[Mesh.ARRAY_VERTEX].size()).is_equal(3)
	assert_int(arrays[Mesh.ARRAY_TEX_UV].size()).is_equal(3)
	assert_bool(mesh.surface_get_material(0) == material).is_true()
	buildings.free()


func test_add_primitive_ignores_empty_vertices() -> void:
	var buildings = BUILDINGS_SCRIPT.new()
	var mesh = ArrayMesh.new()
	buildings.add_primitive(
		mesh, Mesh.PRIMITIVE_TRIANGLES, PackedVector3Array(), null, null, null, null, null
	)
	assert_int(mesh.get_surface_count()).is_equal(0)
	buildings.free()


func test_on_updated_assigns_generated_mesh() -> void:
	var buildings = BUILDINGS_SCRIPT.new()
	var generated = ArrayMesh.new()
	buildings.on_updated(generated)
	assert_bool(buildings.mesh == generated).is_true()
	buildings.free()


func _square() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2),
	])


func _make_building():
	var buildings = BUILDINGS_SCRIPT.new()
	add_child(buildings)
	await get_tree().process_frame
	return buildings


func test_update_data_builds_flat_building_without_mutating_polygon() -> void:
	var buildings = await _make_building()
	var polygon = _square()
	buildings.building_wall_material = StandardMaterial3D.new()
	buildings.building_roof_material = StandardMaterial3D.new()
	buildings.update_data({"buildings": [{"height": 5, "points": polygon}]})
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(buildings.mesh is ArrayMesh).is_true()
	assert_int(buildings.mesh.get_surface_count()).is_equal(2)
	assert_int(polygon.size()).is_equal(4)
	buildings.free()


func test_update_data_builds_convex_house_and_preserves_input() -> void:
	var buildings = await _make_building()
	var polygon = _square()
	buildings.house_wall_material = StandardMaterial3D.new()
	buildings.house_roof_material = StandardMaterial3D.new()
	buildings.house_roof_angle = 45
	buildings.update_data({"buildings": [{"height": 2, "points": polygon}]})
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(buildings.mesh is ArrayMesh).is_true()
	assert_int(buildings.mesh.get_surface_count()).is_equal(2)
	assert_int(polygon.size()).is_equal(4)
	buildings.free()


func _ring(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1),
	])


func _surface_triangles_area(mesh: ArrayMesh, surface: int) -> float:
	var arrays = mesh.surface_get_arrays(surface)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var area := 0.0
	for i in range(0, vertices.size(), 3):
		var a: Vector3 = vertices[i]
		var b: Vector3 = vertices[i+1]
		var c: Vector3 = vertices[i+2]
		area += 0.5 * abs((b.x-a.x)*(c.z-a.z) - (b.z-a.z)*(c.x-a.x))
	return area


func test_hole_winding_opposes_outer_and_preserves_input() -> void:
	var buildings = BUILDINGS_SCRIPT.new()
	var outer = _ring(0, 0, 4, 4)
	var hole = _ring(1, 1, 2, 2)
	var wound = buildings.hole_winding(outer, hole)
	assert_bool(geometry.polygon_area(wound) * geometry.polygon_area(outer) < 0).is_true()
	assert_float(geometry.polygon_area(hole)).is_equal_approx(1.0, 1e-6)
	assert_int(hole.size()).is_equal(4)
	buildings.free()


func test_update_data_builds_flat_building_with_courtyard_hole() -> void:
	var buildings = await _make_building()
	var outer = _ring(0, 0, 4, 4)
	var hole = _ring(1, 1, 3, 3)
	buildings.building_wall_material = StandardMaterial3D.new()
	buildings.building_roof_material = StandardMaterial3D.new()
	var data = {"buildings": [{"height": 5, "points": outer, "holes": [hole]}]}
	buildings.update_data(data)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(buildings.mesh is ArrayMesh).is_true()
	assert_int(buildings.mesh.get_surface_count()).is_equal(2)
	var walls = buildings.mesh.surface_get_arrays(0)
	# One 18-vertex wall strip per ring (outer + hole).
	assert_int(walls[Mesh.ARRAY_VERTEX].size()).is_equal(36)
	# Flat roof covers outer minus hole: 16 - 4 = 12.
	assert_float(_surface_triangles_area(buildings.mesh, 1)).is_equal_approx(12.0, 1e-3)
	assert_float(data["buildings"][0]["collision_height"]).is_equal_approx(30.0, 1e-6)
	buildings.free()


func test_update_data_house_with_holes_gets_flat_roof_at_house_height() -> void:
	var buildings = await _make_building()
	var outer = _ring(0, 0, 4, 4)
	var hole = _ring(1, 1, 3, 3)
	buildings.house_level_height = 2.0
	buildings.house_wall_material = StandardMaterial3D.new()
	buildings.house_roof_material = StandardMaterial3D.new()
	var data = {"buildings": [{"height": 2, "points": outer, "holes": [hole]}]}
	buildings.update_data(data)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(buildings.mesh is ArrayMesh).is_true()
	assert_int(buildings.mesh.get_surface_count()).is_equal(2)
	assert_float(_surface_triangles_area(buildings.mesh, 1)).is_equal_approx(12.0, 1e-3)
	assert_float(data["buildings"][0]["collision_height"]).is_equal_approx(4.0, 1e-6)
	buildings.free()
