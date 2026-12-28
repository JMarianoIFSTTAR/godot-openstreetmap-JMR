## Editor tool: loads a binary map file and visualizes building polygons.
##
## Reads a legacy binary format (16-bit id, 8-bit version, 16-bit building_count,
## then per-building: 8-bit height, 16-bit point count, then X/Y float pairs).
## Each building becomes a `skeleton_test.gd` Polygon2D child. Points are scaled
## by 100 with small random jitter. Used for debugging geometry generation in
## the editor.
@tool
extends Node2D

## Path to the binary map file. Setting reloads and rebuilds all children.
@export var mapfile : String = "" : set = set_mapfile

func _ready():
	pass

## Sets the map file path and rebuilds polygon children from its contents.
##
## Removes all existing children first. If the path is empty or the file does
## not exist, does nothing further.
func set_mapfile(n):
	for c in get_children():
		remove_child(c)
	mapfile = n
	if n == "" or not FileAccess.file_exists(n):
		return
	var file := FileAccess.open(n, FileAccess.READ)
	var id := file.get_16()
	var version := file.get_8()
	var building_count := file.get_16()
	var windows_array := []
	for i in range(building_count):
		var polygon := PackedVector2Array()
		var height := file.get_8()
		var point_count := file.get_16()
		for j in range(point_count):
			var x := file.get_float()
			var y := file.get_float()
			polygon.append(100*Vector2(x, y)+0.1*Vector2(randf()-0.5, randf()-0.5))
		var o := preload("res://addons/openstreetmap/tools/skeleton_test.gd").new()
		o.set_polygon(polygon)
		add_child(o)
		o.set_owner(self)
	file.close()
