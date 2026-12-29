## Persists a dictionary of user and player values to `user://savedata.bin`.
##
## Values are loaded when the node is ready. `set_var()` changes only the
## in-memory dictionary; call `write()` to persist those changes. Keys starting
## with `Demo/` are transient and are excluded from disk reads and writes.
extends Node

const TRANSIENT_PREFIX = "Demo/"

## Configurable to allow isolated test fixtures; defaults to the real save path.
var variables_file_name := "user://savedata.bin"
@onready var savegame_key = null#"TW"+OS.get_unique_ID()
var variables: Variant = { "Player/Position/X": 0.0, "Player/Position/Y": 0.0 }

func _ready():
	read()


func _persistent_variables(source: Dictionary) -> Dictionary:
	var result: Dictionary = source.duplicate(true)
	for key in result.keys():
		if str(key).begins_with(TRANSIENT_PREFIX):
			result.erase(key)
	return result


# user configuration

## Returns a stored variable or a caller-provided default.
## [param n] Slash-separated variable name, such as `Player/Position/X`.
## [param d] Value returned when `n` is not present.
## [return] The stored value, or `d` if the name is absent.
func get_var(n, d):
	if variables.has(n):
		return variables[n]
	else:
		return d

## Stores a variable in the in-memory map.
## Use `write()` to persist the change to disk.
## [param n] Slash-separated variable name.
## [param v] Value to store.
func set_var(n, v):
	# Store a variable in the in‑memory map. The original placeholder was a no‑op
	# which broke scripts that relied on persisting the player position during
	# teleports. The implementation simply writes the value to the `variables`
	# dictionary; the data will be written to disk when `write()` is called.
	variables[n] = v

## Replaces the in-memory variables with the dictionary in the save file.
##
## If the file cannot be opened, the current dictionary is left unchanged.
## A successfully opened file is closed after reading.
func read():
#	if not FileAccess.file_exists(variables_file_name):
#		return # Read-Error, no save file detected

	var file := FileAccess.open(variables_file_name, FileAccess.READ)
	if file != null:
		variables = file.get_var()
		if variables is Dictionary:
			variables = _persistent_variables(variables)
		file.close()

## Writes the in-memory variables to the binary save file.
##
## Existing file contents are replaced. If the file cannot be opened, the
## method returns without writing and leaves the in-memory dictionary unchanged.
func write():
#	if not FileAccess.file_exists(variables_file_name):
#		return # Write-Error, no save file detected

	var file := FileAccess.open(variables_file_name, FileAccess.WRITE)
	if file != null:
		if variables is Dictionary:
			file.store_var(_persistent_variables(variables))
		else:
			file.store_var(variables)
		file.close()

## Clears the in-memory variables and attempts to persist the empty dictionary
## with `write()`. If the save file cannot be opened for writing, existing disk
## data is left unchanged.
func reset():
	variables = { }
	write()
