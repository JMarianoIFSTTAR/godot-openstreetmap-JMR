extends SceneTree
## Diagnostic: dry-run of the "open-air stadium" roof logic from the demo's
## `buildings.gd`.
##
## A building roof is opened (contained pitch polygons subtracted) when a
## grass / artificial-turf sport polygon sits essentially inside the building
## footprint. This tool reports, per tile, which buildings would get an opened
## roof and whether every resulting roof piece still triangulates (an empty
## triangulation means no roof at all).
##
## Usage (project root, headless):
##   godot --headless --path . -s res://tools/check_roof_holes.gd [-- <x> <y> ...]
##
## Arguments (after `--`): zoom-16 tile coordinate pairs. With no arguments,
## every `.twm` file in the cache is checked (filenames must follow the
## canonical `tile_16_<x>_<y>.twm` form for coordinates to be parsed).
##
## Prerequisites: TWM tile cache at `user://tiles3d/twm/`.
##
## Output: `OPEN` lines per affected building and a per-tile summary on stdout.
## The `OPEN`/`bad`/`holes_area` values are heuristic diagnostics, not proof
## of complete hole removal. Exit status: 1 only in no-argument scan mode when
## the TWM directory cannot be opened; explicit missing tiles are reported
## and skipped with exit 0.

## Sport surface ids, matching `osm.gd`.
const SURFACE_ARTIFICIAL_TURF = 4
const SURFACE_GRASS = 5
## A pitch is "inside" a building when the clipped part covers at least this
## share of the pitch area, and the pitch covers at least this share of the
## building area (so small courts inside gyms stay roofed).
const CONTAINMENT = 0.95
const MIN_BUILDING_SHARE = 0.10

func _initialize() -> void:
	call_deferred("_run")

## Parses tile coordinate pairs from the command line. With no arguments,
## scans `user://tiles3d/twm/` for all `.twm` files and checks each one.
## In no-argument mode, quits with code 1 if the tile directory cannot be
## opened; otherwise always quits with code 0 (missing explicit tiles are
## printed and skipped).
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

## Reads one TWM tile and dry-runs the roof-hole logic on every building
## large enough to matter (footprint >= 400 m²). Prints an `OPEN` line for
## each building that would get an opened roof, plus a per-tile summary.
## A missing tile file is reported and skipped (not an error).
func _check(x: int, y: int) -> void:
	var path: String = "user://tiles3d/twm/tile_16_%d_%d.twm" % [x, y]
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		print("tile %d_%d: no twm file" % [x, y])
		return
	var data: Dictionary = _read_tile(f)
	f.close()
	var sport: Array = data["sport"]
	var opened: int = 0
	for b in data["buildings"]:
		var ring: PackedVector2Array = b["ring"]
		var ba: float = abs(_polygon_area(ring))
		if ba < 400.0:
			continue
		var holes: Array = _find_holes(ring, ba, data)
		if holes.is_empty():
			continue
		# Dry-run the actual clipping and triangulation (mirrors buildings.gd:
		# negative-area pieces are holes stitched back into the roof boundary).
		var stats: Dictionary = _roof_stats(ring, holes, sport)
		var roofs: Array = stats["roofs"]
		var bad: int = stats["bad"]
		opened += 1
		var holes_area: float = stats["holes_area"]
		print("OPEN tile_16_%d_%d bld h=%d area=%.0f m2 <- sport%s (%.0f m2) -> %d roof pieces, %d untriangulated" % [
			x, y, b["height"], ba, holes, holes_area, roofs.size(), bad])
	print("tile_16_%d_%d (v%d): %d buildings, %d opened roofs" % [x, y, data["version"], data["buildings"].size(), opened])

## Parses a TWM tile file into a dictionary with `version`, `buildings`
## (height + outer ring + inner hole rings), and `sport` / `sport_surface`
## arrays. Grass, water, and parking sections are skipped (their point data is
## read and discarded).
func _read_tile(f: FileAccess) -> Dictionary:
	f.get_16()
	var version: int = f.get_8()
	var buildings: Array = []
	for _i in range(f.get_16()):
		var height: int = f.get_8()
		var ring: PackedVector2Array = PackedVector2Array()
		for _j in range(f.get_16()):
			ring.append(Vector2(f.get_float(), f.get_float()))
		var holes: Array = []
		for _j in range(f.get_8()):
			var hole: PackedVector2Array = PackedVector2Array()
			for _k in range(f.get_16()):
				hole.append(Vector2(f.get_float(), f.get_float()))
			holes.append(hole)
		buildings.append({ "height": height, "ring": ring, "holes": holes })
	for _area in ["grass", "water", "parking"]:
		for _i in range(f.get_16()):
			for _j in range(f.get_16()):
				f.get_float()
				f.get_float()
	var sport: Array = []
	var sport_surface: Array = []
	for _i in range(f.get_16()):
		var surf: int = f.get_8()
		var ring: PackedVector2Array = PackedVector2Array()
		for _j in range(f.get_16()):
			ring.append(Vector2(f.get_float(), f.get_float()))
		if ring.size() > 2:
			sport.append(ring)
			sport_surface.append(surf)
	return { "version": version, "buildings": buildings, "sport": sport, "sport_surface": sport_surface }

## Returns the indices of sport polygons that would be cut out of the building
## ring: grass or artificial-turf surfaces whose intersection with the
## footprint covers ≥ `CONTAINMENT` of the pitch and ≥ `MIN_BUILDING_SHARE`
## of the building area.
func _find_holes(ring: PackedVector2Array, building_area: float, data: Dictionary) -> Array:
	var holes: Array = []
	var sport: Array = data["sport"]
	var sport_surface: Array = data["sport_surface"]
	for i in range(sport.size()):
		var surf: int = sport_surface[i]
		if surf != SURFACE_GRASS && surf != SURFACE_ARTIFICIAL_TURF:
			continue
		var inter: Array = Geometry2D.intersect_polygons(ring, sport[i])
		var ia: float = _polys_area(inter)
		var sa: float = abs(_polygon_area(sport[i]))
		if sa > 0.0 && ia >= CONTAINMENT * sa && ia >= MIN_BUILDING_SHARE * building_area:
			holes.append(i)
	return holes

## Dry-runs the clipping and triangulation for one building with the given
## hole indices. Returns a dictionary with `roofs` (resulting roof polygons),
## `bad` (count of pieces where `triangulate_polygon()` returns empty), and
## `holes_area` (total area of the sport polygons selected as holes). These
## are heuristic diagnostics — `bad == 0` does not prove complete hole removal.
func _roof_stats(ring: PackedVector2Array, holes: Array, sport: Array) -> Dictionary:
	var parts: Array = [ring]
	for h in holes:
		var next_parts: Array = []
		for part in parts:
			next_parts.append_array(Geometry2D.clip_polygons(part, sport[h]))
		parts = next_parts
	var roofs: Array = _solid_roofs(parts, ring)
	var bad: int = 0
	for part in roofs:
		if Geometry2D.triangulate_polygon(part).size() == 0:
			bad += 1
	var holes_area: float = 0.0
	for h in holes:
		holes_area += abs(_polygon_area(sport[h]))
	return { "roofs": roofs, "bad": bad, "holes_area": holes_area }

## Splits clipped polygons into positive-area solids and negative-area holes.
## Returns the solid pieces with holes stitched into the largest outer ring,
## or the fallback ring when no positive piece remains. Mirrors `buildings.gd`.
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
## a bridge (two coincident edges), producing a simple polygon that
## triangulates to outer minus hole.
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
