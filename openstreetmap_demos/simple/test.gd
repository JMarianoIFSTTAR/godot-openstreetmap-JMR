## Shared root controller for the demo scenes: car/test.tscn,
## simple/test.tscn, and third_person/test.tscn all use this script.
## Handles ground click events (moving the camera and recentering the
## map) and provides a teleport function that repositions the map grid
## for given geographic coordinates. _ready() applies the location currently
## displayed by UserInterface/Locations.
extends Node3D

const DEMO_SWITCH = preload("res://openstreetmap_demos/demo_switch.gd")

@onready var camera = get_node_or_null("Camera")
@onready var map = get_node("Map")

var quads = []
var texture_cache = {}
var reference_position = Vector2(0, 0)
var x = null
var y = null
var event_timestamp = 0

func _ready():
	if DEMO_SWITCH.restore(self, game_state):
		reference_position = map.reference_position
		x = reference_position.x
		y = reference_position.y
		return
	var locations = get_node_or_null("UserInterface/Locations")
	if locations != null:
		var lat := float(locations.get_node("Latitude").text)
		var lon := float(locations.get_node("Longitude").text)
		teleport(lat, lon)

func _on_Ground_input_event(_c, event, click_pos, _click_normal, _shape_idx):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.is_pressed():
				event_timestamp = Time.get_ticks_msec()
			elif Time.get_ticks_msec()-event_timestamp < 200:
				if event.double_click:
					pass
				elif camera != null:
					camera.set_target_pos(click_pos)
					map.set_center(Vector2(click_pos.x, click_pos.z))

## Repositions the map grid for the given geographic coordinates:
## converts lat/lon to tile coordinates via osm.pos2tile, sets
## Map.reference_position, and recenters the tile grid at (0, 0).
## Does NOT move any actor node and does NOT cancel or retarget camera
## movement; actor resets are handled by separate signal connections
## (e.g. Car.teleport or Player.teleport in the demo scenes).
## Connected to the Locations new_location signal in the demo scenes.
## @param lat Latitude in degrees.
## @param lon Longitude in degrees.
func teleport(lat : float, lon : float):
	if map != null:
		var default_pos = osm.pos2tile(lon, lat)
		x = default_pos.x
		y = default_pos.y
		map.reference_position = Vector2(x, y) # reference_position?
		map.set_center(Vector2(0, 0))
