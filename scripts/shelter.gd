extends Node3D
class_name FrontierShelter

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("player_structure")
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(3.4, 0.18, 3.0)
	floor_mesh.mesh = floor_box
	floor_mesh.position.y = 0.12
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.34, 0.22, 0.13)
	floor_mesh.material_override = wood
	add_child(floor_mesh)
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.20, 0.28, 0.30)
	var left_roof := MeshInstance3D.new()
	var roof_piece := BoxMesh.new()
	roof_piece.size = Vector3(3.5, 0.16, 2.3)
	left_roof.mesh = roof_piece
	left_roof.position = Vector3(-0.78, 1.25, 0.0)
	left_roof.rotation.z = deg_to_rad(-34.0)
	left_roof.material_override = roof_material
	add_child(left_roof)
	var right_roof := MeshInstance3D.new()
	right_roof.mesh = roof_piece
	right_roof.position = Vector3(0.78, 1.25, 0.0)
	right_roof.rotation.z = deg_to_rad(34.0)
	right_roof.material_override = roof_material
	add_child(right_roof)
	var back_wall := MeshInstance3D.new()
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(0.16, 1.5, 2.8)
	back_wall.mesh = wall_mesh
	back_wall.position = Vector3(0.0, 0.78, -1.35)
	back_wall.material_override = wood
	add_child(back_wall)
	var label := Label3D.new()
	label.text = "FIELD SHELTER\nINTERACT TO REST"
	label.position.y = 2.5
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 24
	add_child(label)

func get_interaction_prompt() -> String:
	return "REST  •  SHELTER"

func interact() -> void:
	GameState.health = minf(100.0, GameState.health + 8.0)
	GameState.stamina = 100.0
	GameState.stats_changed.emit()
	GameState.notification.emit("You rested in your field shelter.")
