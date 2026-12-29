## 2D debug/preview renderer for tile ground data.
##
## Draws water, grass, parking, sport surfaces, filled black building footprints,
## and red road ribbons with circular endpoint caps into a SubViewport. The result
## is captured as a texture and used as the ground splatmap by `ground.gd` and
## `details.gd`. Runs in the editor (`@tool`). Coordinates are tile-local
## world units; the node is scaled to fit the parent viewport.
@tool
extends Node2D

## Tile data dictionary to draw. Setting triggers a redraw.
var data: Variant = null : set = set_data

func _ready():
	queue_redraw()

## Sets the tile data dictionary and queues a redraw.
func set_data(d):
	data = d
	queue_redraw()

## Draws all ground layers: water (blue), grass (green), parking (grey),
## sport (default green; clay brown, acrylic blue, asphalt grey, artificial
## turf and grass green), buildings (filled black polygons), and roads (red
## ribbon segments with circular caps at both endpoints).
## Traceability: GROUND-DRAW.
func _draw():
	var empty_vec2_array := PackedVector2Array()
	var viewport_size: Variant = get_parent().size
	scale = Vector2(viewport_size.x/osm.TILE_SIZE, viewport_size.y/osm.TILE_SIZE)
	draw_rect(Rect2(0, 0, osm.TILE_SIZE, osm.TILE_SIZE), Color(0, 0, 0))
	if data == null:
		return
	_draw_water(empty_vec2_array)
	_draw_grass(empty_vec2_array)
	_draw_parking(empty_vec2_array)
	_draw_sport(empty_vec2_array)
	_draw_buildings(empty_vec2_array)
	_draw_roads(empty_vec2_array)


func _draw_water(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("water"):
		for w in data.water:
			draw_colored_polygon(w, Color(0.667, 0.827, 0.875), empty_vec2_array, null) # Careful: antialiasing
	if data.has("waterways"):
		for waterway in data.waterways:
			var points: Variant = waterway.get("points", PackedVector2Array())
			if points.size() > 1:
				draw_polyline(points, Color(0.667, 0.827, 0.875), 2.0)


func _draw_grass(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("grass"):
		for g in data.grass:
			draw_colored_polygon(g, Color(0, 1, 0), empty_vec2_array, null) # Careful: antialiasing


func _draw_parking(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("parking"):
		for p in data.parking:
			draw_colored_polygon(p, Color(0.72, 0.72, 0.74), empty_vec2_array, null) # Careful: antialiasing


func _draw_sport(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("sport"):
		for i in range(data.sport.size()):
			var s: Variant = data.sport[i]
			var col := Color(0.3, 0.62, 0.31)
			if data.has("sport_surface"):
				match data.sport_surface[i]:
					osm.SURFACE_CLAY:
						col = Color(0.78, 0.52, 0.36)
					osm.SURFACE_ACRYLIC:
						col = Color(0.25, 0.5, 0.8)
					osm.SURFACE_ASPHALT:
						col = Color(0.45, 0.45, 0.48)
					osm.SURFACE_ARTIFICIAL_TURF:
						col = Color(0.25, 0.55, 0.3)
					osm.SURFACE_GRASS:
						col = Color(0.3, 0.7, 0.3)
			draw_colored_polygon(s, col, empty_vec2_array, null) # Careful: antialiasing


func _draw_buildings(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("buildings"):
		for g in data.buildings:
			draw_colored_polygon(g.points, Color(0, 0, 0), empty_vec2_array, null) # Careful: antialiasing


func _draw_roads(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("roads"):
		for r in data.roads:
			var geometry := build_road_geometry(r)
			for polygon in geometry.polygons:
				draw_colored_polygon(polygon, Color(1, 0, 0), empty_vec2_array, null) # Careful: antialiasing
			for cap in geometry.caps:
				draw_circle(cap, geometry.width, Color(1, 0, 0))


func build_road_geometry(r) -> Dictionary:
	var point_count: Variant = r.points.size()
	if point_count < 2:
		return {"polygons": [], "caps": [], "width": 0.0}
	var is_cycleway: Variant = r.get("road_type", osm.ROAD_TYPE_NORMAL) == osm.ROAD_TYPE_CYCLEWAY
	var width: Variant = (max(1, r.width) * 0.5 + 1) * (0.25 if is_cycleway else 1.0)
	var normals := PackedVector2Array()
	for j in range(point_count):
		normals.append(Vector2(0, 0))
	for j in range(point_count-1):
		var n: Variant = (r.points[j+1]-r.points[j]).rotated(0.5*PI).normalized()
		normals[j] += n
		normals[j+1] += n
	var polygons := []
	var a2: Variant
	var n2: Variant
	for j in range(point_count):
		var a1: Variant = r.points[j]
		var n1: Variant = normals[j].normalized()*width
		if j != 0:
			var polygon := PackedVector2Array()
			polygon.append(a1-n1)
			polygon.append(a1+n1)
			polygon.append(a2+n2)
			polygon.append(a2-n2)
			if not Geometry2D.triangulate_polygon(polygon).is_empty():
				polygons.append(polygon)
		a2 = a1
		n2 = n1
	return {
		"polygons": polygons,
		"caps": [r.points[0], r.points[point_count-1]],
		"width": width,
	}
