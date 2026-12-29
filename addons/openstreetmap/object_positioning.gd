## Road-aware positioning approximations for point objects.
##
## OSM point coordinates remain unchanged in tile data. Renderers can use these
## helpers to place a point beside a road when its source node lies on the
## carriageway, as is common for `highway=traffic_signals` nodes.
## The same road geometry also supports the car demo's explicit oneway checks.
## Traceability: OBJECT-RENDER, DEMO-ONEWAY.
## Wiki registry: OSM-POINTS, ROAD-RENDER.
extends RefCounted

const OSM = preload("res://addons/openstreetmap/global/osm.gd")
const EPSILON = 0.000001
const DEFAULT_LANE_WIDTH = 1.5
const DEFAULT_BORDER_WIDTH = 0.0
const DEFAULT_CLEARANCE = 1.0
const DEFAULT_PARKING_AISLE_WIDTH_SCALE = 0.5
const DIRECTION_OFF_ROAD = 0
const DIRECTION_ALLOWED = 1
const DIRECTION_WRONG_WAY = 2
const DIRECTION_MIN_SPEED = 0.5
const DIRECTION_WRONG_WAY_DOT = -0.25
const DIRECTION_EDGE_TOLERANCE = 0.5

## Returns a deterministic roadside position for a traffic light.
##
## The closest usable road segment supplies the perpendicular direction. The
## displacement uses the same lane, border, road-class, and parking-aisle width
## calculation as `roads_poly.gd`, plus `clearance` so the pole is outside the
## rendered ribbon. Every road is checked: if the preferred side is blocked at
## an intersection, the opposite side and then deterministic diagonal candidates
## are tried. Points already clear of all road envelopes are left unchanged.
## Standalone cycleways are ignored; cycle-lane roads retain their road width.
## If no usable segment exists, the original OSM position is returned.
static func traffic_light_position(
	position: Vector2,
	roads: Variant,
	lane_width: float = DEFAULT_LANE_WIDTH,
	border_width: float = DEFAULT_BORDER_WIDTH,
	clearance: float = DEFAULT_CLEARANCE
) -> Vector2:
	var nearest: Variant = _nearest_road_segment(position, roads)
	if nearest == null:
		return position
	var road: Dictionary = nearest["road"]
	var closest: Vector2 = nearest["closest"]
	var direction: Vector2 = nearest["direction"]
	var half_width := road_half_width(road, lane_width, border_width)
	var roadside_distance := maxf(half_width + maxf(clearance, 0.0), 0.1)
	var offset := position - closest
	var distance := offset.length()
	if distance >= roadside_distance and _road_clearance(position, roads, lane_width, border_width) >= 0.0:
		return position
	var normal := direction.rotated(0.5 * PI)
	var preferred_side := _deterministic_side(position)
	if distance > EPSILON:
		var projected_side := offset.dot(normal)
		if absf(projected_side) > EPSILON:
			preferred_side = 1.0 if projected_side > 0.0 else -1.0

	# Prefer the side indicated by the source point, or a stable hash on the
	# centerline. Check every road so an intersection cannot hide the pole on a
	# second carriageway.
	var preferred := closest + normal * preferred_side * roadside_distance
	var preferred_clearance := _road_clearance(preferred, roads, lane_width, border_width)
	if preferred_clearance >= 0.0:
		return preferred
	var opposite := closest - normal * preferred_side * roadside_distance
	var opposite_clearance := _road_clearance(opposite, roads, lane_width, border_width)
	if opposite_clearance >= 0.0:
		return opposite

	# At a crossing, both perpendicular candidates can lie on the other road.
	# Try diagonal escape directions before falling back to the least-bad one.
	var best := preferred
	var best_clearance := preferred_clearance
	if opposite_clearance > best_clearance:
		best = opposite
		best_clearance = opposite_clearance
	for along_index in range(2):
		var along := -1.0 if along_index == 0 else 1.0
		for side_index in range(2):
			var side := preferred_side if side_index == 0 else -preferred_side
			var candidate := closest + (normal * side + direction * along) * roadside_distance
			var candidate_clearance := _road_clearance(candidate, roads, lane_width, border_width)
			if candidate_clearance >= 0.0:
				return candidate
			if candidate_clearance > best_clearance:
				best = candidate
				best_clearance = candidate_clearance
	return best

## Returns the ribbon half-width for a road dictionary using renderer settings.
static func road_half_width(
	road: Dictionary,
	lane_width: float = DEFAULT_LANE_WIDTH,
	border_width: float = DEFAULT_BORDER_WIDTH
) -> float:
	var width := float(road.get("width", 4.0))
	var width_scale := OSM.road_width_scale(int(road.get("road_class", OSM.ROAD_CLASS_NORMAL)))
	if bool(road.get("parking_aisle", false)):
		width_scale = DEFAULT_PARKING_AISLE_WIDTH_SCALE
	return (lane_width * width + border_width) * width_scale

