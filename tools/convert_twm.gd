extends SceneTree
## Regenerates TWM tiles from cached OSM files using the current
## `osm.TWM_VERSION`.
##
## Must be run from the project root (`godot --path .`) so that project
## autoloads are set up; the `osm` autoload is resolved via the scene tree
## (`root.get_node("osm")`), not as a global identifier.
##
## Usage (project root, headless):
##   godot --headless --path . -s res://tools/convert_twm.gd
##   godot --headless --path . -s res://tools/convert_twm.gd -- <x> <y>
##
## Arguments (after `--`): optional zoom-16 tile coordinate pair. With no
## arguments, every `.osm` file in the cache is converted (filenames must
## follow the `tile_16_<x>_<y>.osm` form).
##
## Prerequisites: OSM XML cache at `user://tiles3d/osm/`. The output directory
## `user://tiles3d/twm/` must already exist and be writable — it is not
## created by this script.
##
## Output: `[twm]` progress lines on stdout with per-tile version and timing,
## plus a final summary. Exit status: only the no-argument branch has an
## explicit `quit(1)` (when the OSM cache directory cannot be opened).
## Single-tile mode does not check whether the OSM directory or input file
## exists before calling `gen_twm()`. `_convert_one()` currently always
## returns `true` regardless of whether conversion succeeded, and the `ok`
## counter in batch mode counts attempted conversions, not confirmed successes.

func _initialize() -> void:
	call_deferred("_convert")

## Entry point: parses command-line arguments and resolves the `osm` autoload
## from the scene tree. With `x y` arguments, converts a single tile without
## checking that the OSM directory or input file exists. Without arguments,
## scans the OSM cache directory (quits with code 1 if it cannot be opened)
## and converts each `.osm` file. The `ok` counter counts conversion
## attempts, not confirmed successes. Always ends with `quit(0)` except for
## the no-argument directory-open failure path.
func _convert() -> void:
	var args = OS.get_cmdline_user_args()
	var osm_mod = root.get_node("osm")
	var osm_dir = "user://tiles3d/osm"
	var twm_dir = "user://tiles3d/twm"
	var t_total = Time.get_ticks_usec()
	var ok = 0
	var failed = []
	if args.size() >= 2:
		var x = int(args[0])
		var y = int(args[1])
		_convert_one(osm_mod, osm_dir, twm_dir, x, y)
		ok = 1
	else:
		var dir = DirAccess.open(osm_dir)
		if dir == null:
			print("[twm] ERROR: cannot open ", osm_dir)
			quit(1)
			return
		var names = []
		dir.list_dir_begin()
		while true:
			var fname = dir.get_next()
			if fname == "":
				break
			if fname.ends_with(".osm"):
				names.append(fname)
		dir.list_dir_end()
		names.sort()
		for fname in names:
			var parts = fname.trim_suffix(".osm").split("_")
			if parts.size() < 4:
				print("[twm] skip unexpected name: ", fname)
				continue
			var x = int(parts[2])
			var y = int(parts[3])
			if !_convert_one(osm_mod, osm_dir, twm_dir, x, y):
				failed.append(fname)
			ok += 1
	print("[twm] done: %d tile(s) converted in %.1f s, failed=%s" % [
		ok, (Time.get_ticks_usec()-t_total)/1e6, failed])
	quit(0)

## Converts a single tile by calling `osm.gen_twm()` with paths under
## `user://tiles3d/osm/` and `user://tiles3d/twm/`. Does not verify that the
## input file exists or that the output directory is writable. Currently
## always returns `true` without checking the result of `gen_twm()`.
func _convert_one(osm_mod, osm_dir, twm_dir, x, y) -> bool:
	var base = "tile_16_%d_%d" % [x, y]
	var t0 = Time.get_ticks_usec()
	osm_mod.gen_twm(osm_dir + "/" + base + ".osm", twm_dir + "/" + base + ".twm", x, y)
	print("[twm] %s -> v%d in %.1f ms" % [base, osm_mod.TWM_VERSION, (Time.get_ticks_usec()-t0)/1000.0])
	return true
