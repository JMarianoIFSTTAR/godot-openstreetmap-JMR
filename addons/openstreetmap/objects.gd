## Instances scene objects at point positions from tile data.
##
## Unlike `multi_mesh.gd` (which uses a single mesh), this renderer instantiates
## full scenes. The scene for each position is selected by
## `int(x + y) % scenes.size()`, rather than round-robin. Cached instances may be
## reused across updates; `translate` and `rotate_y` act on existing transforms,
## so their changes accumulate when an instance is reused.
extends Node3D

## Which object category to render. Maps to keys in the tile data dictionary.
@export_enum("Trees", "Traffic lights", "Postboxes", "Fountains", "Bus stops", "Street lamps", "Benches") var object_type: int = 0
## Scenes to instantiate; must be nonempty. Each entry is a PackedScene, selected
## by `int(x + y) % scenes.size()` rather than round-robin.
@export var scenes : Array = []

var objects = []

const OBJECT_NAMES = [ "trees", "traffic_lights", "postboxes", "fountains", "bus_stops", "street_lamps", "benches" ]

func _ready():
	for i in range(scenes.size()):
		objects.append([])

## Populates the scene with object instances from tile data.
##
## `data` must contain a PackedVector2Array under the key matching `object_type`.
## Removes all existing children first. Each position selects a scene with
## `int(x + y) % scenes.size()`; `scenes` must be nonempty. Cached instances are
## reused when available, otherwise new ones are instantiated. The requested
## translation is `(x, 0, y)` and Y rotation is `(x + y) * 6.28` radians, but
## `translate` and `rotate_y` modify existing transforms, so repeated use
## accumulates both instead of resetting the object's transform.
func update_data(data):
	var choice = scenes.size()
	for c in get_children():
		remove_child(c)
	var object_count = PackedInt32Array()
	for i in range(choice):
		object_count.append(0)
	for p in data[OBJECT_NAMES[object_type]]:
		var object_index = int(p.x+p.y) % choice
		if object_count[object_index] == objects[object_index].size():
			objects[object_index].append(scenes[object_index].instantiate()) #TODO
		var object = objects[object_index][object_count[object_index]]
		object_count[object_index] += 1
		object.translate(Vector3(p.x, 0, p.y))
		object.rotate_y((p.x+p.y)*6.28)
		add_child(object)
