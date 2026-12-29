extends Node3D

@export var latitude := 48.8566
@export var longitude := 2.3522

@onready var map = $Map


func _ready() -> void:
	go_to_lat_lon(latitude, longitude)


func go_to_lat_lon(lat: float, lon: float) -> void:
	map.reference_position = osm.pos2tile(lon, lat)
	map.set_center(Vector2.ZERO)
