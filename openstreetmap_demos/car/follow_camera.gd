## Follow camera for the car demo.
## Each physics frame it keeps its position at a constrained offset from
## the origin of its immediate parent node (the "cambase" Node3D in
## car_base.tscn, a child of the Car vehicle), looks at that parent,
## and applies a vertical look-angle adjustment. The camera is set as
## top-level so it is not moved by the parent's transform.
extends Camera3D

## RIDs of physics bodies intended for collision exclusion. Populated in
## _ready() with the RID of the nearest ancestor RigidBody3D (the vehicle),
## but never actually used to exclude any collisions in this script.
var collision_exception=[]

## Minimum distance in meters to keep from the target (immediate parent).
@export var min_distance=0.5

## Maximum distance in meters to keep from the target (immediate parent).
@export var max_distance=4.0

## Vertical look angle adjustment in degrees.
@export var angle_v_adjust=0.0

## Aperture in degrees for automatic turn raycasts (unused in this demo).
@export var autoturn_ray_aperture=25

## Speed for automatic turn interpolation (unused in this demo).
@export var autoturn_speed=50

## Maximum height offset in meters above the target.
var max_height = 2.0

## Minimum height offset in meters below the target.
var min_height = 0

func _physics_process(dt):
	var target  = get_parent().get_global_transform().origin
	var pos = get_global_transform().origin
	var up = Vector3(0,1,0)

	var delta = pos - target

	if (delta.length() < min_distance):
		delta = delta.normalized() * min_distance
	elif (delta.length() > max_distance):
		delta = delta.normalized() * max_distance

	#check upper and lower height
	if ( delta.y > max_height):
		delta.y = max_height
	if ( delta.y < min_height):
		delta.y = min_height

	pos = target + delta

	look_at_from_position(pos,target,up)

	# TODO: turn a little up or down
	var t = get_transform()
	t.basis = Basis(t.basis[0], deg_to_rad(angle_v_adjust)) * t.basis
	set_transform(t)

func _ready():
	# Godot 4 class names: the vehicle is a VehicleBody3D, which inherits
	# RigidBody3D; there is no "RigidBody" class anymore.
	var node = self
	while node != null:
		if node.is_class("RigidBody3D"):
			collision_exception.append(node.get_rid())
			break
		else:
			node = node.get_parent()
	set_as_top_level(true)






