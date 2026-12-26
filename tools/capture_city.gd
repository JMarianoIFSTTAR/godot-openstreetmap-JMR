extends SceneTree

# Headless-ish offline capture of the `simple` demo on a real X display.
# Renders the city from straight above the demo rig and saves a PNG.
#
# Usage (project root, real display):
#   godot --path . -s res://tools/capture_city.gd -- <out.png> [cx,cz] [cam_y] [wait_frames]
#   out.png     : output path (default /tmp/opencode/render_city.png)
#   cx,cz       : map center in world metres (default 0,0 = teleport point)
#   cam_y       : camera height in metres (default 320)
#   wait_frames : frames to wait for tiles before the post-center settle (default 900)
#
# Note: the demo rig ("Camera") owns the zoom API; the Camera3D child only
# carries position relative to the rig. We recenter the rig and keep looking
# straight down (batch rendering, no interaction).

var frames_wait = 0
var frames_settle = 0
var max_frames = 900
var scene_root = null
var cam_root = null
var cam3d = null
var map_node = null
var view_set = false
var center = Vector2(0, 0)
var cam_height = 320.0
var out_path = "/tmp/opencode/render_city.png"

func _initialize() -> void:
	var args = OS.get_cmdline_user_args()
	if args.size() >= 1:
		out_path = args[0]
	if args.size() >= 2:
		var parts = args[1].split(",")
		center = Vector2(float(parts[0]), float(parts[1]))
	if args.size() >= 3:
		cam_height = float(args[2])
	if args.size() >= 4:
		max_frames = int(args[3])
	var ps = load("res://openstreetmap_demos/simple/test.tscn")
	scene_root = ps.instantiate()
	root.add_child(scene_root)
	cam_root = scene_root.get_node("Camera")
	map_node = scene_root.get_node("Map")
	print("[cap] scene instanced (center=%s, cam_y=%.0f), waiting for tiles..." % [center, cam_height])

func _process(_delta: float) -> bool:
	if not view_set:
		frames_wait += 1
		if frames_wait < max_frames:
			return false
		# Recenter the map on the requested world point so the right tiles load.
		map_node.set_center(center)
		# Top-down view: reset the rig rotations, raise the Camera3D and aim
		# straight down (up = -Z so screen X/Y map cleanly to world X/Z).
		cam_root.set_zoom(1.0)
		cam_root.get_node("RotateY").rotation = Vector3.ZERO
		cam_root.get_node("RotateY/RotateX").rotation = Vector3.ZERO
		cam3d = cam_root.get_node("RotateY/RotateX/Camera")
		cam_root.position = Vector3(center.x, 0, center.y)
		cam3d.look_at_from_position(
			Vector3(center.x, cam_height, center.y),
			Vector3(center.x, 0, center.y),
			Vector3(0, 0, -1))
		view_set = true
		frames_settle = 0
		return false
	frames_settle += 1
	if frames_settle < 30:
		return false
	capture()
	return true

func capture():
	var t = cam3d.get_global_transform()
	print("[cap] cam3d global origin=%s looking=-Z*rot | basis rows: %s %s %s" % [
		t.origin, t.basis.x, t.basis.y, t.basis.z])
	var img = root.get_viewport().get_texture().get_image()
	img.save_png(out_path)
	print("[cap] saved %s (%dx%d)" % [out_path, img.get_width(), img.get_height()])
	quit(0)
