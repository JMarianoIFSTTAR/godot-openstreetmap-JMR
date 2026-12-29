extends GdUnitTestSuite

## Tests for game_state.gd using only in-memory values and isolated save files.

const GAME_STATE_SCRIPT = preload("res://addons/openstreetmap/global/game_state.gd")


func _make_state():
	var state = GAME_STATE_SCRIPT.new()
	state.variables = {"Player/Position/X": 1.0}
	return state


func _make_state_with_temp_path():
	var state = _make_state()
	state.variables_file_name = create_temp_dir("game_state") + "/savedata.bin"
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


func test_write_read_and_reset_round_trip() -> void:
	var state = _make_state_with_temp_path()
	state.set_var("Player/Position/X", 4.5)
	state.set_var("Demo/Switch", {"pending_target": "res://demo.tscn"})
	state.write()
	assert_bool(FileAccess.file_exists(state.variables_file_name)).is_true()
	assert_bool(state.variables.has("Demo/Switch")).is_true()

	state.variables["Player/Position/X"] = 99.0
	state.read()
	assert_float(state.get_var("Player/Position/X", 0.0)).is_equal(4.5)
	assert_bool(state.variables.has("Demo/Switch")).is_false()

	var file := FileAccess.open(state.variables_file_name, FileAccess.WRITE)
	file.store_var({"Player/Position/X": 4.5, "Demo/Switch": {"pending_target": "stale"}})
	file.close()
	state.read()
	assert_bool(state.variables.has("Demo/Switch")).is_false()

	state.reset()
	assert_int(state.variables.size()).is_equal(0)
	state.read()
	assert_int(state.variables.size()).is_equal(0)
	state.free()


func test_read_missing_file_keeps_current_values() -> void:
	var state = _make_state_with_temp_path()
	if FileAccess.file_exists(state.variables_file_name):
		DirAccess.remove_absolute(state.variables_file_name)
	state.read()
	assert_float(state.get_var("Player/Position/X", 0.0)).is_equal(1.0)
	state.free()


func test_write_failure_keeps_in_memory_values() -> void:
	var state = _make_state_with_temp_path()
	state.variables_file_name = state.variables_file_name.get_base_dir() + "/missing/savedata.bin"
	state.set_var("Player/Position/X", 7.0)
	state.write()
	assert_float(state.get_var("Player/Position/X", 0.0)).is_equal(7.0)
	assert_bool(not FileAccess.file_exists(state.variables_file_name)).is_true()
	state.free()
