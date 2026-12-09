extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const WILDLIFE_SCRIPT = preload("res://scripts/wildlife.gd")
const NPC_SCRIPT = preload("res://scripts/frontier_npc.gd")
const VILLAGER_SCRIPT = preload("res://scripts/frontier_villager.gd")
const RESOURCE_SCRIPT = preload("res://scripts/resource_node.gd")
const STREAMER_SCRIPT = preload("res://scripts/terrain_streamer.gd")
const POLYHAVEN_ASSET_LIBRARY = preload("res://scripts/polyhaven_asset_library.gd")
const CAMPFIRE_SCRIPT = preload("res://scripts/campfire.gd")
const SHELTER_SCRIPT = preload("res://scripts/shelter.gd")
const FRONTIER_DOOR_SCRIPT = preload("res://scripts/frontier_door.gd")
const FRONTIER_BED_SCRIPT = preload("res://scripts/frontier_bed.gd")
const SANCTUM_CONTROLLER_SCRIPT = preload("res://scripts/sunken_sanctum_controller.gd")
const SANCTUM_RUNE_SCRIPT = preload("res://scripts/sanctum_rune.gd")
const SANCTUM_CACHE_SCRIPT = preload("res://scripts/sanctum_cache.gd")
const SANCTUM_ECHO_SCRIPT = preload("res://scripts/sanctum_echo_stone.gd")
const AUDIO_SCRIPT = preload("res://scripts/frontier_audio.gd")
const LEAF_WIND_SHADER = preload("res://shaders/leaf_wind.gdshader")
const WORLD_SIZE := 220.0
const TREE_COUNT := 280
var player: Node3D
var sun: DirectionalLight3D
var world_environment: WorldEnvironment
var atmosphere_sky_material: ShaderMaterial
var weather_timer := 0.0
var weather_change_interval := 145.0
var rain_active := false
var weather_blend := 0.0
var wind_clock := 0.0
var wind_strength := 0.22
var lightning_timer := 0.0
var lightning_flash := 0.0
var lightning_light: OmniLight3D
var lake_water_material: ShaderMaterial
var rain_particles: GPUParticles3D
var terrain_streamer: Node3D
var frontier_audio: Node
var _audio_zone := "wilderness"
var village_lighting_timer := 0.0
var mobile_quality := 0
var performance_sample_timer := 0.0
var performance_low_fps_timer := 0.0
var performance_high_fps_timer := 0.0
var adaptive_quality_enabled := true
var terrain_noise := FastNoiseLite.new()

func _ready() -> void:
	add_to_group("world_manager")
	randomize()
	terrain_noise.seed = 73291
	terrain_noise.frequency = 0.018
	_setup_environment()
	frontier_audio = Node.new()
	frontier_audio.set_script(AUDIO_SCRIPT)
	frontier_audio.name = "FrontierAudio"
	frontier_audio.add_to_group("frontier_audio")
	add_child(frontier_audio)
	_setup_rain()
	_setup_lightning()
	_build_landmarks()
	_build_frontier_village()
	_build_ancient_dungeon()
	_spawn_imported_forest_props()
	_build_trails()
	_spawn_resources()
	_spawn_player()
	_spawn_wildlife()
	_spawn_guide()
	_setup_streamer()
	set_quality(3)

func _process(delta: float) -> void:
	village_lighting_timer += delta
	if village_lighting_timer >= 1.0:
		village_lighting_timer = 0.0
		_update_village_lighting()
	if is_instance_valid(rain_particles) and is_instance_valid(player):
		rain_particles.global_position = player.global_position + Vector3(0, 12, 0)
	wind_clock += delta
	wind_strength = 0.18 + 0.24 * (0.5 + 0.5 * sin(wind_clock * 0.19)) + 0.16 * pow(maxf(0.0, sin(wind_clock * 0.071 + 1.4)), 8.0)
	if is_instance_valid(rain_particles) and rain_particles.process_material is ParticleProcessMaterial:
		var rain_material := rain_particles.process_material as ParticleProcessMaterial
		rain_material.direction = Vector3(sin(wind_clock * 0.13) * wind_strength, -1.0, cos(wind_clock * 0.11) * wind_strength).normalized()
		rain_material.initial_velocity_min = 13.0 + wind_strength * 7.0
		rain_material.initial_velocity_max = 18.0 + wind_strength * 8.0
	if is_instance_valid(lightning_light) and is_instance_valid(player):
		lightning_light.global_position = player.global_position + Vector3(0, 9, 0)
		lightning_flash = maxf(0.0, lightning_flash - delta * 4.8)
		lightning_light.light_energy = lightning_flash * 5.5
		if lightning_flash <= 0.0:
			lightning_light.visible = false
	if is_instance_valid(player):
		if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(-42.0, 28.0)) < 10.0:
			GameState.discover_location("lake")
		if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(55.0, -48.0)) < 12.0:
			GameState.discover_location("cave")
		if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(-132.0, 18.0)) < 42.0:
			GameState.discover_location("village")
		if Vector2(player.global_position.x, player.global_position.z).distance_to(Vector2(132.0, -78.0)) < 38.0:
			GameState.discover_location("sanctum")
		var player_xz := Vector2(player.global_position.x, player.global_position.z)
		var next_audio_zone := "wilderness"
		if player_xz.distance_to(Vector2(-132.0, 18.0)) < 42.0:
			next_audio_zone = "village"
		elif player_xz.distance_to(Vector2(55.0, -48.0)) < 24.0 or player_xz.distance_to(Vector2(132.0, -78.0)) < 38.0:
			next_audio_zone = "cave"
		if next_audio_zone != _audio_zone:
			_audio_zone = next_audio_zone
			if is_instance_valid(frontier_audio) and frontier_audio.has_method("set_environment_zone"):
				frontier_audio.call("set_environment_zone", _audio_zone)
	if not is_instance_valid(sun):
		return
	var phase := (GameState.world_time - 6.0) / 24.0 * TAU
	sun.rotation = Vector3(deg_to_rad(-25.0) - sin(phase) * 0.75, deg_to_rad(-35.0), 0.0)
	sun.light_energy = clampf(0.12 + maxf(0.0, sin(phase)) * 1.28, 0.08, 1.4) * (1.0 + lightning_flash * 2.2)
	var daylight := clampf(maxf(0.0, sin(phase)) * 1.15, 0.0, 1.0)
	var golden_hour := 1.0 - smoothstep(0.08, 0.72, absf(sin(phase)))
	sun.light_color = Color(0.56, 0.68, 1.0).lerp(Color(1.0, 0.72, 0.48), golden_hour * 0.72).lerp(Color(1.0, 0.94, 0.82), daylight * 0.62)
	if is_instance_valid(world_environment) and world_environment.environment:
		world_environment.environment.ambient_light_color = Color(0.16, 0.23, 0.42).lerp(Color(0.72, 0.78, 0.86), daylight)
		world_environment.environment.ambient_light_energy = 0.34 + daylight * 0.42
	if is_instance_valid(atmosphere_sky_material):
		var night_factor := 1.0 - daylight
		atmosphere_sky_material.set_shader_parameter("cloud_strength", clampf(0.28 + weather_blend * 0.42 + (1.0 - daylight) * 0.08, 0.0, 0.82))
		atmosphere_sky_material.set_shader_parameter("aurora_strength", (0.30 + float(mobile_quality) * 0.18) * (0.45 + night_factor * 0.55))
	# Adaptive mobile quality keeps the cinematic preset when the device has headroom,
	# then gently trims expensive effects only after sustained frame-time pressure.
	if adaptive_quality_enabled:
		performance_sample_timer += delta
		if performance_sample_timer >= 2.0:
			performance_sample_timer = 0.0
			var measured_fps := Performance.get_monitor(Performance.TIME_FPS)
			if measured_fps > 0.0 and measured_fps < 27.0:
				performance_low_fps_timer += 2.0
				performance_high_fps_timer = 0.0
			elif measured_fps >= 43.0:
				performance_high_fps_timer += 2.0
				performance_low_fps_timer = 0.0
			else:
				performance_low_fps_timer = maxf(0.0, performance_low_fps_timer - 1.0)
				performance_high_fps_timer = maxf(0.0, performance_high_fps_timer - 1.0)
			if performance_low_fps_timer >= 8.0 and mobile_quality > 1:
				set_quality(mobile_quality - 1)
				performance_low_fps_timer = 0.0
				GameState.notification.emit("Graphics adjusted for smoother gameplay.")
			elif performance_high_fps_timer >= 16.0 and mobile_quality < 3:
				set_quality(mobile_quality + 1)
				performance_high_fps_timer = 0.0
	weather_timer += delta
	if weather_timer > weather_change_interval:
		weather_timer = 0.0
		rain_active = not rain_active
		weather_change_interval = randf_range(115.0, 205.0) if rain_active else randf_range(95.0, 175.0)
		lightning_timer = randf_range(12.0, 24.0)
		GameState.notification.emit("A rain front is approaching." if rain_active else "The rain is easing and the clouds are breaking.")
		if is_instance_valid(rain_particles):
			rain_particles.emitting = rain_active
		if is_instance_valid(frontier_audio) and frontier_audio.has_method("set_rain_active"):
			frontier_audio.call("set_rain_active", rain_active)
	if rain_active:
		lightning_timer -= delta
		if lightning_timer <= 0.0:
			lightning_timer = randf_range(18.0, 36.0)
			lightning_flash = 1.0
			if is_instance_valid(lightning_light):
				lightning_light.visible = true
			if is_instance_valid(frontier_audio) and frontier_audio.has_method("play_thunder"):
				frontier_audio.call("play_thunder", player.global_position if is_instance_valid(player) else Vector3.ZERO)
	weather_blend = lerpf(weather_blend, 1.0 if rain_active else 0.0, clampf(delta * 0.075, 0.0, 1.0))
	if is_instance_valid(terrain_streamer) and terrain_streamer.has_method("set_weather_wetness"):
		terrain_streamer.call("set_weather_wetness", weather_blend)
	if is_instance_valid(lake_water_material):
		lake_water_material.set_shader_parameter("wave_strength", 0.035 + weather_blend * 0.018)
		lake_water_material.set_shader_parameter("wave_speed", 0.85 + weather_blend * 0.22)
		lake_water_material.set_shader_parameter("foam_strength", 0.22 + weather_blend * 0.24)
	if is_instance_valid(world_environment) and world_environment.environment:
		var fog_bases := [0.0012, 0.0016, 0.0020, 0.0022]
		var height_fog_bases := [0.018, 0.024, 0.032, 0.038]
		world_environment.environment.fog_density = float(fog_bases[mobile_quality]) + weather_blend * 0.0012
		world_environment.environment.fog_height_density = float(height_fog_bases[mobile_quality]) + weather_blend * 0.012
		var clear_fog := Color(0.34, 0.48, 0.58).lerp(Color(0.62, 0.70, 0.78), daylight)
		world_environment.environment.fog_light_color = clear_fog.lerp(Color(0.40, 0.48, 0.55), weather_blend)

