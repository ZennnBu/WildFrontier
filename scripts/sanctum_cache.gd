extends StaticBody3D
class_name SanctumCache

func _ready() -> void:
	add_to_group("interactable")

func get_interaction_prompt() -> String:
	return "OPEN ANCIENT CACHE"

func interact() -> void:
	var controller := get_parent() as SunkenSanctumController
	if is_instance_valid(controller):
		controller.claim_treasure()
