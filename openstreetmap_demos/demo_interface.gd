## Performance overlay for demo scenes.
## Shows FPS, frame time in milliseconds, draw calls, node count, and memory
## usage in MiB in the $FPS label. Also provides menu, restart, and demo-switch
## buttons.
extends CanvasLayer

const DEMO_SWITCH = preload("res://openstreetmap_demos/demo_switch.gd")

@export var switch_scene_path: String = ""
@export var switch_label: String = ""

@onready var switch_button: Button = get_node_or_null("SwitchDemo") as Button


func _ready() -> void:
	if switch_button != null:
		switch_button.visible = not switch_scene_path.is_empty()
		if not switch_label.is_empty():
			switch_button.text = switch_label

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

## Returns to the main menu scene and clears transient demo-switch state.
func _on_BackToMenu_pressed():
	DEMO_SWITCH.clear(game_state)
	get_tree().change_scene_to_file("res://openstreetmap_demos/menu.tscn")

## Restarts the current demo scene with fresh transient demo-switch state.
func _on_restart_pressed():
	DEMO_SWITCH.clear(game_state)
	get_tree().reload_current_scene()


## Switches between the Simple and Vehicle demos when configured by the scene.
func _on_SwitchDemo_pressed() -> void:
	if switch_scene_path.is_empty():
		return
	if switch_button != null:
		switch_button.disabled = true
	var error: Error = DEMO_SWITCH.switch_to(get_parent(), get_tree(), game_state, switch_scene_path)
	if error != OK:
		if switch_button != null:
			switch_button.disabled = false
		push_error("Cannot switch demo to %s (error %d)" % [switch_scene_path, error])
