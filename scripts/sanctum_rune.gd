extends StaticBody3D
class_name SanctumRune

@export_range(0, 2) var rune_index := 0

func _ready() -> void:
	add_to_group("interactable")

func get_interaction_prompt() -> String:
	return "ALIGN SANCTUM RUNE %d" % (rune_index + 1)

func interact() -> void:
	var controller := get_parent() as SunkenSanctumController
	if is_instance_valid(controller):
		controller.activate_rune(rune_index)
