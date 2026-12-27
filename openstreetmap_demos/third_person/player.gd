## Third-person player controller.
## Movement is read from Godot's built-in ui_* InputMap actions and
## joystick axes 0/1 (no hardcoded WASD); jumping uses the custom
## "jump" action (Space in project.godot). Handles gravity and
## Run/Idle animation state, and recenters the map as the player moves.
extends CharacterBody3D

## Target horizontal speed in meters per second. Actual horizontal
## velocity is smoothed toward this target via lerp and can be lower
## due to acceleration, diagonal input clamping, or collisions.
@export var run_speed : float = 10.0

## Reference to the map node, lazily resolved on first physics frame.
var map = null

## Accumulated motion vector (unused in current implementation).
var motion = Vector3(0, 0, 0)

## Player position from the previous physics frame, used for
## velocity-based animation state detection.
var previous_position = Vector3(0, 0, 0)

func _ready():
	pass

func _physics_process(delta):
	motion.y += -9.8*delta
	velocity.y += -9.8*delta
	move_and_slide()
	var direction = Vector2(0, 0)
	direction.y += run_speed*Input.get_joy_axis(0, 0)
	direction.x -= run_speed*Input.get_joy_axis(0, 1)
	if Input.is_action_pressed("ui_up"):
		direction.x += run_speed
	if Input.is_action_pressed("ui_down"):
		direction.x -= run_speed
	if Input.is_action_pressed("ui_left"):
		direction.y -= run_speed
	if Input.is_action_pressed("ui_right"):
		direction.y += run_speed
	if direction.length() > run_speed:
		direction /= direction.length()
		direction *= run_speed
	var camera = get_node("../Camera")
	if camera != null:
		direction = direction.rotated(-0.5*PI - camera.rotation.y)
	var h_motion_influence = delta
	if is_on_floor():
		h_motion_influence *= 10
		velocity.y = 0
		if Input.is_action_just_pressed("jump"):
			velocity.y = 10
	var h_motion = Vector2(velocity.x, velocity.z)
	h_motion.x = lerp(h_motion.x, direction.x, h_motion_influence)
	h_motion.y = lerp(h_motion.y, direction.y, h_motion_influence)
	if (previous_position-position).length()/delta > 1:
		$Model.anim("Run")
		rotation.y = 0.5*PI - h_motion.angle()
	else:
		$Model.anim("Idle")
	previous_position = position
	velocity.x = h_motion.x
	velocity.z = h_motion.y
	if map == null:
		map = get_node("../Map")
	else:
		map.set_center(Vector2(position.x, position.z))

## Resets only the player's local state: position, velocity, and
## previous_position to zero/origin. Does not perform geographic
## recentering itself; the map recenters on subsequent physics frames
## via map.set_center() in _physics_process.
## Connected to the Locations new_location signal in third_person/test.tscn.
## @param lat Latitude in degrees (unused, kept for signal compatibility).
## @param lon Longitude in degrees (unused, kept for signal compatibility).
func teleport(lat, lon):
	position = Vector3(0, 0, 0)
	velocity = Vector3(0, 0, 0)
	previous_position = Vector3(0, 0, 0)
