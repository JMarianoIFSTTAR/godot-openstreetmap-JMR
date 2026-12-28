## Legacy Node2D ground painter with a packed 2-bit-per-pixel terrain map.
##
## This script is not referenced by the current map scene; the active ground
## texture path uses `draw_ground.gd`. Geometry uses tile-local world units,
## with Vector2 X mapped to image X and Vector2 Y mapped to image Y.
extends Node2D

var roads: Variant = []
var buildings: Variant = []
var grass: Variant = []
var water: Variant = []

## Generated packed terrain image, or null before generation and after
## `free_image()`.
var terrain_map: Variant = null
## Terrain value for default dirt ground.
const TERRAIN_DIRT     = 0
## Terrain value for grass polygons.
const TERRAIN_GRASS    = 1
## Terrain value for empty, masked, or out-of-bounds areas.
const TERRAIN_NONE     = 2
## Terrain value for road surfaces.
const TERRAIN_STREET   = 3

## Packed 256 x 256 terrain grid storing two bits per texel.
##
## Each 32-bit integer holds eight texels in its low 16 bits; the upper 16 bits
## are unused. Texel `(x, y)` is stored at `image[y * 32 + (x >> 3)]`, with its
## two-bit field at bit offset `(x & 7) * 2`. The packed array contains
## `256 * 32` integers, and reads outside the grid return `TERRAIN_NONE`.
class TerrainMap:
	## Packed terrain values using the layout described above.
	var image: Variant
	## Width and height of the terrain grid in texels.
	const IMAGE_SIZE = 256
	
	## Allocates and zero-fills the packed image; zero is `TERRAIN_DIRT`.
	func _init():
		var image_size := IMAGE_SIZE*(IMAGE_SIZE >> 3)
		image = PackedInt32Array()
		image.resize(image_size)
		for i in range(image_size):
			image[i] = 0
	
	## Returns the two-bit terrain value at integer pixel coordinates.
	## Out-of-bounds coordinates return `TERRAIN_NONE`.
	## [param x] Pixel X.
	## [param y] Pixel Y.
	## [return] Two-bit `TERRAIN_*` value.
	func _get_terrain(x, y):
		if x >= 0 && x < IMAGE_SIZE && y >= 0 && y < IMAGE_SIZE:
			x = int(x)
			y = int(y)
			return (image[y*(IMAGE_SIZE >> 3)+(x>>3)] >> ((x&7)*2)) & 3
		else:
			return TERRAIN_NONE

	## Returns the terrain value at tile-local world coordinates.
	##
	## Converts world units to texel coordinates using `osm.TILE_SIZE` and truncates
	## toward zero before `_get_terrain()` performs its bounds checks. Small negative
	## coordinates can therefore truncate to `0` and read texel `0` instead of
	## returning `TERRAIN_NONE`.
	## [param x] Tile-local X in world units.
	## [param y] Tile-local Y in world units.
	## [return] One of the `TERRAIN_*` values.
	func get_terrain(x, y):
		return _get_terrain(int(x * IMAGE_SIZE / osm.TILE_SIZE), int(y * IMAGE_SIZE / osm.TILE_SIZE))

	## Writes a two-bit terrain value at integer pixel coordinates.
	## Out-of-bounds writes are ignored.
	## [param x] Pixel X.
	## [param y] Pixel Y.
	## [param c] Two-bit `TERRAIN_*` value.
	func _set_terrain(x, y, c):
		if x >= 0 && x < IMAGE_SIZE && y >= 0 && y < IMAGE_SIZE:
			var i: Variant = y*(IMAGE_SIZE >> 3)+(x>>3)
			var d: Variant = (x&7)*2
			image[i] = (image[i] & ~(3 << d)) | (c << d)
	
	## Draws a clipped horizontal line of terrain values.
	##
	## Reverses the endpoints if needed and clips them to the image; lines outside
	## the vertical bounds are ignored.
	## [param x1] Starting pixel X.
	## [param x2] Ending pixel X.
	## [param y] Pixel Y.
	## [param c] Two-bit terrain value.
	func _hline(x1, x2, y, c):
		if y < 0 || y >= IMAGE_SIZE:
			return
		if x1 > x2:
			var tmp: Variant = x1
			x1 = x2
			x2 = tmp
		if x1 < 0:
			x1 = 0
		if x2 >= IMAGE_SIZE:
			x2 = IMAGE_SIZE-1
		if x1 <= x2:
			for x in range(x1, x2+1):
				_set_terrain(x, y, c)
	
	## Rasterizes a trapezoid between two interpolated edges.
	##
	## Requires `yb >= ya`; a zero-height or reversed trapezoid produces no pixels
	## (reversed edges currently print `error`). All coordinates are integer pixels.
	## [param xa1] Starting X of the first edge at `ya`.
	## [param xa2] Starting X of the second edge at `ya`.
	## [param ya] Top pixel Y.
	## [param xb1] Ending X of the first edge at `yb`.
	## [param xb2] Ending X of the second edge at `yb`.
	## [param yb] Bottom pixel Y.
	## [param color] Two-bit terrain value.
	func _trapezoid(xa1, xa2, ya, xb1, xb2, yb, color):
		var dy: Variant = yb - ya
		if dy == 0:
			pass
			#_hline(int(min(min(xa1, xa2), min(xb1, xb2))), int(max(max(xa1, xa2), max(xb1, xb2))), ya, color)
		elif dy < 0:
			print("error")
		else:
			var dx1: Variant = xb1 - xa1
			var dx2: Variant = xb2 - xa2
			for y in range(ya, yb+1):
				var x1: Variant = int(xa1 + dx1 * (y - ya) / dy)
				var x2: Variant = int(xa2 + dx2 * (y - ya) / dy)
				_hline(x1, x2, y, color)
	
	## Rasterizes a triangle after sorting its vertices by Y.
	## [param p1] First integer-pixel vertex.
	## [param p2] Second integer-pixel vertex.
	## [param p3] Third integer-pixel vertex.
	## [param color] Two-bit terrain value.
	func _draw_triangle(p1, p2, p3, color):
		var tmp: Variant
		if p1.y > p2.y:
			tmp = p1
			p1 = p2
			p2 = tmp
		if p2.y > p3.y:
			tmp = p2
			p2 = p3
			p3 = tmp
		if p1.y > p2.y:
			tmp = p1
			p1 = p2
			p2 = tmp
		var xmid: Variant
		if p1.y == p2.y:
			xmid = p1.x
		else:
			xmid = p1.x + int((p3.x-p1.x)*(p2.y-p1.y)/(p3.y-p1.y))
			_trapezoid(p1.x, p1.x, p1.y, p2.x, xmid, p2.y, color)
		_trapezoid(p2.x, xmid, p2.y, p3.x, p3.x, p3.y, color)
	
	## Converts world-space vertices to texels and rasterizes a triangle.
	## [param p1] First vertex in tile-local world units.
	## [param p2] Second vertex in tile-local world units.
	## [param p3] Third vertex in tile-local world units.
	## [param color] Two-bit `TERRAIN_*` value.
	func draw_triangle(p1, p2, p3, color):
		var ip1 := { x= int(p1.x * IMAGE_SIZE / osm.TILE_SIZE), y= int(p1.y * IMAGE_SIZE / osm.TILE_SIZE) }
		var ip2 := { x= int(p2.x * IMAGE_SIZE / osm.TILE_SIZE), y= int(p2.y * IMAGE_SIZE / osm.TILE_SIZE) }
		var ip3 := { x= int(p3.x * IMAGE_SIZE / osm.TILE_SIZE), y= int(p3.y * IMAGE_SIZE / osm.TILE_SIZE) }
		_draw_triangle(ip1, ip2, ip3, color)
	
	## Triangulates and rasterizes a polygon into the terrain map.
	## [param polygon] Polygon vertices in tile-local world units.
	## [param color] Two-bit `TERRAIN_*` value.
	func draw_polygon(polygon, color):
		var indices := Geometry2D.triangulate_polygon(polygon)
		for i in range(0, indices.size(), 3):
			draw_triangle(polygon[indices[i]], polygon[indices[i+1]], polygon[indices[i+2]], color)

