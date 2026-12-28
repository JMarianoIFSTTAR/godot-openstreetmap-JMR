## 2D polygon algorithms used by the OpenStreetMap conversion and renderers.
##
## Points are `Vector2` values in tile-local world units, using the same
## coordinate system as the OSM-to-TWM pipeline.
extends Node

## Removes a near-duplicate closing vertex from a non-empty polygon.
##
## If the first and last points are closer than 0.5 world units, the last point
## is removed. The input array is modified in place and returned.
static func fix_polygon(polygon):
	if (polygon[0]-polygon[polygon.size()-1]).length() < 0.5:
		polygon.remove_at(polygon.size()-1)
	return polygon

## Returns true when two edge bounding boxes overlap or touch.
static func _bounds_overlap(a: Rect2, b: Rect2) -> bool:
	if a.end.x < b.position.x or b.end.x < a.position.x:
		return false
	if a.end.y < b.position.y or b.end.y < a.position.y:
		return false
	return true

## Counts intersections between non-adjacent polygon edges.
##
## Adjacent edges are skipped. The return value is the number of intersecting
## edge pairs; zero indicates a simple polygon according to this check.
static func polygon_has_problems(polygon):
	var problems := 0
	var s: int = polygon.size()
	var bounds: Array[Rect2] = []
	for i in range(s):
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % s]
		bounds.append(Rect2(
			Vector2(minf(a.x, b.x), minf(a.y, b.y)),
			Vector2(absf(a.x - b.x), absf(a.y - b.y))
		))
	for i in range(s):
		for j in range(i + 2, s):
			if (j + 1) % s == i:
				continue
			if not _bounds_overlap(bounds[i], bounds[j]):
				continue
			var p := Geometry2D.segment_intersects_segment(polygon[i], polygon[(i+1) % s], polygon[j], polygon[(j+1) % s])
			if p != null:
				problems += 1
	return problems

## Returns whether a non-degenerate polygon is convex and counter-clockwise.
##
## The winding matters: clockwise input is reported as non-convex. Self-
## intersections are not repaired by this check.
static func polygon_is_convex(polygon):
	var s: Variant = polygon.size()
	for i in range(s):
		var p1: Variant = polygon[(i+s-1) % s]
		var p2: Variant = polygon[i]
		var p3: Variant = polygon[(i+1) % s]
		var angle: Variant = (p3-p2).angle_to(p1-p2)
		if sin(angle) < 0:
			return false
	return true

## Returns the signed area of a polygon using the shoelace formula.
##
## The result is positive for counter-clockwise input and negative for
## clockwise input in the project's 2D coordinate convention.
static func polygon_area(polygon):
	var area := 0.0
	for i in range(polygon.size()):
		var p1: Variant = polygon[(i-1) if (i > 0) else (polygon.size()-1)]
		var p2: Variant = polygon[i]
		area += p1.x*p2.y
		area -= p1.y*p2.x
	return 0.5*area

## Reverses the vertex order of `polygon` in place.
##
## A duplicated closing vertex, if present, is reversed along with the other
## points rather than treated specially.
static func reverse_polygon(polygon):
	var size: Variant = polygon.size()
	for i in range(size/2):
		var tmp: Variant = polygon[i]
		polygon[i] = polygon[size-i-1]
		polygon[size-i-1] = tmp

## Sums the absolute areas of indexed triangles.
##
## `indexes` contains three vertex indices per triangle. Triangle winding does
## not affect the returned area, and the input vertices are not modified.
static func triangles_area(vectices, indexes):
	var area: float = 0
	for i in range(indexes.size()/3):
		var a: Variant = vectices[indexes[3*i]]
		var b: Variant = vectices[indexes[3*i+1]]
		var c: Variant = vectices[indexes[3*i+2]]
		area += 0.5*abs(a.x*(b.y-c.y)+b.x*(c.y-a.y)+c.x*(a.y-b.y))
	return area

