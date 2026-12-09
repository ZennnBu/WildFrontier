extends CharacterBody3D
class_name FrontierWildlife

const IMPORTED_RIG_LIBRARY = preload("res://scripts/imported_rig_library.gd")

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
var _legs: Array[MeshInstance3D] = []
var _leg_phase := 0.0
var _body_root: Node3D
var _tail_visual: MeshInstance3D
var _body_bob := 0.0
var _ears: Array[MeshInstance3D] = []
var _head_visual: MeshInstance3D
var _attack_cooldown := 0.0
var _attack_animation_timer := 0.0
var _idle_action_timer := 0.0
var _grazing := false
var _skeleton: Skeleton3D
var _leg_bone_indices: Array[int] = []
var _ear_bone_indices: Array[int] = []
var _head_bone_index := -1
var _tail_bone_index := -1
var _imported_animal_animation_player: AnimationPlayer
var _imported_animal_animation_state := ""
var _imported_animal_animation_mode := ""
var _wildlife_call_timer := 0.0
var _alert_timer := 0.0
var _lod_timer := 0.0
var _sense_timer := 0.0
var _alarm_cooldown := 0.0
var _water_need_timer := 0.0
var _drinking_timer := 0.0
var _needs_water := false
var _is_drinking := false
var _water_target := Vector3(-42.0, 0.0, 14.0)
var _herd_direction := Vector3.ZERO
var _idle_glance_timer := 0.0
var _idle_glance_direction := 0.0
var _tail_flick_timer := 0.0
var _imported_idle_variant_timer := 0.0
var _imported_idle_variants: Array[String] = []
var _imported_idle_variant_timer := 0.0
var _imported_idle_variants: Array[String] = []

func _ready() -> void:
	add_to_group("wildlife")
	_build_creature()
	_pick_destination()
	_idle_action_timer = randf_range(2.0, 6.0)
	_imported_idle_variant_timer = randf_range(7.0, 13.0)
	_imported_idle_variant_timer = randf_range(7.0, 13.0)
	_wildlife_call_timer = randf_range(9.0, 18.0)
	_water_need_timer = randf_range(24.0, 52.0)
	var shore_angle := randf_range(0.0, TAU)
	_water_target = Vector3(-42.0 + cos(shore_angle) * 13.5, global_position.y, 28.0 + sin(shore_angle) * 13.5)

func _mat(color: Color, roughness := 0.88) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _part(parent: Node3D, mesh: Mesh, at: Vector3, scale: Vector3, material: Material, part_name := "") -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.scale = scale
	node.material_override = material
	node.name = part_name
	parent.add_child(node)
	return node

func _sphere(parent: Node3D, at: Vector3, size: Vector3, material: Material, part_name := "") -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	return _part(parent, mesh, at, size, material, part_name)

