## ArrayMesh builders for polygons, walls and sloped roofs.
##
## Builders consume 2D `Vector2` polygon coordinates and emit 3D vertices with
## height on the Y axis.
@tool
extends Node

## Base class for accumulating vertices and creating an ArrayMesh surface.
class BaseMesh:
	var primitive: Variant
	var vertices: Variant
	var colors: Variant
	var normals: Variant
	var tangents: Variant
	var uvs: Variant
	var uv2s: Variant

	## Adds the accumulated vertices as one ArrayMesh surface.
	##
	## Does nothing when no vertices have been added. The supplied material is
	## assigned to the newly created surface.
	func add_to_mesh(mesh, material):
		if vertices.size() > 0:
			var surface_array := []
			surface_array.resize(Mesh.ARRAY_MAX)
			surface_array[Mesh.ARRAY_VERTEX] = vertices
			surface_array[Mesh.ARRAY_NORMAL] = normals
			surface_array[Mesh.ARRAY_TANGENT] = tangents
			surface_array[Mesh.ARRAY_COLOR] = colors
			surface_array[Mesh.ARRAY_TEX_UV] = uvs
			surface_array[Mesh.ARRAY_TEX_UV2] = uv2s
			mesh.add_surface_from_arrays(primitive, surface_array)
			mesh.surface_set_material(mesh.get_surface_count()-1, material)

## Builds horizontal triangle surfaces from 2D polygons.
##
## Polygon coordinates are mapped to `(x, height, y)` in 3D space.
class Polygons:
	extends BaseMesh

	func _init():
		primitive = ArrayMesh.PRIMITIVE_TRIANGLES
		vertices = PackedVector3Array()
		normals = PackedVector3Array()
		uvs = PackedVector2Array()

	## Triangulates a simple polygon and appends upward-facing triangles.
	##
	## The triangles are placed at `height`; UVs use the original 2D coordinates.
	## The input polygon is not modified.
	func add(polygon, height):
		var indexes := Geometry2D.triangulate_polygon(polygon)
		for i in range(indexes.size()):
			var a: Variant = polygon[indexes[i]]
			vertices.append(Vector3(a.x, height, a.y))
			normals.append(Vector3(0.0, 1.0, 0.0))
			uvs.append(Vector2(a.x, a.y))

	## Appends upward-facing triangles for a polygon with holes at `height`.
	##
	## Triangulates with `geometry.triangulate_polygon_with_holes`; UVs use the
	## original 2D coordinates like `add`. The input rings are not modified.
	func add_with_holes(outer, holes, height):
		var geometry := load("res://addons/openstreetmap/global/geometry.gd")
		var triangles: Variant = geometry.triangulate_polygon_with_holes(outer, holes)
		for i in range(triangles.size()):
			var a: Variant = triangles[i]
			vertices.append(Vector3(a.x, height, a.y))
			normals.append(Vector3(0.0, 1.0, 0.0))
			uvs.append(Vector2(a.x, a.y))

