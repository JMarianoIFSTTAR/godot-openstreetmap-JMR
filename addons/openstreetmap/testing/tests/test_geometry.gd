class_name TestGeometry
extends GdUnitTestSuite

## Unit tests for the `geometry` autoload
## (addons/openstreetmap/global/geometry.gd).
## Polygon helpers used by the OSM -> .twm pipeline.

# CCW unit square
const SQUARE := [
	Vector2(0, 0),
	Vector2(1, 0),
	Vector2(1, 1),
	Vector2(0, 1),
]


func test_polygon_area_ccw_square_is_positive() -> void:
	assert_float(geometry.polygon_area(SQUARE.duplicate())).is_equal_approx(1.0, 1e-6)


func test_polygon_area_reversed_square_is_negative() -> void:
	var reversed := SQUARE.duplicate()
	geometry.reverse_polygon(reversed)
	assert_float(geometry.polygon_area(reversed)).is_equal_approx(-1.0, 1e-6)


func test_polygon_area_triangle() -> void:
	var triangle := [Vector2(0, 0), Vector2(4, 0), Vector2(0, 3)]
	assert_float(geometry.polygon_area(triangle)).is_equal_approx(6.0, 1e-6)


func test_polygon_is_convex_ccw_square() -> void:
	assert_bool(geometry.polygon_is_convex(SQUARE.duplicate())).is_true()


func test_polygon_is_convex_cw_square_is_false() -> void:
	var cw := SQUARE.duplicate()
	geometry.reverse_polygon(cw)
	assert_bool(geometry.polygon_is_convex(cw)).is_false()


func test_fix_polygon_drops_closing_vertex() -> void:
	# first == last: the duplicate closing vertex is removed
	var closed := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0)]
	var fixed: Array = geometry.fix_polygon(closed)
	assert_int(fixed.size()).is_equal(4)
	assert_float(geometry.polygon_area(fixed)).is_equal_approx(1.0, 1e-6)


func test_fix_polygon_keeps_open_ring_untouched() -> void:
	var open_ring := SQUARE.duplicate()
	var fixed: Array = geometry.fix_polygon(open_ring)
	assert_int(fixed.size()).is_equal(4)


func test_triangulate_polygon_square_emits_two_triangles() -> void:
	var idx: PackedInt32Array = geometry.triangulate_polygon(SQUARE)
	# (n - 2) triangles * 3 indices for n = 4
	assert_int(idx.size()).is_equal(6)


func test_triangulated_area_matches_polygon_area() -> void:
	var idx: PackedInt32Array = geometry.triangulate_polygon(SQUARE)
	assert_float(geometry.triangles_area(SQUARE, idx)).is_equal_approx(1.0, 1e-6)


func test_clamp_polygon_fully_inside_is_unchanged() -> void:
	var rect := Rect2(Vector2(0, 0), Vector2(2, 2))
	var clamped: PackedVector2Array = geometry.clamp_polygon(SQUARE.duplicate(), rect)
	assert_float(geometry.polygon_area(clamped)).is_equal_approx(1.0, 1e-6)


func test_clamp_polygon_partial_overlap_area() -> void:
	# square [0,1]^2 clipped to x in [0.5, 1.5]: intersection area is 0.5
	var rect := Rect2(Vector2(0.5, 0.0), Vector2(1.0, 1.0))
	var clamped: PackedVector2Array = geometry.clamp_polygon(SQUARE.duplicate(), rect)
	var area: float = geometry.polygon_area(clamped)
	assert_float(absf(area)).is_equal_approx(0.5, 1e-6)
	for p in clamped:
		assert_bool(p.x >= 0.5 - 1e-6).is_true()
		assert_bool(p.x <= 1.5 + 1e-6).is_true()


