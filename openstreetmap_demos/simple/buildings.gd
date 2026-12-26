extends MeshInstance3D

# Metres per storey used to convert the TWM levels to a flat-slab height.
@export var building_height : float = 3.0
@export var building_wall_material : Material
@export var building_roof_material : Material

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
		flat_roofs.add(polygon, h)
		building_walls.add(polygon, null, h, 0.5, 0, 0.25)
	building_walls.add_to_mesh(generated_mesh, building_wall_material)
	flat_roofs.add_to_mesh(generated_mesh, building_roof_material)
	call_deferred("on_updated", generated_mesh)

func on_updated(generated_mesh):
	mesh = generated_mesh