func _setup_environment() -> void:
	world_environment = WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	atmosphere_sky_material = sky_material
	sky_material.shader = preload("res://shaders/atmosphere_sky.gdshader")
	sky_material.set_shader_parameter("aurora_strength", 1.0)
	sky_material.set_shader_parameter("cloud_strength", 0.34)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.70, 0.78)
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.glow_enabled = true
	environment.glow_intensity = 0.28
	environment.glow_strength = 0.52
	environment.glow_bloom = 0.08
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.02
	environment.adjustment_contrast = 1.16
	environment.adjustment_saturation = 1.18
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.34, 0.48, 0.58)
	environment.fog_density = 0.0022
	environment.fog_sun_color = Color(0.55, 0.72, 0.88)
	environment.fog_sun_amount = 0.24
	environment.fog_height_enabled = true
	environment.fog_height = 1.2
	environment.fog_height_density = 0.035
	environment.fog_aerial_perspective = 0.42
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color(1.0, 0.82, 0.64)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 72.0
	add_child(sun)


func _spawn_imported_forest_props() -> void:
	# Imported CC0 GLTF scenes are optional until the asset workflow has populated
	# the manifest. Procedural scenery remains as a safe fallback.
	var placements := [
		["tree_stump_01", Vector2(-18.0, 8.0), 0.72, 0.35],
		["tree_stump_02", Vector2(24.0, 18.0), 0.62, 2.10],
		["pine_roots", Vector2(-34.0, 42.0), 0.78, 1.25],
		["fern_02", Vector2(16.0, -22.0), 0.82, 0.45],
		["grass_medium_01", Vector2(-8.0, -31.0), 0.72, 2.70],
		["pine_sapling_medium", Vector2(38.0, 12.0), 0.58, 0.90],
		["fir_sapling_medium", Vector2(-48.0, -12.0), 0.64, 1.80],
		["jacaranda_tree", Vector2(34.0, -38.0), 0.82, 0.65],
		["tree_small_02", Vector2(-58.0, 46.0), 0.88, 2.20],
		["shrub_01", Vector2(-29.0, 18.0), 0.72, 0.25],
		["shrub_02", Vector2(18.0, -34.0), 0.76, 1.75],
		["flower_gazania", Vector2(-36.0, 36.0), 0.62, 0.40],
		["flower_ursinia", Vector2(42.0, 34.0), 0.58, 2.40]
	]
	for placement in placements:
		var asset_id: String = placement[0]
		var x: float = placement[1].x
		var z: float = placement[1].y
		var instance: Node3D = POLYHAVEN_ASSET_LIBRARY.instantiate_asset(asset_id)
		if instance == null:
			continue
		instance.name = "PolyHaven_" + asset_id
		instance.position = Vector3(x, _terrain_height(x, z), z)
		instance.rotation.y = float(placement[3])
		instance.scale = Vector3.ONE * float(placement[2])
		add_child(instance)

	# Dense authored-looking undergrowth around the starting forest. Assets are
	# reused from the verified CC0 Poly Haven pack and placed deterministically.
	var scatter_rng := RandomNumberGenerator.new()
	scatter_rng.seed = 918273
	var forest_assets := [
		"fern_02", "grass_medium_01", "shrub_01", "shrub_02",
		"shrub_03", "shrub_04", "pine_sapling_medium",
		"fir_sapling_medium", "tree_small_02", "flower_gazania",
		"flower_ursinia", "tree_stump_01", "tree_stump_02",
		"pine_roots", "dead_tree_trunk_02", "dead_quiver_trunk"
	]
	for index in range(72):
		var x := scatter_rng.randf_range(-78.0, 78.0)
		var z := scatter_rng.randf_range(-78.0, 78.0)
		var distance := Vector2(x, z).length()
		if distance < 13.0 or Vector2(x + 42.0, z - 28.0).length() < 20.0:
			continue
		var asset_id: String = forest_assets[scatter_rng.randi_range(0, forest_assets.size() - 1)]
		var instance: Node3D = POLYHAVEN_ASSET_LIBRARY.instantiate_asset(asset_id)
		if instance == null:
			continue
		instance.name = "ForestScatter_%03d_%s" % [index, asset_id]
		instance.position = Vector3(x, _terrain_height(x, z), z)
		instance.rotation.y = scatter_rng.randf_range(0.0, TAU)
		var scale_factor := scatter_rng.randf_range(0.68, 1.24)
		if asset_id in ["pine_sapling_medium", "fir_sapling_medium", "tree_small_02"]:
			scale_factor = scatter_rng.randf_range(0.82, 1.32)
		instance.scale = Vector3.ONE * scale_factor
		add_child(instance)

func _build_terrain() -> void:
	var ground := StaticBody3D.new()
	ground.name = "RollingTerrain"
	var mesh_instance := MeshInstance3D.new()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var resolution := 64
	var noise := FastNoiseLite.new()
	noise.seed = 73291
	noise.frequency = 0.018
	for z in range(resolution):
		for x in range(resolution):
			var x0 := -WORLD_SIZE * 0.5 + float(x) / resolution * WORLD_SIZE
			var z0 := -WORLD_SIZE * 0.5 + float(z) / resolution * WORLD_SIZE
			var x1 := -WORLD_SIZE * 0.5 + float(x + 1) / resolution * WORLD_SIZE
			var z1 := -WORLD_SIZE * 0.5 + float(z + 1) / resolution * WORLD_SIZE
			var a := Vector3(x0, noise.get_noise_2d(x0, z0) * 4.0 - _lake_basin_depth(x0, z0), z0)
			var b := Vector3(x1, noise.get_noise_2d(x1, z0) * 4.0 - _lake_basin_depth(x1, z0), z0)
			var c := Vector3(x0, noise.get_noise_2d(x0, z1) * 4.0 - _lake_basin_depth(x0, z1), z1)
			var d := Vector3(x1, noise.get_noise_2d(x1, z1) * 4.0 - _lake_basin_depth(x1, z1), z1)
			var points: Array[Vector3] = [a, c, b, b, c, d]
			for point in points:
				surface.set_color(Color(0.19 + maxf(0.0, point.y) * 0.015, 0.31 + maxf(0.0, point.y) * 0.012, 0.17))
				surface.add_vertex(point)
	surface.generate_normals()
	mesh_instance.mesh = surface.commit()
	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0
	mesh_instance.material_override = terrain_material
	ground.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	collision.shape = mesh_instance.mesh.create_trimesh_shape()
	ground.add_child(collision)
	add_child(ground)