func test_clamp_polygon_partial_area_and_bounds() -> void:
	var rect := Rect2(Vector2(0, 0), Vector2(0.5, 0.5))
	var clamped: PackedVector2Array = geometry.clamp_polygon(SQUARE.duplicate(), rect)
	var area: float = geometry.polygon_area(clamped)
	assert_float(absf(area)).is_equal_approx(0.25, 1e-6)
	for p in clamped:
		assert_bool(p.x >= -1e-6 and p.x <= 0.5 + 1e-6).is_true()
		assert_bool(p.y >= -1e-6 and p.y <= 0.5 + 1e-6).is_true()


func test_straight_skeleton_square() -> void:
	var faces: Array = geometry.create_straight_skeleton(SQUARE.duplicate())
	# one face per polygon edge
	assert_int(faces.size()).is_equal(4)
	for face in faces:
		assert_bool(face.size() >= 2).is_true()
		for p in face:
			assert_bool(p.x >= -0.01 and p.x <= 1.01).is_true()
			assert_bool(p.y >= -0.01 and p.y <= 1.01).is_true()


func test_is_inside_edge_half_plane() -> void:
	# edge a=1, b=0, c=0 -> half-plane x >= 0
	var edge := { "a": 1, "b": 0, "c": 0 }
	assert_bool(geometry.is_inside_edge(Vector2(2, 0), edge)).is_true()
	assert_bool(geometry.is_inside_edge(Vector2(-2, 0), edge)).is_false()
	assert_bool(geometry.is_inside_edge(Vector2(0, 5), edge)).is_true()


func test_polygon_has_problems_accepts_simple_polygon() -> void:
	assert_int(geometry.polygon_has_problems(SQUARE.duplicate())).is_equal(0)


func test_polygon_has_problems_detects_self_intersection() -> void:
	var bow_tie := [
		Vector2(0, 0),
		Vector2(2, 2),
		Vector2(0, 2),
		Vector2(2, 0),
	]
	assert_bool(geometry.polygon_has_problems(bow_tie) > 0).is_true()


func test_polygon_is_convex_rejects_concave_polygon() -> void:
	var concave := [
		Vector2(0, 0),
		Vector2(2, 0),
		Vector2(2, 2),
		Vector2(1, 1),
		Vector2(0, 2),
	]
	assert_bool(geometry.polygon_is_convex(concave)).is_false()


func test_intersect_line_with_edge_computes_crossing_point() -> void:
	var edge := { "a": 1, "b": 0, "c": -1 }
	var intersection: Vector2 = geometry.intersect_line_with_edge(
		Vector2(0, 0), Vector2(2, 2), edge)
	assert_vector(intersection).is_equal(Vector2(1, 1))


func test_fix_polygon_drops_near_closing_vertex() -> void:
	var near_closed := [
		Vector2(0, 0),
		Vector2(1, 0),
		Vector2(1, 1),
		Vector2(0, 1),
		Vector2(0.25, 0),
	]
	var fixed: Array = geometry.fix_polygon(near_closed)
	assert_int(fixed.size()).is_equal(4)


func test_triangulate_concave_polygon_preserves_area() -> void:
	var concave := [
		Vector2(0, 0),
		Vector2(2, 0),
		Vector2(2, 2),
		Vector2(1, 1),
		Vector2(0, 2),
	]
	var idx: PackedInt32Array = geometry.triangulate_polygon(concave)
	assert_int(idx.size()).is_equal(9)
	assert_float(geometry.triangles_area(concave, idx)).is_equal_approx(3.0, 1e-6)


func test_reverse_polygon_handles_odd_point_count() -> void:
	var points := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
	geometry.reverse_polygon(points)
	assert_vector(points[0]).is_equal(Vector2(1, 1))
	assert_vector(points[1]).is_equal(Vector2(1, 0))
	assert_vector(points[2]).is_equal(Vector2(0, 0))


func test_fix_polygon_keeps_vertex_at_exact_closing_threshold() -> void:
	var polygon := [
		Vector2(0, 0),
		Vector2(1, 0),
		Vector2(1, 1),
		Vector2(0, 1),
		Vector2(0.5, 0),
	]
	var fixed: Array = geometry.fix_polygon(polygon)
	assert_int(fixed.size()).is_equal(5)


