## Renders flat zone polygons (grass, water, parking, sport) as a 3D mesh.
##
## Each instance renders one zone category, selected by `zone`. Polygons are
## triangulated and laid flat at `height` world units. When `zone` is Sport and
## the tile data carries parallel per-polygon surface ids (`sport_surface`),
## polygons are grouped by surface and each group can use a distinct material
## from `surface_materials`.
extends MeshInstance3D

## Which zone category to render. Maps to keys in the tile data dictionary.
@export_enum("Grass", "Water", "Parking", "Sport") var zone: int = 0
## Material used for the zone polygons (or fallback for sport surfaces).
@export var material : Material
## Y height in world units at which zone polygons are laid (avoid z-fighting).
@export var height: float = 0.001
## Materials indexed by `surface_id - 1`: index 0 = clay (ID 1), 1 = acrylic
## (ID 2), 2 = asphalt (ID 3), 3 = artificial turf (ID 4), 4 = grass (ID 5).
## ID 0, missing entries, and null entries fall back to `material`.
@export var surface_materials : Array[Material] = []

const ZONE_NAMES = [ "grass", "water", "parking", "sport" ]

## Builds zone polygon meshes from tile data and assigns the result to `mesh`.
##
## Reads the array under `data[ZONE_NAMES[zone]]` (e.g. `data.grass`), each entry
## a PackedVector2Array polygon in tile-local world units. For `zone == Sport`
## with `data.sport_surface` present, `data.sport_surface[i]` must align with
## `data.sport[i]`; the arrays are indexed directly without a length check.
## Polygons are grouped by surface id and emitted as separate surfaces with
## per-surface materials. The generated ArrayMesh is assigned asynchronously via
## `on_updated` (deferred).
func update_data(data):
	var generated_mesh := ArrayMesh.new()
	if zone == 3 && data.has("sport_surface"):
		# Group sport polygons by surface id, one surface per distinct id
		var groups := { }
		for i in range(data.sport.size()):
			var sid: Variant = data.sport_surface[i]
			if !groups.has(sid):
				groups[sid] = [ ]
			groups[sid].append(data.sport[i])
		for sid in groups.keys():
			var generator := meshes.Polygons.new()
			for poly in groups[sid]:
				generator.add(poly, height)
			var mat: Variant = material
			if sid > 0 && sid-1 < surface_materials.size() && surface_materials[sid-1] != null:
				mat = surface_materials[sid-1]
			generator.add_to_mesh(generated_mesh, mat)
		call_deferred("on_updated", generated_mesh)
		return
	var generator := meshes.Polygons.new()
	for grass in data[ZONE_NAMES[zone]]:
		generator.add(grass, height)
	generator.add_to_mesh(generated_mesh, material)
	call_deferred("on_updated", generated_mesh)

## Assigns the generated ArrayMesh to this node. Called deferred after `update_data`.
func on_updated(generated_mesh):
	mesh = generated_mesh
