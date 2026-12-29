extends GdUnitTestSuite

## Headless geometry tests for waterways_poly.gd.

const WATERWAYS_SCRIPT = preload("res://addons/openstreetmap/waterways_poly.gd")


func _make_renderer(material: Material):
	var renderer = WATERWAYS_SCRIPT.new()
	renderer.material = material
	add_child(renderer)
	return renderer


func _line_width(vertices: PackedVector3Array) -> float:
	var min_z := INF
	var max_z := -INF
	for vertex in vertices:
		min_z = minf(min_z, vertex.z)
		max_z = maxf(max_z, vertex.z)
	return max_z - min_z


func test_update_data_builds_flat_waterway_ribbon() -> void:
	var material = StandardMaterial3D.new()
	var renderer = _make_renderer(material)
	renderer.width = 4.0
	renderer.height = 0.07
	var line := PackedVector2Array([Vector2(0, 0), Vector2(10, 0)])
	renderer.update_data({"waterways": [{"points": line}]})
	await get_tree().process_frame

	var mesh: ArrayMesh = renderer.mesh
	assert_int(mesh.get_surface_count()).is_equal(1)
	assert_bool(mesh.surface_get_material(0) == material).is_true()
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_int(vertices.size()).is_equal(6)
	assert_float(_line_width(vertices)).is_equal_approx(4.0, 1e-5)
	for vertex in vertices:
		assert_float(vertex.y).is_equal_approx(0.07, 1e-6)
	renderer.free()


func test_update_data_without_waterways_leaves_mesh_empty() -> void:
	var renderer = _make_renderer(StandardMaterial3D.new())
	renderer.update_data({"waterways": []})
	await get_tree().process_frame
	var mesh: ArrayMesh = renderer.mesh
	assert_bool(mesh == null || mesh.get_surface_count() == 0).is_true()
	renderer.free()
