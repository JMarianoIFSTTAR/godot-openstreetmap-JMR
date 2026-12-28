## Renders railway polylines as flat 3D ribbon meshes.
##
## Mirrors `roads_poly.gd`, but consumes `data.railways` and draws every track
## with one shared material (black by default) so rails are clearly visible
## against roads and ground. Ribbon width matches the physical track gauge in
## metres converted to tile world units at the parent tile latitude.
extends MeshInstance3D

## Shared material used for every railway ribbon.
@export var material : Material
## Y height in world units at which railway ribbons are laid.
@export var railway_height : float = 0.06
## Physical gauge in metres used for standard-gauge classes (`1.435` m).
@export var standard_gauge_m : float = 1.435
## Fallback gauge in metres used for `narrow_gauge` ways (`1.0` m).
@export var narrow_gauge_m : float = 1.0

# Subdivision iterations applied to detected closed rings.
const CHAIKIN_ITERATIONS = 2
# First/last points must be closer than this distance for ring detection.
const CLOSE_EPSILON = 0.01

## Builds railway ribbon meshes from tile data and assigns `mesh`.
##
## `data.railways` is an array of dictionaries with `points`
## (PackedVector2Array in tile-local world units) and `railway_class`. Every
## ribbon is drawn at `railway_height` using the physical gauge for its class,
## converted from metres to tile world units at the parent tile latitude.
func update_data(data):
	var generated_mesh := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var world_units_per_meter := _meters_to_world_units(1.0)
	if data.has("railways"):
		for railway in data.railways:
			var points: Variant = railway.get("points", PackedVector2Array())
			if points.size() < 2:
				continue
			if is_closed_ring(points):
				points = smooth_closed_ring(points)
			var railway_class: Variant = railway.get("railway_class", 0)
			var gauge_m := _gauge_m(int(railway_class))
			var half_width_value := 0.5 * gauge_m * world_units_per_meter
			append_ribbon(vertices, normals, points, half_width_value, railway_height)
	if vertices.size() > 0:
		add_ribbon_surface(generated_mesh, vertices, normals, material)
	call_deferred("on_updated", generated_mesh)

## Returns the physical gauge in metres for a TWM railway class id.
func _gauge_m(railway_class: int) -> float:
	if railway_class == osm.RAILWAY_NARROW_GAUGE:
		return narrow_gauge_m
	return standard_gauge_m

## Returns the parent tile latitude in degrees, or 0 when unavailable.
##
## `tile3d` exposes integer tile coordinates as `x` and `y`. Standalone
## instances (for example unit tests) fall back to the equator scale.
func _tile_latitude_deg() -> float:
	var parent := get_parent()
	if parent != null and "x" in parent and "y" in parent:
		var parent_x: Variant = parent.get("x")
		var parent_y: Variant = parent.get("y")
		if parent_x != null and parent_y != null:
			var center: Vector2 = osm.tile2pos(float(parent_x) + 0.5, float(parent_y) + 0.5)
			return center.y
	return 0.0

## Converts a ground distance in metres to Web Mercator tile world units.
func _meters_to_world_units(meters: float) -> float:
	var cos_latitude := cos(deg_to_rad(_tile_latitude_deg()))
	return meters / maxf(cos_latitude, 0.0001)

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
