## Renders 3D buildings from OpenStreetMap tile data.
##
## Receives a `data` dictionary (via `update_data`) containing a `buildings` array
## of records with `height` (in storeys), `points` (PackedVector2Array footprint
## in tile-local world units, X east / Y south) and `holes` (array of
## PackedVector2Array inner rings, courtyards). Generates walls, flat roofs and
## sloped house roofs as an ArrayMesh assigned to this MeshInstance3D. Hole
## rings get inward-facing facade walls and are cut out of flat roofs; houses
## with holes receive a flat roof instead of a sloped one.
##
## Buildings with `height < 4` storeys are treated as houses and may receive a
## sloped roof (straight-skeleton or convex fan) depending on footprint convexity;
## taller buildings get flat roofs. Wall and roof geometry is produced by the
## builder classes in `global/meshes.gd`. The final wall height is also stored
## as `collision_height` on each building record for the collider renderer.
extends MeshInstance3D

## Height in world units of one storey for large buildings (flat-roofed).
@export var building_level_height: float = 6
## Material for large-building walls.
@export var building_wall_material : Material
## Material for large-building flat roofs.
@export var building_roof_material : Material
## Height in world units of one storey for houses (sloped-roof buildings).
@export var house_level_height : float = 2.5
## Roof pitch in degrees for house roofs (0 = flat).
@export_range(0, 85) var house_roof_angle : float = 20
## Material for house walls.
@export var house_wall_material : Material
## Material for house sloped roofs.
@export var house_roof_material : Material

## Builds building meshes from tile data and assigns the result to `mesh`.
##
## `data` is the tile data dictionary; only `data.buildings` is read. Each entry
## is a Dictionary with `height` (int, storeys), `points` (PackedVector2Array
## of Vector2 in tile-local world units) and `holes` (array of inner rings, may
## be absent). The generated ArrayMesh is assigned
## asynchronously via `on_updated` (deferred).
## Traceability: BUILDING-RENDER.
## Wiki registry: BUILDING-RENDER, OSM-CONVERT.
func update_data(data):
	var generated_mesh := ArrayMesh.new()
	var house_model: Variant = null #preload("res://addons/openstreetmap/house.tscn")
	var house_walls := meshes.Walls.new()
	var flat_roofs := meshes.Polygons.new()
	var house_roofs := meshes.Roofs.new()
	var house_convex_roofs := meshes.ConvexRoofs.new()
	var house_flat_roofs := meshes.Polygons.new()
	var building_walls := meshes.Walls.new()
	var static_bodies := []
	#
	# Create buildings
	#
	for b in data.buildings:
		var height: Variant = b.height
		var polygon: Variant = b.points
		var holes: Variant = b.get("holes", [ ])
		var point_count: Variant = polygon.size()
		var c := Vector2(0, 0)
		for p in polygon:
			c += p
		c /= point_count
		var hue: Variant = 10*(polygon[0].x+polygon[0].y)/osm.TILE_SIZE
		hue = 6*(hue - floor(hue))
		var color: Variant = hsv2rgb(hue, 0.1, 1)
		var roofs: Variant = null
		var flat_roof := true
		var wall_height: Variant
		var is_convex: Variant = geometry.polygon_is_convex(polygon)
		if height < 4 && holes.is_empty():
			if false:
				for j in range(point_count):
					polygon[j] -= c
				var house: Variant = house_model.instantiate()
				house.polygon = polygon
				house.height = height
				house.roof_angle = house_roof_angle
				house.force_update()
				house.position = Vector3(c.x, 0, c.y)
				add_child(house)
				flat_roof = false
			else:
				var roof_type: Variant = house_roofs
				if is_convex:
					roof_type = house_convex_roofs
				wall_height = house_level_height * height
				if roof_type.add(polygon, wall_height, house_roof_angle, color):
					house_walls.add(polygon, color, wall_height, 0.5, height, 0.25)
					b["collision_height"] = wall_height
					flat_roof = false
				else:
					height = max(1, int(height * 0.7))
		if flat_roof:
			if height < 4 && !holes.is_empty():
				# House with courtyard holes: flat roof at house proportions.
				wall_height = house_level_height * height
				house_walls.add(polygon, color, wall_height, 0.5, height, 0.25)
				for hole in holes:
					house_walls.add(hole_winding(polygon, hole), color, wall_height, 0.5, height, 0.25)
				house_flat_roofs.add_with_holes(polygon, holes, wall_height)
			else:
				wall_height = building_level_height * height
				if holes.is_empty():
					flat_roofs.add(polygon, wall_height)
				else:
					flat_roofs.add_with_holes(polygon, holes, wall_height)
				building_walls.add(polygon, color, wall_height, 0.5, height, 0.25)
				for hole in holes:
					building_walls.add(hole_winding(polygon, hole), color, wall_height, 0.5, height, 0.25)
			b["collision_height"] = wall_height
	building_walls.add_to_mesh(generated_mesh, building_wall_material)
	flat_roofs.add_to_mesh(generated_mesh, building_roof_material)
	house_walls.add_to_mesh(generated_mesh, house_wall_material)
	house_roofs.add_to_mesh(generated_mesh, house_roof_material)
	house_convex_roofs.add_to_mesh(generated_mesh, house_roof_material)
	house_flat_roofs.add_to_mesh(generated_mesh, house_roof_material)
	call_deferred("on_updated", generated_mesh)

