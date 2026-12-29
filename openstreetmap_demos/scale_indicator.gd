class_name MapScaleIndicator
extends MarginContainer

## Traceability: DEMO-SCALE.
## Shows camera zoom and an approximate ground scale below the demo compass.
## Scale is sampled at the viewport center, then at 65% and 80% of its height
## when the center rays do not intersect the ground. World units follow the
## project's metre convention; this is a local approximation, not a geodetic
## measurement uniform across the view.

const BACKGROUND_COLOR = Color(0.03, 0.05, 0.08, 0.78)
const BORDER_COLOR = Color(0.90, 0.95, 1.0, 0.55)
const SAMPLE_PIXELS = 32.0
const TARGET_BAR_PIXELS = 96.0
const ZOOM_PROVIDER_GROUP = "map_zoom_provider"
const MIN_RAY_DIRECTION_Y = 0.000001
const MIN_WORLD_DISTANCE = 0.000001
const REFERENCE_POINTS = [
	Vector2(0.5, 0.5),
	Vector2(0.5, 0.65),
	Vector2(0.5, 0.8),
]

@onready var zoom_label: Label = $VBox/ZoomLabel
@onready var scale_label: Label = $VBox/ScaleLabel
@onready var scale_bar: MapScaleBar = $VBox/ScaleBar

var zoom_value: Variant = null
var meters_per_pixel := 0.0
var scale_distance := 0.0


func _ready() -> void:
	resized.connect(_update_from_active_camera)
	scale_bar.resized.connect(_update_from_active_camera)
	_update_from_active_camera()


func _process(_delta: float) -> void:
	_update_from_active_camera()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, BACKGROUND_COLOR, true)
	draw_rect(rect, BORDER_COLOR, false, 1.0)


func _update_from_active_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		zoom_value = null
		zoom_label.text = format_zoom(null)
		meters_per_pixel = 0.0
		_update_scale()
		return
	update_from_camera(camera)


## Updates the readout from an explicit camera and its actual viewport.
func update_from_camera(camera: Camera3D) -> void:
	if camera == null:
		zoom_value = null
		zoom_label.text = format_zoom(null)
		meters_per_pixel = 0.0
		_update_scale()
		return
	var provider := find_zoom_provider(camera)
	zoom_value = null if provider == null else float(provider.call("get_zoom"))
	zoom_label.text = format_zoom(zoom_value)
	meters_per_pixel = ground_meters_per_pixel(camera)
	_update_scale()


## Finds an explicitly grouped zoom provider on the camera or its ancestors.
static func find_zoom_provider(camera: Camera3D) -> Node:
	var node: Node = camera
	while node != null:
		if node.is_in_group(ZOOM_PROVIDER_GROUP) and node.has_method("get_zoom"):
			return node
		node = node.get_parent()
	return null


static func format_zoom(value: Variant) -> String:
	if value == null:
		return "Camera zoom: N/A"
	return "Camera zoom: %.2f" % float(value)


## Returns world metres per screen pixel at the first usable reference point.
static func ground_meters_per_pixel(camera: Camera3D) -> float:
	if camera == null:
		return 0.0
	var viewport_size := camera.get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return 0.0
	var sample_pixels := minf(SAMPLE_PIXELS, viewport_size.x * 0.25)
	for uv in REFERENCE_POINTS:
		var center: Vector2 = viewport_size * uv
		var left = _ground_intersection(camera, center - Vector2(sample_pixels * 0.5, 0.0))
		var right = _ground_intersection(camera, center + Vector2(sample_pixels * 0.5, 0.0))
		if left == null or right == null:
			continue
		var left_hit: Vector3 = left
		var right_hit: Vector3 = right
		var world_distance := left_hit.distance_to(right_hit)
		if world_distance > MIN_WORLD_DISTANCE:
			return world_distance / sample_pixels
	return 0.0


static func _ground_intersection(camera: Camera3D, screen_point: Vector2) -> Variant:
	var origin := camera.project_ray_origin(screen_point)
	var direction := camera.project_ray_normal(screen_point)
	if absf(direction.y) < MIN_RAY_DIRECTION_Y:
		return null
	var distance := -origin.y / direction.y
	if distance < 0.0:
		return null
	return origin + direction * distance


## Chooses a nearby 1/2/5 × 10^n distance for the requested target.
static func nice_scale_distance(target_distance: float) -> float:
	if target_distance <= 0.0:
		return 0.0
	var exponent := floorf(log(target_distance) / log(10.0) + 0.000000001)
	var magnitude := pow(10.0, exponent)
	var normalized := target_distance / magnitude
	var leading := 1.0
	if normalized >= 5.0:
		leading = 5.0
	elif normalized >= 2.0:
		leading = 2.0
	return leading * magnitude


static func format_scale_distance(distance: float) -> String:
	if distance <= 0.0:
		return "N/A"
	if distance >= 1000.0:
		return "%.1f km" % (distance / 1000.0)
	if distance >= 10.0:
		return "%.0f m" % distance
	if distance >= 1.0:
		return "%.1f m" % distance
	return "%.2f m" % distance


func _update_scale() -> void:
	var available_width := scale_bar.size.x
	if available_width <= 0.0:
		available_width = maxf(size.x - 16.0, 0.0)
	var target_width := minf(TARGET_BAR_PIXELS, available_width)
	if meters_per_pixel <= 0.0 or target_width <= 0.0:
		_set_scale_unavailable()
		return
	scale_distance = nice_scale_distance(meters_per_pixel * target_width)
	if scale_distance <= 0.0:
		_set_scale_unavailable()
		return
	scale_label.text = "Scale: " + format_scale_distance(scale_distance)
	scale_bar.bar_width = scale_distance / meters_per_pixel


func _set_scale_unavailable() -> void:
	scale_distance = 0.0
	scale_label.text = "Scale: N/A"
	scale_bar.bar_width = 0.0