## Builds vertical triangle-strip walls from a 2D polygon.
##
## `has_colors` enables per-vertex colors and `has_uv2s` enables a second UV set
## when the builder is instantiated.
class Walls:
	extends BaseMesh

	func _init(has_colors = true, has_uv2s = true):
		primitive = ArrayMesh.PRIMITIVE_TRIANGLE_STRIP
		vertices = PackedVector3Array()
		colors = PackedColorArray() if has_colors else null
		normals = PackedVector3Array()
		tangents = PackedFloat32Array()
		uvs = PackedVector2Array()
		if has_uv2s:
			uv2s = PackedVector2Array()
		else:
			uv2s = null

	## Appends one coordinate to the optional second UV set.
	func add_uv2(x, y):
		uv2s.append(Vector2(x, y))

	## Appends a closed wall strip for a non-empty polygon.
	##
	## The strip runs from ground level to `height`. `color` is used when colors
	## are enabled; texture dimensions control UV scaling. A local copy of the
	## polygon is closed by appending its first point, leaving the caller's
	## footprint unchanged. The function returns true after adding the strip.
	func add(polygon, color, height, texture_width, texture_height, texture2_width):
		polygon = polygon.duplicate()
		polygon.append(polygon[0])
		var p0: Variant = polygon[0]
		var t0 := PackedFloat32Array([0, 0, 0, 0])
		vertices.append(Vector3(p0.x, height, p0.y))
		if colors != null: colors.append(color)
		normals.append(Vector3(0, 0, 0))
		tangents.append_array(t0)
		if uv2s != null:
			uvs.append(Vector2(0, 0))
			add_uv2(0, 0)
		else:
			uvs.append(Vector2(0, 0))
		var u: Variant = 0
		for i in range(polygon.size()-1):
			var p1: Variant = polygon[i]
			var p2: Variant = polygon[i+1]
			var n := Vector3(p2.x-p1.x, 0, p2.y-p1.y).cross(Vector3(0, 1, 0)).normalized()
			var t: Variant = Vector3(p2.x-p1.x, 0, p2.y-p1.y).normalized()
			t = PackedFloat32Array([t.x, t.y, t.z, 1])
			var u2 := floor((p2-p1).length() * texture2_width)
			var u2_gap: Variant = (p2-p1).length()*texture2_width/u2 if u2 != 0 else 1.0
			vertices.append(Vector3(p1.x, height, p1.y))
			normals.append(n)
			tangents.append_array(t)
			if uv2s != null:
				uvs.append(Vector2(0, u2_gap))
				add_uv2(u, 0)
			else:
				uvs.append(Vector2(u, 0))
			vertices.append(Vector3(p1.x, 0, p1.y))
			normals.append(n)
			tangents.append_array(t)
			if uv2s != null:
				uvs.append(Vector2(0, u2_gap))
				add_uv2(u, texture_height)
			else:
				uvs.append(Vector2(u, texture_height))
			u += (p2-p1).length() * texture_width
			vertices.append(Vector3(p2.x, height, p2.y))
			normals.append(n)
			tangents.append_array(t)
			if uv2s != null:
				uvs.append(Vector2(u2, u2_gap))
				add_uv2(u, 0)
			else:
				uvs.append(Vector2(u, 0))
			vertices.append(Vector3(p2.x, 0, p2.y))
			normals.append(n)
			tangents.append_array(t)
			if uv2s != null:
				uvs.append(Vector2(u2, u2_gap))
				add_uv2(u, texture_height)
			else:
				uvs.append(Vector2(u, texture_height))
			u = u-floor(u)
			if colors != null:
				colors.append(color)
				colors.append(color)
				colors.append(color)
				colors.append(color)
		vertices.append(Vector3(p0.x, 0, p0.y))
		if colors != null: colors.append(color)
		normals.append(Vector3(0, 0, 0))
		tangents.append_array(t0)
		if uv2s != null:
			uvs.append(Vector2(0, 0))
			add_uv2(0, 0)
		else:
			uvs.append(Vector2(0, 0))
		return true

