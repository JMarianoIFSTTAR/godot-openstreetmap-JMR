## Editor diagnostic tool: visualizes the straight skeleton of a polygon.
##
## Computes the straight skeleton of this node's own polygon (a Polygon2D) using
## `geometry.create_straight_skeleton`. When `show_polygons` is true, draws each
## returned face with a random fill, colored edges, and short guide lines. The
## geometry helper also receives this node as a canvas item and draws its own
## debug lines. Used to debug roof geometry generation in the editor. Also
## instantiated programmatically by `map2polygons.gd` to inspect building footprints.
@tool
extends Polygon2D

## Whether to draw the random fills, edges, and guide lines in `_draw`. The
## geometry helper's own canvas debug lines are not gated by this flag.
@export var show_polygons : bool = true : set = set_show_polygons

func _ready():
	pass

## Draws random-colored skeleton faces, edges, and short guide lines when
## `show_polygons` is true; the helper's own debug drawing is not gated by it.
func _draw():
	var geometry := preload("res://addons/openstreetmap/global/geometry.gd")
	var skeleton: Variant = geometry.create_straight_skeleton(get_polygon(), self)
	if show_polygons:
		for p in skeleton: draw_colored_polygon(p, Color(0.7*randf(), 0.7*randf(), 0.7*randf()))
		for p in skeleton:
			var c := Color(randf(), randf(), randf(), 1)
			for i in range(p.size()):
				var i2 := i-1 if (i>0) else 0
				draw_line(p[i], p[i2], c, 5)
				draw_line(p[i], p[i]+50*Vector2(1, 0).rotated(i*0.2), c, 5)

## Sets whether to draw the skeleton faces and queues a redraw.
func set_show_polygons(b):
	show_polygons = b
	queue_redraw()
