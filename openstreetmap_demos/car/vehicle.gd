## Arcade-style vehicle controller for the car demo.
## Handles steering, engine force, braking, and backlight toggling.
## Input is read through Godot's built-in ui_* InputMap actions
## (ui_up/ui_down/ui_left/ui_right/ui_select); no custom key bindings
## are defined in project.godot for these actions.
extends VehicleBody3D

## Steering speed in radians per second.
const STEER_SPEED = 1

## Maximum steering angle in radians (~23 degrees).
const STEER_LIMIT = 0.4

## Current steering angle in radians. Smoothed toward steer_target.
var steer_angle = 0

## Target steering angle in radians, set from input each physics frame.
var steer_target = 0

## Reference to the map node, lazily resolved on first physics frame.
var map = null

## Maximum engine force in Newtons applied when accelerating.
@export var max_engine_force = 800

func _physics_process(delta):
	var force = 0
	var brake_action = Input.is_action_pressed("ui_select")
	steer_target=0
	if (Input.is_action_pressed("ui_left")):
		steer_target += STEER_LIMIT
	if (Input.is_action_pressed("ui_right")):
		steer_target -= STEER_LIMIT
	# Reduce steering at speed: full lock only when slow, so the car does not
	# roll over while cornering fast.
	steer_target /= 1.0 + linear_velocity.length() * 0.2
	if (Input.is_action_pressed("ui_up")):
		force += max_engine_force
	if (Input.is_action_pressed("ui_down")):
		force -= max_engine_force
	set_engine_force(force)
	set_brake(10 if brake_action else 0)
	if (steer_target < steer_angle):
		steer_angle -= STEER_SPEED*delta
		if (steer_target > steer_angle):
			steer_angle=steer_target
	elif (steer_target > steer_angle):
		steer_angle += STEER_SPEED*delta
		if (steer_target < steer_angle):
			steer_angle=steer_target
	set_steering(steer_angle)
	if force < 0 || brake_action:
		$BackLights.show()
	else:
		$BackLights.hide()
	if map == null:
		map = get_node("../Map")
	else:
		map.set_center(Vector2(position.x, position.z))

## Resets only the vehicle's local position to the origin. Does not
## perform geographic recentering itself; the map recenters on subsequent
## physics frames via map.set_center() in _physics_process.
## Connected to the Locations new_location signal in car/test.tscn.
## @param lat Latitude in degrees (unused, kept for signal compatibility).
## @param lon Longitude in degrees (unused, kept for signal compatibility).
func teleport(lat, lon):
	position = Vector3(0, 0, 0)
