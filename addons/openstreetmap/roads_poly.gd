## Renders road polylines as flat 3D ribbon meshes.
##
## Each road polyline from the tile data is extruded sideways into a triangle
## strip lying flat at `road_height`. Width is computed from the numeric `width`
## value in each data record and the exported width settings. Geometrically
## closed rings are passed through Chaikin subdivision; open polylines keep their
## exact OSM points. Parking aisles (`service=parking_aisle`) can use a separate
## material and narrower width. Regular roads can also have optional materials
## for the major, primary and minor road classes. When all are null, they share
## one surface with the regular material, preserving the original mesh layout.
extends MeshInstance3D

## Material for regular road surfaces and the fallback for every road class.
@export var material : Material
## Optional class-specific materials. Null values fall back to `material`.
@export var major_road_material : Material
@export var primary_road_material : Material
@export var minor_road_material : Material
# Optional distinct material for parking aisles (`service=parking_aisle`).
# When null, aisles are drawn with `material` (only the width differs).
@export var parking_aisle_material : Material
## Material for standalone cycleways and cycle lanes tagged on a road.
@export var cycleway_material : Material
## Width of cycleway ribbons as a fraction of the regular road width.
@export_range(0.01, 1.0) var cycleway_width_scale: float = 0.25
## Whether to draw regular roads and parking aisles.
@export var render_roads := true
## Whether to draw standalone cycleways and tagged cycle lanes.
@export var render_cycleways := true
## Multiplier for each road's numeric `width` value when computing half-width.
@export var lane_width : float = 1.5
## Constant added to `lane_width * width` when computing the ribbon half-width.
@export var border_width : float = 0
## Y height in world units at which road ribbons are laid (avoid z-fighting).
@export var road_height : float = 0.001
## Width multiplier applied to parking aisles after the regular width calculation.
@export var parking_aisle_width_scale : float = 0.5
## Optional material for dashed lane markings. A light unshaded, double-sided
## material is created when this is null.
@export var lane_marking_material : Material
## Whether to draw approximate lane markings on marked multi-lane roads.
@export var render_lane_markings := true

# Subdivision iterations applied to detected closed rings; each iteration
# doubles the vertex count. Open polylines keep their exact OSM points.
const CHAIKIN_ITERATIONS = 2
# First/last points must be closer than this distance for geometric ring detection.
const CLOSE_EPSILON = 0.01
# `lane_markings=yes` does not describe exact marking geometry. Draw one
# approximate dashed center line instead: https://wiki.openstreetmap.org/wiki/Key:lane_markings
const LANE_MARKING_HALF_WIDTH = 2.0
const LANE_MARKING_DASH_LENGTH = 4.0
const LANE_MARKING_GAP_LENGTH = 4.0
const LANE_MARKING_HEIGHT_OFFSET = 0.001
const LANE_MARKING_COLOR = Color(0.95, 0.95, 0.95, 1.0)

func _ready():
	# Called when the node is added to the scene for the first time.
	# Initialization here
	pass


## Returns the optional class material, falling back to the regular material.
func material_for_road_class(road_class: Variant) -> Material:
	match road_class:
		osm.ROAD_CLASS_MAJOR:
			return major_road_material if major_road_material != null else material
		osm.ROAD_CLASS_PRIMARY:
			return primary_road_material if primary_road_material != null else material
		osm.ROAD_CLASS_MINOR:
			return minor_road_material if minor_road_material != null else material
	return material


