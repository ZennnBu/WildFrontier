extends CharacterBody3D
class_name FrontierVillager

var route: Array = []
var daily_routes: Dictionary = {}
var _schedule_phase := ""
var schedule_speed := 1.0
var route_index := 0
var walk_speed := 1.05
var display_name := "Villager"
var role := "trader"
var name_label: Label3D
var pause_timer := 0.0
var interaction_timer := 0.0
var walk_clock := 0.0
var work_clock := 0.0
var body_mesh: MeshInstance3D
var head_mesh: MeshInstance3D
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var _world: Node
var home_position := Vector3.ZERO
var resting_at_home := false
var idle_clock := 0.0

func _material(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _part(parent: Node3D, mesh: Mesh, at: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.scale = scale_value
	part.material_override = material
	parent.add_child(part)
	return part

func _ready() -> void:
	add_to_group("interactable")
	_world = get_tree().get_first_node_in_group("world_manager")
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(55.0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.65
	collision.shape = capsule
	collision.position.y = 0.82
	add_child(collision)
	_build_villager()
	name_label = Label3D.new()
	name_label.text = display_name
	name_label.position.y = 2.15
	name_label.font_size = 22
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(name_label)
	if route.size() > 1:
		route_index = 1

func get_interaction_prompt() -> String:
	return "TRADE  •  " + role.to_upper()

func interact() -> void:
	interaction_timer = 1.15
	match role:
		"herbalist":
			GameState.exchange_items({"berries": 2}, {"herb": 1}, "herbalist_trade_day")
		"carpenter":
			GameState.exchange_items({"wood": 3}, {"stone": 2}, "carpenter_trade_day")
		_:
			GameState.exchange_items({"berries": 3}, {"water": 2}, "trader_trade_day")

func _build_villager() -> void:
	var skin := _material(Color(0.62, 0.42, 0.29))
	var tunic := _material(Color(0.34, 0.24, 0.17))
	var trousers := _material(Color(0.16, 0.20, 0.21))
	var leather := _material(Color(0.19, 0.12, 0.075))
	var hair := _material(Color(0.12, 0.085, 0.055))
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	body_mesh = _part(self, sphere, Vector3(0, 1.02, 0), Vector3(0.48, 0.72, 0.31), tunic)
	head_mesh = _part(self, sphere, Vector3(0, 1.68, -0.015), Vector3(0.29, 0.32, 0.28), skin)
	_part(self, sphere, Vector3(0, 1.84, 0.01), Vector3(0.30, 0.15, 0.29), hair)
	left_arm = _part(self, sphere, Vector3(-0.29, 1.05, 0), Vector3(0.16, 0.56, 0.17), tunic)
	right_arm = _part(self, sphere, Vector3(0.29, 1.05, 0), Vector3(0.16, 0.56, 0.17), tunic)
	left_leg = _part(self, sphere, Vector3(-0.13, 0.43, 0), Vector3(0.15, 0.54, 0.17), trousers)
	right_leg = _part(self, sphere, Vector3(0.13, 0.43, 0), Vector3(0.15, 0.54, 0.17), trousers)
	_part(self, sphere, Vector3(-0.13, 0.13, -0.045), Vector3(0.18, 0.14, 0.27), leather)
	_part(self, sphere, Vector3(0.13, 0.13, -0.045), Vector3(0.18, 0.14, 0.27), leather)

func _update_daily_schedule() -> void:
	var hour := GameState.world_time
	var phase := "night"
	if hour >= 6.0 and hour < 10.0:
		phase = "morning"
	elif hour >= 10.0 and hour < 17.0:
		phase = "work"
	elif hour >= 17.0 and hour < 21.0:
		phase = "evening"
	if phase == _schedule_phase:
		return
	_schedule_phase = phase
	schedule_speed = 0.42 if phase == "night" else (0.78 if phase == "evening" else 1.0)
	var scheduled_route: Array = daily_routes.get(phase, route)
	if scheduled_route.size() >= 2:
		route = scheduled_route.duplicate()
		route_index = 0
		resting_at_home = false
		pause_timer = randf_range(0.5, 1.5) if phase != "night" else randf_range(1.0, 2.0)

func _physics_process(delta: float) -> void:
	_update_daily_schedule()
	walk_clock += delta
	interaction_timer = maxf(0.0, interaction_timer - delta)
	if resting_at_home and _schedule_phase == "night":
		velocity = Vector3.ZERO
		idle_clock += delta
		_animate_sleep()
		return
	if pause_timer > 0.0:
		pause_timer = maxf(0.0, pause_timer - delta)
		velocity.x = move_toward(velocity.x, 0.0, delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 3.0)
		if _schedule_phase == "work":
			_animate_work(delta)
		else:
			_animate_idle(delta)
		return
	if route.size() < 2:
		return
	var target_local: Vector3 = route[route_index]
	var target_global: Vector3 = get_parent().to_global(target_local)
	var flat_target := Vector3(target_global.x, global_position.y, target_global.z)
	var offset := flat_target - global_position
	if offset.length() < 0.75:
		if _schedule_phase == "night":
			resting_at_home = true
			velocity = Vector3.ZERO
			_animate_sleep()
		else:
			route_index = (route_index + 1) % route.size()
			pause_timer = randf_range(1.2, 3.4)
		return
	var direction := offset.normalized()
	velocity.x = direction.x * walk_speed * schedule_speed
	velocity.z = direction.z * walk_speed * schedule_speed
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), clampf(delta * 5.0, 0.0, 1.0))
	if is_instance_valid(_world) and _world.has_method("_terrain_height"):
		var ground_y := float(_world.call("_terrain_height", global_position.x, global_position.z))
		global_position.y = lerpf(global_position.y, ground_y, clampf(delta * 8.0, 0.0, 1.0))
	move_and_slide()
	_animate_walk(1.0)

func _animate_walk(amount: float) -> void:
	var swing := sin(walk_clock * 7.0) * 0.48 * amount
	var interaction_progress := clampf((1.15 - interaction_timer) / 1.15, 0.0, 1.0)
	var gesture := sin(interaction_progress * PI)
	var wave := sin(walk_clock * 18.0) * gesture
	left_arm.rotation.x = lerpf(swing, -0.78 * gesture, gesture)
	left_arm.rotation.z = lerpf(0.0, 0.12 * gesture, gesture)
	right_arm.rotation.x = lerpf(-swing, -1.05 * gesture + wave * 0.12, gesture)
	right_arm.rotation.z = lerpf(0.0, -0.72 * gesture + wave * 0.32, gesture)
	left_leg.rotation.x = -swing * 0.82
	right_leg.rotation.x = swing * 0.82
	body_mesh.position.y = 1.02 + absf(swing) * 0.045
	body_mesh.rotation.z = -0.08 * gesture
	head_mesh.rotation.x = -0.16 * gesture + sin(walk_clock * 2.2) * 0.025
	head_mesh.rotation.z = sin(walk_clock * 1.4) * 0.025

func _animate_idle(delta: float) -> void:
	idle_clock += delta
	var breath := sin(idle_clock * 1.7) * 0.018
	var glance := sin(idle_clock * 0.62 + float(get_instance_id() % 17)) * 0.045
	body_mesh.position.y = 1.02 + breath
	body_mesh.rotation.z = sin(idle_clock * 0.8) * 0.012
	head_mesh.rotation.x = sin(idle_clock * 0.9) * 0.025
	head_mesh.rotation.y = glance
	head_mesh.rotation.z = sin(idle_clock * 0.55) * 0.018
	left_arm.rotation.x = lerpf(left_arm.rotation.x, -0.04, clampf(delta * 3.0, 0.0, 1.0))
	right_arm.rotation.x = lerpf(right_arm.rotation.x, -0.04, clampf(delta * 3.0, 0.0, 1.0))
	left_arm.rotation.z = lerpf(left_arm.rotation.z, 0.0, clampf(delta * 3.0, 0.0, 1.0))
	right_arm.rotation.z = lerpf(right_arm.rotation.z, 0.0, clampf(delta * 3.0, 0.0, 1.0))
	left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, clampf(delta * 3.0, 0.0, 1.0))
	right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, clampf(delta * 3.0, 0.0, 1.0))

