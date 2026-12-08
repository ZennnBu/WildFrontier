extends StaticBody3D
class_name FrontierNPC

var player: Node3D
var nearby := false
var _label: Label3D
var _model: Node3D
var _idle_clock := 0.0
var _greeting_timer := 0.0
var _head_mesh: MeshInstance3D
var _left_sleeve: MeshInstance3D
var _right_sleeve: MeshInstance3D
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _lantern_light: OmniLight3D
var _lantern_mesh: MeshInstance3D
var _schedule_state := "day"
var _schedule_clock := 0.0

func _material(color: Color, roughness := 0.86) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat

func _piece(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, mat: Material, part_name := "") -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.scale = size
	node.material_override = mat
	node.name = part_name
	parent.add_child(node)
	return node

func _ready() -> void:
	add_to_group("interactable")
	_build_ranger()
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
	_label = Label3D.new()
	_label.text = "FRONTIER GUIDE\nTap INTERACT"
	_label.position.y = 2.35
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 30
	add_child(_label)

func _build_ranger() -> void:
	_model = Node3D.new()
	_model.name = "RangerCharacter"
	add_child(_model)
	var model := _model
	var skin := _material(Color(0.66, 0.43, 0.29))
	var shirt := _material(Color(0.22, 0.30, 0.24))
	var trousers := _material(Color(0.18, 0.20, 0.19))
	var leather := _material(Color(0.22, 0.13, 0.08))
	var hair := _material(Color(0.16, 0.11, 0.08))
	var metal := _material(Color(0.52, 0.48, 0.37), 0.42)
	var canvas := _material(Color(0.42, 0.37, 0.25))
	var eye := _material(Color(0.035, 0.025, 0.018), 0.18)
	var scarf := _material(Color(0.62, 0.24, 0.10))
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	_piece(model, sphere, Vector3(0, 1.18, 0), Vector3(0.58, 0.78, 0.34), shirt, "Jacket")
	_head_mesh = _piece(model, sphere, Vector3(0, 1.82, -0.015), Vector3(0.34, 0.38, 0.32), skin, "Head")
	for side in [-1.0, 1.0]:
		_piece(model, sphere, Vector3(side * 0.105, 1.86, -0.165), Vector3(0.045, 0.055, 0.035), eye, "Eye")
		_piece(model, sphere, Vector3(side * 0.105 - 0.012, 1.88, -0.194), Vector3(0.014, 0.018, 0.01), metal, "EyeGlint")
	_piece(model, sphere, Vector3(0, 1.56, -0.18), Vector3(0.36, 0.13, 0.31), scarf, "NeckScarf")
	_piece(model, sphere, Vector3(0, 1.98, 0), Vector3(0.38, 0.20, 0.36), hair, "Hair")
	var hat := CylinderMesh.new()
	hat.top_radius = 0.20
	hat.bottom_radius = 0.29
	hat.height = 0.16
	_piece(model, hat, Vector3(0, 2.13, 0), Vector3.ONE, leather, "RangerHat")
	var brim := CylinderMesh.new()
	brim.top_radius = 0.38
	brim.bottom_radius = 0.38
	brim.height = 0.045
	_piece(model, brim, Vector3(0, 2.08, -0.015), Vector3.ONE, leather, "HatBrim")
	for side in [-1.0, 1.0]:
		var sleeve := _piece(model, sphere, Vector3(side * 0.31, 1.25, 0), Vector3(0.20, 0.66, 0.22), shirt, "Sleeve")
		if side < 0.0:
			_left_sleeve = sleeve
		else:
			_right_sleeve = sleeve
		_piece(model, sphere, Vector3(side * 0.31, 0.89, -0.015), Vector3(0.15, 0.16, 0.15), skin, "Hand")
		var leg := _piece(model, sphere, Vector3(side * 0.16, 0.48, 0), Vector3(0.19, 0.68, 0.22), trousers, "Leg")
		if side < 0.0:
			_left_leg = leg
		else:
			_right_leg = leg
		_piece(model, sphere, Vector3(side * 0.16, 0.12, -0.07), Vector3(0.22, 0.20, 0.34), leather, "Boot")
	_piece(model, sphere, Vector3(0.22, 1.30, 0.19), Vector3(0.24, 0.42, 0.16), leather, "Backpack")
	_piece(model, sphere, Vector3(0.22, 1.30, 0.285), Vector3(0.19, 0.20, 0.045), canvas, "PackFlap")
	_piece(model, sphere, Vector3(0.22, 1.15, 0.29), Vector3(0.10, 0.10, 0.04), metal, "PackClasp")
	_piece(model, sphere, Vector3(-0.10, 1.22, -0.19), Vector3(0.07, 0.62, 0.055), leather, "CrossBodyStrap")
	_piece(model, sphere, Vector3(0, 1.19, -0.19), Vector3(0.36, 0.08, 0.08), metal, "BeltBuckle")
	_piece(model, sphere, Vector3(-0.20, 1.06, -0.17), Vector3(0.15, 0.20, 0.08), leather, "UtilityPouch")
	_piece(model, sphere, Vector3(0.20, 1.06, -0.17), Vector3(0.15, 0.20, 0.08), leather, "UtilityPouch")
	_piece(model, sphere, Vector3(0, 1.40, -0.19), Vector3(0.055, 0.36, 0.04), canvas, "JacketSeam")
	_piece(model, sphere, Vector3(0, 0.78, -0.015), Vector3(0.38, 0.10, 0.25), leather, "Belt")
	var lantern_frame := SphereMesh.new()
	_lantern_mesh = _piece(model, lantern_frame, Vector3(-0.43, 0.98, -0.10), Vector3(0.105, 0.16, 0.105), _material(Color(1.0, 0.58, 0.19), 0.28), "GuideLantern")
	var lantern_emission := StandardMaterial3D.new()
	lantern_emission.albedo_color = Color(1.0, 0.55, 0.16)
	lantern_emission.emission_enabled = true
	lantern_emission.emission = Color(1.0, 0.34, 0.08)
	lantern_emission.emission_energy_multiplier = 1.8
	_lantern_mesh.material_override = lantern_emission
	_lantern_light = OmniLight3D.new()
	_lantern_light.name = "GuideLanternLight"
	_lantern_light.position = Vector3(-0.43, 0.98, -0.10)
	_lantern_light.light_color = Color(1.0, 0.58, 0.27)
	_lantern_light.light_energy = 0.75
	_lantern_light.omni_range = 5.5
	_lantern_light.shadow_enabled = false
	_model.add_child(_lantern_light)

