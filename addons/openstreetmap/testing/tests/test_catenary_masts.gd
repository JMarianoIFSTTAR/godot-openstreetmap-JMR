extends GdUnitTestSuite

## Headless placement, scaling and collision tests for catenary_masts.gd.

const CATENARY_SCENE = preload("res://addons/openstreetmap/catenary_masts.tscn")


class FakeTile:
	extends Node3D
	var x: int
	var y: int


func test_update_data_places_and_orients_masts_toward_nearest_track() -> void:
	var renderer = CATENARY_SCENE.instantiate()
	add_child(renderer)
	renderer.update_data({
		"catenary_masts": PackedVector2Array([Vector2(0, 0), Vector2(20, 0)]),
		"railways": [{
			"points": PackedVector2Array([Vector2(0, 10), Vector2(30, 10)]),
		}],
	})

	assert_int(renderer.get_child_count()).is_equal(2)
	var first: Node3D = renderer.get_child(0)
	var second: Node3D = renderer.get_child(1)
	assert_vector(first.position).is_equal(Vector3(0, 0, 0))
	assert_vector(second.position).is_equal(Vector3(20, 0, 0))
	# Both masts point their local +X cantilever toward the railway at Z = 10.
	var first_forward: Vector3 = first.basis.x.normalized()
	var second_forward: Vector3 = second.basis.x.normalized()
	assert_float(first_forward.x).is_equal_approx(0.0, 1e-5)
	assert_float(first_forward.y).is_equal_approx(0.0, 1e-5)
	assert_float(first_forward.z).is_equal_approx(1.0, 1e-5)
	assert_float(second_forward.x).is_equal_approx(0.0, 1e-5)
	assert_float(second_forward.z).is_equal_approx(1.0, 1e-5)
	renderer.free()


func test_mast_scale_follows_tile_latitude() -> void:
	var tile := FakeTile.new()
	tile.x = 33409
	tile.y = 22124
	add_child(tile)
	var renderer = CATENARY_SCENE.instantiate()
	tile.add_child(renderer)
	renderer.update_data({
		"catenary_masts": PackedVector2Array([Vector2(1, 2)]),
	})

	var center_latitude: float = osm.tile2pos(tile.x + 0.5, tile.y + 0.5).y
	var expected_scale: float = 1.0 / cos(deg_to_rad(center_latitude))
	var mast: Node3D = renderer.get_child(0)
	assert_float(mast.scale.x).is_equal_approx(expected_scale, 1e-5)
	assert_float(mast.scale.y).is_equal_approx(expected_scale, 1e-5)
	assert_float(mast.scale.z).is_equal_approx(expected_scale, 1e-5)
	tile.free()


func test_update_data_reuses_and_clears_mast_instances() -> void:
	var renderer = CATENARY_SCENE.instantiate()
	add_child(renderer)
	renderer.update_data({
		"catenary_masts": PackedVector2Array([Vector2(1, 2), Vector2(3, 4)]),
	})
	assert_int(renderer.get_child_count()).is_equal(2)
	var reused: Node3D = renderer.get_child(0)

	reused.position = Vector3(100, 100, 100)
	reused.rotation = Vector3(0.2, 0.3, 0.4)
	reused.scale = Vector3(2, 2, 2)
	renderer.update_data({
		"catenary_masts": PackedVector2Array([Vector2(5, 6)]),
		"railways": [],
	})
	assert_int(renderer.get_child_count()).is_equal(1)
	assert_bool(renderer.get_child(0) == reused).is_true()
	assert_vector(reused.position).is_equal(Vector3(5, 0, 6))
	assert_float(reused.rotation.y).is_equal_approx(0.0, 1e-5)
	assert_vector(reused.scale).is_equal(Vector3.ONE)

	renderer.update_data({"catenary_masts": PackedVector2Array()})
	assert_int(renderer.get_child_count()).is_equal(0)
	assert_int(renderer.masts.size()).is_equal(0)
	renderer.free()


func test_catenary_mast_blocks_physics_raycasts() -> void:
	var root = Node3D.new()
	add_child(root)
	var renderer = CATENARY_SCENE.instantiate()
	root.add_child(renderer)
	renderer.update_data({
		"catenary_masts": PackedVector2Array([Vector2(0, 0)]),
	})
	await get_tree().physics_frame
	await get_tree().physics_frame

	var hit_query = PhysicsRayQueryParameters3D.create(
		Vector3(-2, 0.5, 0), Vector3(2, 0.5, 0)
	)
	var hit = root.get_world_3d().direct_space_state.intersect_ray(hit_query)
	assert_bool(not hit.is_empty()).is_true()
	if not hit.is_empty():
		assert_bool(hit.collider is StaticBody3D).is_true()

	var miss_query = PhysicsRayQueryParameters3D.create(
		Vector3(-2, 0.5, 2), Vector3(2, 0.5, 2)
	)
	var miss = root.get_world_3d().direct_space_state.intersect_ray(miss_query)
	assert_bool(miss.is_empty()).is_true()
	root.free()
