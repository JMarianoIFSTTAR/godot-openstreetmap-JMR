## Renders linear waterway polylines as flat 3D ribbon meshes.
##
## Consumes `data.waterways`, an array of dictionaries containing a `points`
## PackedVector2Array in tile-local world units. Open OSM waterways retain
## their original vertices; the ribbon width and height are configurable.
extends MeshInstance3D

## Material used for the water surface.
@export var material : Material
## Full ribbon width in tile world units.
@export_range(0.1, 20.0, 0.1) var width : float = 2.0
## Y height in world units at which the ribbons are laid.
@export var height : float = 0.03

## Builds one mesh surface containing all linear waterways in the tile.
func update_data(data):
	var generated_mesh := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	if data.has("waterways"):
		for waterway in data.waterways:
			var points: Variant = waterway.get("points", PackedVector2Array())
			if points.size() >= 2:
				append_ribbon(vertices, normals, points, width * 0.5, height)
	if vertices.size() > 0:
		add_ribbon_surface(generated_mesh, vertices, normals, material)
	call_deferred("on_updated", generated_mesh)

## Adds accumulated ribbon vertices as a triangle-strip surface.
func add_ribbon_surface(generated_mesh, vertices, normals, mat):
	var surface_array := []
	surface_array.resize(Mesh.ARRAY_MAX)
	surface_array[Mesh.ARRAY_VERTEX] = vertices
	surface_array[Mesh.ARRAY_NORMAL] = normals
	generated_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, surface_array)
	generated_mesh.surface_set_material(generated_mesh.get_surface_count()-1, mat)

## Appends one polyline to the ribbon buffers, using averaged segment normals.
func append_ribbon(vertices, normals, points, half_width, height_value):
	var segment_normals := PackedVector2Array()
	var point_count: Variant = points.size()
	for j in range(point_count):
		segment_normals.append(Vector2(0, 0))
	for j in range(point_count-1):
		var n: Variant = (points[j+1]-points[j]).rotated(0.5*PI).normalized()
		segment_normals[j] += n
		segment_normals[j+1] += n
	for j in range(point_count):
		var a: Variant = points[j]
		var n: Variant = segment_normals[j].normalized()*half_width
		if j == 0:
			vertices.append(Vector3(a.x+n.x, height_value, a.y+n.y))
			normals.append(Vector3(0, 1, 0))
		vertices.append(Vector3(a.x+n.x, height_value, a.y+n.y))
		normals.append(Vector3(0, 1, 0))
		vertices.append(Vector3(a.x-n.x, height_value, a.y-n.y))
		normals.append(Vector3(0, 1, 0))
		if j == point_count-1:
			vertices.append(Vector3(a.x-n.x, height_value, a.y-n.y))
			normals.append(Vector3(0, 1, 0))

## Assigns the generated ArrayMesh to this node. Called deferred after `update_data`.
func on_updated(generated_mesh):
	mesh = generated_mesh