## Builds road ribbon meshes from tile data and assigns the result to `mesh`.
##
## `data.roads` is an array of Dictionaries with `width` (the numeric
## producer/consumer width value; `scripts/tile3d.gd` stores
## `SPLAT_SIZE * lanes / 128`), `points` (PackedVector2Array polyline in
## tile-local world units), `parking_aisle` (bool), `road_type` (normal,
## standalone cycleway, or cycle lane), `road_class` (width class id
## from `osm.road_class_id`), `lane_count` (OSM lane count), and
## `lane_markings` (whether `lane_markings=yes` was present), and `oneway`
## (direction metadata used by the car demo, not by mesh generation). This script uses
## `width` as the multiplier in `lane_width * width + border_width`, not as a
## simple integer lane count. The road class scales the half-width of regular roads
## (`osm.road_width_scale`); parking aisles keep `parking_aisle_width_scale`
## and cycleway ribbons use `cycleway_width_scale`; tagged cycle lanes
## are offset to both road edges.
## Traceability: ROAD-RENDER.
## Wiki registry: ROAD-RENDER, OSM-LINEAR.
func update_data(data):
	var generated_mesh := ArrayMesh.new()
	var normal_vertices := PackedVector3Array()
	var normal_normals := PackedVector3Array()
	var major_vertices := PackedVector3Array()
	var major_normals := PackedVector3Array()
	var primary_vertices := PackedVector3Array()
	var primary_normals := PackedVector3Array()
	var minor_vertices := PackedVector3Array()
	var minor_normals := PackedVector3Array()
	var aisle_vertices := PackedVector3Array()
	var aisle_normals := PackedVector3Array()
	var cycleway_vertices := PackedVector3Array()
	var cycleway_normals := PackedVector3Array()
	var marking_vertices := PackedVector3Array()
	var marking_normals := PackedVector3Array()
	var use_class_materials := (
		major_road_material != null
		or primary_road_material != null
		or minor_road_material != null
	)
	for road in data.roads:
		var lanes: Variant = road.width
		var points: Variant = road.points
		var is_aisle: Variant = road.get("parking_aisle", false)
		var road_type: Variant = road.get("road_type", osm.ROAD_TYPE_NORMAL)
		var road_class: Variant = road.get("road_class", osm.ROAD_CLASS_NORMAL)
		var class_scale: Variant = osm.road_width_scale(road_class)
		var half_width: Variant = (lane_width*lanes+border_width) * (parking_aisle_width_scale if is_aisle else class_scale)
		if is_closed_ring(points):
			points = smooth_closed_ring(points)
		if road_type == osm.ROAD_TYPE_CYCLEWAY:
			if render_cycleways:
				append_ribbon(cycleway_vertices, cycleway_normals, points, half_width*cycleway_width_scale, road_height)
		else:
			if render_roads:
				if is_aisle:
					append_ribbon(aisle_vertices, aisle_normals, points, half_width, road_height)
				else:
					if not use_class_materials:
						append_ribbon(normal_vertices, normal_normals, points, half_width, road_height)
					else:
						match road_class:
							osm.ROAD_CLASS_MAJOR:
								append_ribbon(major_vertices, major_normals, points, half_width, road_height)
							osm.ROAD_CLASS_PRIMARY:
								append_ribbon(primary_vertices, primary_normals, points, half_width, road_height)
							osm.ROAD_CLASS_MINOR:
								append_ribbon(minor_vertices, minor_normals, points, half_width, road_height)
							_:
								append_ribbon(normal_vertices, normal_normals, points, half_width, road_height)
			if road_type == osm.ROAD_TYPE_CYCLE_LANE && render_cycleways:
				var cycleway_half_width: Variant = half_width * cycleway_width_scale
				var offset: Variant = half_width - cycleway_half_width
				var left_points: PackedVector2Array = offset_polyline(points, offset)
				var right_points: PackedVector2Array = offset_polyline(points, -offset)
				append_ribbon(cycleway_vertices, cycleway_normals, left_points, cycleway_half_width, road_height)
				append_ribbon(cycleway_vertices, cycleway_normals, right_points, cycleway_half_width, road_height)
		if (
			render_roads
			&& render_lane_markings
			&& road_type == osm.ROAD_TYPE_NORMAL
			&& not is_aisle
			&& road.get("lane_markings", false)
			&& road.get("lane_count", 1) > 1
		):
			append_dashed_center_line(
				marking_vertices, marking_normals, points, road_height + LANE_MARKING_HEIGHT_OFFSET
			)
	if render_roads && normal_vertices.size() > 0:
		add_ribbon_surface(
			generated_mesh, normal_vertices, normal_normals,
			material_for_road_class(osm.ROAD_CLASS_NORMAL)
		)
	if render_roads && major_vertices.size() > 0:
		add_ribbon_surface(
			generated_mesh, major_vertices, major_normals,
			material_for_road_class(osm.ROAD_CLASS_MAJOR)
		)
	if render_roads && primary_vertices.size() > 0:
		add_ribbon_surface(
			generated_mesh, primary_vertices, primary_normals,
			material_for_road_class(osm.ROAD_CLASS_PRIMARY)
		)
	if render_roads && minor_vertices.size() > 0:
		add_ribbon_surface(
			generated_mesh, minor_vertices, minor_normals,
			material_for_road_class(osm.ROAD_CLASS_MINOR)
		)
	if render_roads && aisle_vertices.size() > 0:
		var aisle_mat := parking_aisle_material if parking_aisle_material != null else material
		add_ribbon_surface(generated_mesh, aisle_vertices, aisle_normals, aisle_mat)
	if render_cycleways && cycleway_vertices.size() > 0:
		var cycleway_mat := cycleway_material if cycleway_material != null else material
		add_ribbon_surface(generated_mesh, cycleway_vertices, cycleway_normals, cycleway_mat)
	if marking_vertices.size() > 0:
		var marking_mat := lane_marking_material
		if marking_mat == null:
			var default_material := StandardMaterial3D.new()
			default_material.albedo_color = LANE_MARKING_COLOR
			default_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			default_material.cull_mode = BaseMaterial3D.CULL_DISABLED
			marking_mat = default_material
		add_ribbon_surface(generated_mesh, marking_vertices, marking_normals, marking_mat)
	call_deferred("on_updated", generated_mesh)