func _terrain_height(x: float, z: float) -> float:
	return terrain_noise.get_noise_2d(x, z) * 4.0 - _lake_basin_depth(x, z)

func _lake_basin_depth(x: float, z: float) -> float:
	var distance := Vector2(x + 42.0, z - 28.0).length()
	if distance >= 17.0:
		return 0.0
	return 2.6 * pow(1.0 - distance / 17.0, 1.35)

func _scatter_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 47291
	for i in range(TREE_COUNT):
		var x := rng.randf_range(-WORLD_SIZE * 0.46, WORLD_SIZE * 0.46)
		var z := rng.randf_range(-WORLD_SIZE * 0.46, WORLD_SIZE * 0.46)
		if Vector2(x, z).length() < 14.0:
			continue
		_add_tree(Vector3(x, _terrain_height(x, z), z), rng.randf_range(0.8, 1.5), rng)

func _add_tree(at: Vector3, scale_factor: float, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.scale = Vector3.ONE * scale_factor
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 3.0
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.5
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.25, 0.16, 0.10)
	trunk.material_override = bark
	tree.add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = rng.randf_range(1.15, 1.65)
	crown_mesh.height = crown_mesh.radius * 2.0
	crown.mesh = crown_mesh
	crown.position.y = 3.25
	var leaves := ShaderMaterial.new()
	leaves.shader = LEAF_WIND_SHADER
	leaves.set_shader_parameter("wind_strength", 0.075)
	leaves.set_shader_parameter("wind_speed", 0.72)
	leaves.set_shader_parameter("flutter_strength", 0.055)
	crown.material_override = leaves
	tree.add_child(crown)
	add_child(tree)

func _build_landmarks() -> void:
	_add_rock(Vector3(14, _terrain_height(14, -14), -14), Vector3(5, 3, 4))
	_add_rock(Vector3(-25, _terrain_height(-25, -34), -34), Vector3(8, 4, 6))
	_add_cabin(Vector3(9, _terrain_height(9, 13), 13))
	_add_lake(Vector3(-42, _terrain_height(-42, 28), 28))
	_add_lake_dock(Vector3(-42, _terrain_height(-42, 28), 28))
	_add_cave_entrance(Vector3(55, _terrain_height(55, -48), -48))


