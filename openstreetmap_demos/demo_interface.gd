## Performance overlay for demo scenes.
## Shows FPS, frame time in milliseconds, draw calls, node count, and memory
## usage in MiB in the $FPS label. Also provides a back-to-menu button.
extends CanvasLayer

static func format_overlay_text(
	fps: int, process_seconds: float, draw_calls: int, node_count: int, memory_bytes: float
) -> String:
	return "%d FPS | %5.1f ms/frame | %d draw calls | %d nodes | %.1f MiB" % [
		fps,
		process_seconds * 1000.0,
		draw_calls,
		node_count,
		memory_bytes / 1048576.0,
	]


func _physics_process(_delta):
	$FPS.text = format_overlay_text(
		int(Performance.get_monitor(Performance.TIME_FPS)),
		Performance.get_monitor(Performance.TIME_PROCESS),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		Performance.get_monitor(Performance.MEMORY_STATIC)
	)

## Returns to the main menu scene.
func _on_BackToMenu_pressed():
	get_tree().change_scene_to_file("res://openstreetmap_demos/menu.tscn")

## Restarts the current demo scene.
func _on_restart_pressed():
	get_tree().reload_current_scene()
