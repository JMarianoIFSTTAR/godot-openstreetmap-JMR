extends GdUnitTestSuite

## Headless tests for the mesh builders in global/meshes.gd.

const MESHES_SCRIPT = preload("res://addons/openstreetmap/global/meshes.gd")


func _square() -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2),
	])


func test_polygons_emits_upward_triangles_and_material() -> void:
	var builder = MESHES_SCRIPT.Polygons.new()
	builder.add(_square(), 2.5)
	assert_int(builder.vertices.size()).is_equal(6)
	assert_int(builder.normals.size()).is_equal(6)
	for vertex in builder.vertices:
		assert_float(vertex.y).is_equal_approx(2.5, 1e-6)
	for normal in builder.normals:
		assert_vector(normal).is_equal(Vector3(0, 1, 0))

	var mesh = ArrayMesh.new()
	var material = StandardMaterial3D.new()
	builder.add_to_mesh(mesh, material)
	assert_int(mesh.get_surface_count()).is_equal(1)
	assert_bool(mesh.surface_get_material(0) == material).is_true()


func test_empty_builder_does_not_add_surface() -> void:
	var builder = MESHES_SCRIPT.Polygons.new()
	var mesh = ArrayMesh.new()
	builder.add_to_mesh(mesh, null)
	assert_int(mesh.get_surface_count()).is_equal(0)


func test_walls_closes_ring_and_builds_strip_buffers() -> void:
	var builder = MESHES_SCRIPT.Walls.new(false, false)
	var polygon = _square()
	assert_bool(builder.add(polygon, Color.WHITE, 4.0, 0.5, 2.0, 0.25)).is_true()
	assert_int(polygon.size()).is_equal(4)
	assert_int(builder.vertices.size()).is_equal(18)
	assert_int(builder.normals.size()).is_equal(18)
	assert_int(builder.uvs.size()).is_equal(18)


func test_convex_roof_raises_center_and_preserves_input() -> void:
	var builder = MESHES_SCRIPT.ConvexRoofs.new()
	var polygon = _square()
	assert_bool(builder.add(polygon, 2.0, 45.0)).is_true()
	assert_int(polygon.size()).is_equal(4)
	assert_int(builder.vertices.size()).is_equal(12)
	assert_float(builder.vertices[1].y).is_greater(2.0)


func test_straight_skeleton_roof_emits_geometry() -> void:
	var builder = MESHES_SCRIPT.Roofs.new()
	var polygon = _square()
	# osm.add_building() normalizes footprints to negative signed area.
	polygon.reverse()
	assert_bool(builder.add(polygon, 2.0, 45.0)).is_true()
	assert_int(builder.vertices.size()).is_equal(12)
	assert_int(polygon.size()).is_equal(4)


func test_polygons_add_with_holes_emits_ring_triangles() -> void:
	var builder = MESHES_SCRIPT.Polygons.new()
	var outer := PackedVector2Array([
		Vector2(0, 0), Vector2(10, 0), Vector2(10, 10), Vector2(0, 10),
	])
	var hole := PackedVector2Array([
		Vector2(4, 4), Vector2(6, 4), Vector2(6, 6), Vector2(4, 6),
	])
	builder.add_with_holes(outer, [hole], 3.0)
	var area := 0.0
	for i in range(0, builder.vertices.size(), 3):
		var a: Vector3 = builder.vertices[i]
		var b: Vector3 = builder.vertices[i+1]
		var c: Vector3 = builder.vertices[i+2]
		area += 0.5 * abs((b.x-a.x)*(c.z-a.z) - (b.z-a.z)*(c.x-a.x))
	assert_float(area).is_equal_approx(96.0, 1e-3)
	for vertex in builder.vertices:
		assert_float(vertex.y).is_equal_approx(3.0, 1e-6)
	for normal in builder.normals:
		assert_vector(normal).is_equal(Vector3(0, 1, 0))
	assert_int(outer.size()).is_equal(4)
	assert_int(hole.size()).is_equal(4)
