extends SceneTree
# Verify that the buildings stored in a TWM tile triangulate correctly the same
# way the demo's buildings.gd renders roofs (Geometry2D.triangulate_polygon).
# A failed/partial triangulation = no roof = walls-only "torus" look.
#
# Usage: godot --headless --path . -s res://tools/check_building_roofs.gd -- <x> <y> [<x> <y> ...]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args = OS.get_cmdline_user_args()
	var tiles = []
	if args.size() >= 2:
		tiles = [[int(args[0]), int(args[1])]]
		for i in range(2, args.size() - 1, 2):
			tiles.append([int(args[i]), int(args[i + 1])])
	else:
		tiles = [[33410, 22127]]
	for t in tiles:
		_check(t[0], t[1])
	quit(0)

func _check(x: int, y: int) -> void:
	var f = FileAccess.open("user://tiles3d/twm/tile_16_%d_%d.twm" % [x, y], FileAccess.READ)
	if f == null:
		print("tile %d_%d: no twm file" % [x, y])
		return
	var id = f.get_16()
	var ver = f.get_8()
	var n_buildings = f.get_16()
	var failures = 0
	var partial = 0
	for i in range(n_buildings):
		var height = f.get_8()
		var n = f.get_16()
		var ring = PackedVector2Array()
		for j in range(n):
			ring.append(Vector2(f.get_float(), f.get_float()))
		var idx = Geometry2D.triangulate_polygon(ring)
		var expected = max(0, (ring.size() - 2)) * 3
		if idx.size() < expected:
			var tri_area = _triangles_area(ring, idx)
			var poly_area = abs(_polygon_area(ring))
			var coverage = tri_area / poly_area if poly_area > 0 else 0.0
			if idx.size() == 0:
				failures += 1
				print("  FAIL bld h=%d n=%d: triangulate=0 (expected %d)  area=%.0f" % [height, n, expected, poly_area])
			else:
				partial += 1
				print("  PARTIAL bld h=%d n=%d: tris=%d/%d  coverage=%.1f%%  area=%.0f" % [height, n, idx.size(), expected, 100 * coverage, poly_area])
	print("tile %d_%d (v%d): %d buildings, %d roof failures, %d partial" % [x, y, ver, n_buildings, failures, partial])
	f.close()

func _polygon_area(ring: PackedVector2Array) -> float:
	var a = 0.0
	for i in range(ring.size()):
		var p1 = ring[(i - 1) if (i > 0) else (ring.size() - 1)]
		var p2 = ring[i]
		a += p1.x * p2.y - p1.y * p2.x
	return 0.5 * a

func _triangles_area(ring: PackedVector2Array, idx: PackedInt32Array) -> float:
	var a = 0.0
	for i in range(0, idx.size(), 3):
		a += 0.5 * abs(
			ring[idx[i]].x * (ring[idx[i + 1]].y - ring[idx[i + 2]].y) +
			ring[idx[i + 1]].x * (ring[idx[i + 2]].y - ring[idx[i]].y) +
			ring[idx[i + 2]].x * (ring[idx[i]].y - ring[idx[i + 1]].y))
	return a
