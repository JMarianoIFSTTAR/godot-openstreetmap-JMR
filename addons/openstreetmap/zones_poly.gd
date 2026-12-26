extends MeshInstance3D

@export_enum("Grass", "Water", "Parking", "Sport") var zone: int = 0
@export var material : Material
@export var height: float = 0.001
# Materials per `surface` id (1 = clay, 2 = acrylic, 3 = asphalt,
# 4 = artificial turf, 5 = grass); used when `zone` is Sport and the data
# carries per-polygon surfaces. Missing entries fall back to `material`.
@export var surface_materials : Array[Material] = []

const ZONE_NAMES = [ "grass", "water", "parking", "sport" ]

func update_data(data):
	var generated_mesh = ArrayMesh.new()
	if zone == 3 && data.has("sport_surface"):
		# Group sport polygons by surface id, one surface per distinct id
		var groups = { }
		for i in range(data.sport.size()):
			var sid = data.sport_surface[i]
			if !groups.has(sid):
				groups[sid] = [ ]
			groups[sid].append(data.sport[i])
		for sid in groups.keys():
			var generator = meshes.Polygons.new()
			for poly in groups[sid]:
				generator.add(poly, height)
			var mat = material
			if sid > 0 && sid-1 < surface_materials.size() && surface_materials[sid-1] != null:
				mat = surface_materials[sid-1]
			generator.add_to_mesh(generated_mesh, mat)
		call_deferred("on_updated", generated_mesh)
		return
	var generator = meshes.Polygons.new()
	for grass in data[ZONE_NAMES[zone]]:
		generator.add(grass, height)
	generator.add_to_mesh(generated_mesh, material)
	call_deferred("on_updated", generated_mesh)

func on_updated(generated_mesh):
	mesh = generated_mesh
