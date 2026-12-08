extends StaticBody3D
class_name FrontierResourceNode

@export var resource_type := "wood"
@export var amount := 2
var _taken := false
var _visual_root: Node3D
var _glow: OmniLight3D
var _motion_clock := 0.0
var _glint: OmniLight3D
var _collision_shape: CollisionShape3D

func _ready() -> void:
	add_to_group("interactable")
	_visual_root = Node3D.new()
	_visual_root.name = "ResourceVisual"
	add_child(_visual_root)
	var visual := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	match resource_type:
		"wood":
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.18
			trunk.bottom_radius = 0.25
			trunk.height = 1.3
			visual.mesh = trunk
			visual.position.y = 0.65
			material.albedo_color = Color(0.39, 0.23, 0.12)
		"stone":
			var rock := SphereMesh.new()
			rock.radius = 0.62
			rock.height = 0.9
			visual.mesh = rock
			visual.position.y = 0.42
			material.albedo_color = Color(0.42, 0.45, 0.47)
		"berries":
			var bush := SphereMesh.new()
			bush.radius = 0.62
			bush.height = 0.8
			visual.mesh = bush
			visual.position.y = 0.45
			material.albedo_color = Color(0.16, 0.34, 0.17)
		_:
			var herb := SphereMesh.new()
			herb.radius = 0.45
			visual.mesh = herb
			visual.position.y = 0.35
			material.albedo_color = Color(0.25, 0.52, 0.24)
	visual.material_override = material
	_visual_root.add_child(visual)
	if resource_type in ["berries", "herb"]:
		_glint = OmniLight3D.new()
		_glint.position.y = 0.85
		_glint.light_color = Color(0.82, 0.22, 0.30) if resource_type == "berries" else Color(0.35, 0.82, 0.32)
		_glint.light_energy = 0.22
		_glint.omni_range = 2.2
		_visual_root.add_child(_glint)
	if resource_type == "wood":
		var bark_mat := StandardMaterial3D.new()
		bark_mat.albedo_color = Color(0.22, 0.12, 0.065)
		for i in range(7):
			var groove := MeshInstance3D.new()
			var groove_mesh := BoxMesh.new()
			groove_mesh.size = Vector3(0.025, randf_range(0.25, 0.85), 0.035)
			groove.mesh = groove_mesh
			groove.position = Vector3(randf_range(-0.16, 0.16), randf_range(0.2, 1.05), 0.19)
			groove.material_override = bark_mat
			_visual_root.add_child(groove)
		var cut := MeshInstance3D.new()
		var cut_mesh := CylinderMesh.new()
		cut_mesh.top_radius = 0.17
		cut_mesh.bottom_radius = 0.17
		cut_mesh.height = 0.018
		cut.mesh = cut_mesh
		cut.position.y = 1.31
		cut.material_override = _make_material(Color(0.68, 0.43, 0.22))
		_visual_root.add_child(cut)
	elif resource_type == "stone":
		var chip_mat := StandardMaterial3D.new()
		chip_mat.albedo_color = Color(0.64, 0.67, 0.68)
		for i in range(8):
			var chip := MeshInstance3D.new()
			var chip_mesh := SphereMesh.new()
			chip_mesh.radius = randf_range(0.06, 0.13)
			chip.mesh = chip_mesh
			var angle := TAU * float(i) / 8.0
			chip.position = Vector3(cos(angle) * 0.38, 0.35 + randf_range(-0.08, 0.20), sin(angle) * 0.38)
			chip.scale = Vector3(1.0, 0.55, 0.8)
			chip.material_override = chip_mat
			_visual_root.add_child(chip)
	if resource_type in ["berries", "herb"]:
		var accent := StandardMaterial3D.new()
		accent.albedo_color = Color(0.72, 0.12, 0.22) if resource_type == "berries" else Color(0.28, 0.78, 0.32)
		accent.emission_enabled = true
		accent.emission = accent.albedo_color
		accent.emission_energy_multiplier = 0.28
		for i in range(5):
			var stem := MeshInstance3D.new()
			var stem_mesh := CylinderMesh.new()
			stem_mesh.top_radius = 0.012
			stem_mesh.bottom_radius = 0.018
			stem_mesh.height = 0.18
			stem.mesh = stem_mesh
			var angle := TAU * float(i) / 5.0
			stem.position = Vector3(cos(angle) * 0.38, 0.60 + sin(angle * 2.0) * 0.12, sin(angle) * 0.38)
			stem.material_override = _make_material(Color(0.16, 0.30, 0.12))
			_visual_root.add_child(stem)
			var fruit := MeshInstance3D.new()
			var fruit_mesh := SphereMesh.new()
			fruit_mesh.radius = 0.11 if resource_type == "berries" else 0.075
			fruit.mesh = fruit_mesh
			var fruit_angle := TAU * float(i) / 5.0
			fruit.position = Vector3(cos(fruit_angle) * 0.38, 0.55 + sin(fruit_angle * 2.0) * 0.12, sin(fruit_angle) * 0.38)
			fruit.material_override = accent
			_visual_root.add_child(fruit)
	_collision_shape = CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	_collision_shape.shape = shape
	_collision_shape.position.y = 0.55
	add_child(_collision_shape)

func _make_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat

func _process(delta: float) -> void:
	if _taken or not is_instance_valid(_visual_root):
		return
	_motion_clock += delta
	_visual_root.position.y = sin(_motion_clock * 1.8 + global_position.x) * 0.035
	_visual_root.rotation.y += delta * 0.18
	if is_instance_valid(_glint):
		_glint.light_energy = 0.16 + (sin(_motion_clock * 2.8) + 1.0) * 0.08

func get_interaction_prompt() -> String:
	return "REGROWING  •  " + resource_type.to_upper() if _taken else "PICK UP  •  " + resource_type.to_upper()

func interact() -> void:
	if _taken:
		GameState.notification.emit("This resource is regrowing.")
		return
	_taken = true
	GameState.add_item(resource_type, amount)
	_collision_shape.set_deferred("disabled", true)
	var pickup_tween := create_tween().set_parallel(true)
	pickup_tween.tween_property(_visual_root, "scale", Vector3(0.04, 0.04, 0.04), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	pickup_tween.tween_property(_visual_root, "rotation:z", -0.42, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	pickup_tween.tween_property(_visual_root, "position:y", 0.18, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await pickup_tween.finished
	if not is_inside_tree():
		return
	_visual_root.visible = false
	var respawn_seconds := 150.0 if resource_type in ["wood", "stone"] else 75.0
	await get_tree().create_timer(respawn_seconds).timeout
	if not is_inside_tree():
		return
	_taken = false
	_visual_root.scale = Vector3(0.04, 0.04, 0.04)
	_visual_root.rotation.z = 0.0
	_visual_root.position.y = 0.0
	_visual_root.visible = true
	var regrow_tween := create_tween()
	regrow_tween.tween_property(_visual_root, "scale", Vector3.ONE, 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_collision_shape.set_deferred("disabled", false)
	GameState.notification.emit("A %s resource has regrown nearby." % resource_type)
