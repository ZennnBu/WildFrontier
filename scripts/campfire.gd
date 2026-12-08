extends Node3D
class_name FrontierCampfire

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("player_structure")
	var ring := MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.38
	ring_mesh.bottom_radius = 0.38
	ring_mesh.height = 0.18
	ring.mesh = ring_mesh
	ring.position.y = 0.1
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.27, 0.28, 0.26)
	ring.material_override = stone_mat
	add_child(ring)
	var flame := MeshInstance3D.new()
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.22
	flame_mesh.height = 0.62
	flame.mesh = flame_mesh
	flame.position.y = 0.42
	var fire_mat := StandardMaterial3D.new()
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mat.albedo_color = Color(1.0, 0.34, 0.06)
	fire_mat.emission_enabled = true
	fire_mat.emission = Color(1.0, 0.18, 0.025)
	fire_mat.emission_energy_multiplier = 1.8
	flame.material_override = fire_mat
	add_child(flame)
	var light := OmniLight3D.new()
	light.position.y = 1.1
	light.light_color = Color(1.0, 0.48, 0.18)
	light.light_energy = 1.1
	light.omni_range = 7.0
	add_child(light)
	var sign := Label3D.new()
	sign.text = "CAMPFIRE - INTERACT TO REST"
	sign.position.y = 1.8
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 22
	add_child(sign)

func get_interaction_prompt() -> String:
	return "REST  •  CAMPFIRE"

func interact() -> void:
	GameState.health = minf(100.0, GameState.health + 12.0)
	GameState.stamina = 100.0
	GameState.hunger = minf(100.0, GameState.hunger + 5.0)
	GameState.stats_changed.emit()
	GameState.notification.emit("You rested by the campfire. Health and stamina restored.")
