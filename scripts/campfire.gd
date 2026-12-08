extends Node3D
class_name FrontierCampfire

var flame_core: MeshInstance3D
var flame_outer: MeshInstance3D
var fire_light: OmniLight3D
var fire_clock := 0.0

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("player_structure")
	_build_fire_ring()
	_build_logs()
	_build_flames()
	_build_particles()
	_build_light()
	var sign := Label3D.new()
	sign.text = "CAMPFIRE - INTERACT TO REST"
	sign.position.y = 1.8
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 22
	add_child(sign)

func _build_fire_ring() -> void:
	var ring := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.42
	mesh.bottom_radius = 0.48
	mesh.height = 0.18
	ring.mesh = mesh
	ring.position.y = 0.1
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.25, 0.27, 0.26)
	stone.roughness = 0.96
	ring.material_override = stone
	add_child(ring)
	for i in range(9):
		var rock := MeshInstance3D.new()
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 0.18
		rock_mesh.height = 0.16
		rock.mesh = rock_mesh
		var angle := TAU * float(i) / 9.0
		rock.position = Vector3(cos(angle) * 0.48, 0.12, sin(angle) * 0.48)
		rock.scale = Vector3(1.2, 0.72, 0.9)
		rock.material_override = stone
		add_child(rock)

func _build_logs() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.20, 0.105, 0.055)
	wood.roughness = 0.98
	for i in range(4):
		var log := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.085
		mesh.bottom_radius = 0.11
		mesh.height = 0.82
		log.mesh = mesh
		var angle := float(i) * PI * 0.5 + 0.3
		log.position = Vector3(cos(angle) * 0.12, 0.25, sin(angle) * 0.12)
		log.rotation = Vector3(PI * 0.5, 0.0, angle)
		log.material_override = wood
		add_child(log)

func _build_flames() -> void:
	var inner := StandardMaterial3D.new()
	inner.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner.albedo_color = Color(1.0, 0.78, 0.22, 0.96)
	inner.emission_enabled = true
	inner.emission = Color(1.0, 0.30, 0.035)
	inner.emission_energy_multiplier = 2.8
	inner.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_core = MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.22
	core_mesh.height = 0.78
	flame_core.mesh = core_mesh
	flame_core.position.y = 0.52
	flame_core.material_override = inner
	add_child(flame_core)
	var outer := StandardMaterial3D.new()
	outer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer.albedo_color = Color(1.0, 0.20, 0.025, 0.58)
	outer.emission_enabled = true
	outer.emission = Color(1.0, 0.10, 0.012)
	outer.emission_energy_multiplier = 1.8
	outer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_outer = MeshInstance3D.new()
	var outer_mesh := SphereMesh.new()
	outer_mesh.radius = 0.30
	outer_mesh.height = 0.95
	flame_outer.mesh = outer_mesh
	flame_outer.position.y = 0.58
	flame_outer.material_override = outer
	add_child(flame_outer)

func _build_particles() -> void:
	var smoke := GPUParticles3D.new()
	smoke.name = "CampfireSmoke"
	smoke.amount = 28
	smoke.lifetime = 2.8
	smoke.position.y = 0.72
	smoke.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	var smoke_process := ParticleProcessMaterial.new()
	smoke_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	smoke_process.emission_sphere_radius = 0.16
	smoke_process.direction = Vector3(0.0, 1.0, 0.0)
	smoke_process.spread = 18.0
	smoke_process.initial_velocity_min = 0.35
	smoke_process.initial_velocity_max = 0.85
	smoke_process.gravity = Vector3(0.0, 0.18, 0.0)
	smoke_process.scale_min = 0.10
	smoke_process.scale_max = 0.24
	smoke.process_material = smoke_process
	var smoke_mesh := SphereMesh.new()
	smoke_mesh.radius = 0.22
	smoke_mesh.height = 0.44
	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.albedo_color = Color(0.22, 0.20, 0.19, 0.22)
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smoke_mesh.material = smoke_mat
	smoke.draw_pass_1 = smoke_mesh
	smoke.emitting = true
	add_child(smoke)
	var embers := GPUParticles3D.new()
	embers.name = "RisingEmbers"
	embers.amount = 18
	embers.lifetime = 1.1
	embers.position.y = 0.42
	embers.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 4, 3))
	var ember_process := ParticleProcessMaterial.new()
	ember_process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	ember_process.emission_sphere_radius = 0.20
	ember_process.direction = Vector3(0.0, 1.0, 0.0)
	ember_process.spread = 28.0
	ember_process.initial_velocity_min = 0.45
	ember_process.initial_velocity_max = 1.35
	ember_process.gravity = Vector3(0.0, -0.25, 0.0)
	ember_process.scale_min = 0.025
	ember_process.scale_max = 0.055
	embers.process_material = ember_process
	var ember_mesh := SphereMesh.new()
	ember_mesh.radius = 0.055
	ember_mesh.height = 0.08
	var ember_mat := StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.albedo_color = Color(1.0, 0.34, 0.055)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(1.0, 0.12, 0.015)
	ember_mat.emission_energy_multiplier = 3.0
	ember_mesh.material = ember_mat
	embers.draw_pass_1 = ember_mesh
	embers.emitting = true
	add_child(embers)

func _build_light() -> void:
	fire_light = OmniLight3D.new()
	fire_light.position.y = 1.05
	fire_light.light_color = Color(1.0, 0.42, 0.13)
	fire_light.light_energy = 1.35
	fire_light.omni_range = 8.5
	fire_light.shadow_enabled = true
	add_child(fire_light)

func _process(delta: float) -> void:
	fire_clock += delta
	var fast_flicker := sin(fire_clock * 13.0) * 0.10 + sin(fire_clock * 21.7) * 0.055
	var slow_breath := sin(fire_clock * 3.2) * 0.07
	if is_instance_valid(flame_core):
		flame_core.scale = Vector3(1.0 + fast_flicker * 0.45, 1.0 + slow_breath + fast_flicker, 1.0 + fast_flicker * 0.35)
		flame_core.rotation.y = sin(fire_clock * 4.2) * 0.18
	if is_instance_valid(flame_outer):
		flame_outer.scale = Vector3(1.0 + slow_breath, 1.0 - fast_flicker * 0.65, 1.0 + fast_flicker)
		flame_outer.rotation.y = -sin(fire_clock * 3.6) * 0.22
	if is_instance_valid(fire_light):
		fire_light.light_energy = 1.25 + fast_flicker * 1.8 + slow_breath

func get_interaction_prompt() -> String:
	return "REST  •  CAMPFIRE"

func interact() -> void:
	GameState.health = minf(100.0, GameState.health + 12.0)
	GameState.stamina = 100.0
	GameState.hunger = minf(100.0, GameState.hunger + 5.0)
	GameState.stats_changed.emit()
	GameState.notification.emit("You rested by the campfire. Health and stamina restored.")
