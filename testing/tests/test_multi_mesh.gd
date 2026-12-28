extends GdUnitTestSuite

## Headless tests for multi_mesh.gd batch updates.

const MULTI_MESH_SCRIPT = preload("res://addons/openstreetmap/multi_mesh.gd")


func _make_instance() -> MultiMeshInstance3D:
	var instance = MULTI_MESH_SCRIPT.new()
	instance.mesh = BoxMesh.new()
	add_child(instance)
	await get_tree().process_frame
	return instance


func test_update_data_sets_instance_count_and_3d_format() -> void:
	var instance = await _make_instance()
	instance.object_type = 0
	instance.size = 2.0
	instance.update_data({
		"trees": PackedVector2Array([Vector2(1, 2), Vector2(3, 4)]),
	})
	assert_int(instance.multimesh.instance_count).is_equal(2)
	assert_int(instance.multimesh.transform_format).is_equal(MultiMesh.TRANSFORM_3D)
	assert_bool(instance.multimesh.mesh == instance.mesh).is_true()
	instance.free()


func test_object_type_selects_matching_position_array() -> void:
	var instance = await _make_instance()
	instance.object_type = 1
	instance.update_data({
		"traffic_lights": PackedVector2Array([Vector2(4, 5)]),
	})
	assert_int(instance.multimesh.instance_count).is_equal(1)
	instance.free()


func test_empty_positions_clear_instances() -> void:
	var instance = await _make_instance()
	instance.update_data({"trees": PackedVector2Array([Vector2(1, 2)])})
	instance.update_data({"trees": PackedVector2Array()})
	assert_int(instance.multimesh.instance_count).is_equal(0)
	instance.free()
