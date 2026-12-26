extends MultiMeshInstance3D

@export_enum("Trees", "Traffic lights", "Postboxes", "Fountains", "Bus stops", "Street lamps", "Benches") var object_type: int = 0
@export var mesh : Mesh
@export_range(0.1, 10.0, 0.1) var size: float = 1.0

const OBJECT_NAMES = [ "trees", "traffic_lights", "postboxes", "fountains", "bus_stops", "street_lamps", "benches" ]

func _ready():
	multimesh = MultiMesh.new()
	multimesh.mesh = mesh
	multimesh.transform_format = MultiMesh.TRANSFORM_3D

func update_data(data):
	var positions = data[OBJECT_NAMES[object_type]]
	multimesh.instance_count = positions.size()
	for i in range(positions.size()):
		var p = positions[i]
		# Deterministic per-instance size: ±20% around the exported size,
		# derived from the position so the same tree keeps its size on reload.
		var s = size * (0.8 + 0.4 * fposmod(p.x * 3.1 + p.y * 7.7, 1.0))
		multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(p.x, 0, p.y)))

