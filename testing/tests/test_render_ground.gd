extends GdUnitTestSuite

## Headless tests for the terrain rasterizer in scripts/render_ground.gd.

const RENDER_GROUND_SCRIPT = preload("res://addons/openstreetmap/scripts/render_ground.gd")


func test_terrain_map_packs_values_and_handles_bounds() -> void:
	var renderer = RENDER_GROUND_SCRIPT.new()
	renderer.generate_image()
	var terrain = renderer.terrain_map
	assert_int(terrain.image.size()).is_equal(256 * 32)
	assert_int(terrain._get_terrain(0, 0)).is_equal(renderer.TERRAIN_DIRT)
	assert_int(terrain._get_terrain(-1, 0)).is_equal(renderer.TERRAIN_NONE)
	terrain._set_terrain(9, 2, renderer.TERRAIN_STREET)
	assert_int(terrain._get_terrain(9, 2)).is_equal(renderer.TERRAIN_STREET)
	assert_int(terrain._get_terrain(8, 2)).is_equal(renderer.TERRAIN_DIRT)
	renderer.free()


func test_generate_image_rasterizes_grass_polygon() -> void:
	var renderer = RENDER_GROUND_SCRIPT.new()
	var s = osm.TILE_SIZE * 0.25
	renderer.grass = [PackedVector2Array([
		Vector2(s, s), Vector2(3 * s, s), Vector2(3 * s, 3 * s), Vector2(s, 3 * s),
	])]
	renderer.generate_image()
	assert_int(
		renderer.get_terrain_type(osm.TILE_SIZE * 0.5, osm.TILE_SIZE * 0.5)
	).is_equal(renderer.TERRAIN_GRASS)
	renderer.free()


func test_init_clears_geometry_and_free_image_drops_terrain() -> void:
	var renderer = RENDER_GROUND_SCRIPT.new()
	renderer.roads = [{}]
	renderer.buildings = [PackedVector2Array()]
	renderer.grass = [PackedVector2Array()]
	renderer.water = [PackedVector2Array()]
	renderer.init()
	assert_int(renderer.roads.size()).is_equal(0)
	assert_int(renderer.buildings.size()).is_equal(0)
	assert_int(renderer.grass.size()).is_equal(0)
	assert_int(renderer.water.size()).is_equal(0)
	renderer.generate_image()
	renderer.free_image()
	assert_bool(renderer.terrain_map == null).is_true()
	renderer.free()