func _build_frontier_village() -> void:
	var village := Node3D.new()
	village.name = "FrontierVillage"
	village.position = Vector3(-132.0, 0.0, 18.0)
	add_child(village)
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.34, 0.19, 0.105)
	timber.roughness = 0.94
	var plaster := StandardMaterial3D.new()
	plaster.albedo_color = Color(0.66, 0.55, 0.38)
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.20, 0.15, 0.12)
	var window_mat := StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.95, 0.48, 0.16)
	window_mat.emission_enabled = true
	window_mat.emission = Color(1.0, 0.25, 0.06)
	window_mat.emission_energy_multiplier = 0.7
	for i in range(5):
		var house := StaticBody3D.new()
		house.name = "VillageHouse_%02d" % i
		var angle := TAU * float(i) / 5.0
		house.position = Vector3(cos(angle) * 17.0, _terrain_height(-132.0 + cos(angle) * 17.0, 18.0 + sin(angle) * 17.0), sin(angle) * 17.0)
		house.rotation.y = -angle
		village.add_child(house)
		# Walk-in cottage shell: floor, rear wall, side walls and a split front wall.
		var floor_mesh := BoxMesh.new()
		floor_mesh.size = Vector3(5.0, 0.22, 4.2)
		var interior_floor := MeshInstance3D.new()
		interior_floor.mesh = floor_mesh
		interior_floor.position.y = 0.11
		interior_floor.material_override = timber
		house.add_child(interior_floor)
		var floor_collision := CollisionShape3D.new()
		var floor_shape := BoxShape3D.new()
		floor_shape.size = Vector3(5.0, 0.22, 4.2)
		floor_collision.shape = floor_shape
		floor_collision.position = Vector3(0.0, 0.11, 0.0)
		house.add_child(floor_collision)
		var wall_specs := [
			[Vector3(0.0, 1.4, -2.02), Vector3(5.0, 2.8, 0.16)],
			[Vector3(-2.42, 1.4, 0.0), Vector3(0.16, 2.8, 4.2)],
			[Vector3(2.42, 1.4, 0.0), Vector3(0.16, 2.8, 4.2)],
			[Vector3(-1.65, 1.4, 2.02), Vector3(1.7, 2.8, 0.16)],
			[Vector3(1.65, 1.4, 2.02), Vector3(1.7, 2.8, 0.16)]
		]
		for wall_spec in wall_specs:
			var wall := MeshInstance3D.new()
			var wall_mesh := BoxMesh.new()
			wall_mesh.size = wall_spec[1]
			wall.mesh = wall_mesh
			wall.position = wall_spec[0]
			wall.material_override = plaster
			house.add_child(wall)
			var wall_collision := CollisionShape3D.new()
			var wall_shape := BoxShape3D.new()
			wall_shape.size = wall_spec[1]
			wall_collision.shape = wall_shape
			wall_collision.position = wall_spec[0]
			house.add_child(wall_collision)
		# Interior furniture is deliberately low-poly and shares materials.
		var bed := MeshInstance3D.new()
		var bed_mesh := BoxMesh.new()
		bed_mesh.size = Vector3(1.35, 0.34, 2.0)
		bed.mesh = bed_mesh
		bed.set_script(FRONTIER_BED_SCRIPT)
		bed.position = Vector3(-1.35, 0.42, -0.65)
		bed.material_override = timber
		house.add_child(bed)
		var mattress := MeshInstance3D.new()
		var mattress_mesh := BoxMesh.new()
		mattress_mesh.size = Vector3(1.28, 0.18, 1.82)
		mattress.mesh = mattress_mesh
		mattress.position = Vector3(-1.35, 0.67, -0.65)
		mattress.material_override = plaster
		house.add_child(mattress)
		var table := MeshInstance3D.new()
		var table_mesh := BoxMesh.new()
		table_mesh.size = Vector3(1.25, 0.14, 0.78)
		table.mesh = table_mesh
		table.position = Vector3(1.15, 0.92, -0.8)
		table.material_override = timber
		house.add_child(table)
		# Authored cottage dressing: storage, seating, rug, shelves and warm practical light.
		var rug := MeshInstance3D.new()
		var rug_mesh := BoxMesh.new()
		rug_mesh.size = Vector3(2.2, 0.035, 1.65)
		rug.mesh = rug_mesh
		rug.position = Vector3(0.15, 0.245, 0.72)
		var rug_mat := StandardMaterial3D.new()
		rug_mat.albedo_color = Color(0.36, 0.16, 0.10)
		rug_mat.roughness = 1.0
		rug.material_override = rug_mat
		house.add_child(rug)
		var cupboard := MeshInstance3D.new()
		var cupboard_mesh := BoxMesh.new()
		cupboard_mesh.size = Vector3(0.82, 1.55, 0.62)
		cupboard.mesh = cupboard_mesh
		cupboard.position = Vector3(1.92, 0.98, -1.35)
		cupboard.material_override = timber
		house.add_child(cupboard)
		for shelf_y in [0.72, 1.12, 1.48]:
			var shelf := MeshInstance3D.new()
			var shelf_mesh := BoxMesh.new()
			shelf_mesh.size = Vector3(1.2, 0.08, 0.34)
			shelf.mesh = shelf_mesh
			shelf.position = Vector3(-1.0, shelf_y, -1.88)
			shelf.material_override = timber
			house.add_child(shelf)
		for stool_x in [-0.1, 1.85]:
			var stool := MeshInstance3D.new()
			var stool_mesh := CylinderMesh.new()
			stool_mesh.top_radius = 0.34
			stool_mesh.bottom_radius = 0.38
			stool_mesh.height = 0.18
			stool.mesh = stool_mesh
			stool.position = Vector3(stool_x, 0.48, 0.75)
			stool.material_override = timber
			house.add_child(stool)
		var lantern := OmniLight3D.new()
		lantern.position = Vector3(0.0, 2.25, 0.0)
		lantern.light_color = Color(1.0, 0.66, 0.34)
		lantern.light_energy = 0.42
		lantern.omni_range = 5.5
		lantern.shadow_enabled = false
		lantern.add_to_group("village_lanterns")
		house.add_child(lantern)
		for leg_x in [-0.48, 0.48]:
			for leg_z in [-0.27, 0.27]:
				var table_leg := MeshInstance3D.new()
				var leg_mesh := BoxMesh.new()
				leg_mesh.size = Vector3(0.10, 0.82, 0.10)
				table_leg.mesh = leg_mesh
				table_leg.position = Vector3(1.15 + leg_x, 0.48, -0.8 + leg_z)
				table_leg.material_override = timber
				house.add_child(table_leg)
		# Replace a few placeholder props with authored CC0 furniture models.
		# Each cottage gets a different furnishing so interiors feel lived-in.
		var cottage_props := [
			["Rockingchair_01", Vector3(1.55, 0.0, 0.55), 0.72, 0.35],
			["wooden_crate_01", Vector3(1.72, 0.0, 0.55), 0.78, 0.0],
			["wooden_barrels_01", Vector3(1.72, 0.0, 0.52), 0.68, 0.0],
			["painted_wooden_chair_01", Vector3(1.52, 0.0, 0.52), 0.72, -0.25],
			["GothicCabinet_01", Vector3(1.82, 0.0, -1.30), 0.58, 0.0]
		]
		var cottage_prop: Array = cottage_props[i]
		var imported_furniture: Node3D = POLYHAVEN_ASSET_LIBRARY.instantiate_asset(str(cottage_prop[0]))
		if imported_furniture != null:
			imported_furniture.name = "Imported_" + str(cottage_prop[0])
			imported_furniture.position = cottage_prop[1]
			imported_furniture.rotation.y = float(cottage_prop[3])
			imported_furniture.scale = Vector3.ONE * float(cottage_prop[2])
			house.add_child(imported_furniture)
		var roof := MeshInstance3D.new()
		var roof_mesh := PrismMesh.new()
		roof_mesh.size = Vector3(5.6, 1.8, 4.8)
		roof.mesh = roof_mesh
		roof.position.y = 3.65
		roof.material_override = roof_mat
		house.add_child(roof)
		for side in [-1.0, 1.0]:
			var beam := MeshInstance3D.new()
			var beam_mesh := BoxMesh.new()
			beam_mesh.size = Vector3(0.16, 3.0, 0.16)
			beam.mesh = beam_mesh
			beam.position = Vector3(side * 2.35, 1.5, 1.92)
			beam.material_override = timber
			house.add_child(beam)
			var window := MeshInstance3D.new()
			var window_mesh := BoxMesh.new()
			window_mesh.size = Vector3(0.72, 0.62, 0.08)
			window.mesh = window_mesh
			window.position = Vector3(side * 1.35, 1.85, 2.12)
			window.material_override = window_mat
			window.add_to_group("village_windows")
			house.add_child(window)
		var door_pivot := Node3D.new()
		door_pivot.name = "InteractiveCottageDoor"
		door_pivot.set_script(FRONTIER_DOOR_SCRIPT)
		door_pivot.position = Vector3(-0.42, 0.0, 2.08)
		house.add_child(door_pivot)
		var door := MeshInstance3D.new()
		var door_mesh := BoxMesh.new()
		door_mesh.size = Vector3(0.82, 1.9, 0.12)
		door.mesh = door_mesh
		door.position = Vector3(0.41, 0.96, 0.0)
		door.material_override = timber
		door_pivot.add_child(door)
	# Small resident population follows compact loops around the village square.
	var resident_routes := [
		[Vector3(-7, 0, -6), Vector3(6, 0, -6), Vector3(7, 0, 5), Vector3(-6, 0, 6)],
		[Vector3(-5, 0, 7), Vector3(-7, 0, 0), Vector3(5, 0, -2), Vector3(7, 0, 7)],
		[Vector3(0, 0, -8), Vector3(7, 0, -3), Vector3(1, 0, 8), Vector3(-7, 0, 2)]
	]
	var resident_names := ["Mara • Herbalist", "Tomas • Carpenter", "Edda • Trader"]
	var resident_roles := ["herbalist", "carpenter", "trader"]
	# Each resident returns to a real cottage position at night instead of wandering around the square.
	var resident_homes := [Vector3(-13.75, 0, 10.0), Vector3(-13.75, 0, -10.0), Vector3(17.0, 0, 0.0)]
	var resident_workspots := [Vector3(-3, 0, -2), Vector3(3, 0, 2), Vector3(0, 0, 1)]
	for resident_index in range(resident_routes.size()):
		var resident := CharacterBody3D.new()
		resident.set_script(VILLAGER_SCRIPT)
		resident.name = "VillageResident_%02d" % resident_index
		resident.set("route", resident_routes[resident_index])
		resident.set("display_name", resident_names[resident_index])
		resident.set("role", resident_roles[resident_index])
		var home: Vector3 = resident_homes[resident_index]
		var work: Vector3 = resident_workspots[resident_index]
		var morning_route: Array = [home, home + Vector3(1.5, 0, 1.0), work, work + Vector3(1.2, 0, 0.8)]
		var work_route: Array = [work, work + Vector3(2.0, 0, 0.5), work + Vector3(1.0, 0, 2.0), work + Vector3(-1.0, 0, 1.0)]
		var evening_route: Array = [work, Vector3(0, 0, 0), home + Vector3(0, 0, 1.5), home]
		var night_route: Array = [home, home]
		resident.set("home_position", home)
		resident.set("daily_routes", {"morning": morning_route, "work": work_route, "evening": evening_route, "night": night_route})
		resident.position = Vector3(home.x, _terrain_height(-132.0 + home.x, 18.0 + home.z), home.z)
		resident.set("walk_speed", 0.82 + float(resident_index) * 0.12)
		village.add_child(resident)
	var well := MeshInstance3D.new()
	var well_mesh := CylinderMesh.new()
	well_mesh.top_radius = 1.2
	well_mesh.bottom_radius = 1.0
	well_mesh.height = 0.8
	well.mesh = well_mesh
	well.position = Vector3(0.0, 0.4, 0.0)
	well.material_override = stone_material()
	village.add_child(well)
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var post_mesh := CylinderMesh.new()
		post_mesh.top_radius = 0.08
		post_mesh.bottom_radius = 0.10
		post_mesh.height = 2.0
		post.mesh = post_mesh
		post.position = Vector3(side * 0.8, 1.3, 0.0)
		post.material_override = timber
		village.add_child(post)
	var sign := Label3D.new()
	sign.text = "PINEWATCH VILLAGE"
	sign.position = Vector3(0.0, 5.5, 23.0)
	sign.font_size = 30
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	village.add_child(sign)
	for i in range(4):
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(cos(TAU * i / 4.0) * 10.0, 2.5, sin(TAU * i / 4.0) * 10.0)
		lamp.light_color = Color(1.0, 0.56, 0.25)
		lamp.light_energy = 0.6
		lamp.omni_range = 9.0
		village.add_child(lamp)

func _update_village_lighting() -> void:
	var hour := fposmod(float(GameState.world_time), 24.0)
	var night := hour < 5.5 or hour >= 19.0
	var dusk := hour >= 17.0 and hour < 19.0
	for node in get_tree().get_nodes_in_group("village_windows"):
		if node is MeshInstance3D and node.material_override is StandardMaterial3D:
			var mat := node.material_override as StandardMaterial3D
			mat.emission_energy_multiplier = 0.85 if night else (0.28 if dusk else 0.0)
	for node in get_tree().get_nodes_in_group("village_lanterns"):
		if node is OmniLight3D:
			var lamp := node as OmniLight3D
			lamp.light_energy = 0.72 if night else (0.24 if dusk else 0.0)
			lamp.visible = night or dusk