func _build_creature() -> void:
	_body_root = Node3D.new()
	_body_root.name = "DetailedAnimalModel"
	add_child(_body_root)
	var fur_color := Color(0.55, 0.36, 0.19)
	var dark_color := Color(0.16, 0.13, 0.11)
	var light_color := Color(0.78, 0.68, 0.52)
	var nose_color := Color(0.09, 0.07, 0.06)
	var body_size := Vector3(0.78, 0.72, 1.18)
	var head_size := Vector3(0.48, 0.48, 0.48)
	var leg_height := 0.62
	match species:
		"wolf":
			fur_color = Color(0.34, 0.37, 0.40)
			light_color = Color(0.62, 0.62, 0.58)
			body_size = Vector3(0.72, 0.70, 1.25)
			head_size = Vector3(0.48, 0.46, 0.52)
			leg_height = 0.68
		"bear":
			fur_color = Color(0.25, 0.15, 0.09)
			light_color = Color(0.48, 0.32, 0.20)
			body_size = Vector3(1.18, 1.18, 1.45)
			head_size = Vector3(0.76, 0.70, 0.72)
			leg_height = 0.68
		"boar":
			fur_color = Color(0.39, 0.25, 0.17)
			light_color = Color(0.66, 0.48, 0.34)
			body_size = Vector3(0.94, 0.82, 1.25)
			head_size = Vector3(0.58, 0.52, 0.72)
			leg_height = 0.48
		"rabbit":
			fur_color = Color(0.69, 0.62, 0.53)
			light_color = Color(0.88, 0.80, 0.72)
			body_size = Vector3(0.48, 0.48, 0.72)
			head_size = Vector3(0.36, 0.36, 0.38)
			leg_height = 0.30
		"fox":
			fur_color = Color(0.78, 0.27, 0.075)
			light_color = Color(0.91, 0.82, 0.68)
			body_size = Vector3(0.58, 0.62, 1.02)
			head_size = Vector3(0.40, 0.40, 0.48)
			leg_height = 0.52
		"elk":
			fur_color = Color(0.43, 0.27, 0.15)
			light_color = Color(0.78, 0.62, 0.43)
			body_size = Vector3(0.92, 0.92, 1.38)
			head_size = Vector3(0.52, 0.55, 0.58)
			leg_height = 0.92
		"moose":
			fur_color = Color(0.30, 0.20, 0.13)
			light_color = Color(0.62, 0.47, 0.31)
			body_size = Vector3(1.12, 1.20, 1.55)
			head_size = Vector3(0.66, 0.64, 0.72)
			leg_height = 0.98
		"mountain_goat":
			fur_color = Color(0.78, 0.75, 0.66)
			light_color = Color(0.94, 0.90, 0.80)
			body_size = Vector3(0.72, 0.78, 1.02)
			head_size = Vector3(0.42, 0.46, 0.48)
			leg_height = 0.72
		"bison":
			fur_color = Color(0.28, 0.16, 0.095)
			light_color = Color(0.53, 0.34, 0.20)
			body_size = Vector3(1.20, 1.22, 1.50)
			head_size = Vector3(0.68, 0.68, 0.70)
			leg_height = 0.68
		"lynx":
			fur_color = Color(0.62, 0.48, 0.34)
			light_color = Color(0.86, 0.77, 0.63)
			body_size = Vector3(0.66, 0.70, 1.02)
			head_size = Vector3(0.46, 0.45, 0.48)
			leg_height = 0.62
		_:
			fur_color = Color(0.62, 0.43, 0.25)
			light_color = Color(0.84, 0.72, 0.53)
			body_size = Vector3(0.68, 0.86, 1.08)
			head_size = Vector3(0.42, 0.48, 0.46)
			leg_height = 0.82
	var fur := _mat(fur_color)
	var light_fur := _mat(light_color)
	var dark_fur := _mat(dark_color)
	var nose := _mat(nose_color, 0.35)
	var eye_mat := _mat(Color(0.035, 0.025, 0.018), 0.15)
	var eye_glint := _mat(Color(0.96, 0.91, 0.72), 0.12)
	var marking_mat := _mat(light_color.lerp(dark_color, 0.28))
	var nose_highlight := _mat(Color(0.34, 0.25, 0.21), 0.3)
	_sphere(_body_root, Vector3(0, leg_height + 0.38, 0.08), body_size, fur, "Torso")
	_sphere(_body_root, Vector3(0, leg_height + 0.48, -0.22), Vector3(body_size.x * 0.78, body_size.y * 0.72, body_size.z * 0.45), light_fur, "Chest")
	var head_y := leg_height + (1.03 if species != "bear" else 1.18)
	_head_visual = _sphere(_body_root, Vector3(0, head_y, -0.57), head_size, fur, "Head")
	_sphere(_body_root, Vector3(0, head_y - 0.13, -0.82), Vector3(head_size.x * 0.62, head_size.y * 0.42, head_size.z * 0.62), light_fur, "Muzzle")
	_sphere(_body_root, Vector3(0, head_y - 0.10, -1.00), Vector3(0.16, 0.12, 0.12), nose, "Nose")
	for side in [-1.0, 1.0]:
		_sphere(_body_root, Vector3(side * head_size.x * 0.43, head_y + 0.08, -0.70), Vector3(0.075, 0.085, 0.055), eye_mat, "Eye")
		_sphere(_body_root, Vector3(side * head_size.x * 0.43 - 0.012, head_y + 0.105, -0.748), Vector3(0.025, 0.026, 0.012), eye_glint, "EyeCatchlight")
		var ear := _sphere(_body_root, Vector3(side * head_size.x * 0.52, head_y + 0.32, -0.48), Vector3(0.14, 0.34 if species == "rabbit" else 0.18, 0.10), fur, "Ear")
		ear.rotation.z = side * -0.22
		_ears.append(ear)
		if species == "rabbit":
			_sphere(_body_root, Vector3(side * head_size.x * 0.52, head_y + 0.33, -0.535), Vector3(0.07, 0.24, 0.025), light_fur, "InnerEar")
	if species in ["deer", "elk", "moose"]:
		for side in [-1.0, 1.0]:
			var antler := _part(_body_root, CylinderMesh.new(), Vector3(side * 0.19, head_y + 0.48, -0.48), Vector3(0.055, 0.55, 0.055), light_fur, "AntlerStem")
			antler.rotation.z = side * -0.24
			for branch in range(3 if species in ["elk", "moose"] else 2):
				var tine := _part(_body_root, CylinderMesh.new(), Vector3(side * (0.25 + branch * 0.10), head_y + 0.65 + branch * 0.12, -0.48), Vector3(0.035, 0.30, 0.035), light_fur, "AntlerTine")
				tine.rotation.z = side * -0.75
	if species in ["mountain_goat", "bison"]:
		for side in [-1.0, 1.0]:
			var horn := _part(_body_root, CylinderMesh.new(), Vector3(side * 0.24, head_y + 0.30, -0.48), Vector3(0.075, 0.42, 0.075), light_fur, "Horn")
			horn.rotation.z = side * 0.55
	if species == "bison":
		_sphere(_body_root, Vector3(0, leg_height + 0.82, 0.34), Vector3(1.05, 1.05, 0.82), fur, "ShoulderHump")
	if species == "lynx":
		for side in [-1.0, 1.0]:
			_sphere(_body_root, Vector3(side * 0.14, head_y + 0.40, -0.48), Vector3(0.07, 0.22, 0.07), dark_fur, "EarTuft")
			_sphere(_body_root, Vector3(side * 0.24, head_y - 0.16, -0.82), Vector3(0.13, 0.18, 0.10), light_fur, "WhiskerPad")
	if species in ["deer", "elk"]:
		for side in [-1.0, 1.0]:
			for spot in range(4):
				_sphere(_body_root, Vector3(side * (0.24 + float(spot % 2) * 0.10), leg_height + 0.67 + float(spot / 2) * 0.13, 0.43 + float(spot % 2) * 0.18), Vector3(0.045, 0.035, 0.045), light_fur, "CoatSpot")
	if species == "wolf":
		_sphere(_body_root, Vector3(0.0, leg_height + 0.76, 0.30), Vector3(0.78, 0.34, 0.76), dark_fur, "BackSaddle")
		_sphere(_body_root, Vector3(0.0, leg_height + 0.92, -0.35), Vector3(0.72, 0.48, 0.52), fur, "NeckRuff")
		for side in [-1.0, 1.0]:
			_sphere(_body_root, Vector3(side * 0.18, head_y - 0.24, -0.76), Vector3(0.11, 0.09, 0.10), light_fur, "CheekMark")
	if species == "bear":
		_sphere(_body_root, Vector3(0.0, leg_height + 0.73, -0.20), Vector3(0.66, 0.50, 0.38), light_fur, "ChestPatch")
		for side in [-1.0, 1.0]:
			for claw in range(3):
				var claw_mesh := CylinderMesh.new()
				claw_mesh.top_radius = 0.008
				claw_mesh.bottom_radius = 0.045
				var claw_part := _part(_body_root, claw_mesh, Vector3(side * (0.34 + float(claw) * 0.10), 0.07, -0.28), Vector3(0.7, 0.34, 0.7), nose, "Claw")
				claw_part.rotation.x = deg_to_rad(72.0)
		for side in [-1.0, 1.0]:
			_sphere(_body_root, Vector3(side * 0.27, head_y + 0.31, -0.48), Vector3(0.20, 0.20, 0.15), dark_fur, "RoundEar")
	if species == "fox":
		_sphere(_body_root, Vector3(0.0, head_y - 0.12, -0.83), Vector3(0.24, 0.16, 0.18), light_fur, "WhiteMuzzle")
	if species == "rabbit":
		_sphere(_body_root, Vector3(0.0, leg_height + 0.38, 0.48), Vector3(0.20, 0.20, 0.20), light_fur, "CottonTail")
	if species == "bison":
		_sphere(_body_root, Vector3(0.0, leg_height + 0.30, -0.48), Vector3(0.82, 0.72, 0.42), dark_fur, "Forelock")
	if species == "mountain_goat":
		for side in [-1.0, 1.0]:
			_sphere(_body_root, Vector3(side * 0.27, leg_height + 0.72, 0.18), Vector3(0.16, 0.24, 0.28), light_fur, "ShoulderFur")
	if species == "fox":
		_sphere(_body_root, Vector3(0, leg_height + 0.54, 0.92), Vector3(0.30, 0.34, 0.62), light_fur, "TailTip")
	if species == "boar":
		for bristle in range(7):
			var spine := _part(_body_root, CylinderMesh.new(), Vector3(0.0, leg_height + 0.80, -0.25 + float(bristle) * 0.16), Vector3(0.035, 0.24, 0.035), dark_fur, "BackBristle")
			spine.rotation.z = deg_to_rad(-12.0)
		for side in [-1.0, 1.0]:
			var tusk := _sphere(_body_root, Vector3(side * 0.22, head_y - 0.20, -0.91), Vector3(0.09, 0.20, 0.08), light_fur, "Tusk")
			tusk.rotation.z = side * 0.25
	var tail_length := 0.58 if species == "fox" else (0.22 if species == "rabbit" else 0.35)
	_tail_visual = _sphere(_body_root, Vector3(0, leg_height + 0.55, 0.72), Vector3(0.18, 0.18, tail_length), light_fur, "Tail")
	for side in [-1.0, 1.0]:
		for front in [-1.0, 1.0]:
			var leg := _part(_body_root, CapsuleMesh.new(), Vector3(side * body_size.x * 0.30, leg_height * 0.52, front * 0.34), Vector3(0.19, leg_height, 0.19), dark_fur if species == "boar" else fur, "Leg")
			_legs.append(leg)
			_sphere(_body_root, Vector3(side * body_size.x * 0.30, 0.08, front * 0.34 - 0.02), Vector3(0.20, 0.12, 0.25), dark_fur, "Hoof")
			_sphere(_body_root, Vector3(side * body_size.x * 0.30, 0.15, front * 0.34 - 0.13), Vector3(0.07, 0.055, 0.035), nose_highlight, "ToeDetail")
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = maxf(body_size.x * 0.42, 0.22)
	shape.height = maxf(body_size.y + leg_height, 0.8)
	collision.shape = shape
	collision.position.y = shape.height * 0.5
	add_child(collision)
	_build_skeletal_rig()
	_load_imported_animal()

