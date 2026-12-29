## Draws a compass rose synchronized with the active 3D camera.
## Cardinal labels orbit with the rose but counter-rotate to remain upright.
## The root and its children ignore mouse input so the overlay never blocks map controls.
extends Control

const BACKGROUND_COLOR = Color(0.03, 0.05, 0.08, 0.78)
const RING_COLOR = Color(0.90, 0.95, 1.0, 0.95)
const NORTH_COLOR = Color(0.95, 0.25, 0.20, 1.0)
const SOUTH_COLOR = Color(0.90, 0.95, 1.0, 1.0)
const MIN_PROJECTED_LENGTH_SQUARED = 0.000001

@onready var cardinal_points := $CardinalPoints as GridContainer
@onready var cardinal_labels := [
	$CardinalPoints/North,
	$CardinalPoints/East,
	$CardinalPoints/South,
	$CardinalPoints/West,
]

## Clockwise dial rotation in radians. Zero places north at the top.
var heading := 0.0


func _ready() -> void:
	resized.connect(_update_pivots)
	for label in cardinal_labels:
		label.resized.connect(_update_pivots)
	_update_pivots()
	_apply_heading()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var basis := camera.global_transform.basis
	var right := Vector2(basis.x.x, basis.x.z)
	var up := Vector2(basis.y.x, basis.y.z)
	if right.length_squared() < MIN_PROJECTED_LENGTH_SQUARED or up.length_squared() < MIN_PROJECTED_LENGTH_SQUARED:
		return

	# Map coordinates are X east/Z south, so world north is Vector2(0, -1).
	# Project it onto the camera's screen right/up axes to find its screen direction.
	right = right.normalized()
	up = up.normalized()
	var north := Vector2(0, -1)
	var screen_north := Vector2(north.dot(right), -north.dot(up))
	if screen_north.length_squared() < MIN_PROJECTED_LENGTH_SQUARED:
		return
	set_heading(screen_north.angle() + PI * 0.5)


## Sets the clockwise dial rotation in radians.
func set_heading(value: float) -> void:
	var wrapped := wrapf(value, -PI, PI)
	if is_equal_approx(heading, wrapped):
		return
	heading = wrapped
	if cardinal_points != null:
		_apply_heading()


func _apply_heading() -> void:
	cardinal_points.rotation = heading
	for label in cardinal_labels:
		label.rotation = -heading
	queue_redraw()


func _update_pivots() -> void:
	if cardinal_points == null:
		return
	cardinal_points.pivot_offset = cardinal_points.size * 0.5
	for label in cardinal_labels:
		label.pivot_offset = label.size * 0.5


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.24
	draw_circle(center, radius + 6.0, BACKGROUND_COLOR)
	draw_arc(center, radius + 3.0, 0.0, TAU, 64, RING_COLOR, 1.5, true)

	for i in range(8):
		var angle := -PI * 0.5 + float(i) * TAU / 8.0
		var direction := Vector2(cos(angle), sin(angle)).rotated(heading)
		var inner_radius := radius - (6.0 if i % 2 == 0 else 3.0)
		var width := 2.0 if i % 2 == 0 else 1.0
		draw_line(
			center + direction * inner_radius,
			center + direction * (radius + 2.0),
			RING_COLOR,
			width,
			true
		)

	var left := center + Vector2(-radius * 0.14, 0.0).rotated(heading)
	var right := center + Vector2(radius * 0.14, 0.0).rotated(heading)
	var north := center + Vector2(0.0, -radius * 0.78).rotated(heading)
	var south := center + Vector2(0.0, radius * 0.78).rotated(heading)
	draw_colored_polygon(PackedVector2Array([south, right, left]), SOUTH_COLOR)
	draw_colored_polygon(PackedVector2Array([north, left, right]), NORTH_COLOR)
	draw_circle(center, 2.5, BACKGROUND_COLOR)