func _ready():
	pass

## Clears the road, building, grass, and water collections.
func init():
	roads = []
	buildings = []
	grass = []
	water = []

## Draws current geometry to the canvas or into the terrain map.
##
## Terrain-map mode (`tmap = true`) masks buildings and water as `TERRAIN_NONE`,
## draws grass as `TERRAIN_GRASS`, and roads as `TERRAIN_STREET`. Canvas mode
## draws a dark background and only water, grass, and road geometry (not
## buildings), using debug colors. Road width is `max(1, r.width) * 0.5`, plus
## `1` in terrain-map mode. The terrain map must already exist when `tmap` is
## true.
## [param tmap] Selects terrain-map rendering instead of canvas drawing.
func do_draw(tmap = false):
	if tmap:
		for b in buildings:
			terrain_map.draw_polygon(b, TERRAIN_NONE)
		for w in water:
			terrain_map.draw_polygon(w, TERRAIN_NONE)
		for g in grass:
			terrain_map.draw_polygon(g, TERRAIN_GRASS)
	else:
		draw_rect(Rect2(0, 0, 1000, 1000), Color(0, 0, 0))
		for w in water:
			draw_colored_polygon(w, Color(0.667, 0.827, 0.875))
		for g in grass:
			draw_colored_polygon(g, Color(0, 1, 0))
	for r in roads:
		var width: Variant = max(1, r.width) * 0.5
		if tmap:
			width += 1
		var point_count: Variant = r.points.size()
		var normals := PackedVector2Array()
		for j in range(point_count):
			normals.append(Vector2(0, 0))
		for j in range(point_count-1):
			var n: Variant = (r.points[j+1]-r.points[j]).rotated(0.5*PI).normalized()
			normals[j] += n 
			normals[j+1] += n
		var a2: Variant
		var n2: Variant
		for j in range(point_count):
			var polygon := PackedVector2Array()
			var a1: Variant = r.points[j]
			var n1: Variant = normals[j].normalized()*width
			if j != 0:
				polygon.append(a1-n1)
				polygon.append(a1+n1)
				polygon.append(a2+n2)
				polygon.append(a2-n2)
				if tmap:
					terrain_map.draw_polygon(polygon, TERRAIN_STREET)
				else:
					draw_colored_polygon(polygon, Color(1, 0, 0))
			a2 = a1
			n2 = n1
		if !tmap:
			draw_circle(r.points[0], width, Color(1, 0, 0))
			draw_circle(r.points[point_count-1], width, Color(1, 0, 0))

func _draw():
	do_draw()

## Creates a new empty TerrainMap and rasterizes current geometry into it.
func generate_image():
	terrain_map = TerrainMap.new()
	do_draw(true)

## Drops the terrain map reference, allowing it to be freed.
func free_image():
	terrain_map = null

## Returns the terrain value at tile-local world coordinates.
## The terrain map must have been generated with `generate_image()` first.
## [param x] Tile-local X in world units.
## [param y] Tile-local Y in world units.
## [return] One of the `TERRAIN_*` values.
func get_terrain_type(x, y):
	return terrain_map.get_terrain(x, y)

