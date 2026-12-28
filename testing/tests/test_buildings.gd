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
