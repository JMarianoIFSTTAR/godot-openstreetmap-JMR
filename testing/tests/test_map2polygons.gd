extends GdUnitTestSuite

## Headless tests for the map2polygons.gd binary fixture reader.

const MAP2POLYGONS_SCRIPT = preload("res://addons/openstreetmap/tools/map2polygons.gd")


func test_mapfile_creates_polygon_children_from_binary_fixture() -> void:
	var path: String = create_temp_dir("map2polygons") + "/fixture.bin"
	var file = FileAccess.open(path, FileAccess.WRITE)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.store_16(7)
	file.store_8(1)
	file.store_16(1)
	file.store_8(2)
	file.store_16(4)
	for point in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		file.store_float(point.x)
		file.store_float(point.y)
	file.close()

	var tool = MAP2POLYGONS_SCRIPT.new()
	add_child(tool)
	await get_tree().process_frame
	tool.set_mapfile(path)
	assert_int(tool.get_child_count()).is_equal(1)
	var child = tool.get_child(0)
	assert_bool(child is Polygon2D).is_true()
	assert_int(child.polygon.size()).is_equal(4)
	assert_bool(child.get_parent() == tool).is_true()
	tool.free()
	DirAccess.remove_absolute(path)
