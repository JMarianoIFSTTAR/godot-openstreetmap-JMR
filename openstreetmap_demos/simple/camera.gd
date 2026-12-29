## RTS-style map camera controller for the simple demo.
## Supports panning with the ui_* actions, zooming with the mouse wheel,
## rotating with mouse drag, and click-to-move targeting.
## Emits moved_to at the end of each physics frame in which the rig
## moved (during click-to-move animation or keyboard panning).
extends Node3D

const MAX_ZOOM = 10.0

@onready var rotate_y = get_node("RotateY")
@onready var rotate_x = get_node("RotateY/RotateX")
@onready var camera = get_node("RotateY/RotateX/Camera")

## Whether the camera is currently animating toward target_pos.
var moving = false

## Target position in world coordinates when moving to a clicked point.
var target_pos = Vector3(0, 0, 0)

## Zoom level, clamped to [1, 10]. Starts at 10 (the highest altitude).
## Scales the camera child's local offset position and its near/far planes;
## the FOV stays fixed at 60 degrees.
var zoom = MAX_ZOOM : set = set_zoom, get = get_zoom

## Whether the left mouse button is currently held for dragging.
var drag = false

## Last mouse position during a drag, in viewport coordinates.
var touch_pos = Vector2(0, 0)

## Emitted at the end of each physics frame in which the rig root moved:
## every frame during click-to-move animation, and each frame with
## arrow-key panning input. Not emitted while idle.
## @param p The rig root's local XZ position as Vector2(x, z)
##   (this Node3D's position, not the Camera3D child's global position).
signal moved_to(p)

func _ready():
	add_to_group("map_zoom_provider")
	set_zoom(MAX_ZOOM)
	set_physics_process(true)
	set_process_input(true)

## Sets the rig to animate toward the given world position and saves the
## corresponding tile coordinates to game state. Does NOT recenter the
## map; map recentering on ground clicks is done separately by the scene
## root (test.gd) via map.set_center().
## @param pos Target position in world coordinates (Vector3, y is ignored).
func set_target_pos(pos):
	var abs_pos = get_node("../Map").reference_position + Vector2(pos.x, pos.z)/osm.TILE_SIZE
	game_state.set_var("Player/Position/X", abs_pos.x)
	game_state.set_var("Player/Position/Y", abs_pos.y)
	game_state.write()
	target_pos = Vector3(pos.x, 0, pos.z)
	moving = true

func get_zoom():
	return zoom

## Sets the zoom level, clamped to [1, 10]. Repositions the camera child
## via rotate_camera(0, 0) (offset scaled by zoom) and updates its
## perspective to set_perspective(60, zoom, zoom*750): FOV stays 60
## degrees while the near plane = zoom and far plane = zoom * 750.
## @param z Desired zoom factor (1 = closest, 10 = farthest).
func set_zoom(z):
	zoom = z
	if zoom < 1: zoom = 1
	if zoom > MAX_ZOOM: zoom = MAX_ZOOM
	rotate_camera(0, 0)
	camera.set_perspective(60, zoom, zoom*750)

## Rotates the camera rig by the given deltas.
## Clamps the vertical angle to [0, 1.25] radians and adjusts
## the camera height based on the tilt angle and zoom level.
## @param rx Vertical rotation delta in pixels (from mouse drag).
## @param ry Horizontal rotation delta in radians.
func rotate_camera(rx, ry):
	var r = rotate_y.get_rotation()
	rotate_y.set_rotation(Vector3(r.x, r.y+ry, r.z))
	r = rotate_x.get_rotation()
	var angle = max(0, min(1.25, r.x-0.004*rx))
	rotate_x.set_rotation(Vector3(angle, r.y, r.z))
	camera.set_position(zoom * Vector3(0, 100-62*angle*angle, 0))

func _input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			drag = event.is_pressed()
			touch_pos = event.position
		elif event.is_pressed() && event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_zoom(get_zoom()*1.05)
		elif event.is_pressed() && event.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_zoom(get_zoom()/1.05)
	if event is InputEventMouseMotion && drag:
		var rx = event.position.y-touch_pos.y
		var ry = -0.004*(event.position.x-touch_pos.x)
		rotate_camera(rx, ry)
		touch_pos = event.position

func _physics_process(delta):
	if moving:
		var t = get_position()
		t += 300*delta*(target_pos-t).normalized()
		set_position(t)
		if (target_pos-t).length() < 10:
			moving = false
	else:
		var translate_x = 0
		var translate_y = 0
		#var translate_z = 0
		if Input.is_action_pressed("ui_left"):
			translate_x -= 1
		if Input.is_action_pressed("ui_right"):
			translate_x += 1
		if Input.is_action_pressed("ui_up"):
			translate_y -= 1
		if Input.is_action_pressed("ui_down"):
			translate_y += 1
		if translate_x != 0 || translate_y != 0:
			var direction = 50*Vector2(translate_x, translate_y).rotated(rotate_y.get_rotation().y)
#			if Input.is_action_pressed("run"):
#				direction *= 3
			set_position(get_position()+delta*Vector3(direction.x, 0, direction.y))
		else:
			return
	emit_signal("moved_to", Vector2(get_position().x, get_position().z))