func stone_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.32, 0.34, 0.33)
	material.roughness = 0.96
	return material

func _build_ancient_dungeon() -> void:
	var dungeon := Node3D.new()
	dungeon.name = "AncientStoneDungeon"
	dungeon.position = Vector3(132.0, 0.0, -78.0)
	dungeon.set_script(SANCTUM_CONTROLLER_SCRIPT)
	add_child(dungeon)
	var stone := stone_material()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.035, 0.045, 0.052)
	dark.roughness = 1.0
	var crystal := StandardMaterial3D.new()
	crystal.albedo_color = Color(0.12, 0.72, 0.82)
	crystal.emission_enabled = true
	crystal.emission = Color(0.04, 0.55, 0.85)
	crystal.emission_energy_multiplier = 1.1
	var entrance := MeshInstance3D.new()
	var arch_mesh := BoxMesh.new()
	arch_mesh.size = Vector3(8.0, 1.0, 1.2)
	entrance.mesh = arch_mesh
	entrance.position = Vector3(0.0, 6.5, 0.0)
	entrance.material_override = stone
	dungeon.add_child(entrance)
	var entry_pivot := Node3D.new()
	entry_pivot.name = "EntryGate"
	entry_pivot.set_script(FRONTIER_DOOR_SCRIPT)
	entry_pivot.position = Vector3(-2.3, 0.0, 0.72)
	dungeon.add_child(entry_pivot)
	var entry_panel := MeshInstance3D.new()
	var entry_mesh := BoxMesh.new()
	entry_mesh.size = Vector3(4.6, 4.8, 0.12)
	entry_panel.mesh = entry_mesh
	entry_panel.position = Vector3(2.3, 2.8, 0.0)
	entry_panel.material_override = dark
	entry_pivot.add_child(entry_panel)
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pillar_mesh := CylinderMesh.new()
		pillar_mesh.top_radius = 0.55
		pillar_mesh.bottom_radius = 0.72
		pillar_mesh.height = 6.2
		pillar.mesh = pillar_mesh
		pillar.position = Vector3(side * 4.4, 3.1, 0.0)
		pillar.material_override = stone
		dungeon.add_child(pillar)
		var rune_mark := MeshInstance3D.new()
		var rune_mesh := BoxMesh.new()
		rune_mesh.size = Vector3(0.18, 2.4, 0.08)
		rune_mark.mesh = rune_mesh
		rune_mark.position = Vector3(side * 4.4, 3.1, 0.75)
		rune_mark.material_override = crystal
		dungeon.add_child(rune_mark)
	# Walkable underground corridor and vault chamber.
	var floor_node := StaticBody3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(12.0, 0.45, 38.0)
	var floor_view := MeshInstance3D.new()
	floor_view.mesh = floor_mesh
	floor_view.position = Vector3(0.0, -0.28, 19.0)
	floor_view.material_override = stone
	floor_node.add_child(floor_view)
	var floor_hit := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = floor_mesh.size
	floor_hit.shape = floor_shape
	floor_hit.position = floor_view.position
	floor_node.add_child(floor_hit)
	dungeon.add_child(floor_node)
	# Enclosed ceiling turns the corridor into a proper underground space.
	var ceiling := MeshInstance3D.new()
	ceiling.name = "SanctumStoneCeiling"
	var ceiling_mesh := BoxMesh.new()
	ceiling_mesh.size = Vector3(12.0, 0.55, 38.0)
	ceiling.mesh = ceiling_mesh
	ceiling.position = Vector3(0.0, 6.72, 19.0)
	ceiling.material_override = dark
	dungeon.add_child(ceiling)
	# Repeating stone ribs and recessed cyan guide lights add depth without heavy real-time shadows.
	for rib_index in range(6):
		var rib_z := 4.0 + float(rib_index) * 6.0
		var crossbeam := MeshInstance3D.new()
		var crossbeam_mesh := BoxMesh.new()
		crossbeam_mesh.size = Vector3(12.0, 0.32, 0.38)
		crossbeam.mesh = crossbeam_mesh
		crossbeam.position = Vector3(0.0, 6.35, rib_z)
		crossbeam.material_override = stone
		dungeon.add_child(crossbeam)
		for side in [-1.0, 1.0]:
			var wall_sconce := MeshInstance3D.new()
			var sconce_mesh := BoxMesh.new()
			sconce_mesh.size = Vector3(0.28, 0.62, 0.22)
			wall_sconce.mesh = sconce_mesh
			wall_sconce.position = Vector3(side * 5.55, 3.8, rib_z)
			wall_sconce.material_override = crystal
			dungeon.add_child(wall_sconce)
			var sconce_light := OmniLight3D.new()
			sconce_light.position = Vector3(side * 5.15, 3.8, rib_z)
			sconce_light.light_color = Color(0.10, 0.62, 0.92)
			sconce_light.light_energy = 0.32
			sconce_light.omni_range = 5.5
			sconce_light.shadow_enabled = false
			dungeon.add_child(sconce_light)
	for side in [-1.0, 1.0]:
		var wall := StaticBody3D.new()
		var wall_mesh := BoxMesh.new()
		wall_mesh.size = Vector3(0.55, 7.0, 38.0)
		var wall_view := MeshInstance3D.new()
		wall_view.mesh = wall_mesh
		wall_view.position = Vector3(side * 6.0, 3.3, 19.0)
		wall_view.material_override = stone
		wall.add_child(wall_view)
		var wall_hit := CollisionShape3D.new()
		var wall_shape := BoxShape3D.new()
		wall_shape.size = wall_mesh.size
		wall_hit.shape = wall_shape
		wall_hit.position = wall_view.position
		wall.add_child(wall_hit)
		dungeon.add_child(wall)
	var back_wall := StaticBody3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(12.0, 7.0, 0.55)
	var back_view := MeshInstance3D.new()
	back_view.mesh = back_mesh
	back_view.position = Vector3(0.0, 3.3, 38.0)
	back_view.material_override = stone
	back_wall.add_child(back_view)
	var back_hit := CollisionShape3D.new()
	var back_shape := BoxShape3D.new()
	back_shape.size = back_mesh.size
	back_hit.shape = back_shape
	back_hit.position = back_view.position
	back_wall.add_child(back_hit)
	dungeon.add_child(back_wall)
	for i in range(8):
		var step := MeshInstance3D.new()
		var step_mesh := BoxMesh.new()
		step_mesh.size = Vector3(5.0, 0.32, 1.25)
		step.mesh = step_mesh
		step.position = Vector3(0.0, 0.1 + float(i) * 0.08, 1.4 + float(i) * 1.2)
		step.material_override = stone
		dungeon.add_child(step)
	for i in range(6):
		var crystal_node := MeshInstance3D.new()
		var crystal_mesh := PrismMesh.new()
		crystal_mesh.size = Vector3(0.45, 1.3 + float(i % 3) * 0.35, 0.45)
		crystal_node.mesh = crystal_mesh
		crystal_node.position = Vector3(-4.7 if i % 2 == 0 else 4.7, 0.8, 5.0 + float(i) * 4.0)
		crystal_node.rotation.z = deg_to_rad(8.0 if i % 2 == 0 else -8.0)
		crystal_node.material_override = crystal
		dungeon.add_child(crystal_node)
	# Three numbered interactable rune plinths. Correct order: 3 -> 1 -> 2.
	for index in range(3):
		var plinth := StaticBody3D.new()
		plinth.name = "RunePlinth_%d" % (index + 1)
		plinth.set_script(SANCTUM_RUNE_SCRIPT)
		plinth.set("rune_index", index)
		plinth.position = Vector3([-3.4, 0.0, 3.4][index], 0.0, 13.0 + (2.0 if index == 1 else 0.0))
		var plinth_mesh := CylinderMesh.new()
		plinth_mesh.top_radius = 0.48
		plinth_mesh.bottom_radius = 0.62
		plinth_mesh.height = 1.0
		var plinth_visual := MeshInstance3D.new()
		plinth_visual.mesh = plinth_mesh
		plinth_visual.position.y = 0.5
		plinth_visual.material_override = stone
		plinth.add_child(plinth_visual)
		var rune_visual := MeshInstance3D.new()
		var rune_visual_mesh := BoxMesh.new()
		rune_visual_mesh.size = Vector3(0.22, 0.78, 0.10)
		rune_visual.mesh = rune_visual_mesh
		rune_visual.position = Vector3(0.0, 1.25, -0.43)
		rune_visual.material_override = crystal
		plinth.add_child(rune_visual)
		var hit_shape := CollisionShape3D.new()
		var hit_sphere := SphereShape3D.new()
		hit_sphere.radius = 0.85
		hit_shape.shape = hit_sphere
		hit_shape.position.y = 0.75
		plinth.add_child(hit_shape)
		dungeon.add_child(plinth)
	var vault_gate := StaticBody3D.new()
	vault_gate.name = "VaultGate"
	vault_gate.position = Vector3(0.0, 2.5, 29.0)
	dungeon.add_child(vault_gate)
	var vault_panel := MeshInstance3D.new()
	var vault_mesh := BoxMesh.new()
	vault_mesh.size = Vector3(5.0, 5.0, 0.28)
	vault_panel.mesh = vault_mesh
	vault_panel.material_override = dark
	vault_gate.add_child(vault_panel)
	var vault_hit := CollisionShape3D.new()
	var vault_shape := BoxShape3D.new()
	vault_shape.size = vault_mesh.size
	vault_hit.shape = vault_shape
	vault_gate.add_child(vault_hit)
	var cache := StaticBody3D.new()
	cache.name = "AncientSupplyCache"
	cache.set_script(SANCTUM_CACHE_SCRIPT)
	cache.position = Vector3(0.0, 0.0, 34.0)
	var chest := MeshInstance3D.new()
	var chest_mesh := BoxMesh.new()
	chest_mesh.size = Vector3(1.5, 0.9, 0.9)
	chest.mesh = chest_mesh
	chest.position.y = 0.48
	chest.material_override = timber_material()
	cache.add_child(chest)
	var cache_shape := CollisionShape3D.new()
	var cache_box := BoxShape3D.new()
	cache_box.size = Vector3(1.8, 1.4, 1.2)
	cache_shape.shape = cache_box
	cache_shape.position.y = 0.7
	cache.add_child(cache_shape)
	dungeon.add_child(cache)
	# Optional echo-stone puzzle: the wall inscription gives the order.
	var echo_hint := Label3D.new()
	echo_hint.text = "ECHO ORDER: TIDE  -  MOON  -  STONE  -  SUN"
	echo_hint.position = Vector3(0.0, 2.5, 19.0)
	echo_hint.font_size = 20
	echo_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dungeon.add_child(echo_hint)
	var echo_names := ["MOON", "SUN", "TIDE", "STONE"]
	for echo_index in range(4):
		var echo_stone := StaticBody3D.new()
		echo_stone.name = "EchoStone_" + echo_names[echo_index]
		echo_stone.set_script(SANCTUM_ECHO_SCRIPT)
		echo_stone.set("stone_index", echo_index)
		echo_stone.set("stone_title", echo_names[echo_index])
		echo_stone.position = Vector3([-3.0, 3.0, -3.0, 3.0][echo_index], 0.0, 22.0 + (2.0 if echo_index >= 2 else 0.0))
		var echo_mesh := CylinderMesh.new()
		echo_mesh.top_radius = 0.42
		echo_mesh.bottom_radius = 0.52
		echo_mesh.height = 0.72
		var echo_visual := MeshInstance3D.new()
		echo_visual.mesh = echo_mesh
		echo_visual.position.y = 0.36
		var echo_material := StandardMaterial3D.new()
		echo_material.albedo_color = [Color(0.35, 0.46, 0.82), Color(0.82, 0.62, 0.24), Color(0.18, 0.72, 0.68), Color(0.62, 0.42, 0.30)][echo_index]
		echo_material.emission_enabled = true
		echo_material.emission = echo_material.albedo_color * 0.35
		echo_visual.material_override = echo_material
		echo_stone.add_child(echo_visual)
		var echo_label := Label3D.new()
		echo_label.text = echo_names[echo_index]
		echo_label.position.y = 1.05
		echo_label.font_size = 18
		echo_stone.add_child(echo_label)
		var echo_hit := CollisionShape3D.new()
		var echo_shape := SphereShape3D.new()
		echo_shape.radius = 0.78
		echo_hit.shape = echo_shape
		echo_hit.position.y = 0.55
		echo_stone.add_child(echo_hit)
		dungeon.add_child(echo_stone)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0.0, 2.8, 12.0)
	glow.light_color = Color(0.10, 0.62, 0.92)
	glow.light_energy = 0.8
	glow.omni_range = 12.0
	dungeon.add_child(glow)
	var title := Label3D.new()
	title.text = "THE SUNKEN SANCTUM"
	title.position = Vector3(0.0, 8.0, 0.0)
	title.font_size = 28
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dungeon.add_child(title)

