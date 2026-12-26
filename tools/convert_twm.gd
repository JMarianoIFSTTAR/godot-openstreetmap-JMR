extends SceneTree
# Regenerate TWM tiles from the cached OSM files with the current
# osm.TWM_VERSION. Use the `osm` autoload (from the tree, since the global
# identifier is not injected for the main script in -s mode).
#
# Usage (project root): godot --headless --path . -s res://tools/convert_twm.gd
#   no args            -> convert every cached .osm tile
#   -- x y             -> convert a single tile (e.g. `-- 33410 22127`)
#
# Note: convert_twm.gd must live inside res:// (tools/) so the project
# autoloads are set up when it runs.

func _initialize() -> void:
	call_deferred("_convert")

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

func _convert_one(osm_mod, osm_dir, twm_dir, x, y) -> bool:
	var base = "tile_16_%d_%d" % [x, y]
	var t0 = Time.get_ticks_usec()
	osm_mod.gen_twm(osm_dir + "/" + base + ".osm", twm_dir + "/" + base + ".twm", x, y)
	print("[twm] %s -> v%d in %.1f ms" % [base, osm_mod.TWM_VERSION, (Time.get_ticks_usec()-t0)/1000.0])
	return true