## Triangulates a simple polygon with an ear-clipping algorithm.
##
## Returns a `PackedInt32Array` containing three polygon indices per triangle.
## The result may be empty or partial; callers must check that the index count
## matches the expected `(polygon.size() - 2) * 3` before treating it as a
## complete triangulation. The input polygon is not modified; holes and
## self-intersections are not supported.
func triangulate_polygon(polygon):
	var triangles := PackedInt32Array()
	var s: Variant = polygon.size()
	var expected_size: Variant = (s-2)*3
	var vertices := PackedInt32Array()
	for i in range(s):
		vertices.append(i)
	while vertices.size() > 2:
		var ears := []
		s = vertices.size()
		var p1: Variant
		var p2: Variant
		var p3: Variant
		for i in range(s-1, -1, -1):
			p1 = polygon[vertices[(i+s-1) % s]]
			p2 = polygon[vertices[i]]
			p3 = polygon[vertices[(i+1) % s]]
			var angle: Variant = (p3-p2).angle_to(p1-p2)
			if sin(angle) >= 0:
				ears.append(i)
		for i in ears:
			var new_s := vertices.size()
			triangles.append(vertices[i])
			triangles.append(vertices[(i+new_s-1) % new_s])
			triangles.append(vertices[(i+1) % new_s])
			vertices.remove_at(i)
			if vertices.size() < 3:
				break
		if s == vertices.size():
			break
	return triangles

## Triangulates a polygon with holes using vertical slab decomposition.
##
## `outer` and each ring in `holes` are simple rings in any winding; a
## duplicated closing vertex is ignored. The holes are expected to lie strictly
## inside `outer` and to not overlap each other (even-odd fill rule). Returns a
## `PackedVector2Array` where each consecutive triple of points is one triangle,
## wound counter-clockwise in 2D (positive signed area) like
## `Geometry2D.triangulate_polygon` output, so the triangles are front-facing
## from above once mapped to `(x, height, y)`. Degenerate zero-area triangles
## are skipped. The input rings are not modified.
static func triangulate_polygon_with_holes(outer, holes):
	var rings := [_open_ring(outer)]
	for hole in holes:
		rings.append(_open_ring(hole))
	var xs := PackedFloat32Array()
	for ring in rings:
		for p in ring:
			xs.append(p.x)
	xs.sort()
	var bounds: Variant = [ ]
	for x in xs:
		if bounds.is_empty() || not is_equal_approx(x, bounds[bounds.size()-1]):
			bounds.append(x)
	var triangles := PackedVector2Array()
	for s in range(bounds.size()-1):
		var x0: float = bounds[s]
		var x1: float = bounds[s+1]
		var xm := 0.5*(x0+x1)
		var crossings := [ ]
		for ring in rings:
			for i in range(ring.size()):
				var a: Variant = ring[i]
				var b: Variant = ring[(i+1) % ring.size()]
				if minf(a.x, b.x) < xm && xm < maxf(a.x, b.x):
					crossings.append([a, b])
		crossings.sort_custom(func(e1, e2): return _edge_y_at(e1, xm) < _edge_y_at(e2, xm))
		var i := 0
		while i+1 < crossings.size():
			var low: Variant = crossings[i]
			var high: Variant = crossings[i+1]
			var bl := Vector2(x0, _edge_y_at(low, x0))
			var br := Vector2(x1, _edge_y_at(low, x1))
			var tr := Vector2(x1, _edge_y_at(high, x1))
			var tl := Vector2(x0, _edge_y_at(high, x0))
			_append_triangle_ccw(triangles, bl, br, tr)
			_append_triangle_ccw(triangles, bl, tr, tl)
			i += 2
	return triangles

## Returns a copy of `ring` without a duplicated closing vertex, if present.
static func _open_ring(ring):
	var r: Variant = ring.duplicate()
	if r.size() > 1 && r[0].distance_to(r[r.size()-1]) < 0.0001:
		r.remove_at(r.size()-1)
	return r

## Returns the y coordinate of the non-vertical edge `edge` (`[a, b]`) at
## abscissa `x`, by linear interpolation.
static func _edge_y_at(edge, x: float) -> float:
	var a: Variant = edge[0]
	var b: Variant = edge[1]
	return a.y + (x-a.x)/(b.x-a.x)*(b.y-a.y)

## Appends triangle (`a`, `b`, `c`) wound counter-clockwise in 2D, skipping
## degenerate zero-area triangles.
static func _append_triangle_ccw(triangles, a: Vector2, b: Vector2, c: Vector2):
	var cross := (b.x-a.x)*(c.y-a.y) - (b.y-a.y)*(c.x-a.x)
	if absf(cross) < 0.0000001:
		return
	if cross < 0:
		var tmp := b
		b = c
		c = tmp
	triangles.append(a)
	triangles.append(b)
	triangles.append(c)

