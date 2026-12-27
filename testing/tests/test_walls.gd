class_name TestWalls
extends GdUnitTestSuite


func test_walls_preserve_shared_building_points() -> void:
	# tile3d.gd loads this shape as PackedVector2Array in a shared dictionary.
	var points := PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(4, 3), Vector2(0, 3)])
	var data := {"buildings": [{"height": 4, "points": points}]}
	var original := points.duplicate()
	var first = meshes.Walls.new()
	assert_bool(first.add(data.buildings[0].points, Color.WHITE, 24.0, 0.5, 4.0, 0.25)).is_true()
	assert_bool(data.buildings[0].points == original).is_true()
	var second = meshes.Walls.new()
	assert_bool(second.add(data.buildings[0].points, Color.WHITE, 24.0, 0.5, 4.0, 0.25)).is_true()
	assert_bool(data.buildings[0].points == original).is_true()
	assert_int(first.vertices.size()).is_equal(18)
	assert_int(second.vertices.size()).is_equal(18)
	assert_bool(first.vertices == second.vertices).is_true()
	assert_bool(first.normals == second.normals).is_true()
	assert_bool(first.tangents == second.tangents).is_true()
	assert_bool(first.colors == second.colors).is_true()
	assert_bool(first.uvs == second.uvs).is_true()
	assert_bool(first.uv2s == second.uv2s).is_true()
	var mesh := ArrayMesh.new()
	second.add_to_mesh(mesh, null)
	assert_int(mesh.get_surface_count()).is_equal(1)
	assert_int(mesh.surface_get_array_len(0)).is_equal(18)


func test_walls_preserve_array_input_without_colors_or_uv2() -> void:
	var points: Array[Vector2] = [Vector2(0, 0), Vector2(3, 0), Vector2(0, 2)]
	var original := points.duplicate()
	var walls = meshes.Walls.new(false, false)
	assert_bool(walls.add(points, null, 2.5, 0.5, 1.0, 0.25)).is_true()
	assert_bool(points == original).is_true()
	assert_int(walls.vertices.size()).is_equal(14)
	assert_int(walls.normals.size()).is_equal(14)
	assert_int(walls.tangents.size()).is_equal(56)
	assert_int(walls.uvs.size()).is_equal(14)
	assert_bool(walls.colors == null).is_true()
	assert_bool(walls.uv2s == null).is_true()
	# A later roof consumer still receives the original three corners.
	var roof = meshes.ConvexRoofs.new()
	assert_bool(roof.add(points, 2.5, 20.0)).is_true()
	assert_int(roof.vertices.size()).is_equal(9)
