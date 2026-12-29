## Instances a single mesh at point positions from tile data using MultiMesh.
##
## Efficiently renders many copies of small objects (trees, benches, etc.) at
## the 2D positions stored in the tile data. Each instance gets a deterministic
## per-instance scale variation (±20%) derived from its position so objects keep
## a stable size across reloads.
extends MultiMeshInstance3D

const OBJECT_POSITIONING = preload("res://addons/openstreetmap/object_positioning.gd")

## Which object category to render. Maps to keys in the tile data dictionary.
@export_enum("Trees", "Traffic lights", "Postboxes", "Fountains", "Bus stops", "Street lamps", "Benches") var object_type: int = 0
## Mesh to instance at each position.
@export var mesh : Mesh
## Base scale of each instance (applied uniformly on X, Y, Z).
@export_range(0.1, 10.0, 0.1) var size: float = 1.0
## Road ribbon settings used only to place traffic lights beside carriageways.
## Match the configured `roads_poly.gd` lane width and border width.
@export var traffic_light_lane_width : float = 1.5
@export var traffic_light_border_width : float = 0.0
## Extra world-unit clearance beyond the estimated road ribbon edge.
@export var traffic_light_clearance : float = 1.0

const OBJECT_NAMES = [ "trees", "traffic_lights", "postboxes", "fountains", "bus_stops", "street_lamps", "benches" ]

func _ready():
	multimesh = MultiMesh.new()
	multimesh.mesh = mesh
	multimesh.transform_format = MultiMesh.TRANSFORM_3D

## Populates the MultiMesh from tile data.
##
## `data` must contain a PackedVector2Array under the key matching `object_type`
## (e.g. `data.trees`). Each Vector2 is a tile-local position (X east, Y south);
## instances use `(x, 0, y)` in 3D with a deterministic scale factor of
## `size * (0.8..1.2)`. Traffic lights alone use the shared road-aware roadside
## position; their scale and all other categories still use the source point.
func update_data(data):
	var positions: Variant = data[OBJECT_NAMES[object_type]]
	var roads: Variant = data.get("roads", [])
	multimesh.instance_count = positions.size()
	for i in range(positions.size()):
		var p: Variant = positions[i]
		var render_position: Vector2 = p
		if object_type == 1:
			render_position = OBJECT_POSITIONING.traffic_light_position(
				p, roads, traffic_light_lane_width, traffic_light_border_width, traffic_light_clearance
			)
		# Deterministic per-instance size: ±20% around the exported size,
		# derived from the position so the same tree keeps its size on reload.
		var s := size * (0.8 + 0.4 * fposmod(p.x * 3.1 + p.y * 7.7, 1.0))
		multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(render_position.x, 0, render_position.y)))