func _load_imported_animal() -> void:
	var model: Node3D = IMPORTED_RIG_LIBRARY.instantiate_animal(species)
	if model == null:
		return
	var animation_player: AnimationPlayer = IMPORTED_RIG_LIBRARY.find_animation_player(model)
	if animation_player == null:
		model.queue_free()
		return
	for child in _body_root.get_children():
		if child is Node3D:
			child.visible = false
	var imported_root := Node3D.new()
	imported_root.name = "ImportedAnimalModel"
	_body_root.add_child(imported_root)
	var target_height := 1.25
	match species:
		"horse", "bull", "cow", "donkey":
			target_height = 1.45
		"alpaca", "husky", "shiba_inu":
			target_height = 0.95
		"bear", "moose", "bison":
			target_height = 1.65
		"rabbit":
			target_height = 0.48
		"fox", "wolf", "lynx":
			target_height = 0.82
		"mountain_goat":
			target_height = 1.0
	IMPORTED_RIG_LIBRARY.fit_model(model, target_height)
	imported_root.add_child(model)
	_imported_animal_animation_player = animation_player
	_update_imported_animal_animation("idle")

func _update_imported_animal_animation(state: String) -> void:
	if not is_instance_valid(_imported_animal_animation_player):
		return
	if state == _imported_animal_animation_mode:
		return
	var clip: String = IMPORTED_RIG_LIBRARY.choose_clip(_imported_animal_animation_player, state)
	if clip.is_empty():
		return
	_imported_animal_animation_mode = state
	_imported_animal_animation_state = clip
	_imported_animal_animation_player.play(clip, 0.28, 1.0 if state != "run" else 1.12)
	if state != "idle":
		_imported_idle_variant_timer = randf_range(7.0, 13.0)

