extends SceneTree
## Diagnostic: verify that building roofs in a TWM tile triangulate correctly.
##
## Mirrors the demo's `buildings.gd._roof_parts()` logic: every roof piece
## emitted by the renderer (full ring, or ring minus contained grass /
## artificial-turf pitches for open-air stadiums) must triangulate via
## `Geometry2D.triangulate_polygon()`. An untriangulated piece means no roof
## is generated — a walls-only "torus" look.
##
## Usage (project root, headless):
##   godot --headless --path . -s res://tools/check_building_roofs.gd -- <x> <y> [<x> <y> ...]
##
## Arguments (after `--`): zoom-16 tile coordinate pairs. Default: `33410 22127`.
##
## Prerequisites: TWM tile cache at `user://tiles3d/twm/tile_16_<x>_<y>.twm`.
## Runs in `-s` mode without autoloads; sport data is read directly from the
## binary tile file.
##
## Output: per-piece `FAIL` / `PARTIAL` lines and a per-tile summary on stdout.
## Diagnostic only: findings (failures, partial triangulations) are printed
## but do not affect the exit status. Normal completion always exits 0;
## malformed tile data or runtime errors are not assigned a reliable status.

## Sport surface ids, matching `osm.gd`.
const SURFACE_ARTIFICIAL_TURF = 4
const SURFACE_GRASS = 5
## A pitch counts as "contained" in a building when the clipped intersection
## covers at least this share of the pitch area.
const CONTAINMENT = 0.95
## The pitch must also cover at least this share of the building footprint,
## so small courts inside gyms stay roofed.
const MIN_BUILDING_SHARE = 0.10

var sport = []
var sport_surface = []
var failures = 0
var partial = 0

func _initialize() -> void:
	call_deferred("_run")

## Parses tile coordinate pairs from the command line and checks each tile.
## With no arguments, checks the default tile 33410 22127. Calls `quit(0)`
## after all tiles are processed, regardless of diagnostic findings.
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

## Reads one TWM tile from `user://tiles3d/twm/`, then checks every building
## roof piece for triangulation failures. Prints a per-tile summary line.
## Missing tile files are reported and skipped (not an error).
func _check(x: int, y: int) -> void:
	var f = FileAccess.open("user://tiles3d/twm/tile_16_%d_%d.twm" % [x, y], FileAccess.READ)
	if f == null:
		print("tile %d_%d: no twm file" % [x, y])
		return
	var id = f.get_16()
	var ver = f.get_8()
	var n_buildings = f.get_16()
	var buildings = []
	for i in range(n_buildings):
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
	sport = []
	sport_surface = []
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
	failures = 0
	partial = 0
	var opened = 0
	for b in buildings:
		if _check_roof_parts(b["ring"], b["height"]):
			opened += 1
	print("tile %d_%d (v%d): %d buildings, %d roof failures, %d partial, %d opened roofs" % [x, y, ver, n_buildings, failures, partial, opened])

## Triangulates each roof piece of one building and records failures.
##
## Returns `true` when the building has an "opened" roof (a real hole: the
## emitted roof area is smaller than the footprint because a pitch was
## stitched out). Prints `FAIL` when a piece does not triangulate at all and
## `PARTIAL` when triangulation covers only part of the piece area.
func _check_roof_parts(ring: PackedVector2Array, height: int) -> bool:
	var parts = _roof_parts(ring)
	for part in parts:
		var idx = Geometry2D.triangulate_polygon(part)
		var expected = max(0, (part.size() - 2)) * 3
		if idx.size() < expected:
			var tri_area = _triangles_area(part, idx)
			var poly_area = abs(_polygon_area(part))
			var coverage = tri_area / poly_area if poly_area > 0 else 0.0
			if idx.size() == 0:
				failures += 1
				print("  FAIL bld h=%d n=%d (piece %d pts): triangulate=0 (expected %d)  area=%.0f" % [height, ring.size(), part.size(), expected, poly_area])
			else:
				partial += 1
				print("  PARTIAL bld h=%d n=%d (piece %d pts): tris=%d/%d  coverage=%.1f%%  area=%.0f" % [height, ring.size(), part.size(), idx.size(), expected, 100 * coverage, poly_area])
	# An "opened" roof is a real hole: the emitted roof area is smaller than the
	# footprint (the stitched-in pitch is not covered).
	var roof_area = _polygons_area(parts)
	return roof_area < abs(_polygon_area(ring)) - 1.0

## Mirror of the demo's `buildings.gd._roof_parts()` with the sport section
## read from the file directly (no autoloads in `-s` mode). Returns the list
## of roof polygons: the full ring, or the ring with contained grass /
## artificial-turf pitches clipped out and holes stitched back in.
func _roof_parts(ring: PackedVector2Array) -> Array:
	var parts = [ring]
	if sport.size() == 0:
		return parts
	var ba = abs(_polygon_area(ring))
	if ba < 400.0:
		return parts
	for i in range(sport.size()):
		if sport_surface[i] != SURFACE_GRASS && sport_surface[i] != SURFACE_ARTIFICIAL_TURF:
			continue
		var pitch: PackedVector2Array = sport[i]
		if !_polygon_aabb(pitch).intersects(_polygon_aabb(ring)):
			continue
		var inter_area = _polygons_area(Geometry2D.intersect_polygons(ring, pitch))
		var pa = abs(_polygon_area(pitch))
		if pa > 0.0 && inter_area >= CONTAINMENT * pa && inter_area >= MIN_BUILDING_SHARE * ba:
			var next_parts = []
			for part in parts:
				next_parts.append_array(Geometry2D.clip_polygons(part, pitch))
			parts = next_parts
	return _solid_roofs(parts, ring)

## Splits clipped polygons into positive-area solids and negative-area holes.
## Returns the solid pieces with all holes stitched into the largest outer
## ring, or the fallback ring when no positive piece remains.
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

## Stitches a hole into the outer ring using the closest pair of vertices as
## a bridge (two coincident edges). The resulting simple polygon triangulates
## to exactly outer minus hole; bridge triangles have zero area.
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

func _polygon_aabb(polygon: PackedVector2Array) -> Rect2:
	var aabb = Rect2(polygon[0], Vector2.ZERO)
	for p in polygon:
		aabb = aabb.expand(p)
	return aabb

func _polygon_area(ring: PackedVector2Array) -> float:
	var a = 0.0
	for i in range(ring.size()):
		var p1 = ring[(i - 1) if (i > 0) else (ring.size() - 1)]
		var p2 = ring[i]
		a += p1.x * p2.y - p1.y * p2.x
	return 0.5 * a

func _polygons_area(polys) -> float:
	var a = 0.0
	for p in polys:
		a += abs(_polygon_area(p))
	return a

func _triangles_area(ring: PackedVector2Array, idx: PackedInt32Array) -> float:
	var a = 0.0
	for i in range(0, idx.size(), 3):
		a += 0.5 * abs(
			ring[idx[i]].x * (ring[idx[i + 1]].y - ring[idx[i + 2]].y) +
			ring[idx[i + 1]].x * (ring[idx[i + 2]].y - ring[idx[i]].y) +
			ring[idx[i + 2]].x * (ring[idx[i]].y - ring[idx[i + 1]].y))
	return a