## Returns whether movement at `position` is allowed by nearby OSM oneway data.
## `DIRECTION_OFF_ROAD` also covers speeds below `DIRECTION_MIN_SPEED`, where
## direction is not meaningful. Any nearby double-sens or allowing segment wins,
## which conservatively suppresses false positives at intersections. Only
## `oneway=1` and `oneway=-1` restrict movement; other values remain double-sens.
static func driving_status(
	position: Vector2,
	velocity: Vector2,
	roads: Variant,
	lane_width: float = DEFAULT_LANE_WIDTH,
	border_width: float = DEFAULT_BORDER_WIDTH,
	edge_tolerance: float = DIRECTION_EDGE_TOLERANCE
) -> int:
	if roads == null or velocity.length_squared() < DIRECTION_MIN_SPEED * DIRECTION_MIN_SPEED:
		return DIRECTION_OFF_ROAD
	var travel_direction := velocity.normalized()
	var on_road := false
	for road in roads:
		if not (road is Dictionary):
			continue
		if int(road.get("road_type", OSM.ROAD_TYPE_NORMAL)) == OSM.ROAD_TYPE_CYCLEWAY:
			continue
		var points: Variant = road.get("points", PackedVector2Array())
		if points == null or points.size() < 2:
			continue
		var half_width := road_half_width(road, lane_width, border_width) + maxf(edge_tolerance, 0.0)
		for j in range(points.size() - 1):
			var start: Vector2 = points[j]
			var end: Vector2 = points[j + 1]
			var segment := end - start
			var length_sq := segment.length_squared()
			if length_sq <= EPSILON:
				continue
			var closest := Geometry2D.get_closest_point_to_segment(position, start, end)
			if position.distance_squared_to(closest) > half_width * half_width:
				continue
			on_road = true
			var oneway := int(road.get("oneway", OSM.ONEWAY_BOTH_WAYS))
			if oneway != OSM.ONEWAY_FORWARD and oneway != OSM.ONEWAY_BACKWARD:
				return DIRECTION_ALLOWED
			var allowed_direction := segment / sqrt(length_sq)
			if oneway == OSM.ONEWAY_BACKWARD:
				allowed_direction = -allowed_direction
			if travel_direction.dot(allowed_direction) >= DIRECTION_WRONG_WAY_DOT:
				return DIRECTION_ALLOWED
	return DIRECTION_WRONG_WAY if on_road else DIRECTION_OFF_ROAD

## Returns the smallest signed distance to any usable road ribbon edge.
## Negative values mean that the position is inside at least one carriageway.
static func _road_clearance(position: Vector2, roads: Variant, lane_width: float, border_width: float) -> float:
	var best := INF
	for road in roads:
		if not (road is Dictionary):
			continue
		if int(road.get("road_type", OSM.ROAD_TYPE_NORMAL)) == OSM.ROAD_TYPE_CYCLEWAY:
			continue
		var points: Variant = road.get("points", PackedVector2Array())
		if points == null or points.size() < 2:
			continue
		var half_width := road_half_width(road, lane_width, border_width)
		for j in range(points.size() - 1):
			var start: Vector2 = points[j]
			var end: Vector2 = points[j + 1]
			if start.distance_squared_to(end) <= EPSILON:
				continue
			var closest := Geometry2D.get_closest_point_to_segment(position, start, end)
			best = minf(best, position.distance_to(closest) - half_width)
	return best

## Finds the closest non-standalone-cycleway segment and its road metadata.
static func _nearest_road_segment(position: Vector2, roads: Variant) -> Variant:
	if roads == null:
		return null
	var best: Variant = null
	var best_distance_sq := INF
	for road in roads:
		if not (road is Dictionary):
			continue
		if int(road.get("road_type", OSM.ROAD_TYPE_NORMAL)) == OSM.ROAD_TYPE_CYCLEWAY:
			continue
		var points: Variant = road.get("points", PackedVector2Array())
		if points == null or points.size() < 2:
			continue
		for j in range(points.size() - 1):
			var start: Vector2 = points[j]
			var end: Vector2 = points[j + 1]
			var segment := end - start
			var length_sq := segment.length_squared()
			if length_sq <= EPSILON:
				continue
			var t := clampf((position - start).dot(segment) / length_sq, 0.0, 1.0)
			var closest := start + segment * t
			var distance_sq := position.distance_squared_to(closest)
			if distance_sq < best_distance_sq:
				best_distance_sq = distance_sq
				best = {
					"road": road,
					"closest": closest,
					"direction": segment / sqrt(length_sq),
				}
	return best

## Chooses a stable side when the source point is exactly on the centerline.
static func _deterministic_side(position: Vector2) -> float:
	return 1.0 if fposmod(position.x * 3.1 + position.y * 7.7, 2.0) < 1.0 else -1.0