func _play_imported_idle_variation(delta: float) -> void:
	if not is_instance_valid(_imported_animal_animation_player):
		return
	_imported_idle_variant_timer -= delta
	if _imported_idle_variant_timer > 0.0:
		return
	_imported_idle_variant_timer = randf_range(8.0, 15.0)
	if _imported_idle_variants.is_empty():
		for animation_name in _imported_animal_animation_player.get_animation_list():
			var normalized := str(animation_name).to_lower().replace(" ", "_")
			if normalized.contains("idle_2") or normalized.contains("idle_headlow"):
				_imported_idle_variants.append(str(animation_name))
	if _imported_idle_variants.is_empty():
		return
	var current_clip := _imported_animal_animation_state.to_lower()
	var choices: Array[String] = []
	for variant in _imported_idle_variants:
		if variant.to_lower() != current_clip:
			choices.append(variant)
	if choices.is_empty():
		return
	var selected := choices[randi_range(0, choices.size() - 1)]
	_imported_animal_animation_state = selected
	_imported_animal_animation_player.play(selected, 0.35)
	if state != "idle":
		_imported_idle_variant_timer = randf_range(7.0, 13.0)

func _play_imported_idle_variation(delta: float) -> void:
	if not is_instance_valid(_imported_animal_animation_player):
		return
	_imported_idle_variant_timer -= delta
	if _imported_idle_variant_timer > 0.0:
		return
	_imported_idle_variant_timer = randf_range(8.0, 15.0)
	if _imported_idle_variants.is_empty():
		for animation_name in _imported_animal_animation_player.get_animation_list():
			var normalized := str(animation_name).to_lower().replace(" ", "_")
			if normalized.contains("idle_2") or normalized.contains("idle_headlow"):
				_imported_idle_variants.append(str(animation_name))
	if _imported_idle_variants.is_empty():
		return
	var current_clip := _imported_animal_animation_state.to_lower()
	var choices: Array[String] = []
	for variant in _imported_idle_variants:
		if variant.to_lower() != current_clip:
			choices.append(variant)
	if choices.is_empty():
		return
	var selected := choices[randi_range(0, choices.size() - 1)]
	_imported_animal_animation_state = selected
	_imported_animal_animation_player.play(selected, 0.35)

