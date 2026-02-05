extends CharacterBody3D

# --- CONFIGURATION ---
const SPEED = 10.0
const ACCEL = 10.0
const ROTATION_SPEED = 12.0
const JUMP_VELOCITY = 6.5
const SENSITIVITY = 0.005

# --- NODES ---
@onready var spring_arm = $SpringArm3D
@onready var visuals = $lucario
@onready var anim_player = $lucario/AnimationPlayer

# CHECK INSPECTOR: Did you drag the hitbox here?
@export var hitbox : Area3D 
@export var projectile_scene: PackedScene
var is_active = true

# --- ANIMATIONS ---
const IDLE_ANIM   = "pm0448_52_00|pm0448_52_00|pm0448_52_00_00001_battlewait01"
const RUN_ANIM    = "pm0448_52_00|pm0448_52_00|pm0448_52_00_00100_run01"
const ATTACK_ANIM = "pm0448_52_00|pm0448_52_00|pm0448_52_00_00400_attack01"
const JUMP_ANIM   = "pm0448_52_00|pm0448_52_00|pm0448_52_00_00150_jumpup01_start"
const LAND_ANIM   = "pm0448_52_00|pm0448_52_00|pm0448_52_00_00155_land02"
const DEATH_ANIM  = "pm0448_52_00|pm0448_52_00_00520_down01_start"
const RANGE_ANIM = "pm0448_52_00|pm0448_52_00|pm0448_52_00_00155_land02"

# --- STATE VARIABLES ---
var max_health = 100
var current_health = 100
var is_dead = false
var is_attacking = false
var was_in_air = false 

# Note: We REMOVED 'is_landing' from stopping movement.

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	spring_arm.add_excluded_object(self)
	current_health = max_health
	
	anim_player.animation_finished.connect(_on_animation_finished)
	
	if hitbox:
		hitbox.monitoring = false
	else:
		print("ERROR: Hitbox is empty! Drag it into the Inspector slot.")
func start_range_attack():
	# Don't interrupt if already doing something else
	if is_attacking or is_dead: return
	
	is_attacking = true
	
	# USE THE CONSTANT HERE
	anim_player.play(RANGE_ANIM, 0.1)
	
	# Stop moving so he doesn't slide while shooting
	velocity = Vector3.ZERO

# This function will be triggered by the Animation Player
func spawn_projectile():
	if projectile_scene:
		var sphere = projectile_scene.instantiate()
		get_parent().add_child(sphere)
		
		# 1. Start at player position
		sphere.global_position = global_position
		
		# 2. FIX ROTATION: Flip it 180 degrees (Y-axis)
		# We copy the player's rotation, then spin it around so "forward" is actually forward
		sphere.global_rotation = visuals.global_rotation
		sphere.rotate_y(deg_to_rad(180)) 
		
		# 3. FIX OFFSET: Use POSITIVE Z now
		# Since we flipped the rotation above, we need to push it in the new "forward" direction
		# Try + 1.0 first. If it's still wrong, try - 1.0.
		var offset = visuals.global_transform.basis.y * 1.2 + visuals.global_transform.basis.z * 1.0
		sphere.global_position += offset
func _unhandled_input(event):
	if Input.is_action_just_pressed("fire"): 
		start_range_attack()
	if is_dead or not is_active: return

	if event is InputEventMouseMotion:
		spring_arm.rotate_y(-event.relative.x * SENSITIVITY)
		spring_arm.rotation.x -= event.relative.y * SENSITIVITY
		spring_arm.rotation.x = clamp(spring_arm.rotation.x, deg_to_rad(-90), deg_to_rad(30))

	if Input.is_action_just_pressed("attack"): 
		start_attack()

func _physics_process(delta):
	# Gravity
	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * delta
		was_in_air = true
	else:
		if was_in_air:
			land()
		was_in_air = false

	if is_dead:
		_apply_gravity_only(delta)
		return

	# ACTION LOCKS
	# FIX: We only stop movement for ATTACKING. We let you run out of a landing.
	if is_attacking:
		_apply_friction(delta)
		move_and_slide()
		return

	# Jump
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		jump()

	# Movement
	var input_dir = Vector2.ZERO
	
	# Only read keys if we are active
	if is_active:
		input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = (spring_arm.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	direction.y = 0 

	if direction:
		velocity.x = move_toward(velocity.x, direction.x * SPEED, ACCEL * delta)
		velocity.z = move_toward(velocity.z, direction.z * SPEED, ACCEL * delta)
		
		var target_angle = atan2(direction.x, direction.z)
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_angle, ROTATION_SPEED * delta)
		
		# RUN ANIMATION
		# We play Run if on floor. This automatically overrides "Land" if you start moving.
		if is_on_floor() and velocity.y == 0:
			if anim_player.current_animation != RUN_ANIM:
				# Use a blend of 0.2 to smooth out the transition from Landing -> Running
				anim_player.play(RUN_ANIM, 0.2)
	else:
		_apply_friction(delta)
		# IDLE ANIMATION
		# Play idle if we are standing still (and not currently attacking/jumping)
		if is_on_floor() and velocity.y == 0 and not is_attacking:
			# Only play Idle if we aren't ALREADY playing Land or Idle
			# This keeps the Landing animation playing until it finishes naturally
			if anim_player.current_animation != IDLE_ANIM and anim_player.current_animation != LAND_ANIM:
				anim_player.play(IDLE_ANIM, 0.2)

	move_and_slide()
	
	var model_mesh = visuals.get_node_or_null("lucario_1")
	if model_mesh: model_mesh.position = Vector3.ZERO

# --- FUNCTIONS ---

func jump():
	velocity.y = JUMP_VELOCITY
	anim_player.play(JUMP_ANIM, 0.1)

func land():

	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if input_dir == Vector2.ZERO:
		anim_player.play(LAND_ANIM, 0.1)

func start_attack():
	if is_attacking or is_dead or not is_on_floor(): 
		return 
		
	is_attacking = true
	anim_player.play(ATTACK_ANIM, 0.1) # Fast blend
	
	if hitbox:
		print("DEBUG: Hitbox turned ON") # Check Output for this!
		hitbox.monitoring = true
	else:
		print("DEBUG: Cannot attack, Hitbox missing!")

func _apply_friction(delta):
	velocity.x = move_toward(velocity.x, 0, ACCEL * delta)
	velocity.z = move_toward(velocity.z, 0, ACCEL * delta)

func _apply_gravity_only(delta):
	velocity.x = move_toward(velocity.x, 0, ACCEL * delta)
	velocity.z = move_toward(velocity.z, 0, ACCEL * delta)
	move_and_slide()

# --- SIGNALS ---

func _on_animation_finished(anim_name):
	if anim_name == DEATH_ANIM: return

	# CHECK FOR BOTH ATTACK TYPES HERE
	if anim_name == ATTACK_ANIM or anim_name == RANGE_ANIM:
		is_attacking = false # <--- This unlocks movement and other animations
		
		if hitbox: 
			hitbox.monitoring = false
		
func take_damage(amount):
	if is_dead: return
	current_health -= amount
	if current_health <= 0:
		die()

func die():
	is_dead = true
	anim_player.play(DEATH_ANIM)
	
func _on_hitbox_area_entered(area):
	var enemy = area.get_parent()
	if enemy.has_method("take_damage"):
		enemy.take_damage()
