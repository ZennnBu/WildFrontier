extends CharacterBody3D
class_name FrontierWildlife

enum Behaviour { WANDER, FLEE, CHASE }
@export var species := "deer"
@export var hostile := false
@export var move_speed := 2.4
var player: Node3D
var behaviour := Behaviour.WANDER
var destination := Vector3.ZERO
var think_timer := 0.0
var health := 40.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	add_to_group("wildlife")
	_build_creature()
	_pick_destination()

func _build_creature() -> void:
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42 if species in ["bear", "boar"] else 0.28
	mesh.height = 1.15 if species == "bear" else 0.85
	body.mesh = mesh
	body.position.y = mesh.height * 0.5
	var mat := StandardMaterial3D.new()
	match species:
		"wolf": mat.albedo_color = Color(0.32, 0.34, 0.37)
		"bear": mat.albedo_color = Color(0.22, 0.13, 0.08)
		"boar": mat.albedo_color = Color(0.35, 0.22, 0.15)
		"rabbit": mat.albedo_color = Color(0.65, 0.57, 0.48)
		_: mat.albedo_color = Color(0.55, 0.38, 0.22)
	body.material_override = mat
	add_child(body)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = mesh.radius
	shape.height = mesh.height
	collision.shape = shape
	collision.position.y = mesh.height * 0.5
	add_child(collision)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	think_timer -= delta
	if is_instance_valid(player):
		var distance := global_position.distance_to(player.global_position)
		if hostile and distance < 12.0:
			behaviour = Behaviour.CHASE
		elif not hostile and distance < 8.0:
			behaviour = Behaviour.FLEE
		elif distance > 18.0 and behaviour != Behaviour.WANDER:
			behaviour = Behaviour.WANDER
	if think_timer <= 0.0:
		think_timer = randf_range(2.0, 4.0)
		if behaviour == Behaviour.WANDER:
			_pick_destination()
		elif behaviour == Behaviour.FLEE and is_instance_valid(player):
			destination = global_position + (global_position - player.global_position).normalized() * 12.0
	var direction := Vector3.ZERO
	if behaviour == Behaviour.CHASE and is_instance_valid(player):
		direction = (player.global_position - global_position).normalized()
	elif behaviour == Behaviour.FLEE and is_instance_valid(player):
		direction = (global_position - player.global_position).normalized()
	elif global_position.distance_to(destination) > 1.2:
		direction = (destination - global_position).normalized()
	if direction.length() > 0.05:
		velocity.x = direction.x * move_speed * (1.45 if behaviour != Behaviour.WANDER else 1.0)
		velocity.z = direction.z * move_speed * (1.45 if behaviour != Behaviour.WANDER else 1.0)
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 5.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 2.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 2.0)
	move_and_slide()
	if hostile and is_instance_valid(player) and global_position.distance_to(player.global_position) < 1.55:
		if Engine.get_process_frames() % 45 == 0 and player.has_method("receive_damage"):
			player.receive_damage(5.0)

func _pick_destination() -> void:
	destination = global_position + Vector3(randf_range(-9.0, 9.0), 0.0, randf_range(-9.0, 9.0))

func receive_damage(amount: float) -> void:
	health -= amount
	if health <= 0.0:
		if is_instance_valid(get_node_or_null("/root/GameState")):
			GameState.add_item("hide" if species in ["bear", "wolf", "boar"] else "meat")
		queue_free()
