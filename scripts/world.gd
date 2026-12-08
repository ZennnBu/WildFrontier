extends Node3D
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const WORLD_SIZE := 180.0
const TREE_COUNT := 115
func _ready() -> void:
	_setup_environment()
	_build_terrain()
	_scatter_forest()
	_spawn_player()
	_build_landmarks()
func _setup_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.32, 0.52)
	sky_material.sky_horizon_color = Color(0.78, 0.67, 0.52)
	sky_material.ground_bottom_color = Color(0.12, 0.16, 0.13)
	sky_material.ground_horizon_color = Color(0.40, 0.46, 0.39)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.70, 0.78)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.64, 0.70, 0.68)
	environment.fog_density = 0.0018
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color(1.0, 0.82, 0.64)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	add_child(sun)
func _build_terrain() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(WORLD_SIZE, WORLD_SIZE)
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	mesh_instance.mesh = plane
	var terrain_material := StandardMaterial3D.new()
	terrain_material.albedo_color = Color(0.22, 0.34, 0.20)
	terrain_material.roughness = 1.0
	mesh_instance.material_override = terrain_material
	ground.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(WORLD_SIZE, 1.0, WORLD_SIZE)
	collision.shape = shape
	collision.position.y = -0.5
	ground.add_child(collision)
	add_child(ground)
func _scatter_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 47291
	for i in range(TREE_COUNT):
		var x := rng.randf_range(-WORLD_SIZE * 0.46, WORLD_SIZE * 0.46)
		var z := rng.randf_range(-WORLD_SIZE * 0.46, WORLD_SIZE * 0.46)
		if Vector2(x, z).length() < 12.0:
			continue
		_add_tree(Vector3(x, 0, z), rng.randf_range(0.8, 1.45), rng)
func _add_tree(at: Vector3, scale_factor: float, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * scale_factor
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.20
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.0
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.5
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.25, 0.16, 0.10)
	trunk.material_override = bark
	tree.add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = rng.randf_range(1.25, 1.75)
	crown_mesh.height = crown_mesh.radius * 2.0
	crown.mesh = crown_mesh
	crown.position.y = 3.4
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.12 + rng.randf() * 0.08, 0.27 + rng.randf() * 0.13, 0.13)
	leaves.roughness = 0.95
	crown.material_override = leaves
	tree.add_child(crown)
	add_child(tree)
func _build_landmarks() -> void:
	_add_rock(Vector3(13, 0, -14), Vector3(4.5, 2.4, 3.5))
	_add_rock(Vector3(-24, 0, -35), Vector3(7.0, 3.2, 5.0))
	_add_cabin(Vector3(8, 0, 12))
func _add_rock(at: Vector3, dimensions: Vector3) -> void:
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	rock.mesh = mesh
	rock.position = at + Vector3(0, dimensions.y * 0.45, 0)
	rock.scale = dimensions * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.32, 0.29)
	mat.roughness = 1.0
	rock.material_override = mat
	add_child(rock)
func _add_cabin(at: Vector3) -> void:
	var cabin := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(5.0, 3.0, 4.0)
	cabin.mesh = box
	cabin.position = at + Vector3(0, 1.5, 0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.23, 0.14)
	cabin.material_override = wood
	add_child(cabin)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(5.8, 2.0, 4.8)
	roof.mesh = roof_mesh
	roof.position = at + Vector3(0, 3.8, 0)
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.20, 0.16, 0.13)
	roof.material_override = roof_mat
	add_child(roof)
func _spawn_resources() -> void:
	var spots := [
		[Vector3(5, 0, -8), "wood"], [Vector3(-8, 0, 10), "wood"],
		[Vector3(20, 0, 5), "stone"], [Vector3(-18, 0, -12), "stone"],
		[Vector3(-37, 0, 23), "berries"], [Vector3(31, 0, 28), "herb"],
		[Vector3(44, 0, -8), "wood"], [Vector3(-48, 0, -22), "stone"]
	]
	for entry in spots:
		var resource := StaticBody3D.new()
		resource.set_script(RESOURCE_SCRIPT)
		resource.resource_type = entry[1]
		resource.position = Vector3(entry[0].x, _terrain_height(entry[0].x, entry[0].z), entry[0].z)
		add_child(resource)

func set_quality(preset: int) -> String:
	var names := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
	var quality := clampi(preset, 0, 3)
	if is_instance_valid(sun):
		sun.shadow_enabled = quality >= 2
		sun.directional_shadow_max_distance = 28.0 if quality == 0 else (42.0 if quality == 1 else 65.0)
	if is_instance_valid(world_environment) and world_environment.environment:
		world_environment.environment.fog_enabled = quality >= 1
		world_environment.environment.fog_density = 0.0025 if quality == 1 else 0.0018
	return names[quality]

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.set_script(PLAYER_SCRIPT)
	player.name = "Player"
	player.position = Vector3(0, 2, 0)
	add_child(player)
