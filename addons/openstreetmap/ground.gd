## Flat ground plane for one map tile, textured with a generated splatmap.
##
## A PlaneMesh sized to the tile (with a small overlap margin) is rotated 180
## degrees around Y and offset by half the mesh size. The splatmap texture is
## produced by `draw_ground.gd` rendered into a SubViewport.
extends MeshInstance3D

## Whether to apply the generated splatmap texture to the surface material.
@export var use_splatmap : bool = true

func _ready():
	var size := osm.TILE_SIZE+0.1
	mesh.size = Vector2(size, size)
	transform = Transform3D(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(0.5*size, 0, 0.5*size))
	if use_splatmap && get_surface_override_material(0) != null:
		# Duplicate so that each tile keeps its own splatmap instead of sharing
		# the resource (the last generated tile would otherwise overwrite the
		# splatmap for every tile).
		set_surface_override_material(0, get_surface_override_material(0).duplicate())

## Sets the ground splatmap texture on the surface override material.
##
## `t` is a Texture2D. Works with both StandardMaterial3D (albedo_texture) and
## ShaderMaterial (splatmap shader parameter). No-op when `use_splatmap` is
## false or no material is set.
func set_ground_texture(t):
	if use_splatmap:
		var mat := get_surface_override_material(0)
		if mat != null:
			if mat is StandardMaterial3D:
				mat.albedo_texture = t
			elif mat is ShaderMaterial:
				mat.set_shader_parameter("splatmap", t)