## Assigns the generated ArrayMesh to this node. Called deferred after `update_data`.
func on_updated(generated_mesh):
	mesh = generated_mesh

## Converts HSV components to a Color. Helper for deterministic per-building colors.
func hsv2rgb(h, s, v):
	return Color.from_hsv(h, s, v)

## Returns a copy of `hole` wound opposite to `outer`.
##
## Wall strips built with `meshes.Walls.add` derive their normals from the
## ring winding, so winding the hole opposite to the outer ring makes the
## inner facade normals face into the courtyard. The input rings are not
## modified.
func hole_winding(outer, hole):
	var h: Variant = hole.duplicate()
	var outer_ccw: Variant = geometry.polygon_area(outer) > 0
	if (geometry.polygon_area(h) > 0) == outer_ccw:
		geometry.reverse_polygon(h)
	return h

## Adds a horizontal (upward-facing) triangle surface to `mesh` from 3D vertices.
##
## Normals are set to (0,1,0) and UVs to (x,z) of each vertex. `colors` may be
## null. No-op when `vertices` is empty.
func add_horizontal_triangles(mesh, vertices, colors, material):
	if vertices.size() > 0:
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		for v in vertices:
			normals.append(Vector3(0, 1, 0))
			uvs.append(Vector2(v.x, v.z))
		if colors != null: colors = PackedColorArray(colors)
		var surface := []
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX] = PackedVector3Array(vertices)
		surface[Mesh.ARRAY_NORMAL] = normals
		surface[Mesh.ARRAY_COLOR] = colors
		surface[Mesh.ARRAY_TEX_UV] = uvs
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
		mesh.surface_set_material(mesh.get_surface_count()-1, material)

## Adds a primitive surface to `mesh` from raw geometry arrays.
##
## Any of `normals`, `colors`, `uvs`, `uv2s` may be null. No-op when `vertices`
## is empty. The material is assigned to the newly created surface.
func add_primitive(mesh, primitive, vertices, normals, colors, uvs, uv2s, material):
	if vertices.size() > 0:
		if vertices != null: vertices = PackedVector3Array(vertices)
		if normals != null: normals = PackedVector3Array(normals)
		if colors != null: colors = PackedColorArray(colors)
		if uvs != null: uvs = PackedVector2Array(uvs)
		if uv2s != null: uv2s = PackedVector2Array(uv2s)
		var surface := []
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX] = vertices
		surface[Mesh.ARRAY_NORMAL] = normals
		surface[Mesh.ARRAY_COLOR] = colors
		surface[Mesh.ARRAY_TEX_UV] = uvs
		surface[Mesh.ARRAY_TEX_UV2] = uv2s
		mesh.add_surface_from_arrays(primitive, surface)
		mesh.surface_set_material(mesh.get_surface_count()-1, material)