## Builds a fan-shaped sloped roof for a convex 2D polygon.
class ConvexRoofs:
	extends BaseMesh

	func _init(has_colors = false):
		primitive = ArrayMesh.PRIMITIVE_TRIANGLES
		vertices = PackedVector3Array()
		colors = PackedColorArray() if has_colors else null
		normals = PackedVector3Array()
		tangents = PackedFloat32Array()
		uvs = PackedVector2Array()
		uv2s = null

	## Appends triangles from each polygon edge to a raised vertex-average center.
	##
	## `roof_angle` is in degrees and `height` is the eave height. The center is the
	## arithmetic mean of the polygon vertices, and its height is derived from its
	## distance to the nearest edge. UVs and optional colors are generated per
	## triangle; the input polygon is not modified.
	func add(polygon, height, roof_angle, color = Color(1, 1, 1)):
		roof_angle *= PI/180
		var s: Variant = polygon.size()
		var center := Vector2(0, 0)
		for p in polygon:
			center += p
		center /= s
		var min_dist: Variant = 100000
		for i in range(s):
			var p1: Variant = polygon[i]
			var p2: Variant = polygon[(i+1)%s]
			var dist := (Geometry2D.get_closest_point_to_segment(center, p1, p2)-center).length() # CAREFUL: 2d or 3d
			if dist < min_dist:
				min_dist = dist
		var center_3 := Vector3(center.x, height + min_dist * tan(roof_angle), center.y)
		for i in range(s):
			var p1: Variant = polygon[i]
			var p1_3 := Vector3(p1.x, height, p1.y)
			var p2: Variant = polygon[(i+1)%s]
			var p2_3 := Vector3(p2.x, height, p2.y)
			var texture_stretch := sqrt(tan(roof_angle)*tan(roof_angle)+1)
			var u_axis: Variant = (p2 - p1).normalized()
			var v_axis: Variant = u_axis.rotated(0.5*PI)*texture_stretch
			var normal := (p2_3 - p1_3).cross(center_3-p1_3).normalized()
			var tangent: Variant = (p2_3 - p1_3).normalized()
			tangent = PackedFloat32Array([tangent.x, tangent.y, tangent.z, 1])
			vertices.append(p1_3)
			normals.append(normal)
			tangents.append_array(tangent)
			uvs.append(Vector2(0, 0))
			vertices.append(center_3)
			normals.append(normal)
			tangents.append_array(tangent)
			uvs.append(Vector2((center-p1).dot(u_axis), (center-p1).dot(v_axis)))
			vertices.append(p2_3)
			normals.append(normal)
			tangents.append_array(tangent)
			uvs.append(Vector2((p2 - p1).length(), 0))
			if colors != null:
				colors.append(color)
				colors.append(color)
				colors.append(color)
		return true

## Builds sloped roof faces from a straight-skeleton decomposition.
class Roofs:
	extends BaseMesh

	func _init(has_colors = false):
		primitive = ArrayMesh.PRIMITIVE_TRIANGLES
		vertices = PackedVector3Array()
		colors = PackedColorArray() if has_colors else null
		normals = PackedVector3Array()
		tangents = PackedFloat32Array([])
		uvs = PackedVector2Array()
		uv2s = null

	## Computes the straight skeleton of `polygon` and appends sloped roof triangles.
	##
	## `roof_angle` is in degrees and `height` is the eave height. Returns false
	## if any skeleton face cannot be triangulated, otherwise returns true. The
	## input polygon is not modified.
	func add(polygon, height, roof_angle, color = Color(1, 1, 1)):
		roof_angle *= PI/180
		var texture_stretch := 1/cos(roof_angle)
		var geometry := load("res://addons/openstreetmap/global/geometry.gd")
		var roofs: Variant = geometry.create_straight_skeleton(polygon)
		var roof_indexes := []
		for r in roofs:
			var indexes := Geometry2D.triangulate_polygon(r)
			if indexes.size() == 0:
				return false
			roof_indexes.append(indexes)
		for r in range(roofs.size()):
			var roof: Variant = roofs[r]
			var indexes: Variant = roof_indexes[r]
			var center: Variant = roof[0]
			var u_axis: Variant = (roof[1] - roof[0]).normalized()
			var v_axis: Variant = u_axis.rotated(0.5*PI)
			var tangent: Variant = (Vector3(u_axis.x, 0, u_axis.y)).normalized()
			var normal := Vector3(0, 1, 0).rotated(tangent, roof_angle)
			tangent = PackedFloat32Array([tangent.x, tangent.y, tangent.z, 1])
			for i in range(indexes.size()):
				var a: Variant = roof[indexes[i]]
				var u: Variant = (a - center).dot(u_axis)
				var v: Variant = (a - center).dot(v_axis)
				vertices.append(Vector3(a.x, height-tan(roof_angle)*v, a.y))
				normals.append(normal)
				tangents.append_array(tangent)
				uvs.append(Vector2(u, v*texture_stretch))
				if colors != null: colors.append(color)
		return true

