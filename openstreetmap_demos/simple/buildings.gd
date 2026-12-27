## Generates 3D building meshes from parsed, tile-local TWM map data.
## Creates walls and flat roofs from building footprints; each building's
## "height" is a storey count converted to meters via building_height.
## Handles open-air stadiums by conditionally subtracting pitch areas
## from roof polygons (see _roof_parts for the exact thresholds).
extends MeshInstance3D

## Metres per storey used to convert the TWM levels to a flat-slab height.
@export var building_height : float = 3.0

## Material applied to building walls.
@export var building_wall_material : Material

## Material applied to building roofs.
@export var building_roof_material : Material

## Generates building meshes from parsed tile-local TWM map data.
## Called by the map generator when building data is available.
## @param data Dictionary containing a "buildings" array. Each building has
##   "points" (PackedVector2Array footprint in tile coordinates) and "height"
##   (storey count, multiplied by building_height meters per storey).
##   May also contain "sport" and "sport_surface" arrays for stadium roof
##   detection. A roof opening is only carved when the building footprint
##   area is >= 400 (tile units squared), the sport surface is grass (5)
##   or artificial turf (4), and the pitch intersection covers >= 95% of
##   the pitch area and >= 10% of the building footprint area.
func update_data(data):
	var generated_mesh = ArrayMesh.new()
	var flat_roofs = meshes.Polygons.new()
	var building_walls = meshes.Walls.new(false, false)
	#
	# Create buildings
	#
	for b in data.buildings:
		var polygon = b.points
		var h = b.height * building_height
		var roof_parts = _roof_parts(polygon, data)
		for part in roof_parts:
			flat_roofs.add(part, h)
		building_walls.add(polygon, null, h, 0.5, 0, 0.25)
	building_walls.add_to_mesh(generated_mesh, building_wall_material)
	flat_roofs.add_to_mesh(generated_mesh, building_roof_material)
	call_deferred("on_updated", generated_mesh)

# A stadium is roofed over the stands only, its field is open to the sky: when
# a grass / artificial-turf pitch sits essentially inside a building footprint,
# the pitch is subtracted from the roof so the turf stays visible through the
# building (open-air stadium instead of a fully covered slab).
func _roof_parts(polygon: PackedVector2Array, data) -> Array:
	var solids = [polygon]
	var ba = abs(_polygon_area(polygon))
	if ba >= 400.0 && data.has("sport") && data.has("sport_surface"):
		for i in range(data.sport.size()):
			var surf = data.sport_surface[i]
			if surf != osm.SURFACE_GRASS && surf != osm.SURFACE_ARTIFICIAL_TURF:
				continue
			var pitch: PackedVector2Array = data.sport[i]
			if !_polygon_aabb(pitch).intersects(_polygon_aabb(polygon)):
				continue
			var inter_area = _polygons_area(Geometry2D.intersect_polygons(polygon, pitch))
			var pa = abs(_polygon_area(pitch))
			# The pitch must be (almost) entirely inside the footprint and be a
			# meaningful part of the building, so small courts inside gyms and
			# incidental overlaps with surrounding fields stay roofed.
			if pa > 0.0 && inter_area >= 0.95 * pa && inter_area >= 0.10 * ba:
				var next_solids = []
				for s in solids:
					next_solids.append_array(Geometry2D.clip_polygons(s, pitch))
				solids = next_solids
	return _solid_roofs(solids, polygon)

# Geometry2D.clip_polygons returns the kept region as positive-area polygons and
# the punched holes as separate negative-area ("reversed winding") polygons.
# Geometry2D.triangulate_polygon ignores holes and would fill the pitch back in,
# so holes are stitched back into the roof boundary with two coincident bridge
# edges (classic ear-clipping "bridge"): the resulting simple polygon
# triangulates to exactly roof minus pitch, the bridge triangles degenerate to
# zero area so they stay invisible.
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
	# Closest pair of vertices between the roof boundary and the hole becomes
	# the bridge. The outer loop is walked as-is, then the hole loop is walked
	# in the same stored direction, then the polygon closes along the coincident
	# bridge edges.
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

func _polygon_area(polygon: PackedVector2Array) -> float:
	var a = 0.0
	for i in range(polygon.size()):
		var p1 = polygon[(i - 1) if (i > 0) else (polygon.size() - 1)]
		var p2 = polygon[i]
		a += p1.x * p2.y - p1.y * p2.x
	return 0.5 * a

func _polygons_area(polygons) -> float:
	var a = 0.0
	for p in polygons:
		a += abs(_polygon_area(p))
	return a

## Assigns the generated mesh to this MeshInstance3D.
## Called deferred after update_data finishes mesh generation.
## @param generated_mesh The ArrayMesh to display.
func on_updated(generated_mesh):
	mesh = generated_mesh

