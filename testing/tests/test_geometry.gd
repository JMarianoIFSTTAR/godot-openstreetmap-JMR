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
