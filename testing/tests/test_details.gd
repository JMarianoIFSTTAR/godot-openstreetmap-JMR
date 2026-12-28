extends GdUnitTestSuite

## Headless tests for details.gd particle and shader parameters.

const DETAILS_SCENE = preload("res://addons/openstreetmap/details.tscn")


func _make_details():
	var details = DETAILS_SCENE.instantiate()
	details.mesh = BoxMesh.new()
	add_child(details)
	await get_tree().process_frame
	return details


func test_ready_configures_particle_grid() -> void:
	var details = await _make_details()
	assert_bool(details.draw_pass_1 == details.mesh).is_true()
	assert_float(details.visibility_aabb.size.x).is_equal_approx(osm.TILE_SIZE, 1e-3)
	assert_float(
		details.process_material.get_shader_parameter("tile_size")
	).is_equal_approx(osm.TILE_SIZE, 1e-3)
	details.free()


func test_set_center_updates_rows_and_amount() -> void:
	var details = await _make_details()
	details.distance = 1.0
	details.spacing = 1.0
	details.set_center(Vector2(10, 10))
	assert_int(details.amount).is_equal(9)
	assert_float(details.process_material.get_shader_parameter("rows")).is_equal(3.0)
	assert_vector(details.process_material.get_shader_parameter("start")).is_equal(Vector2(9, 9))
	details.free()


func test_set_center_outside_tile_emits_one_particle() -> void:
	var details = await _make_details()
	details.distance = 1.0
	details.set_center(Vector2(-100, -100))
	assert_int(details.amount).is_equal(1)
	details.free()


func test_set_ground_texture_updates_shader_parameter() -> void:
	var details = await _make_details()
	var texture = PlaceholderTexture2D.new()
	details.set_ground_texture(texture)
	assert_bool(details.process_material.get_shader_parameter("splatmap") == texture).is_true()
	details.free()
