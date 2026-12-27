## Physics collision shapes for one map tile.
##
## Configures the child CollisionShape3D nodes named `Ground` and `Walls` supplied
## by `collider.tscn`: a ground BoxShape3D and building wall ConcavePolygonShape3D.
## Wall faces are extruded to a fixed height of 10 world units regardless of the
## visual building height.
extends StaticBody3D

## Whether to create the ground collision box in `_ready`.
@export var ground : bool = true
## Whether to build wall collision faces in `update_data`.
@export var walls : bool = true

func _ready():
	if ground:
		var ground_shape = BoxShape3D.new()
		ground_shape.size = Vector3(osm.TILE_SIZE, 2.0, osm.TILE_SIZE)
		$Ground.shape = ground_shape
		$Ground.position = Vector3(0.5*osm.TILE_SIZE, -1.0, 0.5*osm.TILE_SIZE)

## Builds wall collision faces from building footprints in the tile data.
##
## `data.buildings` entries provide `points` (PackedVector2Array footprint in
## tile-local world units). Each polygon edge becomes two vertical triangles
## spanning Y=0 to Y=10, assigned to the `$Walls` ConcavePolygonShape3D.
func update_data(data):
	if walls:
		var faces = PackedVector3Array()
		for b in data.buildings:
			var polygon = b.points
			var point_count = polygon.size()
			for j in range(point_count):
				var p1 = polygon[point_count-1 if j == 0 else j-1]
				var p2 = polygon[j]
				faces.append(Vector3(p1.x, 0, p1.y))
				faces.append(Vector3(p1.x, 10, p1.y))
				faces.append(Vector3(p2.x, 0, p2.y))
				faces.append(Vector3(p1.x, 10, p1.y))
				faces.append(Vector3(p2.x, 10, p2.y))
				faces.append(Vector3(p2.x, 0, p2.y))
		var shape = ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		$Walls.shape = shape
