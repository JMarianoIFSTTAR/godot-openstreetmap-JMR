extends GdUnitTestSuite

## Headless tests for zone polygon mesh generation.

const ZONES_SCRIPT = preload("res://addons/openstreetmap/zones_poly.gd")


func _square(offset: float = 0.0) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(offset, offset), Vector2(offset + 2, offset),
		Vector2(offset + 2, offset + 2), Vector2(offset, offset + 2),
	])


func _make_zone(zone_id: int):
	var zone = ZONES_SCRIPT.new()
	zone.zone = zone_id
	zone.material = StandardMaterial3D.new()
	add_child(zone)
	await get_tree().process_frame
	return zone


func test_grass_polygons_create_a_mesh_surface() -> void:
	var zone = await _make_zone(0)
	zone.update_data({"grass": [_square()]})
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(zone.mesh is ArrayMesh).is_true()
	assert_int(zone.mesh.get_surface_count()).is_equal(1)
	zone.free()


func test_sport_polygons_are_grouped_by_surface_id() -> void:
	var zone = await _make_zone(3)
	var first_material = StandardMaterial3D.new()
	var second_material = StandardMaterial3D.new()
	zone.surface_materials.append(first_material)
	zone.surface_materials.append(second_material)
	zone.update_data({
		"sport": [_square(), _square(4.0)],
		"sport_surface": [1, 2],
	})
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(zone.mesh is ArrayMesh).is_true()
	assert_int(zone.mesh.get_surface_count()).is_equal(2)
	zone.free()
