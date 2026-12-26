extends CanvasLayer

func _physics_process(_delta):
	var draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var mem_mb = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	$FPS.text = "%d FPS | %5.1f ms/frame | %d draw calls | %d nodes | %.1f MB" % [
		int(Performance.get_monitor(Performance.TIME_FPS)),
		Performance.get_monitor(Performance.TIME_PROCESS),
		draw_calls,
		nodes,
		mem_mb,
	]

func _on_BackToMenu_pressed():
	get_tree().change_scene_to_file("res://openstreetmap_demos/menu.tscn")