func timber_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.30, 0.18, 0.09)
	material.roughness = 0.92
	return material

func _add_rock(at: Vector3, dimensions: Vector3) -> void:
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	rock.mesh = mesh
	rock.position = at + Vector3(0, dimensions.y * 0.45, 0)
	rock.scale = dimensions * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.30, 0.32, 0.29)
	rock.material_override = material
	add_child(rock)

func _add_cabin(at: Vector3) -> void:
	var cabin := Node3D.new()
	cabin.name = "RangerCabin"
	cabin.position = at
	add_child(cabin)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(5.0, 3.0, 4.0)
	body.mesh = body_mesh
	body.position.y = 1.5
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.34, 0.20, 0.12)
	wood.roughness = 0.94
	body.material_override = wood
	cabin.add_child(body)
	var foundation := MeshInstance3D.new()
	var foundation_mesh := BoxMesh.new()
	foundation_mesh.size = Vector3(5.35, 0.32, 4.35)
	foundation.mesh = foundation_mesh
	foundation.position.y = 0.16
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.27, 0.29, 0.28)
	foundation.material_override = stone
	cabin.add_child(foundation)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(5.8, 2.0, 4.8)
	roof.mesh = roof_mesh
	roof.position = Vector3(0, 3.8, 0)
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.16, 0.13, 0.12)
	roof_material.roughness = 0.88
	roof.material_override = roof_material
	cabin.add_child(roof)
	var door := MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(0.95, 2.1, 0.12)
	door.mesh = door_mesh
	door.position = Vector3(0, 1.15, 2.06)
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.16, 0.10, 0.07)
	door.material_override = door_mat
	cabin.add_child(door)
	var handle := MeshInstance3D.new()
	var handle_mesh := SphereMesh.new()
	handle_mesh.radius = 0.055
	handle.mesh = handle_mesh
	handle.position = Vector3(0.32, 1.12, 2.15)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.72, 0.57, 0.30)
	handle.material_override = metal
	cabin.add_child(handle)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.29, 0.36)
	glass.metallic = 0.18
	glass.roughness = 0.22
	glass.emission_enabled = true
	glass.emission = Color(0.95, 0.48, 0.16)
	glass.emission_energy_multiplier = 0.32
	for side in [-1.0, 1.0]:
		var window := MeshInstance3D.new()
		var window_mesh := BoxMesh.new()
		window_mesh.size = Vector3(0.95, 0.78, 0.10)
		window.mesh = window_mesh
		window.position = Vector3(side * 1.55, 1.95, 2.06)
		window.material_override = glass
		cabin.add_child(window)
		var sill := MeshInstance3D.new()
		var sill_mesh := BoxMesh.new()
		sill_mesh.size = Vector3(1.12, 0.12, 0.22)
		sill.mesh = sill_mesh
		sill.position = Vector3(side * 1.55, 1.49, 2.10)
		sill.material_override = wood
		cabin.add_child(sill)
	var porch := MeshInstance3D.new()
	var porch_mesh := BoxMesh.new()
	porch_mesh.size = Vector3(3.2, 0.18, 1.45)
	porch.mesh = porch_mesh
	porch.position = Vector3(0, 0.38, 2.55)
	porch.material_override = wood
	cabin.add_child(porch)
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var post_mesh := CylinderMesh.new()
		post_mesh.top_radius = 0.09
		post_mesh.bottom_radius = 0.12
		post_mesh.height = 2.25
		post.mesh = post_mesh
		post.position = Vector3(side * 1.35, 1.48, 3.05)
		post.material_override = wood
		cabin.add_child(post)
	var chimney := MeshInstance3D.new()
	var chimney_mesh := BoxMesh.new()
	chimney_mesh.size = Vector3(0.62, 2.1, 0.62)
	chimney.mesh = chimney_mesh
	chimney.position = Vector3(1.75, 4.35, -0.8)
	chimney.material_override = stone
	cabin.add_child(chimney)
	var sign := Label3D.new()
	sign.text = "RANGER CABIN"
	sign.position = Vector3(0, 3.0, 2.16)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 24
	cabin.add_child(sign)