func test_polygon_area_degenerate_polygon_is_zero() -> void:
	var degenerate := [Vector2(0, 0), Vector2(1, 0), Vector2(2, 0)]
	assert_float(geometry.polygon_area(degenerate)).is_equal_approx(0.0, 1e-6)


func test_triangles_area_clockwise_triangle_is_positive() -> void:
	var vertices := [Vector2(0, 0), Vector2(0, 1), Vector2(1, 0)]
	var indexes := PackedInt32Array([0, 1, 2])
	assert_float(geometry.triangles_area(vertices, indexes)).is_equal_approx(0.5, 1e-6)


func _triangles_area(triangles: PackedVector2Array) -> float:
	var area := 0.0
	for i in range(0, triangles.size(), 3):
		var a: Vector2 = triangles[i]
		var b: Vector2 = triangles[i+1]
		var c: Vector2 = triangles[i+2]
		area += 0.5 * abs((b.x-a.x)*(c.y-a.y) - (b.y-a.y)*(c.x-a.x))
	return area


func _ring(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1),
	])


func test_triangulate_with_holes_square_with_central_hole() -> void:
	var outer := _ring(0, 0, 10, 10)
	var hole := _ring(4, 4, 6, 6)
	var triangles: PackedVector2Array = geometry.triangulate_polygon_with_holes(outer, [hole])
	assert_float(_triangles_area(triangles)).is_equal_approx(96.0, 1e-4)
	assert_int(triangles.size() % 3).is_equal(0)


func test_triangulate_with_holes_emits_ccw_triangles() -> void:
	var outer := _ring(0, 0, 10, 10)
	var hole := _ring(4, 4, 6, 6)
	var triangles: PackedVector2Array = geometry.triangulate_polygon_with_holes(outer, [hole])
	for i in range(0, triangles.size(), 3):
		var a: Vector2 = triangles[i]
		var b: Vector2 = triangles[i+1]
		var c: Vector2 = triangles[i+2]
		var cross := (b.x-a.x)*(c.y-a.y) - (b.y-a.y)*(c.x-a.x)
		assert_bool(cross > 0).is_true()


func test_triangulate_with_holes_two_holes() -> void:
	var outer := _ring(0, 0, 10, 10)
	var hole_a := _ring(1, 1, 3, 3)
	var hole_b := _ring(6, 6, 8, 8)
	var triangles: PackedVector2Array = geometry.triangulate_polygon_with_holes(outer, [hole_a, hole_b])
	assert_float(_triangles_area(triangles)).is_equal_approx(92.0, 1e-4)


func test_triangulate_with_holes_without_holes_matches_outer_area() -> void:
	var outer := _ring(0, 0, 10, 10)
	var triangles: PackedVector2Array = geometry.triangulate_polygon_with_holes(outer, [])
	assert_float(_triangles_area(triangles)).is_equal_approx(100.0, 1e-4)


func test_triangulate_with_holes_accepts_closed_rings_and_preserves_input() -> void:
	var outer := _ring(0, 0, 10, 10)
	var hole := _ring(4, 4, 6, 6)
	var closed_outer := outer.duplicate()
	closed_outer.append(outer[0])
	var closed_hole := hole.duplicate()
	closed_hole.append(hole[0])
	var triangles: PackedVector2Array = geometry.triangulate_polygon_with_holes(closed_outer, [closed_hole])
	assert_float(_triangles_area(triangles)).is_equal_approx(96.0, 1e-4)
	assert_int(closed_outer.size()).is_equal(5)
	assert_int(closed_hole.size()).is_equal(5)
	assert_int(outer.size()).is_equal(4)
	assert_int(hole.size()).is_equal(4)


func test_triangulate_with_holes_triangle_with_triangular_hole() -> void:
	var outer := PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(0, 8)])
	var hole := PackedVector2Array([Vector2(1, 1), Vector2(3, 1), Vector2(1, 3)])
	var triangles: PackedVector2Array = geometry.triangulate_polygon_with_holes(outer, [hole])
	assert_float(_triangles_area(triangles)).is_equal_approx(30.0, 1e-4)
