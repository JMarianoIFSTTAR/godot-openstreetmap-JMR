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
var max_frames = 2400
var scene_root = null
var cam = null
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
		# The demo rig (Camera > RotateY > RotateX > Camera3D) already looks
		# straight down over the map origin; raise it and magnify a bit to get
		# a wider bird's-eye shot. zoom/look_at are Camera3D-only members.
		cam = scene_root.get_node("Camera/RotateY/RotateX/Camera")
		cam.position.y = 400
		cam.zoom = 1.4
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
