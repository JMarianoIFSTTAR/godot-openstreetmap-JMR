## Physics collision shapes for one map tile.
##
## Configures the child CollisionShape3D nodes named `Ground` and `Walls` supplied
## by `collider.tscn`: a ground BoxShape3D and building wall ConcavePolygonShape3D.
## Wall faces use the renderer-provided `collision_height` for each building so
## they follow the visual building height.
extends StaticBody3D

## Whether to create the ground collision box in `_ready`.
@export var ground : bool = true
## Whether to build wall collision faces in `update_data`.
@export var walls : bool = true

func _ready():
	if ground:
		var ground_shape := BoxShape3D.new()
		ground_shape.size = Vector3(osm.TILE_SIZE, 2.0, osm.TILE_SIZE)
		$Ground.shape = ground_shape
		$Ground.position = Vector3(0.5*osm.TILE_SIZE, -1.0, 0.5*osm.TILE_SIZE)

## Builds wall collision faces from building footprints in the tile data.
##
## `data.buildings` entries provide `points` (PackedVector2Array footprint in
## tile-local world units) and may provide `collision_height` in world units,
## computed by `buildings.gd`. Updates are deferred so a sibling renderer can
## provide the final value before the collision shape is built. The fallback
## converts storeys with `osm.STOREY_HEIGHT_M`.
var pending_data: Variant = null
var update_pending := false

## Traceability: COLLISION.
func update_data(data):
	if walls:
		pending_data = data
		if not update_pending:
			update_pending = true
			call_deferred("_update_pending_faces")

func _update_pending_faces():
	if not update_pending:
		return
	update_pending = false
	_update_faces(pending_data)

func _update_faces(data):
	var faces := PackedVector3Array()
	for b in data.buildings:
		var polygon: Variant = b.points
		var height: Variant
		if b.has("collision_height"):
			height = b.collision_height
		else:
			height = b.height * osm.STOREY_HEIGHT_M
		var point_count: Variant = polygon.size()
		for j in range(point_count):
			var p1: Variant = polygon[point_count-1 if j == 0 else j-1]
			var p2: Variant = polygon[j]
			faces.append(Vector3(p1.x, 0, p1.y))
			faces.append(Vector3(p1.x, height, p1.y))
			faces.append(Vector3(p2.x, 0, p2.y))
			faces.append(Vector3(p1.x, height, p1.y))
			faces.append(Vector3(p2.x, height, p2.y))
			faces.append(Vector3(p2.x, 0, p2.y))
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	$Walls.shape = shape
