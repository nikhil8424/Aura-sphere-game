extends Area3D

var speed = 15.0
var damage = 20

func _ready():
	# Delete itself after 3 seconds so it doesn't fly forever
	await get_tree().create_timer(3.0).timeout
	queue_free()

func _physics_process(delta):
	# Move forward (Local Z axis)
	position -= transform.basis.z * speed * delta

func _on_body_entered(body):
	# Ignored groups (Add "player" to your Lucario node's Groups tab!)
	if body.is_in_group("player") or body.name == "Lucario":
		return

	print("Hit: ", body.name)
	
	# If enemy has health, hurt them
	if body.has_method("take_damage"):
		body.take_damage(damage)
	
	# Destroy the sphere
	queue_free()
