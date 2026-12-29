class_name MapScaleBar
extends Control

## Draws a horizontal scale bar with end ticks. The parent owns the calculation.

const BAR_COLOR = Color(0.90, 0.95, 1.0, 0.95)

var bar_width: float = 0.0:
	set(value):
		var sanitized := maxf(value, 0.0)
		if is_equal_approx(bar_width, sanitized):
			return
		bar_width = sanitized
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var width := minf(bar_width, size.x)
	if width <= 0.0:
		return
	var middle := size.y * 0.5
	draw_line(Vector2(0.0, middle), Vector2(width, middle), BAR_COLOR, 2.0, true)
	draw_line(Vector2.ZERO, Vector2(0.0, size.y), BAR_COLOR, 2.0, true)
	draw_line(Vector2(width, 0.0), Vector2(width, size.y), BAR_COLOR, 2.0, true)
