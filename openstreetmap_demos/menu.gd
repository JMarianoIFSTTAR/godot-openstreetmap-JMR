## Main menu scene controller.
## Handles navigation to demo scenes and application quit.
extends CenterContainer

## Changes to the scene at the given path.
## Connected to menu buttons that pass their target scene path.
## @param path Resource path to the scene file (e.g. "res://...").
func _on_Button_pressed(path):
	get_tree().change_scene_to_file(path)


## Quits the application with exit code 0.
func _on_Quit_pressed() -> void:
	get_tree().quit(0)
