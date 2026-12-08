extends StaticBody3D
class_name FrontierNPC
var player: Node3D
var nearby := false
var _label: Label3D

func _ready() -> void:
	add_to_group("interactable")
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.34
	capsule.height = 1.7
	body.mesh = capsule
	body.position.y = 0.85
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.48, 0.27)
	body.material_override = mat
	add_child(body)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.7
	collision.shape = shape
	collision.position.y = 0.85
	add_child(collision)
	_label = Label3D.new()
	_label.text = "FRONTIER GUIDE\nTap INTERACT"
	_label.position.y = 2.15
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 32
	add_child(_label)

func get_interaction_prompt() -> String:
	return "TALK  •  GUIDE"

func interact() -> void:
	if not is_instance_valid(player):
		return
	if GameState.quest_stage == 0:
		GameState.quest_stage = 1
		GameState.add_item("wood", 2)
		GameState.notification.emit("Quest 1: Gather 4 wood and 3 stone. Return to the guide.")
	elif GameState.quest_stage == 1:
		if int(GameState.inventory.get("wood", 0)) >= 4 and int(GameState.inventory.get("stone", 0)) >= 3:
			GameState.quest_stage = 2
			GameState.add_item("herb", 2)
			GameState.notification.emit("Quest 1 complete! Quest 2: Craft and place a campfire.")
			GameState.unlock_achievement("valley_gatherer")
		else:
			GameState.notification.emit("Guide: You still need 4 wood and 3 stone.")
	elif GameState.quest_stage == 2:
		if bool(GameState.achievements.get("first_campfire", false)):
			GameState.quest_stage = 3
			GameState.add_item("water", 2)
			GameState.add_item("berries", 3)
			GameState.unlock_achievement("frontier_friend")
			GameState.notification.emit("Quest 2 complete! Quest 3: Discover the lake and cave, then return to me.")
		else:
			GameState.notification.emit("Guide: Craft a campfire with 4 wood and 3 stone, place it, then return.")
	elif GameState.quest_stage == 3:
		if bool(GameState.discovered_locations.get("lake", false)) and bool(GameState.discovered_locations.get("cave", false)):
			GameState.quest_stage = 4
			GameState.add_item("herb", 3)
			GameState.add_item("water", 3)
			GameState.unlock_achievement("trailblazer")
			GameState.notification.emit("Exploration quest complete! The whole valley is open to you.")
		else:
			GameState.notification.emit("Guide: Explore the lake to the west and the cave beyond the eastern ridge, then return.")
	else:
		GameState.notification.emit("Guide: You have mapped the valley. Keep exploring and make it your home.")
