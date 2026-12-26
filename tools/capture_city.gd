extends SceneTree
# Offscreen screenshot of the demo (simple/test.tscn): waits for the tiles to
# load, forces a bird's-eye view straight down over the city centre, settles a
# few frames and saves a PNG.
#
# Usage (project root): godot --path . -s res://tools/capture_city.gd -- [out.png]
# (default output: /tmp/opencode/render_city.png). Rendering requires a GL
# context: do not use --headless, or provide Mesa's software GL/Lavapipe.

var frames_wait = 0
var frames_settle = 0
var max_frames = 900
var scene_root = null
var cam3d = null
var view_set = false
var out_path = "/tmp/opencode/render_city.png"

func _initialize() -> void:
	var args = OS.get_cmdline_user_args()
	if args.size() >= 1:
		out_path = args[0]
	var ps = load("res://openstreetmap_demos/simple/test.tscn")
	scene_root = ps.instantiate()
	root.add_child(scene_root)
	print("[cap] scene instanced, waiting for tiles...")

func _process(_delta: float) -> bool:
	frames_wait += 1
	if frames_wait < max_frames:
		return false
	if not view_set:
		# The demo rig looks straight down over the city center already; zoom out
		# through camera.gd's API (camera.set_perspective(60, zoom, zoom*750) and
		# repositioning), then raise the Camera3D a bit for a wider bird's-eye shot.
		var cam_root = scene_root.get_node("Camera")
		cam_root.set_zoom(2.2)
		cam3d = cam_root.get_node("RotateY/RotateX/Camera")
		cam3d.position.y = 320
		view_set = true
		frames_settle = 0
	frames_settle += 1
	if frames_settle < 15:
		return false
	capture()
	return true

func capture() -> void:
	var img = root.get_viewport().get_texture().get_image()
	img.save_png(out_path)
	print("[cap] saved %s (%dx%d)" % [out_path, img.get_width(), img.get_height()])
	quit(0)
