## Instances scene objects at point positions from tile data.
##
## Unlike `multi_mesh.gd` (which uses a single mesh), this renderer instantiates
## full scenes. The scene for each position is selected by
## `int(x + y) % scenes.size()`, rather than round-robin. Cached instances may be
## reused across updates. Each instance transform is reset before reuse, and
## unused instances are freed so the pool stays bounded by the current data.
extends Node3D

const OBJECT_POSITIONING = preload("res://addons/openstreetmap/object_positioning.gd")

## Which object category to render. Maps to keys in the tile data dictionary.
@export_enum("Trees", "Traffic lights", "Postboxes", "Fountains", "Bus stops", "Street lamps", "Benches", "Railway stations", "Railway halts", "Railway tram stops") var object_type: int = 0
## Scenes to instantiate; must be nonempty. Each entry is a PackedScene, selected
## by `int(x + y) % scenes.size()` rather than round-robin.
@export var scenes : Array = []
## Road ribbon settings used only to place traffic lights beside carriageways.
## Match the configured `roads_poly.gd` lane width and border width.
@export var traffic_light_lane_width : float = 1.5
@export var traffic_light_border_width : float = 0.0
## Extra world-unit clearance beyond the estimated road ribbon edge.
@export var traffic_light_clearance : float = 1.0

var objects := []

const OBJECT_NAMES = [ "trees", "traffic_lights", "postboxes", "fountains", "bus_stops", "street_lamps", "benches", "railway_stations", "railway_halts", "railway_tram_stops" ]

func _ready():
	for i in range(scenes.size()):
		objects.append([])

## Populates the scene with object instances from tile data.
##
## `data` must contain a PackedVector2Array under the key matching `object_type`.
## Removes all existing children first. Each position selects a scene with
## `int(x + y) % scenes.size()`; `scenes` must be nonempty. Cached instances are
## reused when available, otherwise new ones are instantiated. Before applying
## the translation and Y rotation `(x + y) * 6.28` radians, each instance
## transform is reset to identity. Traffic lights use a road-aware roadside
## translation from `object_positioning.gd`; all other categories retain their
## raw `(x, 0, y)` position. Scene selection and rotation use the source point.
## Unused cached instances are freed after the update, bounding each pool by
## the current object count.
## Traceability: OBJECT-RENDER.
## Wiki registry: OSM-POINTS.
func update_data(data):
	var choice := scenes.size()
	for c in get_children():
		remove_child(c)
	var object_count := PackedInt32Array()
	for i in range(choice):
		object_count.append(0)
	var roads: Variant = data.get("roads", [])
	for p in data[OBJECT_NAMES[object_type]]:
		var render_position: Vector2 = p
		if object_type == 1:
			render_position = OBJECT_POSITIONING.traffic_light_position(
				p, roads, traffic_light_lane_width, traffic_light_border_width, traffic_light_clearance
			)
		var object_index := int(p.x+p.y) % choice
		if object_count[object_index] == objects[object_index].size():
			objects[object_index].append(scenes[object_index].instantiate()) #TODO
		var object: Variant = objects[object_index][object_count[object_index]]
		object_count[object_index] += 1
		object.transform = Transform3D.IDENTITY
		object.translate(Vector3(render_position.x, 0, render_position.y))
		object.rotate_y((p.x+p.y)*6.28)
		add_child(object)
	for i in range(choice):
		while objects[i].size() > object_count[i]:
			var unused: Variant = objects[i].pop_back()
			unused.free()
