extends MeshInstance3D

@export var material : Material
# Optional distinct material for parking aisles (`service=parking_aisle`).
# When null, aisles are drawn with `material` (only the width differs).
@export var parking_aisle_material : Material
@export var lane_width : float = 1.5
@export var border_width : float = 0
@export var road_height : float = 0.001
# Width factor applied to parking aisles vs regular roads (same lane count).
@export var parking_aisle_width_scale : float = 0.5

# Subdivision iterations applied to closed rings (roundabouts); each iteration
# doubles the vertex count. Open polylines keep their exact OSM points.
const CHAIKIN_ITERATIONS = 2
# Max distance between first and last point for a road to count as a closed ring.
const CLOSE_EPSILON = 0.01

func _ready():
	# Called when the node is added to the scene for the first time.
	# Initialization here
	pass

func update_data(data):
	var generated_mesh = ArrayMesh.new()
	var roads_vertices = PackedVector3Array()
	var roads_normals = PackedVector3Array()
	var aisle_vertices = PackedVector3Array()
	var aisle_normals = PackedVector3Array()
	for road in data.roads:
		var lanes = road.width
		var points = road.points
		var is_aisle = road.get("parking_aisle", false)
		var half_width = (lane_width*lanes+border_width) * (parking_aisle_width_scale if is_aisle else 1.0)
		if is_closed_ring(points):
			points = smooth_closed_ring(points)
		if is_aisle:
			append_ribbon(aisle_vertices, aisle_normals, points, half_width, road_height)
		else:
			append_ribbon(roads_vertices, roads_normals, points, half_width, road_height)
	add_ribbon_surface(generated_mesh, roads_vertices, roads_normals, material)
	if aisle_vertices.size() > 0:
		var aisle_mat = parking_aisle_material if parking_aisle_material != null else material
		add_ribbon_surface(generated_mesh, aisle_vertices, aisle_normals, aisle_mat)
	call_deferred("on_updated", generated_mesh)

func add_ribbon_surface(generated_mesh, vertices, normals, mat):
	var surface_array = []
	surface_array.resize(Mesh.ARRAY_MAX)
	surface_array[Mesh.ARRAY_VERTEX] = vertices
	surface_array[Mesh.ARRAY_NORMAL] = normals
	generated_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, surface_array)
	generated_mesh.surface_set_material(generated_mesh.get_surface_count()-1, mat)

## Append one polyline to the ribbon buffers: a triangle strip of
## `2*point_count + 2` vertices, half_width to each side of the polyline,
## laying flat at `height`. Normals from adjacent segments give miter joins.
func append_ribbon(vertices, normals, points, half_width, height):
	var segment_normals = PackedVector2Array()
	var point_count = points.size()
	for j in range(point_count):
		segment_normals.append(Vector2(0, 0))
	for j in range(point_count-1):
		var n = (points[j+1]-points[j]).rotated(0.5*PI).normalized()
		segment_normals[j] += n
		segment_normals[j+1] += n
	for j in range(point_count):
		var a = points[j]
		var n = segment_normals[j].normalized()*half_width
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

## A closed ring is a polyline whose last point rejoins the first (OSM
## `junction=roundabout` / `circular` ways). Only those are smoothed, so open
## roads keep their exact geometry.
func is_closed_ring(points) -> bool:
	return points.size() > 3 && points[0].distance_to(points[points.size()-1]) < CLOSE_EPSILON

## Chaikin subdivision on a closed ring: each segment is cut at 1/4 and 3/4,
## iterated CHAIKIN_ITERATIONS times, then the ring is re-closed for the ribbon
## builder (which expects first == last).
func smooth_closed_ring(points):
	var ring = points.slice(0, points.size()-2)
	for i in range(CHAIKIN_ITERATIONS):
		var out = []
		var m = ring.size()
		for j in range(m):
			var a = ring[j]
			var b = ring[(j+1) % m]
			out.append(a.lerp(b, 0.25))
			out.append(a.lerp(b, 0.75))
		ring = out
	ring.append(ring[0])
	return ring

func on_updated(generated_mesh):
	mesh = generated_mesh
