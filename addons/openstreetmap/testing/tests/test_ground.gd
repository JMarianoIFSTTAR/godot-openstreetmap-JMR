extends GdUnitTestSuite

## Headless tests for ground.gd material handling.

const GROUND_SCRIPT = preload("res://addons/openstreetmap/ground.gd")
const GROUND_SCENE = preload("res://addons/openstreetmap/ground.tscn")


func _make_ground(material: Material):
	var ground = GROUND_SCRIPT.new()
	ground.mesh = PlaneMesh.new()
	ground.set_surface_override_material(0, material)
	return ground


func test_standard_material_receives_ground_texture() -> void:
	var material = StandardMaterial3D.new()
	var ground = _make_ground(material)
	var texture = PlaceholderTexture2D.new()
	ground.set_ground_texture(texture)
	assert_bool(material.albedo_texture == texture).is_true()
	ground.free()


func test_shader_material_receives_splatmap_parameter() -> void:
	var shader = Shader.new()
	shader.code = "shader_type spatial;\nuniform sampler2D splatmap;\n"
	var material = ShaderMaterial.new()
	material.shader = shader
	var ground = _make_ground(material)
	var texture = PlaceholderTexture2D.new()
	ground.set_ground_texture(texture)
	assert_bool(material.get_shader_parameter("splatmap") == texture).is_true()
	ground.free()


func test_disabled_splatmap_leaves_material_unchanged() -> void:
	var material = StandardMaterial3D.new()
	var ground = _make_ground(material)
	ground.use_splatmap = false
	ground.set_ground_texture(PlaceholderTexture2D.new())
	assert_bool(material.albedo_texture == null).is_true()
	ground.free()


func test_ready_configures_plane_and_duplicates_material() -> void:
	var ground = GROUND_SCENE.instantiate()
	var material = StandardMaterial3D.new()
	ground.set_surface_override_material(0, material)
	add_child(ground)
	await get_tree().process_frame

	assert_float(ground.mesh.size.x).is_equal_approx(osm.TILE_SIZE + 0.1, 1e-3)
	assert_float(ground.mesh.size.y).is_equal_approx(osm.TILE_SIZE + 0.1, 1e-3)
	assert_bool(ground.get_surface_override_material(0) != material).is_true()
	# Avoid a Godot dummy-renderer cleanup error with duplicated materials.
	ground.set_surface_override_material(0, null)
	ground.free()
