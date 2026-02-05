extends Node3D
@onready var anim_player = $Sketchfab_Scene/AnimationPlayer
var idle_anim = "pm1013_00_00|pm1013_00_00_00000_defaultwait01"

func _ready():
	# Connect the signal so we know when animations end
	anim_player.play(idle_anim)
