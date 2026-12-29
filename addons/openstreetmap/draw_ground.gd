## 2D debug/preview renderer for tile ground data.
##
## Draws water, grass, parking, sport surfaces and building footprints into a
## SubViewport. The original splatmask colors are used by default; `osm_palette`
## selects the measured OpenStreetMap demo colors. When `draw_roads` is enabled,
## road ribbons with circular endpoint caps are also drawn. The result is captured
## as a texture and used as the ground splatmap by `ground.gd` and `details.gd`. Runs in the
## editor (`@tool`). Coordinates are tile-local world units; the node is scaled
## to fit the parent viewport.
@tool
extends Node2D

## Whether road ribbons are painted into the ground splatmap.
@export var draw_roads := true
## Whether to draw the measured OpenStreetMap demo palette instead of the
## original splatmask colors. Disabled by default for addon compatibility.
@export var osm_palette := false

const OSM_BACKGROUND = Color(0.878431, 0.874510, 0.874510) # #E0DFDF
const OSM_GREY = Color(0.933333, 0.933333, 0.933333) # #EEEEEE, parking
const OSM_BUILDING = Color(0.850980, 0.815686, 0.788235) # #D9D0C9
const OSM_PARK = Color(0.784314, 0.980392, 0.8) # #C8FACC
const OSM_LIGHT_GREY = Color(0.933333, 0.933333, 0.933333) # #EEEEEE
const OSM_ROAD_MAJOR = Color(0.988235, 0.839216, 0.643137) # #FCD6A4
const OSM_ROAD_NORMAL = Color(0.968627, 0.980392, 0.749020) # #F7FABF
const OSM_ROAD_MINOR = Color(1.0, 1.0, 1.0) # #FFFFFF
const OSM_WATER = Color(0.666667, 0.827451, 0.874510) # #AAD3DF

## Tile data dictionary to draw. Setting triggers a redraw.
var data: Variant = null : set = set_data


func _palette_color(original: Color, osm_color: Color) -> Color:
	return osm_color if osm_palette else original

func _ready():
	queue_redraw()

## Sets the tile data dictionary and queues a redraw.
func set_data(d):
	data = d
	queue_redraw()

## Draws all ground layers with either the legacy splatmask colors or the
## optional OSM palette. Roads are included when `draw_roads` is enabled.
## Traceability: GROUND-DRAW.
## Wiki registry: GROUND-DRAW, OSM-AREAS.
func _draw():
	var empty_vec2_array := PackedVector2Array()
	var viewport_size: Variant = get_parent().size
	scale = Vector2(viewport_size.x/osm.TILE_SIZE, viewport_size.y/osm.TILE_SIZE)
	draw_rect(
		Rect2(0, 0, osm.TILE_SIZE, osm.TILE_SIZE),
		_palette_color(Color(0, 0, 0), OSM_BACKGROUND)
	)
	if data == null:
		return
	_draw_water(empty_vec2_array)
	_draw_grass(empty_vec2_array)
	_draw_parking(empty_vec2_array)
	_draw_sport(empty_vec2_array)
	_draw_buildings(empty_vec2_array)
	if draw_roads:
		_draw_roads(empty_vec2_array)


func _draw_water(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("water"):
		for w in data.water:
			draw_colored_polygon(w, _palette_color(Color(0.667, 0.827, 0.875), OSM_WATER), empty_vec2_array, null) # Careful: antialiasing
	if data.has("waterways"):
		for waterway in data.waterways:
			var points: Variant = waterway.get("points", PackedVector2Array())
			if points.size() > 1:
				draw_polyline(points, _palette_color(Color(0.667, 0.827, 0.875), OSM_WATER), 2.0)


func _draw_grass(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("grass"):
		for g in data.grass:
			draw_colored_polygon(g, _palette_color(Color(0, 1, 0), OSM_PARK), empty_vec2_array, null) # Careful: antialiasing


func _draw_parking(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("parking"):
		for p in data.parking:
			draw_colored_polygon(p, _palette_color(Color(0.72, 0.72, 0.74), OSM_GREY), empty_vec2_array, null) # Careful: antialiasing


func _draw_sport(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("sport"):
		for i in range(data.sport.size()):
			var s: Variant = data.sport[i]
			var col := _palette_color(Color(0.3, 0.62, 0.31), OSM_PARK)
			if data.has("sport_surface"):
				match data.sport_surface[i]:
					osm.SURFACE_CLAY:
						col = _palette_color(Color(0.78, 0.52, 0.36), OSM_ROAD_MAJOR)
					osm.SURFACE_ACRYLIC:
						col = _palette_color(Color(0.25, 0.5, 0.8), OSM_WATER)
					osm.SURFACE_ASPHALT:
						col = _palette_color(Color(0.45, 0.45, 0.48), OSM_LIGHT_GREY)
					osm.SURFACE_ARTIFICIAL_TURF:
						col = _palette_color(Color(0.25, 0.55, 0.3), OSM_PARK)
					osm.SURFACE_GRASS:
						col = _palette_color(Color(0.3, 0.7, 0.3), OSM_PARK)
			draw_colored_polygon(s, col, empty_vec2_array, null) # Careful: antialiasing


func _draw_buildings(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("buildings"):
		for g in data.buildings:
			draw_colored_polygon(g.points, _palette_color(Color(0, 0, 0), OSM_BUILDING), empty_vec2_array, null) # Careful: antialiasing


func _road_color(r) -> Color:
	if not osm_palette:
		return Color(1, 0, 0)
	var road_class: Variant = r.get("road_class", osm.ROAD_CLASS_NORMAL)
	if road_class == osm.ROAD_CLASS_MAJOR or road_class == osm.ROAD_CLASS_PRIMARY:
		return OSM_ROAD_MAJOR
	if road_class == osm.ROAD_CLASS_MINOR:
		return OSM_ROAD_MINOR
	return OSM_ROAD_NORMAL


func _draw_roads(empty_vec2_array: PackedVector2Array) -> void:
	if data.has("roads"):
		for r in data.roads:
			var geometry := build_road_geometry(r)
			var road_color := _road_color(r)
			for polygon in geometry.polygons:
				draw_colored_polygon(polygon, road_color, empty_vec2_array, null) # Careful: antialiasing
			for cap in geometry.caps:
				draw_circle(cap, geometry.width, road_color)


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
