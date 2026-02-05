extends CharacterBody3D

# ===== SETTINGS =====
@export var ai_fly_speed: float = 3.0
@export var player_fly_speed: float = 12.0
@export var anim_name: String = "pm0725_51_00_20153_jumpdown01"

# ===== INTERNAL VARIABLES =====
var is_player_controlled: bool = false
var input_code: String = ""
var random_target: Vector3 = Vector3.ZERO

# ===== UPDATED PATHS =====
# NOTE: We assume you moved SpringArm3D out of greeninja!
@onready var visuals = $greeninja  # The mesh we want to rotate
@onready var anim_player = $greeninja/AnimationPlayer
@onready var spring_arm = $SpringArm3D 
@onready var camera = $SpringArm3D/Camera3D

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED) # Locks mouse to center
	pick_new_random_target()
	play_flying_anim()

func _physics_process(delta):
	if is_player_controlled:
		move_as_player(delta)
	else:
		move_as_ai(delta)
	move_and_slide()

# --- MOUSE INPUT ---
func _unhandled_input(event):
	# Secret Code Logic
	if event is InputEventKey and event.pressed:
		var key_typed = OS.get_keycode_string(event.keycode).to_lower()
		if key_typed.length() == 1:
			input_code += key_typed
			if input_code.length() > 10: input_code = input_code.substr(input_code.length() - 5)
			if input_code.ends_with("ninja"):
				activate_ninja_mode()

	# Camera Rotation
	if is_player_controlled and event is InputEventMouseMotion:
		spring_arm.rotate_y(-event.relative.x * 0.005)
		spring_arm.rotation.x -= event.relative.y * 0.005
		spring_arm.rotation.x = clamp(spring_arm.rotation.x, deg_to_rad(-90), deg_to_rad(30))

# --- AI MOVEMENT ---
func move_as_ai(delta):
	var direction = (random_target - global_position).normalized()
	velocity = direction * ai_fly_speed
	
	if direction != Vector3.ZERO:
		# ROTATE ONLY THE MESH (VISUALS), NOT THE ROOT
		visuals.look_at(global_position + direction)
	
	if global_position.distance_to(random_target) < 2.0:
		pick_new_random_target()

func pick_new_random_target():
	var x = randf_range(-10, 10)
	var y = randf_range(4, 10) # Keep him high up
	var z = randf_range(-10, 10)
	random_target = Vector3(x, y, z)

# --- PLAYER MOVEMENT ---
func move_as_player(delta):
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var cam_basis = camera.global_transform.basis
	var direction = (cam_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity = direction * player_fly_speed
		
		# ROTATE ONLY THE MESH (This stops the spinning!)
		# We construct a target position for the mesh to look at
		var target_pos = global_position + direction
		visuals.look_at(Vector3(target_pos.x, target_pos.y, target_pos.z))
		
	else:
		velocity = velocity.move_toward(Vector3.ZERO, player_fly_speed)

# --- MODE SWITCH ---
func activate_ninja_mode():
	if is_player_controlled: return
	print("NINJA MODE ACTIVATED!")
	is_player_controlled = true
	camera.make_current()
	
	# Turn off Lucario
	var lucario_node = get_parent().get_node_or_null("Lucario")
	if not lucario_node:
		# Try fallback name
		lucario_node = get_parent().get_node_or_null("CharacterBody3D")
		
	if lucario_node:
		print("Found Lucario! Turning him off.")
		lucario_node.is_active = false
		lucario_node.set_process_unhandled_input(false)

func play_flying_anim():
	if anim_player.has_animation(anim_name):
		anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
		anim_player.play(anim_name)