func _add_lake(at: Vector3) -> void:
	var water := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 17.0
	mesh.bottom_radius = 17.0
	mesh.height = 0.12
	water.mesh = mesh
	water.position = Vector3(at.x, water_surface_height(), at.z)
	var water_material := ShaderMaterial.new()
	water_material.shader = preload("res://shaders/water_surface.gdshader")
	lake_water_material = water_material
	water_material.set_shader_parameter("wave_strength", 0.035)
	water_material.set_shader_parameter("wave_speed", 0.85)
	water.material_override = water_material
	add_child(water)


func _add_lake_dock(center: Vector3) -> void:
	var dock := Node3D.new()
	dock.name = "LakesideTimberDock"
	dock.position = Vector3(center.x, water_surface_height() + 0.18, center.z - 13.0)
	add_child(dock)
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.30, 0.19, 0.11)
	timber.roughness = 0.92
	var dark_wood := StandardMaterial3D.new()
	dark_wood.albedo_color = Color(0.18, 0.12, 0.08)
	dark_wood.roughness = 0.98
	for plank_index in range(12):
		var plank := MeshInstance3D.new()
		var plank_mesh := BoxMesh.new()
		plank_mesh.size = Vector3(3.6, 0.16, 0.72)
		plank.mesh = plank_mesh
		plank.position = Vector3(0.0, 0.0, float(plank_index) * 0.72)
		plank.material_override = timber
		dock.add_child(plank)
	for side in [-1.0, 1.0]:
		for support_index in range(4):
			var support := MeshInstance3D.new()
			var support_mesh := CylinderMesh.new()
			support_mesh.top_radius = 0.12
			support_mesh.bottom_radius = 0.16
			support_mesh.height = 1.65
			support.mesh = support_mesh
			support.position = Vector3(side * 1.45, -0.68, float(support_index) * 2.15 + 0.4)
			support.material_override = dark_wood
			dock.add_child(support)
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.14, 1.1, 0.14)
		post.mesh = post_mesh
		post.position = Vector3(side * 1.58, 0.48, 7.3)
		post.material_override = dark_wood
		dock.add_child(post)
	var end_beam := MeshInstance3D.new()
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = Vector3(3.25, 0.13, 0.14)
	end_beam.mesh = beam_mesh
	end_beam.position = Vector3(0.0, 0.86, 7.3)
	end_beam.material_override = timber
	dock.add_child(end_beam)
	var lantern := OmniLight3D.new()
	lantern.position = Vector3(0.0, 1.12, 7.25)
	lantern.light_color = Color(1.0, 0.61, 0.29)
	lantern.light_energy = 0.55
	lantern.omni_range = 7.0
	dock.add_child(lantern)

func _add_cave_entrance(at: Vector3) -> void:
	var cave := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 4.0
	mesh.height = 5.0
	cave.mesh = mesh
	cave.scale = Vector3(1.5, 0.75, 0.6)
	cave.position = at + Vector3(0, 1.0, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.10, 0.11, 0.12)
	cave.material_override = material
	add_child(cave)

func _spawn_resources() -> void:
	var spots: Array = [
		[Vector3(5, 0, -8), "wood"], [Vector3(-8, 0, 10), "wood"],
		[Vector3(20, 0, 5), "stone"], [Vector3(-18, 0, -12), "stone"],
		[Vector3(-37, 0, 23), "berries"], [Vector3(31, 0, 28), "herb"],
		[Vector3(44, 0, -8), "wood"], [Vector3(-48, 0, -22), "stone"]
	]
	# Deterministic resource fields make exploration worthwhile beyond the starting camp.
	var rng := RandomNumberGenerator.new()
	rng.seed = 684213
	for index in range(56):
		var x := rng.randf_range(-172.0, 172.0)
		var z := rng.randf_range(-172.0, 172.0)
		if Vector2(x, z).length() < 24.0:
			continue
		if Vector2(x + 132.0, z - 18.0).length() < 28.0:
			continue
		var biome := "forest"
		if x > 105.0:
			biome = "desert"
		elif z < -105.0:
			biome = "snow"
		elif x < -105.0:
			biome = "autumn"
		elif z > 105.0:
			biome = "swamp"
		var resource_type := "wood"
		match biome:
			"desert":
				resource_type = "stone" if rng.randf() < 0.78 else "herb"
			"snow":
				resource_type = "stone" if rng.randf() < 0.48 else "wood"
			"autumn":
				resource_type = ["wood", "berries", "herb"][rng.randi_range(0, 2)]
			"swamp":
				resource_type = "herb" if rng.randf() < 0.62 else "berries"
			_:
				resource_type = ["wood", "stone", "berries", "herb"][rng.randi_range(0, 3)]
		spots.append([Vector3(x, 0.0, z), resource_type])
	for index in range(spots.size()):
		var entry: Array = spots[index]
		var resource := StaticBody3D.new()
		resource.set_script(RESOURCE_SCRIPT)
		resource.name = "Resource_%03d_%s" % [index, str(entry[1]).capitalize()]
		resource.set("resource_type", entry[1])
		resource.position = Vector3(entry[0].x, _terrain_height(entry[0].x, entry[0].z), entry[0].z)
		add_child(resource)

func set_quality(preset: int) -> String:
	var names := ["MOBILE", "MEDIUM", "HIGH", "ULTRA"]
	var quality := clampi(preset, 0, 3)
	mobile_quality = quality
	if is_instance_valid(sun):
		sun.shadow_enabled = quality >= 2
		sun.shadow_blur = [0.0, 0.6, 1.2, 2.0][quality]
		sun.directional_shadow_max_distance = [24.0, 38.0, 55.0, 70.0][quality]
	if is_instance_valid(world_environment) and world_environment.environment:
		var environment := world_environment.environment
		environment.fog_enabled = quality >= 1
		environment.fog_density = [0.0028, 0.0024, 0.0020, 0.0018][quality]
		environment.fog_height_enabled = quality >= 1
		environment.fog_height_density = [0.018, 0.024, 0.032, 0.038][quality]
		environment.fog_sun_amount = [0.08, 0.12, 0.18, 0.24][quality]
		environment.ambient_light_energy = [0.48, 0.62, 0.72, 0.82][quality]
		environment.glow_enabled = quality >= 2
		environment.glow_intensity = [0.0, 0.14, 0.24, 0.30][quality]
		environment.glow_strength = [0.0, 0.32, 0.44, 0.52][quality]
		environment.adjustment_enabled = quality >= 1
		environment.adjustment_contrast = [1.0, 1.03, 1.06, 1.08][quality]
		environment.adjustment_saturation = [1.0, 1.04, 1.08, 1.12][quality]
	if is_instance_valid(rain_particles):
		rain_particles.amount = [48, 72, 100, 120][quality]
		rain_particles.speed_scale = [0.82, 0.95, 1.0, 1.05][quality]
	if is_instance_valid(terrain_streamer) and terrain_streamer.has_method("set_quality"):
		terrain_streamer.set_quality(quality)
	return names[quality]

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.set_script(PLAYER_SCRIPT)
	player.name = "Player"
	player.position = Vector3(0, _terrain_height(0.0, 0.0) + 0.12, 0)
	add_child(player)

