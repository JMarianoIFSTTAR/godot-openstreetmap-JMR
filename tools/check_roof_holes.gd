extends SceneTree
# Dry-run of the "open-air stadium" roof logic implemented in the demo's
# buildings.gd: a building roof is opened (the contained pitch polygons are
# subtracted) when a grass / artificial-turf sport polygon sits essentially
# inside the building footprint. This tool reports, per tile, which buildings
# would get an opened roof and whether every resulting roof piece still
# triangulates (empty triangulation = no roof at all).
#
# Surface ids match osm.gd: 4 = artificial turf, 5 = grass.
# Usage: godot --headless --path . -s res://tools/check_roof_holes.gd [-- <x> <y> ...]

const SURFACE_ARTIFICIAL_TURF = 4
const SURFACE_GRASS = 5
# A pitch is "inside" a building when the clipped part covers >= this share of
# the pitch area, and the pitch is >= this share of the building area.
const CONTAINMENT = 0.95
const MIN_BUILDING_SHARE = 0.10

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args = OS.get_cmdline_user_args()
	if args.size() >= 2:
		for i in range(0, args.size() - 1, 2):
			_check(int(args[i]), int(args[i + 1]))
	else:
		var dir = DirAccess.open("user://tiles3d/twm")
		var names = []
		if dir != null:
			dir.list_dir_begin()
			while true:
				var fname = dir.get_next()
				if fname == "":
					break
				if fname.ends_with(".twm"):
					names.append(fname)
			dir.list_dir_end()
		else:
			print("no user://tiles3d/twm")
			quit(1)
			return
		names.sort()
		for fname in names:
			var parts = fname.trim_suffix(".twm").split("_")
			if parts.size() >= 4:
				_check(int(parts[2]), int(parts[3]))
	quit(0)

func _check(x: int, y: int) -> void:
	var path = "user://tiles3d/twm/tile_16_%d_%d.twm" % [x, y]
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		print("tile %d_%d: no twm file" % [x, y])
		return
	var id = f.get_16()
	var ver = f.get_8()
	var buildings = []
	for i in range(f.get_16()):
		var height = f.get_8()
		var n = f.get_16()
		var ring = PackedVector2Array()
		for j in range(n):
			ring.append(Vector2(f.get_float(), f.get_float()))
		buildings.append({ "height": height, "ring": ring })
	for area in ["grass", "water", "parking"]:
		for i in range(f.get_16()):
			var n = f.get_16()
			for j in range(n):
				f.get_float()
				f.get_float()
	var sport = []
	var sport_surface = []
	for i in range(f.get_16()):
		var surf = f.get_8()
		var n = f.get_16()
		var ring = PackedVector2Array()
		for j in range(n):
			ring.append(Vector2(f.get_float(), f.get_float()))
		if ring.size() > 2:
			sport.append(ring)
			sport_surface.append(surf)
	f.close()
	var opened = 0
	for b in buildings:
		var ring: PackedVector2Array = b["ring"]
		var ba = abs(_polygon_area(ring))
		if ba < 400.0:
			continue
		var holes = []
		for i in range(sport.size()):
			var surf = sport_surface[i]
			if surf != SURFACE_GRASS && surf != SURFACE_ARTIFICIAL_TURF:
				continue
			var inter = Geometry2D.intersect_polygons(ring, sport[i])
			var ia = _polys_area(inter)
			var sa = abs(_polygon_area(sport[i]))
			if sa > 0.0 && ia >= CONTAINMENT * sa && ia >= MIN_BUILDING_SHARE * ba:
				holes.append(i)
		if holes.size() == 0:
			continue
		# Dry-run the actual clipping and triangulation (mirrors buildings.gd:
		# negative-area pieces are holes stitched back into the roof boundary).
		var parts = [ring]
		for h in holes:
			var next_parts = []
			for part in parts:
				next_parts.append_array(Geometry2D.clip_polygons(part, sport[h]))
				parts = next_parts
		var roofs = _solid_roofs(parts, ring)
		var bad = 0
		for part in roofs:
			if Geometry2D.triangulate_polygon(part).size() == 0:
				bad += 1
		opened += 1
		var holes_area = 0.0
		for h in holes:
			holes_area += abs(_polygon_area(sport[h]))
		print("OPEN tile_16_%d_%d bld h=%d area=%.0f m2 <- sport%s (%.0f m2) -> %d roof pieces, %d untriangulated" % [
			x, y, b["height"], ba, holes, holes_area, roofs.size(), bad])
	print("tile_16_%d_%d (v%d): %d buildings, %d opened roofs" % [x, y, ver, buildings.size(), opened])

func _solid_roofs(solids: Array, fallback: PackedVector2Array) -> Array:
	var positive = []
	var negative = []
	for s in solids:
		if _polygon_area(s) >= 0.0:
			positive.append(s)
		else:
			negative.append(s)
	if positive.is_empty():
		return [fallback]
	if negative.is_empty():
		return positive
	var outer = positive[0]
	for px in positive:
		if abs(_polygon_area(px)) > abs(_polygon_area(outer)):
			outer = px
	var roofs = []
	for px in positive:
		if px != outer:
			roofs.append(px)
	roofs.append(_stitch_holes(outer, negative))
	return roofs

func _stitch_holes(outer: PackedVector2Array, holes: Array) -> PackedVector2Array:
	var poly = outer
	for hole in holes:
		poly = _stitch_hole(poly, hole)
	return poly

func _stitch_hole(outer: PackedVector2Array, hole: PackedVector2Array) -> PackedVector2Array:
	var best = INF
	var oi = 0
	var hi = 0
	for i in range(outer.size()):
		for j in range(hole.size()):
			var d = outer[i].distance_squared_to(hole[j])
			if d < best:
				best = d
				oi = i
				hi = j
	var n = outer.size()
	var m = hole.size()
	var stitched = PackedVector2Array()
	for k in range(n + 1):
		stitched.append(outer[(oi + k) % n])
	for k in range(m + 1):
		stitched.append(hole[(hi + k) % m])
	return stitched

func _polygon_area(ring: PackedVector2Array) -> float:
	var a = 0.0
	for i in range(ring.size()):
		var p1 = ring[(i - 1) if (i > 0) else (ring.size() - 1)]
		var p2 = ring[i]
		a += p1.x * p2.y - p1.y * p2.x
	return 0.5 * a

func _polys_area(polys) -> float:
	var a = 0.0
	for p in polys:
		a += abs(_polygon_area(p))
	return a