func get_interaction_prompt() -> String:
	return "TALK  •  GUIDE"

func interact() -> void:
	_greeting_timer = 1.15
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
		var last_trade_day := int(GameState.achievements.get("guide_trade_day", -1))
		if last_trade_day == GameState.day:
			GameState.notification.emit("Guide: Come back tomorrow for another supply exchange.")
		elif int(GameState.inventory.get("berries", 0)) >= 3:
			GameState.inventory["berries"] = int(GameState.inventory.get("berries", 0)) - 3
			GameState.inventory_changed.emit()
			GameState.add_item("water", 2)
			GameState.achievements["guide_trade_day"] = GameState.day
			GameState.notification.emit("Village trade complete: 3 berries exchanged for 2 fresh water.")
		else:
			GameState.notification.emit("Guide: I can trade 2 water for 3 berries once each day.")

func _process(delta: float) -> void:
	_idle_clock += delta
	_schedule_clock += delta
	_greeting_timer = maxf(0.0, _greeting_timer - delta)
	var hour := fposmod(float(GameState.world_time), 24.0)
	var next_schedule := "night_watch" if hour < 5.5 or hour >= 20.0 else ("morning_patrol" if hour < 9.0 else ("village_trade" if hour < 17.0 else "evening_rest"))
	if next_schedule != _schedule_state:
		_schedule_state = next_schedule
		_schedule_clock = 0.0
		if is_instance_valid(_label):
			_label.text = "FRONTIER GUIDE\n" + _schedule_state.replace("_", " ").to_upper() + "\nTap INTERACT"
	if is_instance_valid(_lantern_light):
		var night_amount := 1.0 if hour < 5.5 or hour >= 20.0 else (0.35 if hour >= 17.0 else 0.0)
		_lantern_light.light_energy = lerpf(_lantern_light.light_energy, night_amount * 0.85, clampf(delta * 1.8, 0.0, 1.0))
		_lantern_light.visible = night_amount > 0.02
	if is_instance_valid(_lantern_mesh):
		_lantern_mesh.visible = hour < 5.5 or hour >= 17.0
	if is_instance_valid(_model):
		_model.position.y = sin(_idle_clock * 1.7) * 0.018
		_model.rotation.z = sin(_idle_clock * 0.85) * 0.012
		var idle_sway := sin(_idle_clock * 1.35) * 0.035
		var greeting_wave := sin((1.15 - _greeting_timer) * 13.0) * clampf(_greeting_timer / 0.22, 0.0, 1.0) if _greeting_timer > 0.0 else 0.0
		if is_instance_valid(_head_mesh):
			_head_mesh.rotation.x = sin(_idle_clock * 0.9) * 0.025
			_head_mesh.rotation.y = sin(_idle_clock * 0.62) * 0.035
		if is_instance_valid(_left_sleeve):
			_left_sleeve.rotation.z = idle_sway * 0.55
		if is_instance_valid(_right_sleeve):
			_right_sleeve.rotation.z = -idle_sway - greeting_wave * 0.95
		if is_instance_valid(_left_leg):
			_left_leg.rotation.x = sin(_idle_clock * 1.1) * 0.012
		if is_instance_valid(_right_leg):
			_right_leg.rotation.x = -sin(_idle_clock * 1.1) * 0.012
	if is_instance_valid(player):
		var offset := player.global_position - global_position
		if Vector2(offset.x, offset.z).length() > 0.2:
			rotation.y = lerp_angle(rotation.y, atan2(-offset.x, -offset.z), delta * 2.0)
