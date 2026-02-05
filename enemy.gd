extends CharacterBody3D

# Make sure this path is correct for your Enemy scene structure!
@onready var anim_player = $lucario/AnimationPlayer 
# Optional: If you want to disable hits after death, reference the collision shape
@onready var hurtbox_col = $Hurtbox/CollisionShape3D 

# --- CONFIGURATION ---
var damage_anim = "pm0448_52_00|pm0448_52_00_00501_damage02"
var idle_anim = "pm0448_52_00|pm0448_52_00_00001_battlewait01"
var death_anim = "pm0448_52_00|pm0448_52_00_00520_down01_start" # <--- Your new death animation

# --- STATS ---
var max_health = 100
var current_health = 100

# --- STATE ---
var is_currently_hurt = false
var is_dead = false

func _ready():
	current_health = max_health
	# Connect the signal so we know when animations end
	anim_player.animation_finished.connect(_on_animation_finished)
	# Start idling
	anim_player.play(idle_anim)

# Change the function definition to accept 'amount'
func take_damage(amount = 0): 
	# 1. Ignore hits if already dead or currently playing hurt animation
	if is_dead or is_currently_hurt:
		return 

	# 2. Subtract Health (Use the actual amount passed in!)
	current_health -= amount
	print("Enemy Health: ", current_health)

	# 3. Check for Death
	if current_health <= 0:
		die()
	else:
		print("Enemy hit! Playing damage animation.")
		is_currently_hurt = true
		anim_player.play(damage_anim) 

	# 2. Subtract Health
	current_health -= 25 # 4 hits to kill
	print("Enemy Health: ", current_health)

	# 3. Check for Death
	if current_health <= 0:
		die()
	else:
		# Still alive? Play damage animation
		print("Enemy hit! Playing damage animation.")
		is_currently_hurt = true
		anim_player.play(damage_anim)

func die():
	print("Enemy Died!")
	is_dead = true
	
	# Disable the hurtbox so you can't hit the corpse
	if hurtbox_col:
		hurtbox_col.set_deferred("disabled", true)
	
	# Play the falling/death animation
	anim_player.play(death_anim)

func _on_animation_finished(anim_name):
	# Case 1: Damage animation finished, go back to idle
	if anim_name == damage_anim:
		if not is_dead:
			is_currently_hurt = false
			anim_player.play(idle_anim)
	
	# Case 2: Death animation finished, make it disappear
	elif anim_name == death_anim:
		dissipate_and_remove()

func dissipate_and_remove():
	print("Enemy dissipating...")
	# Create a tween to shrink the enemy to 0 size over 1 second
	var tween = get_tree().create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 1.0)
	# When the shrinking is done, delete the enemy node
	tween.tween_callback(queue_free)
