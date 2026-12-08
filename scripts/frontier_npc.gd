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

func interact() -> void:
	if not is_instance_valid(player):
		return
	if GameState.quest_stage == 0:
		GameState.quest_stage = 1
		GameState.add_item("wood", 2)
		GameState.notification.emit("Quest: Gather 4 wood and 3 stone. Find the guide again.")
	elif GameState.quest_stage == 1:
		if int(GameState.inventory.get("wood", 0)) >= 4 and int(GameState.inventory.get("stone", 0)) >= 3:
			GameState.quest_stage = 2
			GameState.add_item("herb", 2)
			GameState.notification.emit("Quest complete! The guide gave you healing herbs.")
		else:
			GameState.notification.emit("Guide: Gather 4 wood and 3 stone first.")
	else:
		GameState.notification.emit("Guide: Explore the valley. There are supplies near the lake.")
