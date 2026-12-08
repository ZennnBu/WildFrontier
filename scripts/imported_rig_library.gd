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
	var entry = _manifest.get("character", {})
	return _instantiate_entry(entry)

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

static func choose_clip(player: AnimationPlayer, state: String) -> String:
	if player == null:
		return ""
	var aliases := {
		"idle": ["idle", "stand", "breath"],
		"walk": ["walk", "locomotion"],
		"run": ["run", "jog", "sprint"],
		"jump": ["jump", "hop"],
		"swim": ["swim"],
		"fall": ["fall"],
		"land": ["land"],
		"sit": ["sit"],
		"crouch": ["crouch", "crawl"]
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
	var local_transform := node.transform if node is Node3D else Transform3D.IDENTITY
	var combined := parent_transform * local_transform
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