## Circular doubly linked list used internally by the straight-skeleton algorithm.
class PointList:
	var p: Variant = null
	var prev: Variant = null
	var next: Variant = null

	func _init():
		pass

	## Inserts a new node after this node and returns it.
	func add(p):
		var l: Variant = get_script().new()
		l.p = p
		l.prev = self
		l.next = self.next
		self.next.prev = l
		self.next = l
		return l

	## Removes this node and returns the next node, or null for a singleton.
	func remove():
		var rv: Variant
		if next == self:
			rv = null
		else:
			prev.next = next
			next.prev = prev
			rv = next
		next = null
		prev = null
		return rv

## Builds a circular linked list from a sequence of `Vector2` points.
##
## `c` is the node script or class used to instantiate each list element.
static func pl_create(c, l):
	var rv: Variant = null
	for p in l:
		if rv == null:
			rv = c.new()
			rv.p = p
			rv.next = rv
			rv.prev = rv
		else:
			rv.prev.add(p)
	return rv

## Inserts a point into a skeleton face on the side selected by `location`.
##
## When `update_location` is true, the location is advanced to the inserted
## node. The inserted node is returned.
static func add_face_point(location, point, update_location = true):
	var new_point: Variant
	if location.after:
		new_point = location.point.add(point)
	else:
		new_point = location.point.prev.add(point)
	if update_location:
		location.point = new_point
	return new_point

## Computes the straight skeleton of a simple, non-degenerate polygon.
##
## Returns one array of `Vector2` points per input polygon edge. The input
## polygon is not modified. `canvas_item`, when provided, receives debug
## drawing; `epsilon` controls the merging of nearby vertices. Holes are not
## supported.
static func create_straight_skeleton(polygon, canvas_item = null, epsilon = 0.01):
	var s: Variant
	var points: Variant = [ ]
	var faces := [ ]
	var queue := [ ]
	s = polygon.size()
	for i in range(s):
		var p1: Variant = polygon[i]
		var p2: Variant = polygon[(i + 1) if (i != s - 1) else 0]
		points.append( { p = p1 } )
		faces.append(pl_create(PointList, [ p1, p2 ]))
	var first_pass := true
	while true:
		s = points.size()
		for i2 in range(s):
			var i1: Variant = (i2 - 1) if (i2 != 0) else (s - 1)
			var i3 := (i2 + 1) if (i2 != s - 1) else 0
			var p1: Variant = points[i1].p
			var p2: Variant = points[i2].p
			var p3: Variant = points[i3].p
			if canvas_item != null: canvas_item.draw_line(p1, p2, Color(1, 0, 0))
			var b: Variant = (p1-p2).normalized()+(p3-p2).normalized()
			var angle: Variant = 0.5*(p1-p2).angle_to(p3-p2)
			b = b.normalized() / sin(angle)
			points[i2].b = b
			points[i2].is_reflex = (sin(angle) < 0)
			if first_pass:
				points[i2].left_face = { point = faces[i1].next, after = true }
				points[i2].right_face = { point = faces[i2], after = false }
		var min_t: Variant = -1
		for i in range(s):
			var p1: Variant = points[i]
			var p2: Variant = points[(i + 1) if (i != s - 1) else 0]
			var a: Variant = p1.b-p2.b
			var b: Variant = p1.p-p2.p
			if a != Vector2(0, 0):
				var t: Variant
				if abs(a.y) > abs(a.x):
					t = -b.y/a.y
				else:
					t = -b.x/a.x
				if t > 0 && (min_t < 0 || t < min_t):
					min_t = t
		var split: Variant = null
		for i in range(s):
			var p: Variant = points[i]
			if !p.is_reflex:
				continue
			for j1 in range(s):
				var j2 := (j1 + 1) if (j1 != s - 1) else 0
				if i == j1 || i == j2:
					continue
				var p1: Variant = points[j1]
				var p2: Variant = points[j2]
				var u: Variant = (p2.p - p1.p).normalized()
				var normal := Vector2(u.y, -u.x)
				var speed: Variant = p.b.dot(normal)
				if speed > 0:
					continue
				var d: Variant = ((p1.p - p.p) - (p1.p - p.p).dot(u) * u).length()
				var t: Variant = d / (1-speed)
				var pi: Variant = p.p + t*p.b
				var pj1: Variant = p1.p + t*p1.b
				var pj2: Variant = p2.p + t*p2.b
				if (pj1 - pj2).length() == 0 || (pi - pj1).length() > (pj2 - pj1).length() || (pi - pj2).length() > (pj2 - pj1).length():
					continue
				if t >= 0 && (min_t < 0 || t < min_t):
					min_t = t
					split = { i = i, j1 = j1, j2 = j2 }
		if min_t < 0:
			if queue.is_empty():
				break
			else:
				points = queue.back()
				queue.pop_back()
				continue
		for i in range(s):
			if canvas_item != null: canvas_item.draw_line(points[i].p, points[i].p + min_t*points[i].b, Color(0, 0, 1))
			points[i].p += min_t*points[i].b
		if split != null:
			if canvas_item != null:
				canvas_item.draw_circle(points[split.i].p, 10, Color(0, 1, 0))
				canvas_item.draw_line(points[split.j1].p, points[split.j2].p, Color(0, 1, 0), 10)
			var p: Variant = points[split.i].p
			add_face_point(points[split.i].left_face, p)
			add_face_point(points[split.i].right_face, p)
			var new_point: Variant = add_face_point(points[split.j1].right_face, p, false)
			for i in range(split.i):
				points.append(points[0])
				points.pop_front()
			split.j1 -= split.i
			if split.j1 < 0: split.j1 += s
			split.j2 -= split.i
			if split.j2 < 0: split.j2 += s
			split.i = 0
			p = points[0]
			var new_points := [ { p = p.p, left_face = p.left_face, right_face = p.right_face } ]
			for i in range(s-split.j2):
				new_points.insert(1, points.back())
				points.pop_back()
			points[split.i].left_face = { point = new_point, after = true }
			new_points[0].right_face = { point = new_point, after = false }
			queue.append(new_points)
			s = points.size()
		for i in range(s-1, -1, -1):
			var p1: Variant = points[i].p
			var i2 := (i + 1) if (i != points.size() - 1) else 0
			var p2: Variant = points[i2].p
			if (p1-p2).length() < epsilon:
				add_face_point(points[i].right_face, p1)
				add_face_point(points[i].left_face, p1)
				add_face_point(points[i2].right_face, p1)
				points[i2].left_face = { point = points[i].left_face.point, after = points[i].left_face.after }
				points.remove_at(i)
		first_pass = false
	for f in range(faces.size()):
		var pl: Variant = faces[f]
		points = []
		var last_point: Variant = null
		while pl != null:
			if last_point == null || (pl.p-last_point).length() > epsilon:
				points.append(pl.p)
				last_point = pl.p
			pl = pl.remove()
		faces[f] = points
	return faces