func _build_skeletal_rig() -> void:
	_skeleton = Skeleton3D.new()
	_skeleton.name = "WildlifeSkeleton"
	_body_root.add_child(_skeleton)
	var root_bone := _skeleton.add_bone("AnimalRoot")
	_skeleton.set_bone_rest(root_bone, Transform3D.IDENTITY)
	for index in range(_legs.size()):
		_leg_bone_indices.append(_attach_mesh_to_bone("Leg_%d" % index, _legs[index], root_bone))
	if is_instance_valid(_head_visual):
		_head_bone_index = _attach_mesh_to_bone("Head", _head_visual, root_bone)
	for index in range(_ears.size()):
		_ear_bone_indices.append(_attach_mesh_to_bone("Ear_%d" % index, _ears[index], root_bone))
	if is_instance_valid(_tail_visual):
		_tail_bone_index = _attach_mesh_to_bone("Tail", _tail_visual, root_bone)

func _attach_mesh_to_bone(bone_name: String, mesh_part: Node3D, parent_bone: int) -> int:
	var rest_origin := mesh_part.position
	var bone_index := _skeleton.add_bone(bone_name)
	_skeleton.set_bone_parent(bone_index, parent_bone)
	_skeleton.set_bone_rest(bone_index, Transform3D(Basis.IDENTITY, rest_origin))
	var attachment := BoneAttachment3D.new()
	attachment.name = bone_name + "Attachment"
	attachment.bone_name = _skeleton.get_bone_name(bone_index)
	_skeleton.add_child(attachment)
	mesh_part.reparent(attachment, true)
	return bone_index

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if is_instance_valid(player):
		var player_distance_for_lod := global_position.distance_to(player.global_position)
		if player_distance_for_lod > 86.0:
			_body_root.visible = false
			velocity = Vector3.ZERO
			return
		_body_root.visible = true
		if player_distance_for_lod > 48.0:
			_lod_timer -= delta
			if _lod_timer > 0.0:
				move_and_slide()
				return
			_lod_timer = 0.14
		else:
			_lod_timer = 0.0
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_attack_animation_timer = maxf(0.0, _attack_animation_timer - delta)
	_alarm_cooldown = maxf(0.0, _alarm_cooldown - delta)
	_water_need_timer -= delta
	_drinking_timer = maxf(0.0, _drinking_timer - delta)
	if _water_need_timer <= 0.0 and not _needs_water:
		_needs_water = true
		_is_drinking = false
		var shore_angle := randf_range(0.0, TAU)
		_water_target = Vector3(-42.0 + cos(shore_angle) * randf_range(12.0, 15.0), global_position.y, 28.0 + sin(shore_angle) * randf_range(12.0, 15.0))
	_sense_timer -= delta
	_alert_timer = maxf(0.0, _alert_timer - delta)
	_wildlife_call_timer -= delta
	if _wildlife_call_timer <= 0.0:
		_wildlife_call_timer = randf_range(22.0, 38.0)
		if is_instance_valid(player) and global_position.distance_to(player.global_position) < 34.0 and randf() < 0.42:
			var audio_nodes := get_tree().get_nodes_in_group("frontier_audio")
			if not audio_nodes.is_empty() and audio_nodes[0].has_method("play_wildlife_call"):
				audio_nodes[0].call("play_wildlife_call", global_position, species)
	_idle_action_timer -= delta
	_idle_glance_timer -= delta
	_tail_flick_timer = maxf(0.0, _tail_flick_timer - delta)
	think_timer -= delta
	if is_instance_valid(player):
		var distance := global_position.distance_to(player.global_position)
		var sight_range := 15.0 if species in ["wolf", "fox", "lynx"] else 11.5
		if hostile and distance < sight_range:
			behaviour = Behaviour.CHASE
		elif not hostile and distance < (13.0 if species in ["rabbit", "deer"] else 10.5):
			if behaviour != Behaviour.FLEE:
				_broadcast_alarm()
			behaviour = Behaviour.FLEE
		elif not hostile and distance < 19.0:
			_alert_timer = maxf(_alert_timer, 1.5)
		elif distance > 23.0 and behaviour != Behaviour.WANDER:
			behaviour = Behaviour.WANDER
	if behaviour != Behaviour.WANDER:
		_is_drinking = false
	if _sense_timer <= 0.0:
		_sense_timer = 1.2
		_scan_for_predators()
		_herd_direction = _calculate_herd_steering()
	if think_timer <= 0.0:
		think_timer = randf_range(2.0, 4.0)
		if _needs_water and behaviour == Behaviour.WANDER:
			destination = _water_target
		elif behaviour == Behaviour.WANDER:
			_pick_destination()
		elif behaviour == Behaviour.FLEE and is_instance_valid(player):
			destination = global_position + (global_position - player.global_position).normalized() * 12.0
	if _needs_water and behaviour == Behaviour.WANDER and global_position.distance_to(_water_target) < 2.0:
		if not _is_drinking:
			_is_drinking = true
			_drinking_timer = 5.0
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 3.0)
		if _drinking_timer <= 0.05:
			_needs_water = false
			_is_drinking = false
			_water_need_timer = randf_range(38.0, 68.0)
			_pick_destination()
	var direction := Vector3.ZERO
	if _is_drinking:
		direction = Vector3.ZERO
	elif behaviour == Behaviour.CHASE and is_instance_valid(player):
		direction = (player.global_position - global_position).normalized()
	elif behaviour == Behaviour.FLEE and is_instance_valid(player):
		direction = (global_position - player.global_position).normalized()
	elif global_position.distance_to(destination) > 1.2:
		direction = (destination - global_position).normalized()
	if behaviour == Behaviour.WANDER and _herd_direction.length() > 0.05 and not _needs_water:
		direction = (direction + _herd_direction * 0.48).normalized()
	if direction.length() > 0.05:
		var hour := fposmod(float(GameState.world_time), 24.0)
		var night_speed := 1.0
		if species in ["wolf", "fox", "lynx", "rabbit", "bear"]:
			night_speed = 1.16 if hour < 6.0 or hour > 19.0 else 0.94
		elif species in ["deer", "elk", "moose", "mountain_goat"]:
			var dawn_activity := 1.0 - smoothstep(5.0, 9.0, hour)
			var dusk_activity := smoothstep(16.0, 20.0, hour)
			night_speed = 0.92 + maxf(dawn_activity, dusk_activity) * 0.24
		elif species in ["cow", "horse", "donkey", "alpaca", "bison"]:
			night_speed = 0.86 if hour < 5.0 or hour > 21.0 else 1.0
		var behaviour_speed := 1.45 if behaviour != Behaviour.WANDER else 1.0
		velocity.x = direction.x * move_speed * behaviour_speed * night_speed
		velocity.z = direction.z * move_speed * behaviour_speed * night_speed
		_grazing = false
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 5.0)
		_leg_phase += delta * move_speed * (5.0 if behaviour != Behaviour.WANDER else 3.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 2.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 2.0)
	for i in range(_leg_bone_indices.size()):
		var gait_offset := PI if i % 2 == 0 else 0.0
		var gait_amount := 0.38 if behaviour != Behaviour.WANDER else 0.28
		var target_leg_angle := sin(_leg_phase + gait_offset) * gait_amount if direction.length() > 0.05 else 0.0
		var bone_index := _leg_bone_indices[i]
		var current_pose := _skeleton.get_bone_pose_rotation(bone_index)
		var target_pose := Quaternion(Vector3.RIGHT, target_leg_angle)
		_skeleton.set_bone_pose_rotation(bone_index, current_pose.slerp(target_pose, clampf(delta * 9.0, 0.0, 1.0)))
	var moving := direction.length() > 0.05
	_update_imported_animal_animation("run" if moving and behaviour != Behaviour.WANDER else ("walk" if moving else ("eat" if _grazing or _is_drinking else "idle")))
	if not moving and not _grazing and not _is_drinking and behaviour == Behaviour.WANDER:
		_play_imported_idle_variation(delta)
	if not moving and not _grazing and not _is_drinking and behaviour == Behaviour.WANDER:
		_play_imported_idle_variation(delta)
	if not moving and behaviour == Behaviour.WANDER and _idle_glance_timer <= 0.0:
		_idle_glance_timer = randf_range(2.8, 6.5)
		_idle_glance_direction = randf_range(-0.42, 0.42)
		if randf() < 0.24:
			_tail_flick_timer = randf_range(0.18, 0.42)
	if not moving and behaviour == Behaviour.WANDER and _idle_action_timer <= 0.0:
		_idle_action_timer = randf_range(3.0, 8.0)
		var hour := fposmod(float(GameState.world_time), 24.0)
		var grazing_chance := 0.52
		if species in ["cow", "horse", "donkey", "alpaca", "bison"]:
			grazing_chance = 0.78 if hour >= 5.0 and hour <= 20.0 else 0.30
		elif species in ["deer", "elk", "moose", "mountain_goat"]:
			grazing_chance = 0.76 if (hour < 9.0 or hour > 16.0) else 0.38
		elif species == "rabbit":
			grazing_chance = 0.66 if hour < 7.0 or hour > 18.0 else 0.42
		_grazing = randf() < grazing_chance and species not in ["wolf", "fox", "lynx", "bear"]
	var gait_bob := absf(sin(_leg_phase * 2.0)) * (0.075 if species == "rabbit" else 0.035) if moving else 0.0
	_body_bob = lerpf(_body_bob, gait_bob + sin(Time.get_ticks_msec() * 0.0018) * 0.012, delta * 7.0)
	_body_root.position.y = _body_bob
	_body_root.rotation.z = lerpf(_body_root.rotation.z, sin(_leg_phase) * 0.025 if moving else 0.0, delta * 5.0)	
	var attack_pose := sin((1.0 - _attack_animation_timer / 0.36) * PI) if _attack_animation_timer > 0.0 else 0.0
	_body_root.rotation.x = lerpf(_body_root.rotation.x, -0.16 * attack_pose, delta * 12.0)
	if _head_bone_index >= 0:
		var head_pitch := 0.58 if _is_drinking else (0.32 if _grazing else (0.12 if _alert_timer > 0.0 else 0.0))
		var glance_weight := 1.0 - clampf(_idle_glance_timer / 1.0, 0.0, 1.0)
		var head_yaw := sin(Time.get_ticks_msec() * 0.0012 + global_position.x) * 0.035 + _idle_glance_direction * glance_weight
		var head_target := Quaternion(Vector3.UP, head_yaw) * Quaternion(Vector3.RIGHT, head_pitch)
		var head_current := _skeleton.get_bone_pose_rotation(_head_bone_index)
		_skeleton.set_bone_pose_rotation(_head_bone_index, head_current.slerp(head_target, clampf(delta * 2.5, 0.0, 1.0)))
	for ear_index in range(_ear_bone_indices.size()):
		var ear_target := sin(Time.get_ticks_msec() * 0.0021 + float(ear_index) * 2.4) * 0.045
		var ear_bone := _ear_bone_indices[ear_index]
		var ear_current := _skeleton.get_bone_pose_rotation(ear_bone)
		_skeleton.set_bone_pose_rotation(ear_bone, ear_current.slerp(Quaternion(Vector3.RIGHT, ear_target), clampf(delta * 3.0, 0.0, 1.0)))
	if _tail_bone_index >= 0:
		var tail_flick := sin((1.0 - _tail_flick_timer / 0.30) * PI) * 0.32 if _tail_flick_timer > 0.0 else 0.0
		var tail_pitch := sin(Time.get_ticks_msec() * 0.004 + global_position.x) * 0.13 + tail_flick
		var tail_yaw := sin(Time.get_ticks_msec() * 0.003 + global_position.z) * 0.12
		var tail_target := Quaternion(Vector3.RIGHT, tail_pitch) * Quaternion(Vector3.UP, tail_yaw)
		var tail_current := _skeleton.get_bone_pose_rotation(_tail_bone_index)
		_skeleton.set_bone_pose_rotation(_tail_bone_index, tail_current.slerp(tail_target, clampf(delta * 5.0, 0.0, 1.0)))
	move_and_slide()
	if hostile and is_instance_valid(player) and global_position.distance_to(player.global_position) < 1.65 and _attack_cooldown <= 0.0:
		_attack_cooldown = 1.35
		_attack_animation_timer = 0.36
		if player.has_method("receive_damage"):
			player.receive_damage(5.0 if species != "bear" else 8.0)

