## Renders railway polylines as flat 3D ribbon meshes.
##
## Mirrors `roads_poly.gd`, but consumes `data.railways` and draws each track
## as a gray ballast bed with two thin black rails separated by the physical
## track gauge. Distances in metres are converted to tile world units at the
## parent tile latitude.
extends MeshInstance3D

## Shared material used for the railway rails.
@export var material : Material
## Material used for the ballast bed under the rails. Falls back to `material`
## when unset.
@export var ballast_material : Material
## Y height in world units at which ballast ribbons are laid.
@export var railway_height : float = 0.06
## Y offset above `railway_height` applied to the rail ribbons.
@export var rail_height_offset : float = 0.005
## Physical gauge in metres used for standard-gauge classes (`1.435` m).
@export var standard_gauge_m : float = 1.435
## Fallback gauge in metres used for `narrow_gauge` ways (`1.0` m).
@export var narrow_gauge_m : float = 1.0
## Ballast shoulder width in metres on each side of the gauge.
@export var ballast_shoulder_m : float = 0.4
## Physical rail head width in metres.
@export var rail_width_m : float = 0.07
## Minimum world-space width for each rail ribbon so rails remain readable at
## low zoom levels.
@export var minimum_rail_width : float = 0.22

# Subdivision iterations applied to detected closed rings.
const CHAIKIN_ITERATIONS = 2
# First/last points must be closer than this distance for ring detection.
const CLOSE_EPSILON = 0.01

## Builds railway ribbon meshes from tile data and assigns `mesh`.
##
## `data.railways` is an array of dictionaries with `points`
## (PackedVector2Array in tile-local world units) and `railway_class`. Each
## track gets a ballast ribbon at `railway_height` and two rail ribbons at
## `railway_height + rail_height_offset`, using the physical gauge for its
## class converted from metres to tile world units at the parent tile latitude.
## Traceability: RAIL-RENDER.
## Wiki registry: RAIL-RENDER, OSM-LINEAR.
func update_data(data):
	var generated_mesh := ArrayMesh.new()
	var ballast_vertices := PackedVector3Array()
	var ballast_normals := PackedVector3Array()
	var rail_vertices := PackedVector3Array()
	var rail_normals := PackedVector3Array()
	var world_units_per_meter := _meters_to_world_units(1.0)
	var rail_half_width := 0.5 * maxf(rail_width_m * world_units_per_meter, minimum_rail_width)
	if data.has("railways"):
		for railway in data.railways:
			var points: Variant = railway.get("points", PackedVector2Array())
			if points.size() < 2:
				continue
			if is_closed_ring(points):
				points = smooth_closed_ring(points)
			var railway_class: Variant = railway.get("railway_class", 0)
			var gauge_m := _gauge_m(int(railway_class))
			var gauge_half_world := 0.5 * gauge_m * world_units_per_meter
			var ballast_half_width := gauge_half_world + ballast_shoulder_m * world_units_per_meter
			append_ribbon(ballast_vertices, ballast_normals, points, ballast_half_width, railway_height)
			var rail_height := railway_height + rail_height_offset
			var left_points := offset_polyline(points, gauge_half_world)
			var right_points := offset_polyline(points, -gauge_half_world)
			append_ribbon(rail_vertices, rail_normals, left_points, rail_half_width, rail_height)
			append_ribbon(rail_vertices, rail_normals, right_points, rail_half_width, rail_height)
	if ballast_vertices.size() > 0:
		var ballast_mat := ballast_material if ballast_material != null else material
		add_ribbon_surface(generated_mesh, ballast_vertices, ballast_normals, ballast_mat)
	if rail_vertices.size() > 0:
		add_ribbon_surface(generated_mesh, rail_vertices, rail_normals, material)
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

## Offsets a polyline along its averaged segment normals.
func offset_polyline(points, distance: float) -> PackedVector2Array:
	var point_normals := PackedVector2Array()
	for j in range(points.size()):
		point_normals.append(Vector2.ZERO)
	for j in range(points.size() - 1):
		var a: Vector2 = points[j]
		var b: Vector2 = points[j + 1]
		var normal: Vector2 = (b - a).rotated(0.5 * PI).normalized()
		point_normals[j] += normal
		point_normals[j + 1] += normal
	var offset_points := PackedVector2Array()
	for j in range(points.size()):
		offset_points.append(points[j] + point_normals[j].normalized() * distance)
	return offset_points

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
