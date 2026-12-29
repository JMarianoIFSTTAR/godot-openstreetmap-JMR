## Maintains a square grid of tile nodes around a world-space center.
##
## `reference_position` is the slippy-map tile coordinate at the map origin.
## `set_center()` accepts world-unit X/Z offsets relative to that origin and
## converts them to tile coordinates using `osm.TILE_SIZE`.
extends Node3D

## Scene used to instantiate tiles that are not already present.
@export var tile_model: String = "res://addons/openstreetmap/tile3d.tscn"
## Grid radius; the grid contains `(2 * size + 1) ^ 2` tile positions.
@export_range(0,4) var size : int = 1
## Scenes instantiated as children of each newly created tile.
@export var map_objects: Array = []
## Whether road ribbons are painted into the ground splatmap.
@export var draw_roads := true
## Whether the ground splatmap uses the demo's OpenStreetMap color palette.
@export var osm_palette := false

@onready var tile_class = load(tile_model)
## Slippy-map tile coordinate corresponding to the map's local origin.
var reference_position := Vector2(0, 0)
## Exact world-unit X/Z offset supplied to the latest `set_center()` call.
var center_offset := Vector2.ZERO
var x: Variant = null
var y: Variant = null
var tiles := []
var http_client: Variant = null

func _ready():
	for d in [ "user://tiles3d", "user://tiles3d/osm", "user://tiles3d/twm" ]:
		if !DirAccess.dir_exists_absolute(d):
			DirAccess.make_dir_absolute(d)

## Returns the squared Euclidean distance between the map center and tile `t`.
##
## Squared distance preserves the ordering of Euclidean distances while avoiding
## a square root. Negative X or Y offsets are handled normally.
## [param t] Dictionary with `x` and `y` tile coordinates.
## [return] Squared distance in tile-coordinate units.
func tile_distance(t):
	return Vector2(t.x-x, t.y-y).length_squared()

## Compares two tiles using `tile_distance()`.
## [param t1] First tile dictionary.
## [param t2] Second tile dictionary.
## [return] True when `t1` should sort before `t2`.
func tile_order(t1, t2):
	return tile_distance(t1) < tile_distance(t2)


func _cancel_downloads() -> void:
	var client: Variant = http_client if http_client != null else http
	client.cancel()


## Recenters the tile grid and reuses or creates tile nodes as needed.
##
## The center tile is `reference_position + p / osm.TILE_SIZE`, truncated to
## integers. When the center changes, cancels HTTP downloads, hides all tiles,
## and shows existing tiles in the new `(2 * size + 1) ^ 2` grid. Missing
## coordinates are sorted with `tile_order()` and filled by reusing hidden tiles
## or instantiating new tiles with the scenes in `map_objects`. Finally, forwards
## a tile-local center to every tile.
## [param p] World-unit X/Z offset from the map origin, as
## `Vector2(world_x, world_z)`.
## Traceability: MAP-GRID.
func set_center(p):
	center_offset = p
	var map_pos: Variant = reference_position + p/osm.TILE_SIZE
	var _x := int(map_pos.x)
	var _y := int(map_pos.y)
	if x != _x or y != _y:
		x = _x
		y = _y
		_cancel_downloads()
		for t in tiles:
			t.hide()
		var needed_tiles := []
		for __x in range(2*size+1):
			for __y in range(2*size+1):
				var t := { x=int(x+__x-size), y=int(y+__y-size) }
				var name := "tile_3d_"+str(t.x)+"_"+str(t.y)
				if has_node(name):
					get_node(name).show()
				else:
					needed_tiles.append(t)
		var free_tiles := []
		for t in tiles:
			if !t.is_visible():
				free_tiles.append(t)
		needed_tiles.sort_custom(tile_order)
		for t in needed_tiles:
			var tile: Variant
			if free_tiles.is_empty():
				tile = tile_class.instantiate()
				add_child(tile)
				if tile.has_signal("download_failed"):
					tile.download_failed.connect(_on_tile_download_failed)
				tiles.append(tile)
				for o in map_objects:
					tile.add_child(o.instantiate())
			else:
				tile = free_tiles.back()
				free_tiles.pop_back()
			tile.set_tile(t.x, t.y)
			tile.show()
	for t in tiles:
		t.set_center(p-Vector2(t.position.x, t.position.z))


func _on_tile_download_failed(tile, message: String, cache_used: bool) -> void:
	var label := get_node_or_null("DownloadNotification/Label") as Label
	if label == null:
		return
	var fallback := (
		"Using cached data." if cache_used
		else "No usable cached data. Move to another area or reload to retry."
	)
	label.text = "Tile %d_%d download failed: %s\n%s" % [tile.x, tile.y, message, fallback]
	label.show()


var ground_texture_queue := []


func _texture_from_image(image: Image) -> ImageTexture:
	if image == null:
		image = Image.create(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.TRANSPARENT)
	return ImageTexture.create_from_image(image)


func _texture_from_viewport(viewport_texture: ViewportTexture) -> ImageTexture:
	if DisplayServer.get_name() == "headless":
		return _texture_from_image(null)
	return _texture_from_image(viewport_texture.get_image())


## Queues a tile for offscreen ground-texture generation.
##
## Processes one tile at a time: enables the GroundTextureGenerator SubViewport,
## copies the tile's `data` to DrawGround, waits two process frames, disables
## viewport updates, and converts the viewport image to an ImageTexture. A
## transparent 1×1 fallback is used in headless mode.
func _exit_tree():
	ground_texture_queue.clear()


## The texture is sent to the tile's `set_ground_texture()`. Later calls append
## to the queue while the active coroutine drains it.
## [param o] Tile providing `data`, `x`, `y`, and `set_ground_texture()`.
func generate_ground_texture(o):
	if not is_inside_tree():
		return
	ground_texture_queue.append(o)
	if ground_texture_queue.size() == 1:
		while !ground_texture_queue.is_empty():
			var object := ground_texture_queue.front()
			var t_texture := Time.get_ticks_usec()
			$GroundTextureGenerator.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			$GroundTextureGenerator/DrawGround.draw_roads = draw_roads
			$GroundTextureGenerator/DrawGround.osm_palette = osm_palette
			$GroundTextureGenerator/DrawGround.data = object.data
			await get_tree().process_frame # await get_tree().idle_frame
			if not is_inside_tree() or ground_texture_queue.is_empty():
				return
			await get_tree().process_frame
			if not is_inside_tree() or ground_texture_queue.is_empty():
				return
			$GroundTextureGenerator.render_target_update_mode = SubViewport.UPDATE_DISABLED
			var target_texture := _texture_from_viewport($GroundTextureGenerator.get_texture())
			# target_texture.flags = Texture.FLAG_MIPMAPS | Texture.FLAG_FILTER
			object.set_ground_texture(target_texture)
			print("[osm] ground texture tile %d_%d in %.1f ms" % [object.x, object.y, (Time.get_ticks_usec()-t_texture)/1000.0])
			ground_texture_queue.pop_front()
