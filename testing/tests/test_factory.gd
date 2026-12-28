extends GdUnitTestSuite

## Headless tests for the instance pool in global/factory.gd.

const FACTORY_SCRIPT = preload("res://addons/openstreetmap/global/factory.gd")


class FakeScene:
	var created = []

	func instantiate():
		var node = Node.new()
		created.append(node)
		return node


func test_new_instantiates_then_reuses_pooled_instance() -> void:
	var factory = FACTORY_SCRIPT.new()
	var scene = FakeScene.new()
	var first = factory.new(scene)
	assert_bool(first != null).is_true()
	assert_int(scene.created.size()).is_equal(1)

	factory.keep(first, scene)
	var reused = factory.new(scene)
	assert_bool(reused == first).is_true()
	assert_int(scene.created.size()).is_equal(1)
	assert_int(factory.pool[scene].size()).is_equal(0)

	first.free()
	factory.free()


func test_newnew_consumes_pool_and_instantiates_remainder() -> void:
	var factory = FACTORY_SCRIPT.new()
	var scene = FakeScene.new()
	var pooled_a = Node.new()
	var pooled_b = Node.new()
	factory.keep(pooled_a, scene)
	factory.keep(pooled_b, scene)

	var result = factory.newnew(scene, 3)
	assert_int(result.size()).is_equal(3)
	assert_int(scene.created.size()).is_equal(1)
	assert_int(factory.pool[scene].size()).is_equal(0)

	for node in result:
		node.free()
	factory.free()


func test_newnew_zero_count_matches_single_creation() -> void:
	var factory = FACTORY_SCRIPT.new()
	var scene = FakeScene.new()
	var instance = factory.newnew(scene)
	assert_bool(instance != null).is_true()
	assert_int(scene.created.size()).is_equal(1)

	instance.free()
	factory.free()
