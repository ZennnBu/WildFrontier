extends StaticBody3D
class_name SanctumEchoStone

@export var stone_index := 0
@export var stone_title := "MOON"

func _ready() -> void:
	add_to_group("interactable")

func get_interaction_prompt() -> String:
	return "TOUCH " + stone_title

func interact() -> void:
	var controller := get_parent()
	if controller != null and controller.has_method("activate_echo_stone"):
		controller.call("activate_echo_stone", stone_index)
