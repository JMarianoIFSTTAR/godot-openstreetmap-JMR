## Renders overhead-line catenary masts as solid 3D poles.
##
## Consumes `data.catenary_masts` positions and `data.railways` polylines so
## each mast cantilever points toward its nearest track. Each mast is an
## instance of `mast_scene`, whose `StaticBody3D` collision prevents vehicles
## and characters from passing through the pole. The scene is authored in
## metres and scaled by the parent tile latitude, matching the railway
## geometry renderers.
extends Node3D

## Scene instanced for each mast; must provide the visual pole and collider.
@export var mast_scene : PackedScene

var masts := []

## Updates the mast instances from tile data and frees unused pooled scenes.
##
## `data.catenary_masts` is a PackedVector2Array of tile-local positions. When
## `data.railways` is present, each mast is rotated around Y so its local +X
## cantilever points toward the closest point on the nearest railway polyline.
## Every instance is placed at `(x, 0, y)` and uniformly scaled with the tile
## latitude. Existing children are cleared first so updates are repeatable.
func update_data(data):
	for child in get_children():
		remove_child(child)
	var positions: Variant = data.get("catenary_masts", PackedVector2Array())
	var railways: Variant = data.get("railways", [])
	var count := 0
	if mast_scene != null && positions != null:
		count = positions.size()
		while masts.size() < count:
			masts.append(mast_scene.instantiate())
	else:
		count = 0
	var scale_factor := _meters_to_world_units(1.0)
	for i in range(count):
		var mast: Node3D = masts[i]
		mast.transform = Transform3D.IDENTITY
		mast.position = Vector3(positions[i].x, 0.0, positions[i].y)
		var nearest: Variant = _nearest_railway_point(positions[i], railways)
		mast.rotation.y = 0.0 if nearest == null else _yaw_toward(positions[i], nearest)
		mast.scale = Vector3.ONE * scale_factor
		add_child(mast)
	while masts.size() > count:
		var unused: Node3D = masts.pop_back()
		unused.free()

## Returns the closest point on the railway polylines, or null if unavailable.
func _nearest_railway_point(position: Vector2, railways: Variant) -> Variant:
	if railways == null:
		return null
	var best: Variant = null
	var best_distance_sq := INF
	for railway in railways:
		var points: Variant = railway.get("points", PackedVector2Array())
		if points.size() < 2:
			continue
		for j in range(points.size() - 1):
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
				position, points[j], points[j + 1]
			)
			var distance_sq := position.distance_squared_to(closest)
			if distance_sq < best_distance_sq:
				best_distance_sq = distance_sq
				best = closest
	return best

## Returns the Y rotation so local +X points from `origin` toward `target`.
func _yaw_toward(origin: Vector2, target: Vector2) -> float:
	var direction := target - origin
	if direction.length_squared() < 0.000001:
		return 0.0
	# Rotating +X by theta around Y gives (cos(theta), 0, -sin(theta)).
	return atan2(-direction.y, direction.x)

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
