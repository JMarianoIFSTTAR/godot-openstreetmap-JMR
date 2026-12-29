## Handles steering, engine force, braking, backlight toggling, and the
## first-version OSM oneway wrong-way alert. Input is read through Godot's
## built-in ui_* InputMap actions (ui_up/ui_down/ui_left/ui_right/ui_select);
## no custom key bindings are defined in project.godot for these actions.
## Traceability: DEMO-ONEWAY.
extends VehicleBody3D

const ROAD_POSITIONING = preload("res://addons/openstreetmap/object_positioning.gd")

## Steering speed in radians per second.
const STEER_SPEED = 1

## Maximum steering angle in radians (~34 degrees).
const STEER_LIMIT = 0.6

const WRONG_WAY_ALERT_DELAY = 0.25
const WRONG_WAY_BRAKE_DELAY = 0.75
const WRONG_WAY_BRAKE_RATE = 40.0
const WRONG_WAY_MAX_BRAKE = 80.0

## Current steering angle in radians. Smoothed toward steer_target.
var steer_angle = 0

## Target steering angle in radians, set from input each physics frame.
var steer_target = 0

## Reference to the map node, lazily resolved on first physics frame.
var map = null

var wrong_way_time := 0.0
var wrong_way_brake := 0.0

## Maximum engine force in Newtons applied when accelerating.
@export var max_engine_force = 800
## Road width settings matching simple/roads.tscn and car/roads.tscn.
@export var road_lane_width = 1.2
@export var road_border_width = 0.0
@export var warning_label_path: NodePath = NodePath("../UserInterface/WrongWayWarning")

@onready var wrong_way_warning: Label = get_node_or_null(warning_label_path) as Label

func _physics_process(delta):
	if map == null:
		map = get_node_or_null("../Map")
	update_wrong_way(delta, is_wrong_way())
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
	if wrong_way_brake > 0.0:
		force = 0
	set_engine_force(force)
	set_brake(maxf(10 if brake_action else 0, wrong_way_brake))
	if (steer_target < steer_angle):
		steer_angle -= STEER_SPEED*delta
		if (steer_target > steer_angle):
			steer_angle=steer_target
	elif (steer_target > steer_angle):
		steer_angle += STEER_SPEED*delta
		if (steer_target < steer_angle):
			steer_angle=steer_target
	set_steering(steer_angle)
	if force < 0 || brake_action || wrong_way_brake > 0.0:
		$BackLights.show()
	else:
		$BackLights.hide()
	if map != null:
		map.set_center(Vector2(position.x, position.z))

## Returns true when at least one current tile reports wrong-way movement and
## no nearby tile or intersection segment allows the current direction.
func is_wrong_way() -> bool:
	if map == null:
		return false
	var wrong_way := false
	for tile in map.tiles:
		if not is_instance_valid(tile) or not (tile is Node3D):
			continue
		var tile_node := tile as Node3D
		var data: Variant = tile_node.get("data")
		if not (data is Dictionary) or not data.has("roads"):
			continue
		var local_position := tile_node.to_local(global_position)
		var local_velocity := tile_node.global_transform.basis.inverse() * linear_velocity
		var status := ROAD_POSITIONING.driving_status(
			Vector2(local_position.x, local_position.z),
			Vector2(local_velocity.x, local_velocity.z),
			data.roads,
			road_lane_width,
			road_border_width
		)
		if status == ROAD_POSITIONING.DIRECTION_ALLOWED:
			return false
		if status == ROAD_POSITIONING.DIRECTION_WRONG_WAY:
			wrong_way = true
	return wrong_way

## Shows the alert before applying a progressively increasing automatic brake.
## When the violation ends, the timer and brake decay twice as fast.
func update_wrong_way(delta: float, wrong_way: bool) -> void:
	if wrong_way:
		wrong_way_time += delta
	else:
		wrong_way_time = maxf(0.0, wrong_way_time - delta * 2.0)
	wrong_way_brake = 0.0
	if wrong_way_time > WRONG_WAY_BRAKE_DELAY:
		wrong_way_brake = minf(
			WRONG_WAY_MAX_BRAKE,
			(wrong_way_time - WRONG_WAY_BRAKE_DELAY) * WRONG_WAY_BRAKE_RATE
		)
	if wrong_way_warning != null:
		wrong_way_warning.visible = wrong_way_time >= WRONG_WAY_ALERT_DELAY


func reset_wrong_way() -> void:
	wrong_way_time = 0.0
	wrong_way_brake = 0.0
	if wrong_way_warning != null:
		wrong_way_warning.hide()


## Resets only the vehicle's local position to the origin. Does not
## perform geographic recentering itself; the map recenters on subsequent
## physics frames via map.set_center() in _physics_process.
## Connected to the Locations new_location signal in car/test.tscn.
## @param lat Latitude in degrees (unused, kept for signal compatibility).
## @param lon Longitude in degrees (unused, kept for signal compatibility).
func teleport(lat, lon):
	position = Vector3(0, 0, 0)
	reset_wrong_way()
