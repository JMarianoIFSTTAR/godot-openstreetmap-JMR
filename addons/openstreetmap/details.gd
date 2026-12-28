## GPU particle-based scatter of small ground details (e.g. grass tufts).
##
## The process shader (`details_particles.gdshader`) is intended to position
## particles on a jittered grid and derive a splatmap-based height mask. In the
## current shader, the `INDEX` assignment and final `TRANSFORM` assignments are
## commented out, so the computed grid positions, rotations, and mask heights
## are not applied to the particles.
extends GPUParticles3D

## Mesh drawn for each particle.
@export var mesh : Mesh
## Grid spacing in world units between candidate particle positions.
@export var spacing : float = 1.0
## Randomization amount (0–1) applied to particle placement.
@export_range(0.0,1.0) var random: float = 1.0
## Half-width of the square area around the center; this is not a radial radius.
@export var distance : float = 50.0
## Color used by the intended shader test against the splatmap.
@export var condition : Color
## Mask color for the shader test. Currently unused by this script: `_ready`
## passes `condition` to both the `condition` and `condition_mask` parameters.
@export var condition_mask : Color

func _ready():
	draw_pass_1 = mesh
	process_material = process_material.duplicate()
	visibility_aabb.position = Vector3(0, 0, 0)
	visibility_aabb.size     = Vector3(osm.TILE_SIZE, 2.0, osm.TILE_SIZE)
	process_material.set_shader_parameter("tile_size", osm.TILE_SIZE)
	process_material.set_shader_parameter("spacing", spacing)
	process_material.set_shader_parameter("random", random)
	process_material.set_shader_parameter("condition", condition)
	process_material.set_shader_parameter("condition_mask", condition)

## Sets the `splatmap` shader parameter used by the intended masking calculation.
func set_ground_texture(t):
	process_material.set_shader_parameter("splatmap", t)

## Updates the shader grid parameters and particle count for a square centered
## on `p`.
##
## `p` is a Vector2 in tile-local coordinates, with `x`/`y` corresponding to
## tile X/Z. `distance` is the square half-width. When the square overlaps the
## tile, it is clamped before calculating `start`, `rows`, and `amount`. If it lies
## fully outside the tile, this sets `amount = 1` (one particle), rather than
## disabling emission.
func set_center(p):
	var x1: Variant = p.x-distance
	var x2: Variant = p.x+distance
	var y1: Variant = p.y-distance
	var y2: Variant = p.y+distance
	if x2 < 0.0 or x1 > osm.TILE_SIZE or y2 < 0.0 or y1 > osm.TILE_SIZE:
		amount = 1
	else:
		if x1 < 0: x1 = 0
		if x2 > osm.TILE_SIZE: x2 = osm.TILE_SIZE
		if y1 < 0: y1 = 0
		if y2 > osm.TILE_SIZE: y2 = osm.TILE_SIZE
		process_material.set_shader_parameter("start", Vector2(floor(x1/spacing), floor(y1/spacing)))
		var rows: Variant = floor((x2-x1)/spacing)+1
		process_material.set_shader_parameter("rows", rows)
		amount = rows*(floor((y2-y1)/spacing)+1)
