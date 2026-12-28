## Renders transit platforms as raised 3D polygon slabs.
##
## Consumes `data.platforms`, an array of PackedVector2Array polygons in
## tile-local world units. Each polygon is extruded from ground level to a
## physical platform height converted with the parent tile latitude, following
## the same metre-to-world scaling as `railways_poly.gd`.
extends MeshInstance3D

## Material used for platform tops and sides.
@export var material : Material
## Physical platform height in metres above ground.
@export var platform_height_m : float = 0.55
## Minimum world-space platform height so slabs remain visible at low zoom.
@export var minimum_platform_height : float = 0.12

## Builds the platform slab mesh from tile data and assigns it to `mesh`.
##
## `data.platforms` entries are PackedVector2Array polygons. Polygons with
## fewer than three points are skipped. Platform tops share one triangle
## surface, while each polygon's vertical side strip gets its own surface so
## triangle strips from separate slabs are never joined. Both share `material`.
## The generated ArrayMesh is assigned asynchronously via `on_updated`
## (deferred).
func update_data(data):
	var generated_mesh := ArrayMesh.new()
	var tops := meshes.Polygons.new()
	var side_builders := []
	var height := maxf(_meters_to_world_units(platform_height_m), minimum_platform_height)
	if data.has("platforms"):
		for platform in data.platforms:
			var points: Variant = platform
			if points.size() < 3:
				continue
			tops.add(points, height)
			var sides := meshes.Walls.new(false, false)
			sides.add(points, Color(1, 1, 1), height, 0.25, 0.25, 0.25)
			side_builders.append(sides)
	tops.add_to_mesh(generated_mesh, material)
	for sides in side_builders:
		sides.add_to_mesh(generated_mesh, material)
	call_deferred("on_updated", generated_mesh)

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

## Assigns the generated ArrayMesh to this node. Called deferred after `update_data`.
func on_updated(generated_mesh):
	mesh = generated_mesh
