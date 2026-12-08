extends SceneTree

const RIG_LIBRARY = preload("res://scripts/imported_rig_library.gd")
const MANIFEST_PATH := "res://assets/imported_models/manifest.json"

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	var manifest_file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if manifest_file == null:
		_fail("Imported model manifest is missing.")
		return
	var manifest = JSON.parse_string(manifest_file.get_as_text())
	if typeof(manifest) != TYPE_DICTIONARY:
		_fail("Imported model manifest is not valid JSON.")
		return

	var character: Node3D = RIG_LIBRARY.instantiate_character()
	if character == null:
		_fail("Imported explorer model could not be instantiated.")
		return
	var character_player: AnimationPlayer = RIG_LIBRARY.find_animation_player(character)
	if character_player == null or _find_skeleton(character) == null:
		character.free()
		_fail("Imported explorer is missing its rig or AnimationPlayer.")
		return
	for state in ["idle", "walk", "run", "jump", "swim"]:
		var clip := RIG_LIBRARY.choose_clip(character_player, state)
		if clip.is_empty() or not character_player.has_animation(clip):
			character.free()
			_fail("Explorer locomotion clip is missing: " + state)
			return
	character.free()

	var animals = manifest.get("animals", {})
	if typeof(animals) != TYPE_DICTIONARY or animals.is_empty():
		_fail("Animal manifest is empty or invalid.")
		return

	var validated := 0
	for species_variant in animals.keys():
		var species := str(species_variant)
		var animal: Node3D = RIG_LIBRARY.instantiate_animal(species)
		if animal == null:
			_fail("Imported animal model could not be instantiated: " + species)
			return
		var animation_player: AnimationPlayer = RIG_LIBRARY.find_animation_player(animal)
		if animation_player == null or _find_skeleton(animal) == null:
			animal.free()
			_fail("Imported animal is missing its rig or AnimationPlayer: " + species)
			return
		for state in ["idle", "walk", "run"]:
			var clip := RIG_LIBRARY.choose_clip(animation_player, state)
			if clip.is_empty() or not animation_player.has_animation(clip):
				animal.free()
				_fail("Animal locomotion clip is missing: " + species + " / " + state)
				return
		animal.free()
		validated += 1

	print("Imported rig validation passed: explorer plus %d manifest animals." % validated)
	quit(0)

func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root
	for child in root.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
