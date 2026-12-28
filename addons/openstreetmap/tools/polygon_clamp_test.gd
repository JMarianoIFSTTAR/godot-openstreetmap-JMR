## Editor diagnostic tool for polygon clamping against a rectangular region.
##
## Intended to clamp this node's polygon to the rectangle derived from its `rect`
## child and draw the result in red with green vertices and edges. The child must
## provide a shape with `size` (a `RectangleShape2D` in the supplied scene).
## Current limitations: `show_polygons` is not read by `_draw`, and
## `clamp_polygon` returns a single `PackedVector2Array`, while `_draw` iterates
## that point array as though it were an array of polygons.
@tool
extends Polygon2D

## Whether to draw the clamped output polygons. Currently unread by `_draw`, so
## changing this flag does not toggle drawing.
@export var show_polygons : bool = true :
	set = set_show_polygons

func _ready():
	pass

## Tests whether point `p` is inside the half-plane defined by edge `e`.
##
## `e` is a Dictionary with `a`, `b`, `c` coefficients of the line equation
## `a*x + b*y + c = 0`. Returns true when `p` is on or inside the half-plane
## (`a*p.x + b*p.y + c >= 0`).
func is_inside_edge(p, e):
	return e.a*p.x+e.b*p.y+e.c >= 0

## Computes the intersection of the infinite line through `p1` and `p2` with the
## infinite edge line `e`; the result is not clamped to either segment.
##
## `e` is a Dictionary with `a`, `b`, `c` coefficients. Returns a Vector2.
func intersect_line_with_edge(p1, p2, e):
	var r1: Variant = e.a*p1.x+e.b*p1.y+e.c
	var r2: Variant = e.a*p2.x+e.b*p2.y+e.c
	return (r2*p1-r1*p2)/(r2-r1)

## Attempts to draw the clamped result in red with green vertex markers and edges.
## Current limitation: the loop iterates the single point array returned by
## `clamp_polygon` as though each item were a polygon, and does not check
## `show_polygons`.
func _draw():
	var geometry := preload("res://addons/openstreetmap/global/geometry.gd")
	var rect_node := get_node("rect")
	var half: Variant = rect_node.get_shape().size * 0.5
	var rect: Variant = rect_node.get_transform() * Rect2(-half, 2*half)
	var output: Variant = geometry.clamp_polygon(get_polygon(), rect)
	if output != null:
		for p in output:
			draw_colored_polygon(p, Color(1, 0, 0))
			var s: Variant = p.size()
			for i in range(p.size()):
				draw_circle(p[i], 3, Color(0, 1, 0))
				draw_line(p[i], p[(i+1)%s], Color(0, 1, 0), 3)

## Sets the flag and queues a redraw. The flag is currently not read by `_draw`,
## so this does not enable or disable drawing.
func set_show_polygons(b):
	show_polygons = b
	queue_redraw()
