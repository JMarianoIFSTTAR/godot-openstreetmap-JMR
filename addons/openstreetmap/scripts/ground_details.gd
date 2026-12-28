## Batches detail mesh instances into a grid of MultiMesh nodes for one tile.
##
## On ready, divides the tile into a `subdivide` by `subdivide` grid, with each
## cell spanning `osm.TILE_SIZE / subdivide` world units. Instance positions use
## tile-local X/Z coordinates in world units and must lie within the tile bounds.
extends Node3D

## Mesh rendered for every detail instance.
@export var mesh : Mesh
## Number of grid divisions along each tile axis.
@export_range(1, 8) var subdivide : int  = 4

var count := 0
var instances := []
var subdivisions := []

func _ready():
	var subdivision_length := osm.TILE_SIZE / subdivide
	instances.resize(subdivide*subdivide)
	subdivisions.resize(subdivide*subdivide)
	for x in range(subdivide):
		for y in range(subdivide):
			var multimesh_instance := MultiMeshInstance3D.new()
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.set_mesh(mesh)
			#multimesh.set_aabb(Rect3(Vector3(-subdivision_length*0.5, 0, -subdivision_length*0.5), Vector3(subdivision_length, 100, subdivision_length)))
			multimesh_instance.set_multimesh(multimesh)
			multimesh_instance.position = Vector3((x+0.5)*subdivision_length, 0, (y+0.5)*subdivision_length)
			add_child(multimesh_instance)
			subdivisions[x+y*subdivide] = multimesh_instance
			instances[x+y*subdivide] = []

## Queues one instance position in the appropriate subdivision cell.
##
## X and Z select the cell; the full position, including Y, is retained. The
## position must be inside the tile because cell indices are not clamped.
## Call `update()` to upload queued positions and clear the queues.
## [param pos] Tile-local position in world units to queue.
func add(pos):
	var subdivision_length := osm.TILE_SIZE / subdivide
	var x := int(pos.x / subdivision_length)
	var y := int(pos.z / subdivision_length)
	instances[x+y*subdivide].append(pos-Vector3())
	count += 1

## Replaces each cell's MultiMesh contents with the newly queued batch and then
## clears the queued arrays.
##
## Each new instance is translated relative to its cell's MultiMeshInstance3D
## origin and rotated around Y by its index in radians. Prior instances are not
## accumulated; `count` is reset to zero.
func update():
	var identity := Transform3D(Quaternion(Vector3(0, 1, 0), 0))
	var subdivision_length := osm.TILE_SIZE / subdivide
	for i in range(subdivide*subdivide):
		var instance_count: Variant = instances[i].size()
		var multimesh: Variant = subdivisions[i].get_multimesh()
		var center: Variant = subdivisions[i].position
		multimesh.set_instance_count(instance_count)
		for j in range(instance_count):
			multimesh.set_instance_transform(j, identity.translated(instances[i][j]-center).rotated(Vector3(0, 1, 0), j))
		instances[i] = []
	count = 0
