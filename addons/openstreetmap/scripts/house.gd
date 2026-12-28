## Editor-previewable procedural house mesh generator.
##
## Builds walls and a roof from a 2D footprint in local world units, with
## Vector2 Y mapped to world Z. `height` is a storey count, `level_height` is
## world units per storey, and `roof_angle` is in degrees.
@tool
extends MeshInstance3D

## Roof shape: Flat (0), Convex (1), or Slanted (2).
@export_enum("Flat","Convex","Slanted") var roof_shape : int = 0 :
	set = set_roof_shape
## Footprint points in local world units; Vector2 Y maps to world Z.
@export var polygon : PackedVector2Array :
	set = set_polygon
## Storey count; total wall and eave height is `height * level_height`.
@export_range(1,20) var height = 2 :
	set = set_height
## World units per storey.
@export_range(0,10,0.1) var level_height : float = 2.5 :
	set = set_level_height
## Requested window width in world units; its reciprocal drives wall UV scaling.
@export_range(0.1,10,0.1) var window_width : float = 2.5 :
	set = set_window_width
## Material assigned to generated wall surfaces.
@export var wall_material : Material
## Roof pitch in degrees; zero produces a flat roof.
@export_range(0,85,1) var roof_angle : float = 20 :
	set = set_roof_angle
## Material assigned to the generated roof surface.
@export var roof_material : Material

## Sets the roof shape and requests an editor-only mesh refresh.
## [param s] Roof shape enum value.
func set_roof_shape(s):
	roof_shape = s
	editor_update()

## Sets the footprint and requests an editor-only mesh refresh.
## [param p] Footprint points in local world units.
func set_polygon(p):
	polygon = p
	editor_update()

## Sets the storey count and requests an editor-only mesh refresh.
## [param h] Number of storeys.
func set_height(h):
	height = h
	editor_update()

## Sets world units per storey and requests an editor-only mesh refresh.
## [param h] World units per storey.
func set_level_height(h):
	level_height = h
	editor_update()

## Sets the requested window width and requests an editor-only mesh refresh.
## [param w] Window width in world units.
func set_window_width(w):
	window_width = w
	editor_update()

## Sets the roof pitch and requests an editor-only mesh refresh.
## [param a] Roof pitch in degrees.
func set_roof_angle(a):
	roof_angle = a
	editor_update()

## When a `Polygon2D` child exists, copies its footprint to `polygon` in the
## editor; it does not synchronize in the opposite direction. If the footprints
## differ, assigns the footprint and returns without rebuilding; otherwise calls
## `force_update()`. If no child exists, also calls `force_update()`. Does nothing
## outside the editor.
func editor_update():
	if Engine.is_editor_hint():
		if has_node("Polygon2D"):
			var poly: Variant = get_node("Polygon2D").get_polygon()
			if poly != polygon:
				polygon = poly
				return
		force_update()

## Rebuilds and assigns a new ArrayMesh from the current properties.
##
## Requires a non-empty `polygon`. Wall and eave height is
## `level_height * height`; `1 / window_width` is passed to the wall builder for
## UV scaling. Roof shape 1 uses the convex fan builder; shapes 0 and 2 share
## the straight-skeleton roof builder. Flatness depends on `roof_angle` (zero is
## flat), not on the shape enum alone. `Walls.add()` closes a local copy of the
## polygon without modifying the supplied footprint.
func force_update():
	var meshes := load("res://addons/openstreetmap/global/meshes.gd")
	mesh = ArrayMesh.new()
	var walls: Variant = meshes.Walls.new(false, true)
	walls.add(polygon, null, level_height*height, 0.5, height, 1/window_width)
	walls.add_to_mesh(mesh, wall_material)
	var roof: Variant
	if roof_shape == 1:
		roof = meshes.ConvexRoofs.new()
	else:
		roof = meshes.Roofs.new()
	roof.add(polygon, level_height*height, roof_angle)
	roof.add_to_mesh(mesh, roof_material)
