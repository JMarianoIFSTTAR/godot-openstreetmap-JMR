extends GdUnitTestSuite

## Headless tests for the subdivision and batching in ground_details.gd.

const GROUND_DETAILS_SCRIPT = preload("res://addons/openstreetmap/scripts/ground_details.gd")


func _make_details():
	var details = GROUND_DETAILS_SCRIPT.new()
	details.mesh = BoxMesh.new()
	details.subdivide = 2
	add_child(details)
	await get_tree().process_frame
	return details


func test_ready_creates_grid_of_multimesh_nodes() -> void:
	var details = await _make_details()
	assert_int(details.instances.size()).is_equal(4)
	assert_int(details.subdivisions.size()).is_equal(4)
	assert_int(details.get_child_count()).is_equal(4)
	for subdivision in details.subdivisions:
		assert_int(subdivision.get_multimesh().transform_format).is_equal(MultiMesh.TRANSFORM_3D)
	details.free()


func test_add_and_update_flush_selected_subdivision() -> void:
	var details = await _make_details()
	details.add(Vector3(1, 2, 3))
	assert_int(details.count).is_equal(1)
	assert_int(details.instances[0].size()).is_equal(1)
	details.update()
	assert_int(details.count).is_equal(0)
	assert_int(details.instances[0].size()).is_equal(0)
	assert_int(details.subdivisions[0].get_multimesh().instance_count).is_equal(1)

	details.add(Vector3(400, 0, 400))
	details.update()
	assert_int(details.subdivisions[3].get_multimesh().instance_count).is_equal(1)
	details.free()