# polygon clamping algorithm

## Returns whether `p` lies on or inside the half-plane defined by edge `e`.
##
## The edge uses the representation `a*x + b*y + c >= 0`.
static func is_inside_edge(p, e):
	return e.a*p.x+e.b*p.y+e.c >= 0

## Returns the intersection of the line through `p1` and `p2` with edge `e`.
##
## The edge uses the same `a*x + b*y + c` representation as
## `is_inside_edge`. The intersection is not clamped to the segment.
static func intersect_line_with_edge(p1, p2, e):
	var r1: Variant = e.a*p1.x+e.b*p1.y+e.c
	var r2: Variant = e.a*p2.x+e.b*p2.y+e.c
	return (r2*p1-r1*p2)/(r2-r1)

## Clips a non-empty polygon to an axis-aligned `Rect2`.
##
## The intermediate array must be nonempty at the start of each of the four
## passes; an empty result before a subsequent pass causes invalid last-element
## access. Uses Sutherland-Hodgman clipping against the four rectangle edges
## and returns a `PackedVector2Array`. The input polygon is not modified.
static func clamp_polygon(polygon, rect):
	var output: Variant = polygon
	for l in [ { a=1, b=0, c=-rect.position.x }, { a=0, b=1, c=-rect.position.y }, { a=-1, b=0, c=rect.end.x }, { a=0, b=-1, c=rect.end.y } ]:
		var input := output
		output = PackedVector2Array()
		var s: Variant = input[input.size()-1]
		for e in input:
			if is_inside_edge(e, l):
				if !is_inside_edge(s, l):
					output.append(intersect_line_with_edge(e, s, l))
				output.append(e)
			elif is_inside_edge(s, l):
				output.append(intersect_line_with_edge(e, s, l))
			s = e
	return output