func _broadcast_alarm() -> void:
	if _alarm_cooldown > 0.0:
		return
	_alarm_cooldown = 5.0
	for animal in get_tree().get_nodes_in_group("wildlife"):
		if animal == self or not is_instance_valid(animal) or not animal is Node3D:
			continue
		if animal.get("hostile") == true:
			continue
		if global_position.distance_to(animal.global_position) <= 13.0 and animal.has_method("receive_alarm"):
			animal.call("receive_alarm", global_position)

func receive_alarm(source_position: Vector3) -> void:
	if hostile or global_position.distance_to(source_position) > 18.0:
		return
	behaviour = Behaviour.FLEE
	_alert_timer = 3.0
	destination = global_position + (global_position - source_position).normalized() * randf_range(9.0, 15.0)
	think_timer = randf_range(0.7, 1.4)

func _scan_for_predators() -> void:
	if hostile:
		return
	for animal in get_tree().get_nodes_in_group("wildlife"):
		if animal == self or not is_instance_valid(animal) or not animal is Node3D:
			continue
		if animal.get("hostile") != true:
			continue
		if global_position.distance_to(animal.global_position) < 9.0:
			receive_alarm(animal.global_position)
			return

func _calculate_herd_steering() -> Vector3:
	if species not in ["deer", "elk", "moose", "mountain_goat", "bison"]:
		return Vector3.ZERO
	var center := Vector3.ZERO
	var separation := Vector3.ZERO
	var neighbours := 0
	for animal in get_tree().get_nodes_in_group("wildlife"):
		if animal == self or not is_instance_valid(animal) or not animal is Node3D:
			continue
		if animal.get("species") != species or animal.get("behaviour") == Behaviour.FLEE:
			continue
		var offset: Vector3 = global_position - animal.global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance > 12.0:
			continue
		center += animal.global_position
		neighbours += 1
		if distance > 0.01 and distance < 3.4:
			separation += offset.normalized() * (3.4 - distance) / 3.4
	if neighbours == 0:
		return Vector3.ZERO
	center /= float(neighbours)
	var cohesion := center - global_position
	cohesion.y = 0.0
	if cohesion.length() > 0.01:
		cohesion = cohesion.normalized()
	return (cohesion * 0.62 + separation * 1.35).normalized()

func _pick_destination() -> void:
	var herd_species := species in ["deer", "elk", "moose", "mountain_goat", "bison"]
	if herd_species:
		var herd_center := Vector3.ZERO
		var herd_count := 0
		for animal in get_tree().get_nodes_in_group("wildlife"):
			if animal == self or not is_instance_valid(animal) or not animal is Node3D:
				continue
			if animal.get("species") == species and global_position.distance_to(animal.global_position) < 15.0:
				herd_center += animal.global_position
				herd_count += 1
		if herd_count > 0:
			herd_center /= float(herd_count)
			destination = herd_center + Vector3(randf_range(-7.0, 7.0), 0.0, randf_range(-7.0, 7.0))
			return
	destination = global_position + Vector3(randf_range(-9.0, 9.0), 0.0, randf_range(-9.0, 9.0))

func receive_damage(amount: float) -> void:
	health -= amount
	if health <= 0.0:
		if is_instance_valid(get_node_or_null("/root/GameState")):
			GameState.add_item("hide" if species in ["bear", "wolf", "boar"] else "meat")
		queue_free()