func _spawn_wildlife() -> void:
	# Keep the starting forest populated while giving each distant biome its own habitat.
	# Distant animals remain dormant through the existing wildlife LOD until approached.
	var habitats := [
		{"center": Vector2(0.0, 0.0), "spread": Vector2(54.0, 54.0), "species": ["deer", "deer", "elk", "rabbit", "fox", "boar", "wolf", "bear"]},
		{"center": Vector2(132.0, 0.0), "spread": Vector2(18.0, 58.0), "species": ["alpaca", "bull", "donkey", "horse"]},
		{"center": Vector2(0.0, -132.0), "spread": Vector2(58.0, 18.0), "species": ["moose", "mountain_goat", "lynx", "husky"]},
		{"center": Vector2(-132.0, 0.0), "spread": Vector2(18.0, 58.0), "species": ["deer", "fox", "bison", "rabbit"]},
		{"center": Vector2(0.0, 132.0), "spread": Vector2(58.0, 18.0), "species": ["moose", "boar", "lynx", "deer"]}
	]
	for habitat in habitats:
		var center: Vector2 = habitat["center"]
		var spread: Vector2 = habitat["spread"]
		for species_name in habitat["species"]:
			var animal := CharacterBody3D.new()
			animal.set_script(WILDLIFE_SCRIPT)
			animal.set("species", species_name)
			animal.set("hostile", species_name in ["wolf", "bear", "boar", "lynx"])
			animal.set("move_speed", 1.8 if species_name in ["deer", "rabbit", "fox", "mountain_goat", "alpaca", "cow", "donkey", "shiba_inu"] else (2.8 if species_name in ["horse", "husky"] else 2.3))
			animal.position = Vector3(center.x + randf_range(-spread.x, spread.x), 5.0, center.y + randf_range(-spread.y, spread.y))
			animal.set("player", player)
			add_child(animal)

func _spawn_guide() -> void:
	var guide := StaticBody3D.new()
	guide.set_script(NPC_SCRIPT)
	guide.name = "FrontierGuide"
	guide.position = Vector3(12, _terrain_height(12, 16) + 0.1, 16)
	guide.set("player", player)
	add_child(guide)

func _setup_streamer() -> void:
	terrain_streamer = Node3D.new()
	terrain_streamer.name = "TerrainStreamer"
	terrain_streamer.set_script(STREAMER_SCRIPT)
	terrain_streamer.set("player", player)
	add_child(terrain_streamer)
	# Re-apply the selected preset after the streamer creates its first chunks.
	if terrain_streamer.has_method("set_quality"):
		terrain_streamer.call("set_quality", mobile_quality)
	_restore_saved_structures()

func surface_audio_at(pos: Vector3) -> String:
	if is_in_water(pos):
		return "water"
	if absf(pos.x + 132.0) < 38.0 and absf(pos.z - 18.0) < 34.0:
		return "wood"
	if absf(pos.x - 132.0) < 20.0 and absf(pos.z + 78.0) < 42.0:
		return "stone"
	var biome := "forest"
	if pos.x > 105.0:
		biome = "desert"
	elif pos.z < -105.0:
		biome = "snow"
	elif pos.x < -105.0:
		biome = "autumn"
	elif pos.z > 105.0:
		biome = "swamp"
	match biome:
		"desert": return "sand"
		"snow": return "snow"
		"autumn": return "leaves"
		"swamp": return "mud"
		_: return "grass"

func water_surface_height() -> float:
	return _terrain_height(-42.0, 28.0) + _lake_basin_depth(-42.0, 28.0) + 0.26

func is_in_water(pos: Vector3) -> bool:
	var lake_center := Vector2(-42.0, 28.0)
	var water_y := water_surface_height()
	return Vector2(pos.x, pos.z).distance_to(lake_center) < 16.0 and pos.y < water_y + 1.2 and pos.y > _terrain_height(pos.x, pos.z) - 0.35

func is_underwater(pos: Vector3) -> bool:
	# The caller supplies Arin's head/face position, not the feet.
	return is_in_water(pos) and pos.y < water_surface_height() - 0.12

func _setup_lightning() -> void:
	lightning_light = OmniLight3D.new()
	lightning_light.name = "DistantStormFlash"
	lightning_light.light_color = Color(0.72, 0.84, 1.0)
	lightning_light.light_energy = 0.0
	lightning_light.omni_range = 58.0
	lightning_light.shadow_enabled = false
	lightning_light.visible = false
	add_child(lightning_light)

func _setup_rain() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.name = "RainParticles"
	rain_particles.amount = 90
	rain_particles.lifetime = 1.1
	rain_particles.emitting = false
	rain_particles.visibility_aabb = AABB(Vector3(-22, -15, -22), Vector3(44, 30, 44))
	var process_material := ParticleProcessMaterial.new()
	process_material.direction = Vector3(0, -1, 0)
	process_material.spread = 5.0
	process_material.initial_velocity_min = 14.0
	process_material.initial_velocity_max = 20.0
	process_material.gravity = Vector3(0, -9.8, 0)
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process_material.emission_box_extents = Vector3(18, 1, 18)
	rain_particles.process_material = process_material
	var drop := QuadMesh.new()
	drop.size = Vector2(0.025, 0.38)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.62, 0.78, 0.9, 0.65)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = material
	rain_particles.draw_pass_1 = drop
	add_child(rain_particles)

func place_campfire(at: Vector3) -> bool:
	if int(GameState.inventory.get("campfire_kit", 0)) <= 0:
		GameState.notification.emit("Craft a campfire kit first.")
		return false
	GameState.inventory["campfire_kit"] = int(GameState.inventory["campfire_kit"]) - 1
	GameState.inventory_changed.emit()
	var fire := Node3D.new()
	fire.set_script(CAMPFIRE_SCRIPT)
	fire.position = at
	add_child(fire)
	GameState.placed_structures.append({"kind": "campfire", "position": [at.x, at.y, at.z]})
	GameState.unlock_achievement("first_campfire")
	GameState.notification.emit("Campfire placed. Tap INTERACT beside it to rest.")
	return true

func place_shelter(at: Vector3) -> bool:
	if int(GameState.inventory.get("shelter_kit", 0)) <= 0:
		GameState.notification.emit("Craft a field shelter kit first.")
		return false
	GameState.inventory["shelter_kit"] = int(GameState.inventory["shelter_kit"]) - 1
	GameState.inventory_changed.emit()
	var shelter := Node3D.new()
	shelter.set_script(SHELTER_SCRIPT)
	shelter.position = at
	add_child(shelter)
	GameState.placed_structures.append({"kind": "shelter", "position": [at.x, at.y, at.z]})
	GameState.unlock_achievement("first_shelter")
	GameState.notification.emit("Field shelter built. Interact with it to rest.")
	return true

func _restore_saved_structures() -> void:
	for structure in get_tree().get_nodes_in_group("player_structure"):
		structure.queue_free()
	for entry in GameState.placed_structures:
		var saved_position: Array = entry.get("position", [])
		if saved_position.size() != 3:
			continue
		var at := Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
		var kind := str(entry.get("kind", ""))
		var placed := Node3D.new()
		if kind == "campfire":
			placed.set_script(CAMPFIRE_SCRIPT)
		elif kind == "shelter":
			placed.set_script(SHELTER_SCRIPT)
		else:
			continue
		placed.position = at
		add_child(placed)

func restore_saved_structures() -> void:
	_restore_saved_structures()

func _build_trails() -> void:
	var routes := [
		[Vector3(0, 0, 0), Vector3(12, 0, 16), Vector3(9, 0, 13)],
		[Vector3(0, 0, 0), Vector3(-42, 0, 28)],
		[Vector3(12, 0, 16), Vector3(55, 0, -48)]
	]
	var transforms: Array[Transform3D] = []
	for route in routes:
		for segment in range(route.size() - 1):
			var start: Vector3 = route[segment]
			var finish: Vector3 = route[segment + 1]
			var distance := start.distance_to(finish)
			var steps := maxi(1, ceili(distance / 3.0))
			for step in range(steps):
				var t := (float(step) + 0.5) / float(steps)
				var point := start.lerp(finish, t)
				var next_point := start.lerp(finish, minf(1.0, t + 0.02))
				var direction := (next_point - point).normalized()
				var at := Vector3(point.x, _terrain_height(point.x, point.z) + 0.035, point.z)
				var basis := Basis.looking_at(direction, Vector3.UP).scaled(Vector3(2.2, 0.07, distance / float(steps) * 1.05))
				transforms.append(Transform3D(basis, at))
	var mesh := BoxMesh.new()
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
	var trail := MultiMeshInstance3D.new()
	trail.name = "WildernessTrails"
	trail.multimesh = multimesh
	var gravel := StandardMaterial3D.new()
	gravel.albedo_color = Color(0.38, 0.34, 0.27)
	gravel.roughness = 1.0
	trail.material_override = gravel
	add_child(trail)
