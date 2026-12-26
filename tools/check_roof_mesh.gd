extends SceneTree
# Verify the roof mesh the demo's buildings.gd actually emits for the stadium
# tile: the roof triangles must cover the roof ring (building minus pitch) and
# must NOT cover the pitch (open-air stadium). Instantiates buildings.tscn and
# feeds it the real TWM data, then inspects the generated ArrayMesh.
# Usage: godot --headless --path . -s res://tools/check_roof_mesh.gd -- 33410 22127

var building_i = -1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args = OS.get_cmdline_user_args()
	var x = int(args[0]) if args.size() >= 1 else 33410
	var y = int(args[1]) if args.size() >= 2 else 22127
	var data = {}
	_load_twm(x, y, data)
	var ring: PackedVector2Array = data.buildings[building_i].points
	var pitch = _find_pitch(data, ring)
	# Feed the renderer with only the stadium + its pitch so the roofs mesh is
	# not polluted by the rest of the city.
	var isolated = {
		buildings = [{ "height": data.buildings[building_i].height, "points": ring }],
		sport = [pitch],
		sport_surface = [5],
	}
	var ps = load("res://openstreetmap_demos/simple/buildings.tscn")
	var inst = ps.instantiate()
	root.add_child(inst)
	inst.update_data(isolated)
	await process_frame
	await process_frame
	# surfaces: 0 = walls, 1 = flat roofs
	var roofs = _surface_triangles(inst.mesh, 1)
	var total = 0.0
	var on_pitch = 0.0
	for t in roofs:
		total += _tri_area(t)
		var c = (t[0] + t[1] + t[2]) / 3.0
		if Geometry2D.is_point_in_polygon(c, pitch):
			on_pitch += _tri_area(t)
	var ba = abs(_polygon_area(ring))
	var pa = abs(_polygon_area(pitch))
	print("building area %.0f, pitch area %.0f, roof triangles %d, roof total %.0f (expect ~%.0f)" % [
		ba, pa, roofs.size(), total, ba - pa])
	print("roof area over the pitch: %.1f (%.2f%% of pitch) -> must be ~0" % [on_pitch, 100 * on_pitch / pa])
	# debug: clip pieces
	var pieces = []
	for part in Geometry2D.clip_polygons(ring, pitch):
		pieces.append(abs(_polygon_area(part)))
	var tri_on_ring = 0
	var tri_outside = 0
	for t in roofs:
		var c = (t[0] + t[1] + t[2]) / 3.0
		if Geometry2D.is_point_in_polygon(c, ring):
			tri_on_ring += 1
		else:
			tri_outside += 1
	print("clip pieces: %s | triangles centroid in ring: %d, outside: %d" % [pieces, tri_on_ring, tri_outside])
	quit(0)

func _find_pitch(data, ring: PackedVector2Array) -> PackedVector2Array:
	# grass (5) / artificial turf (4) sport polygon mostly inside the stadium
	for i in range(data.sport.size()):
		if data.sport_surface[i] != 5 && data.sport_surface[i] != 4:
			continue
		var inter = 0.0
		for p in Geometry2D.intersect_polygons(ring, data.sport[i]):
			inter += abs(_polygon_area(p))
		if inter > 0.5 * abs(_polygon_area(data.sport[i])):
			return data.sport[i]
	return data.sport[0]

func _load_twm(x: int, y: int, data) -> void:
	var f = FileAccess.open("user://tiles3d/twm/tile_16_%d_%d.twm" % [x, y], FileAccess.READ)
	f.get_16()
	f.get_8()
	data.buildings = []
	for i in range(f.get_16()):
		var height = f.get_8()
		var n = f.get_16()
		var ring = PackedVector2Array()
		for j in range(n):
			ring.append(Vector2(f.get_float(), f.get_float()))
		data.buildings.append({ "height": height, "points": ring })
	for area in ["grass", "water", "parking"]:
		data[area] = []
		for i in range(f.get_16()):
			var n = f.get_16()
			var ring = PackedVector2Array()
			for j in range(n):
				ring.append(Vector2(f.get_float(), f.get_float()))
			data[area].append(ring)
	data.sport = []
	data.sport_surface = []
	for i in range(f.get_16()):
		var surf = f.get_8()
		var n = f.get_16()
		var ring = PackedVector2Array()
		for j in range(n):
			ring.append(Vector2(f.get_float(), f.get_float()))
		data.sport.append(ring)
		data.sport_surface.append(surf)
	# locate the stadium: the biggest building (this tile only)
	var best = 0.0
	for i in range(data.buildings.size()):
		var a = abs(_polygon_area(data.buildings[i].points))
		if a > best:
			best = a
			building_i = i
	f.close()

func _surface_triangles(mesh, surface: int) -> Array:
	var arrays = mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var out = []
	for i in range(0, verts.size(), 3):
		out.append([Vector2(verts[i].x, verts[i].z),
			Vector2(verts[i + 1].x, verts[i + 1].z),
			Vector2(verts[i + 2].x, verts[i + 2].z)])
	return out

func _tri_area(t) -> float:
	var p0 = t[0]; var p1 = t[1]; var p2 = t[2]
	return 0.5 * abs(p0.x * (p1.y - p2.y) + p1.x * (p2.y - p0.y) + p2.x * (p0.y - p1.y))

func _polygon_area(ring: PackedVector2Array) -> float:
	var a = 0.0
	for i in range(ring.size()):
		var p1 = ring[(i - 1) if (i > 0) else (ring.size() - 1)]
		var p2 = ring[i]
		a += p1.x * p2.y - p1.y * p2.x
	return 0.5 * a
