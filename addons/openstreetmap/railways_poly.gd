## Renders railway polylines as flat 3D ribbon meshes.
##
## Mirrors `roads_poly.gd`, but consumes `data.railways` and draws every track
## with one shared material (black by default) so rails are clearly visible
## against roads and ground. Railway classes are distinguished by ribbon width
## instead of separate materials.
extends MeshInstance3D

## Shared material used for every railway ribbon.
@export var material : Material
## Y height in world units at which railway ribbons are laid.
@export var railway_height : float = 0.06
## Half width of a standard-gauge railway ribbon before class scaling.
@export var half_width : float = 2.0

## Width multiplier per railway class id defined in `osm.gd`.
const CLASS_WIDTH_SCALE = {
	1: 1.0, # rail
	2: 1.0, # light_rail
	3: 1.0, # subway
	4: 0.8, # tram
	5: 0.7, # narrow_gauge
}

# Subdivision iterations applied to detected closed rings.
const CHAIKIN_ITERATIONS = 2
# First/last points must be closer than this distance for ring detection.
const CLOSE_EPSILON = 0.01

## Builds railway ribbon meshes from tile data and assigns `mesh`.
##
## `data.railways` is an array of dictionaries with `points`
## (PackedVector2Array in tile-local world units) and `railway_class`. Every
## ribbon is drawn at `railway_height` using the width for its class.
func update_data(data):
	var generated_mesh := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	if data.has("railways"):
		for railway in data.railways:
			var points: Variant = railway.get("points", PackedVector2Array())
			if points.size() < 2:
				continue
			if is_closed_ring(points):
				points = smooth_closed_ring(points)
			var railway_class: Variant = railway.get("railway_class", 0)
			var width_scale: float = CLASS_WIDTH_SCALE.get(int(railway_class), 1.0)
			append_ribbon(vertices, normals, points, half_width * width_scale, railway_height)
	if vertices.size() > 0:
		add_ribbon_surface(generated_mesh, vertices, normals, material)
	call_deferred("on_updated", generated_mesh)

## Adds accumulated ribbon vertices as a triangle-strip surface to `generated_mesh`.
func add_ribbon_surface(generated_mesh, vertices, normals, mat):
	var surface_array := []
	surface_array.resize(Mesh.ARRAY_MAX)
	surface_array[Mesh.ARRAY_VERTEX] = vertices
	surface_array[Mesh.ARRAY_NORMAL] = normals
	generated_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, surface_array)
	generated_mesh.surface_set_material(generated_mesh.get_surface_count()-1, mat)

## Appends one polyline to the ribbon buffers, mirroring `roads_poly.gd`.
func append_ribbon(vertices, normals, points, half_width_value, height):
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
		var n: Variant = segment_normals[j].normalized()*half_width_value
		if j == 0:
			vertices.append(Vector3(a.x+n.x, height, a.y+n.y))
			normals.append(Vector3(0, 1, 0))
		vertices.append(Vector3(a.x+n.x, height, a.y+n.y))
		normals.append(Vector3(0, 1, 0))
		vertices.append(Vector3(a.x-n.x, height, a.y-n.y))
		normals.append(Vector3(0, 1, 0))
		if j == point_count-1:
			vertices.append(Vector3(a.x-n.x, height, a.y-n.y))
			normals.append(Vector3(0, 1, 0))

## Returns true for a geometrically closed polyline.
func is_closed_ring(points) -> bool:
	return points.size() > 3 && points[0].distance_to(points[points.size()-1]) < CLOSE_EPSILON

## Smooths a detected closed ring with Chaikin subdivision, matching `roads_poly.gd`.
func smooth_closed_ring(points):
	var ring: Variant = points.slice(0, points.size()-2)
	for i in range(CHAIKIN_ITERATIONS):
		var out := []
		var m: Variant = ring.size()
		for j in range(m):
			var a: Variant = ring[j]
			var b: Variant = ring[(j+1) % m]
			out.append(a.lerp(b, 0.25))
			out.append(a.lerp(b, 0.75))
		ring = out
	ring.append(ring[0])
	return ring

## Assigns the generated ArrayMesh to this node. Called deferred after `update_data`.
func on_updated(generated_mesh):
	mesh = generated_mesh
