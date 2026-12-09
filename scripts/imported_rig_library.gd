extends RefCounted
class_name ImportedRigLibrary

static var _loaded := false
static var _manifest: Dictionary = {}

static func _load_manifest() -> void:
	if _loaded:
		return
	_loaded = true
	var path := "res://assets/imported_models/manifest.json"
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_manifest = parsed

static func instantiate_character() -> Node3D:
	_load_manifest()
	var model := _instantiate_entry(_manifest.get("character", {}))
	if model != null and find_animation_player(model) == null:
		create_humanoid_locomotion_player(model)
	return model

static func instantiate_animal(species: String) -> Node3D:
	_load_manifest()
	var animals = _manifest.get("animals", {})
	if typeof(animals) != TYPE_DICTIONARY:
		return null
	return _instantiate_entry(animals.get(species, {}))

static func _instantiate_entry(entry) -> Node3D:
	if typeof(entry) != TYPE_DICTIONARY:
		return null
	var path := str(entry.get("scene", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var packed = ResourceLoader.load(path)
	if not packed is PackedScene:
		return null
	var instance = packed.instantiate()
	if instance is Node3D:
		return instance
	var wrapper := Node3D.new()
	wrapper.add_child(instance)
	return wrapper

static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null

static func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for child in root.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

static func create_humanoid_locomotion_player(root: Node3D) -> AnimationPlayer:
	var skeleton := _find_skeleton(root)
	if skeleton == null:
		return null
	var player := AnimationPlayer.new()
	player.name = "WildFrontierLocomotion"
	player.root_node = NodePath("..")
	root.add_child(player)
	var library := AnimationLibrary.new()
	var states := ["idle", "walk", "run", "strafe_left", "strafe_right", "strafe_back", "crouch", "crouch_walk", "jump", "swim", "fall", "attack", "dodge", "equip", "use", "interact", "land", "hurt"]
	for state in states:
		var animation := Animation.new()
		animation.resource_name = state
		var durations := {"attack": 0.62, "equip": 0.58, "use": 0.52, "interact": 0.68, "land": 0.42, "jump": 0.72, "hurt": 0.48}
		animation.length = float(durations.get(state, 1.0))
		animation.loop_mode = Animation.LOOP_LINEAR if state in ["idle", "walk", "run", "crouch", "crouch_walk", "swim", "fall"] else Animation.LOOP_NONE
		for bone_index in range(skeleton.get_bone_count()):
			var bone_name := skeleton.get_bone_name(bone_index)
			var role := _humanoid_bone_role(bone_name)
			if role.is_empty():
				continue
			var track := animation.add_track(Animation.TYPE_ROTATION_3D)
			var skeleton_path := str(root.get_path_to(skeleton))
			animation.track_set_path(track, NodePath(skeleton_path + ":" + bone_name))
			animation.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
			var amplitude := _humanoid_pose_angle(state, role)
			for key_index in range(5):
				var phase := float(key_index) / 4.0
				var angle := 0.0
				if state in ["walk", "run", "strafe_left", "strafe_right", "strafe_back", "crouch_walk", "swim"]:
					angle = amplitude * sin(phase * TAU + (PI if role.begins_with("right") else 0.0))
				elif state == "crouch":
					angle = amplitude
				elif state == "dodge":
					angle = amplitude * (0.25 if key_index == 0 or key_index == 4 else 1.0)
				elif state == "jump":
					angle = amplitude * (0.35 if key_index == 0 or key_index == 4 else 1.0)
				elif state == "idle":
					angle = amplitude * sin(phase * TAU)
				elif state == "fall":
					angle = amplitude
				else:
					var action_curve := [0.0, 0.72, 1.0, 0.62, 0.0]
					var action_weight: float = action_curve[key_index]
					angle = amplitude * action_weight
				# Insert every key for every state; keeping this outside the final
				# branch ensures idle and locomotion clips are fully authored too.
				animation.track_insert_key(track, phase * animation.length, Quaternion(_humanoid_pose_axis(role), angle))
		library.add_animation(state, animation)
	player.add_animation_library("", library)
	return player

static func _humanoid_pose_axis(role: String) -> Vector3:
	if role == "torso" or role == "head":
		return Vector3.UP
	return Vector3.RIGHT

static func _humanoid_bone_role(bone_name: String) -> String:
	var name := bone_name.to_lower()
	if "spine" in name or "chest" in name or "hips" in name or "pelvis" in name:
		return "torso"
	if "head" in name or "neck" in name:
		return "head"
	var side := ""
	if "left" in name or name.ends_with("_l") or ".l" in name:
		side = "left"
	elif "right" in name or name.ends_with("_r") or ".r" in name:
		side = "right"
	else:
		return ""
	if "arm" in name or "hand" in name or "shoulder" in name:
		return side + "_arm"
	if "leg" in name or "thigh" in name or "calf" in name or "foot" in name:
		return side + "_leg"
	return ""

static func _humanoid_pose_angle(state: String, role: String) -> float:
	if role == "torso":
		match state:
			"strafe_left", "strafe_right": return 0.10
			"strafe_back": return 0.16
			"dodge": return -0.32
			"walk": return 0.045
			"crouch": return -0.24
			"crouch_walk": return -0.22
			"run": return 0.09
			"jump": return -0.08
			"swim": return 0.12
			"attack": return -0.20
			"interact": return 0.09
			"land": return 0.18
			"fall": return -0.04
			"hurt": return 0.24
			_: return 0.015
	if role == "head":
		return 0.018 if state == "idle" else 0.035
	var arm := role.ends_with("_arm")
	match state:
		"strafe_left", "strafe_right": return 0.34 if arm else 0.42
		"strafe_back": return 0.22 if arm else 0.30
		"dodge": return -0.72 if arm else 0.48
		"walk": return 0.52 if arm else 0.58
		"crouch": return -0.18 if arm else 0.62
		"crouch_walk": return -0.22 if arm else 0.48
		"run": return 0.82 if arm else 0.92
		"jump": return -0.72 if arm else 0.38
		"swim": return 0.95 if arm else 0.42
		"attack":
			if role == "right_arm": return -1.28
			if role == "left_arm": return 0.22
			return -0.12
		"equip": return -0.62 if arm else -0.06
		"use": return -0.78 if role == "right_arm" else (0.12 if role == "left_arm" else -0.04)
		"interact": return -0.72 if role == "right_arm" else (0.08 if role == "torso" else 0.0)
		"land": return -0.24 if role.ends_with("_leg") else 0.10
		"fall": return -0.82 if arm else 0.35
		"hurt": return 0.48 if arm else -0.16
		"idle": return 0.025
	return 0.0

static func choose_clip(player: AnimationPlayer, state: String) -> String:
	if player == null:
		return ""
	var aliases := {
		"idle": ["idle", "stand", "breath"],
		"walk": ["walk", "locomotion"],
		"strafe_left": ["strafe_left", "left_strafe"],
		"strafe_right": ["strafe_right", "right_strafe"],
		"strafe_back": ["strafe_back", "backpedal"],
		"dodge": ["dodge", "roll", "evade"],
		"crouch": ["crouch", "sneak_idle", "crawl"],
		"crouch_walk": ["crouch_walk", "sneak_walk"],
		"run": ["run", "gallop", "jog", "sprint"],
		"jump": ["jump", "hop"],
		"swim": ["swim"],
		"fall": ["fall", "jump", "land"],
		"land": ["land"],
		"attack": ["attack", "hit", "strike", "punch"],
		"equip": ["equip", "draw", "ready"],
		"use": ["use", "drink", "consume"],
		"interact": ["interact", "gather", "pick"],
		"hurt": ["hurt", "hit_react", "damage", "stagger"],
		"sit": ["sit"]
	}
	var terms: Array = aliases.get(state, [state])
	var names := player.get_animation_list()
	for term in terms:
		for animation_name in names:
			var normalized := str(animation_name).to_lower().replace(" ", "_")
			if normalized.contains(str(term)):
				return str(animation_name)
	return ""

static func fit_model(root: Node3D, target_height: float) -> void:
	var bounds := {"found": false, "box": AABB()}
	_measure_node(root, Transform3D.IDENTITY, bounds)
	if not bool(bounds["found"]):
		return
	var box: AABB = bounds["box"]
	var height := maxf(box.size.y, 0.001)
	var factor := target_height / height
	root.scale = Vector3.ONE * factor
	root.position.y = -box.position.y * factor

static func _measure_node(node: Node, parent_transform: Transform3D, result: Dictionary) -> void:
	var local_transform: Transform3D = node.transform if node is Node3D else Transform3D.IDENTITY
	var combined: Transform3D = parent_transform * local_transform
	if node is MeshInstance3D and node.mesh != null:
		var current_box: AABB = node.mesh.get_aabb() * combined
		if not bool(result["found"]):
			result["box"] = current_box
			result["found"] = true
		else:
			var previous: AABB = result["box"]
			result["box"] = previous.merge(current_box)
	for child in node.get_children():
		_measure_node(child, combined, result)
