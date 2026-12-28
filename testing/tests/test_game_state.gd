extends GdUnitTestSuite

## In-memory tests for game_state.gd. Persistence is deliberately not touched:
## the real user://savedata.bin file must remain unchanged.

const GAME_STATE_SCRIPT = preload("res://addons/openstreetmap/global/game_state.gd")


func _make_state():
	var state = GAME_STATE_SCRIPT.new()
	state.variables = {"Player/Position/X": 1.0}
	return state


func test_get_var_returns_stored_value_and_default() -> void:
	var state = _make_state()
	assert_float(state.get_var("Player/Position/X", 99.0)).is_equal(1.0)
	assert_float(state.get_var("Player/Position/Y", 42.0)).is_equal(42.0)
	state.free()


func test_set_var_updates_only_the_in_memory_dictionary() -> void:
	var state = _make_state()
	state.set_var("Player/Position/X", 3.5)
	assert_float(state.get_var("Player/Position/X", 0.0)).is_equal(3.5)
	assert_float(state.variables["Player/Position/X"]).is_equal(3.5)
	state.free()