## Adds accumulated ribbon vertices as a triangle-strip surface to `generated_mesh`.
##
## Assigns `mat` to the newly created surface. `update_data` calls this only
## for nonempty buffers.
func add_ribbon_surface(generated_mesh, vertices, normals, mat):
	var surface_array := []
	surface_array.resize(Mesh.ARRAY_MAX)
	surface_array[Mesh.ARRAY_VERTEX] = vertices
	surface_array[Mesh.ARRAY_NORMAL] = normals
	generated_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, surface_array)
	generated_mesh.surface_set_material(generated_mesh.get_surface_count()-1, mat)

## Append one polyline to the ribbon buffers: a triangle strip of
## `2*point_count + 2` vertices, half_width to each side of the polyline,
## laying flat at `height`. Normals from adjacent segments give miter joins.
func append_ribbon(vertices, normals, points, half_width, height):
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
			vertices.append(Vector3(a.x+n.x, height, a.y+n.y))
			normals.append(Vector3(0, 1, 0))
		vertices.append(Vector3(a.x+n.x, height, a.y+n.y))
		normals.append(Vector3(0, 1, 0))
		vertices.append(Vector3(a.x-n.x, height, a.y-n.y))
		normals.append(Vector3(0, 1, 0))
		if j == point_count-1:
			vertices.append(Vector3(a.x-n.x, height, a.y-n.y))
			normals.append(Vector3(0, 1, 0))

## Appends an approximate dashed center line, preserving the dash/gap phase
## across polyline segment boundaries. The OSM tag does not describe exact
## marking geometry, so this is intentionally a simple visual approximation.
func append_dashed_center_line(vertices, normals, points, height):
	var drawing_dash := true
	var remaining := float(LANE_MARKING_DASH_LENGTH)
	var epsilon := 0.000001
	for j in range(points.size() - 1):
		var start: Vector2 = points[j]
		var segment: Vector2 = points[j + 1] - start
		var segment_length := segment.length()
		if segment_length <= epsilon:
			continue
		var direction := segment / segment_length
		var offset := 0.0
		while offset < segment_length - epsilon:
			var step := minf(remaining, segment_length - offset)
			if drawing_dash:
				var dash_start := start + direction * offset
				var dash_end := start + direction * (offset + step)
				append_ribbon(
					vertices, normals, PackedVector2Array([dash_start, dash_end]),
					LANE_MARKING_HALF_WIDTH, height
				)
			offset += step
			remaining -= step
			if remaining <= epsilon:
				drawing_dash = not drawing_dash
				remaining = LANE_MARKING_GAP_LENGTH if not drawing_dash else LANE_MARKING_DASH_LENGTH

## Offsets a polyline along its averaged segment normals.
func offset_polyline(points: PackedVector2Array, distance: float) -> PackedVector2Array:
	var point_normals := PackedVector2Array()
	for j in range(points.size()):
		point_normals.append(Vector2.ZERO)
	for j in range(points.size() - 1):
		var normal := (points[j + 1] - points[j]).rotated(0.5 * PI).normalized()
		point_normals[j] += normal
		point_normals[j + 1] += normal
	var offset_points := PackedVector2Array()
	for j in range(points.size()):
		offset_points.append(points[j] + point_normals[j].normalized() * distance)
	return offset_points

## Returns true for a geometrically closed polyline: more than three points and
## a first/last distance less than `CLOSE_EPSILON`. No OSM tag is inspected.
## Only detected rings are smoothed, so open roads keep their exact points.
func is_closed_ring(points) -> bool:
	return points.size() > 3 && points[0].distance_to(points[points.size()-1]) < CLOSE_EPSILON

## Smooths a detected closed ring with Chaikin subdivision.
##
## Current limitation: the implementation first takes
## `points.slice(0, points.size() - 2)` rather than processing the full input
## ring. Each remaining segment is cut at 1/4 and 3/4 for `CHAIKIN_ITERATIONS`,
## then the first point is appended to close the resulting ring.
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
