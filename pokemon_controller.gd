extends Node3D

# ===== EXPORTED VARIABLES =====
@export var pokemon_stages: Array[PackedScene]
@export var evolution_key: Key = KEY_E
@export var particles: GPUParticles3D
@export var flash_overlay: ColorRect
@export var roar_animation_name: String = "roar" 

# ===== INTERNAL VARIABLES =====
var current_pokemon: Node3D
var current_anim_player: AnimationPlayer
var current_stage_index: int = 0
var is_evolving: bool = false

func _ready():
	# Spawn the first pokemon in the list (Index 0)
	if pokemon_stages.size() > 0:
		spawn_pokemon(0)

func _input(event):
	if event is InputEventKey and event.pressed and event.keycode == evolution_key:
		# Check if we are already evolving OR if we are at the last stage
		if not is_evolving and current_stage_index < pokemon_stages.size() - 1:
			trigger_evolution_with_effects()

func spawn_pokemon(index: int) -> void:
	var pokemon_scene = pokemon_stages[index]
	
	# 1. Save old transform (position/rotation) if a pokemon exists
	var old_transform = Transform3D()
	if current_pokemon:
		old_transform = current_pokemon.global_transform
		current_pokemon.queue_free() # Remove old one
	
	# 2. Spawn new one
	current_pokemon = pokemon_scene.instantiate()
	add_child(current_pokemon)
	
	# 3. Apply old transform so it doesn't reset rotation
	if index > 0: 
		current_pokemon.global_transform = old_transform
	
	# 4. Find AnimationPlayer (Auto-Search)
	current_anim_player = null
	for child in current_pokemon.get_children():
		if child is AnimationPlayer:
			current_anim_player = child
			break
			
	# If not found immediately, try looking deeper
	if not current_anim_player:
		current_anim_player = current_pokemon.get_node_or_null("AnimationPlayer")

# --- THE MAIN EVOLUTION FUNCTION ---
func trigger_evolution_with_effects() -> void:
	is_evolving = true
	print("Evolution Started!")
	
	# 1. Play Roar on OLD form
	await play_roar()
	
	# 2. Start Particles
	if particles:
		particles.restart() # Ensures particles play even if used before
		particles.emitting = true
	
	# 3. Fade Screen to WHITE
	var tween = create_tween()
	if flash_overlay:
		# Fade alpha to 1.0 (visible) over 1.5 seconds
		tween.tween_property(flash_overlay, "modulate:a", 1.0, 1.5)
	
	# Wait for the fade to finish
	await tween.finished
	
	# 4. SWAP MODEL (Hidden behind white screen)
	current_stage_index += 1
	spawn_pokemon(current_stage_index)
	
	# 5. Fade Screen back to CLEAR
	var tween_out = create_tween()
	if flash_overlay:
		tween_out.tween_property(flash_overlay, "modulate:a", 0.0, 1.0)
	
	# 6. Play Roar on NEW form
	await play_roar()
	
	is_evolving = false
	print("Evolution Complete!")

# --- HELPER: FINDS AND PLAYS ROAR ---
func play_roar() -> void:
	if current_anim_player:
		# Get ALL animation names
		var all_anims = current_anim_player.get_animation_list()
		
		# Find the one that contains "roar"
		var found_anim_name = ""
		for anim_name in all_anims:
			if "roar" in anim_name.to_lower():
				found_anim_name = anim_name
				break
		
		# Play it if found
		if found_anim_name != "":
			current_anim_player.play(found_anim_name)
			await current_anim_player.animation_finished
		else:
			print("No roar animation found on " + current_pokemon.name)
			await get_tree().create_timer(1.0).timeout
	else:
		# Fallback wait if no AnimationPlayer exists
		await get_tree().create_timer(1.0).timeout
