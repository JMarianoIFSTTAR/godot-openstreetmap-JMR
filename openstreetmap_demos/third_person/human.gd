## Human character model controller for the third-person demo.
## Provides animation playback through the AnimationPlayer node.
extends Node3D

func _ready():
	# Called when the node is added to the scene for the first time.
	# Initialization here
	pass

## Plays the named animation on the AnimationPlayer.
## Does nothing when current_animation already equals a; playback state
## is not checked, so a stopped or paused animation with the same name
## will not be restarted.
## @param a Name of the animation to play (e.g. "Run", "Idle").
func anim(a):
	var anim = $"Human Armature/AnimationPlayer"
	if anim.current_animation != a:
		anim.play(a)