func _animate_sleep() -> void:
	var breathing := sin(idle_clock * 1.25) * 0.012
	body_mesh.position.y = 1.0 + breathing
	left_arm.rotation.x = 0.12
	right_arm.rotation.x = 0.12
	left_arm.rotation.z = -0.08
	right_arm.rotation.z = 0.08
	left_leg.rotation.x = 0.0
	right_leg.rotation.x = 0.0
	body_mesh.rotation.z = 0.0
	head_mesh.rotation.x = 0.24
	head_mesh.rotation.z = 0.0

func _animate_work(delta: float) -> void:
	work_clock += delta
	var rhythm := sin(work_clock * 4.2)
	var lift := 0.5 + 0.5 * sin(work_clock * 2.1)
	body_mesh.position.y = 1.02 + absf(rhythm) * 0.018
	head_mesh.rotation.x = -0.08 - lift * 0.06
	head_mesh.rotation.z = sin(work_clock * 1.1) * 0.025
	left_leg.rotation.x = 0.0
	right_leg.rotation.x = 0.0
	match role:
		"herbalist":
			left_arm.rotation.x = -0.42 + rhythm * 0.12
			right_arm.rotation.x = -0.42 - rhythm * 0.12
			left_arm.rotation.z = 0.12
			right_arm.rotation.z = -0.12
		"carpenter":
			left_arm.rotation.x = -0.28
			right_arm.rotation.x = -1.05 - maxf(0.0, rhythm) * 0.48
			left_arm.rotation.z = 0.10
			right_arm.rotation.z = -0.08
		_:
			left_arm.rotation.x = -0.18 - lift * 0.12
			right_arm.rotation.x = -0.62 - lift * 0.16
			left_arm.rotation.z = 0.08
			right_arm.rotation.z = -0.28
