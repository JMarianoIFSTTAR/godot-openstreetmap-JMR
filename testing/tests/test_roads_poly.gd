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
