extends SceneTree

const RIG_LIBRARY = preload("res://scripts/imported_rig_library.gd")

func _initialize() -> void:
	call_deferred("_run_validation")

func _run_validation() -> void:
	var character: Node3D = RIG_LIBRARY.instantiate_character()
	if character == null:
		push_error("Imported explorer model could not be instantiated.")
		quit(1)
		return
	var character_player: AnimationPlayer = RIG_LIBRARY.find_animation_player(character)
	if character_player == null or character_player.get_animation_list().size() < 5:
		push_error("Explorer locomotion clips were not generated.")
		character.free()
		quit(1)
		return
	for species in ["deer", "fox", "wolf", "elk"]:
		var animal: Node3D = RIG_LIBRARY.instantiate_animal(species)
		if animal == null:
			push_error("Imported animal model missing: " + species)
			character.free()
			quit(1)
			return
		var animal_player: AnimationPlayer = RIG_LIBRARY.find_animation_player(animal)
		if animal_player == null or animal_player.get_animation_list().is_empty():
			push_error("Animal idle/locomotion clips missing: " + species)
			animal.free()
			character.free()
			quit(1)
			return
		animal.free()
	character.free()
	print("Imported rig validation passed: explorer plus four animated animal models.")
	quit(0)
