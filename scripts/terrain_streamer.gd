extends Node3D

const CHUNK_SIZE := 64.0
const VIEW_RADIUS := 1
const RESOLUTION := 16
const TREES_PER_CHUNK := 42
const GRASS_CLUMPS_PER_CHUNK := 760
const SHRUBS_PER_CHUNK := 40
const FLOWER_PATCHES_PER_CHUNK := 30
const ROCKS_PER_CHUNK := 18
const FALLEN_LOGS_PER_CHUNK := 7
const MUSHROOM_CLUSTERS_PER_CHUNK := 10
const GRASS_WIND_SHADER = preload("res://shaders/grass_wind.gdshader")
const LEAF_WIND_SHADER = preload("res://shaders/leaf_wind.gdshader")
const POLYHAVEN_ASSET_LIBRARY = preload("res://scripts/polyhaven_asset_library.gd")
const TERRAIN_SURFACE_SHADER = preload("res://shaders/terrain_surface.gdshader")
const BARK_DETAIL_SHADER = preload("res://shaders/bark_detail.gdshader")
const BIOME_GROUND_SHADERS = {
	"forest": preload("res://shaders/biomes/forest_ground.gdshader"),
	"desert": preload("res://shaders/biomes/desert_ground.gdshader"),
	"snow": preload("res://shaders/biomes/snow_ground.gdshader"),
	"autumn": preload("res://shaders/biomes/autumn_ground.gdshader"),
	"swamp": preload("res://shaders/biomes/swamp_ground.gdshader")
}
const BIOME_FOLIAGE_SHADERS = {
	"forest": preload("res://shaders/biomes/forest_foliage.gdshader"),
	"desert": preload("res://shaders/biomes/desert_foliage.gdshader"),
	"snow": preload("res://shaders/biomes/snow_foliage.gdshader"),
	"autumn": preload("res://shaders/biomes/autumn_foliage.gdshader"),
	"swamp": preload("res://shaders/biomes/swamp_foliage.gdshader")
}

var player: Node3D
var noise := FastNoiseLite.new()
var chunks: Dictionary = {}
var refresh_timer := 0.0
var quality_level := 0
var weather_wetness := 0.0

func _ready() -> void:
	noise.seed = 73291
	noise.frequency = 0.018
	_refresh_chunks()

func _process(delta: float) -> void:
	refresh_timer += delta
	if refresh_timer >= 0.7:
		refresh_timer = 0.0
		_refresh_chunks()

func _biome_at(x: float, z: float) -> String:
	if x > 105.0:
		return "desert"
	if z < -105.0:
		return "snow"
	if x < -105.0:
		return "autumn"
	if z > 105.0:
		return "swamp"
	return "forest"

func _height(x: float, z: float) -> float:
	return noise.get_noise_2d(x, z) * 4.0 - _lake_basin_depth(x, z)

func _lake_basin_depth(x: float, z: float) -> float:
	var distance := Vector2(x + 42.0, z - 28.0).length()
	if distance >= 17.0:
		return 0.0
	return 2.6 * pow(1.0 - distance / 17.0, 1.35)

func _is_lake_water(x: float, z: float) -> bool:
	return Vector2(x + 42.0, z - 28.0).length() < 16.0

func _key(pos: Vector3) -> Vector2i:
	return Vector2i(floori(pos.x / CHUNK_SIZE), floori(pos.z / CHUNK_SIZE))

func _refresh_chunks() -> void:
	if not is_instance_valid(player):
		return
	var center := _key(player.global_position)
	var required: Dictionary = {}
	for z in range(center.y - VIEW_RADIUS, center.y + VIEW_RADIUS + 1):
		for x in range(center.x - VIEW_RADIUS, center.x + VIEW_RADIUS + 1):
			var key := Vector2i(x, z)
			required[key] = true
			if not chunks.has(key):
				chunks[key] = _make_chunk(key)
	for key in chunks.keys():
		if not required.has(key):
			var old: Node = chunks[key]
			if is_instance_valid(old):
				old.queue_free()
			chunks.erase(key)

func _make_chunk(key: Vector2i) -> Node3D:
	var chunk := StaticBody3D.new()
	chunk.name = "Terrain_%d_%d" % [key.x, key.y]
	chunk.position = Vector3(key.x * CHUNK_SIZE, 0, key.y * CHUNK_SIZE)
	add_child(chunk)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(RESOLUTION):
		for x in range(RESOLUTION):
			var x0 := float(x) / RESOLUTION * CHUNK_SIZE
			var z0 := float(z) / RESOLUTION * CHUNK_SIZE
			var x1 := float(x + 1) / RESOLUTION * CHUNK_SIZE
			var z1 := float(z + 1) / RESOLUTION * CHUNK_SIZE
			var a := Vector3(x0, _height(chunk.position.x + x0, chunk.position.z + z0), z0)
			var b := Vector3(x1, _height(chunk.position.x + x1, chunk.position.z + z0), z0)
			var c := Vector3(x0, _height(chunk.position.x + x0, chunk.position.z + z1), z1)
			var d := Vector3(x1, _height(chunk.position.x + x1, chunk.position.z + z1), z1)
			for point in [a, c, b, b, c, d]:
				surface.set_uv(Vector2((chunk.position.x + point.x) * 0.045, (chunk.position.z + point.z) * 0.045))
				var elevation := clampf(point.y / 8.0, -0.2, 0.35)
				surface.set_color(Color(0.16 + elevation * 0.18, 0.29 + elevation * 0.20, 0.12 + elevation * 0.08))
				surface.add_vertex(point)
	surface.generate_normals()
	var terrain_mesh := surface.commit()
	var view := MeshInstance3D.new()
	view.mesh = terrain_mesh
	var biome_name := _biome_at(chunk.position.x + CHUNK_SIZE * 0.5, chunk.position.z + CHUNK_SIZE * 0.5)
	var ground_mat := ShaderMaterial.new()
	ground_mat.shader = BIOME_GROUND_SHADERS[biome_name]
	ground_mat.set_shader_parameter("rain_wetness", weather_wetness)
	var imported_ground: Texture2D = POLYHAVEN_ASSET_LIBRARY.texture_for_biome(biome_name, "Diffuse", 0)
	var secondary_ground: Texture2D = POLYHAVEN_ASSET_LIBRARY.texture_for_biome(biome_name, "Diffuse", 1)
	var imported_roughness: Texture2D = POLYHAVEN_ASSET_LIBRARY.texture_for_biome(biome_name, "Rough", 0)
	var imported_normal: Texture2D = POLYHAVEN_ASSET_LIBRARY.texture_for_biome(biome_name, "Normal", 0)
	if imported_ground != null:
		ground_mat.set_shader_parameter("ground_texture", imported_ground)
		ground_mat.set_shader_parameter("use_ground_texture", true)
	if secondary_ground != null:
		ground_mat.set_shader_parameter("ground_texture_secondary", secondary_ground)
		ground_mat.set_shader_parameter("use_ground_texture_secondary", true)
	if imported_roughness != null and imported_normal != null:
		ground_mat.set_shader_parameter("ground_roughness_texture", imported_roughness)
		ground_mat.set_shader_parameter("ground_normal_texture", imported_normal)
		ground_mat.set_shader_parameter("use_ground_pbr", true)
	view.material_override = ground_mat
	chunk.add_child(view)
	var collision := CollisionShape3D.new()
	collision.shape = terrain_mesh.create_trimesh_shape()
	chunk.add_child(collision)
	_add_trees(chunk, key)
	_add_grass(chunk, key)
	_add_undergrowth(chunk, key)
	_add_imported_asset_scatter(chunk, key)
	_add_forest_floor_details(chunk, key)
	_apply_quality(chunk)
	return chunk


func _add_imported_asset_scatter(chunk: Node3D, key: Vector2i) -> void:
	# Keep imported high-detail props sparse: two authored models per chunk.
	# This avoids turning a mobile scene into hundreds of separate draw calls.
	var available := POLYHAVEN_ASSET_LIBRARY.available_assets()
	if available.is_empty():
		return
	var candidates := ["tree_stump_01", "tree_stump_02", "pine_roots", "fern_02", "grass_medium_01", "grass_medium_02", "pine_sapling_medium", "pine_sapling_small", "fir_sapling_medium", "tree_small_02", "jacaranda_tree", "shrub_01", "shrub_02", "shrub_03", "shrub_04", "flower_gazania", "flower_ursinia", "flower_heliophila", "boulder_01", "rock_moss_set_01", "rock_07", "dead_tree_trunk_02", "dead_quiver_trunk", "tree_stump_02", "namaqualand_boulder_04", "namaqualand_boulder_06", "namaqualand_cliff_01", "rock_moss_set_02"]
	var usable_candidates: Array[String] = []
	for candidate in candidates:
		if available.has(candidate):
			usable_candidates.append(candidate)
	if usable_candidates.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(key.x * 15485863 + key.y * 32452843) + 8123
	# Three real imported props per streamed chunk add richer close/mid-ground silhouettes.
	for index in range(3):
		var asset_id: String = usable_candidates[rng.randi_range(0, usable_candidates.size() - 1)]
		var instance: Node3D = POLYHAVEN_ASSET_LIBRARY.instantiate_asset(asset_id)
		if instance == null:
			continue
		var px := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var pz := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		if _is_lake_water(wx, wz):
			instance.free()
			continue
		instance.name = "Imported_" + asset_id
		instance.position = Vector3(px, _height(wx, wz), pz)
		instance.rotation.y = rng.randf_range(0.0, TAU)
		var scale_factor := rng.randf_range(0.62, 1.28)
		instance.scale = Vector3.ONE * scale_factor
		chunk.add_child(instance)

func _add_trees(chunk: Node3D, key: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(key.x * 73856093 + key.y * 19349663) + 47291
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.12
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 3.2
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 2.0
	var trunk_transforms: Array[Transform3D] = []
	var crown_transforms: Array[Transform3D] = []
	var crown_colors: Array[Color] = []
	for i in range(TREES_PER_CHUNK):
		var px := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var pz := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		if Vector2(wx, wz).length() < 14.0 or _is_lake_water(wx, wz):
			continue
		var scale_factor := rng.randf_range(0.78, 1.55)
		var base := Vector3(px, _height(wx, wz), pz)
		var yaw := rng.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_factor)
		trunk_transforms.append(Transform3D(basis, base + Vector3(0, 1.6 * scale_factor, 0)))
		for cluster in range(4):
			var canopy_spread := 0.72 if cluster == 0 else 0.92
			var offset := Vector3(rng.randf_range(-canopy_spread, canopy_spread), rng.randf_range(2.35, 4.05), rng.randf_range(-canopy_spread, canopy_spread)) * scale_factor
			var crown_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(rng.randf_range(0.78, 1.24), rng.randf_range(0.82, 1.28), rng.randf_range(0.78, 1.24)) * scale_factor)
			crown_transforms.append(Transform3D(crown_basis, base + offset))
			var green := rng.randf_range(0.20, 0.42)
			crown_colors.append(Color(rng.randf_range(0.07, 0.16), green, rng.randf_range(0.08, 0.17)))
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = trunk_transforms.size()
	for i in range(trunk_transforms.size()):
		trunks.set_instance_transform(i, trunk_transforms[i])
	var trunk_node := MultiMeshInstance3D.new()
	trunk_node.multimesh = trunks
	var bark := ShaderMaterial.new()
	bark.shader = BARK_DETAIL_SHADER
	trunk_node.material_override = bark
	chunk.add_child(trunk_node)
	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.use_colors = true
	crowns.mesh = crown_mesh
	crowns.instance_count = crown_transforms.size()
	for i in range(crown_transforms.size()):
		crowns.set_instance_transform(i, crown_transforms[i])
		crowns.set_instance_color(i, crown_colors[i])
	var crown_node := MultiMeshInstance3D.new()
	crown_node.multimesh = crowns
	var foliage_material := ShaderMaterial.new()
	var biome_name := _biome_at(chunk.position.x + CHUNK_SIZE * 0.5, chunk.position.z + CHUNK_SIZE * 0.5)
	foliage_material.shader = BIOME_FOLIAGE_SHADERS[biome_name]
	foliage_material.set_shader_parameter("wind_strength", 0.085)
	foliage_material.set_shader_parameter("wind_speed", 0.82)
	crown_node.material_override = foliage_material
	chunk.add_child(crown_node)

func _add_grass(chunk: Node3D, key: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(key.x * 83492791 + key.y * 297121507) + 9187
	var blade := QuadMesh.new()
	blade.size = Vector2(0.30, 1.02)
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in range(GRASS_CLUMPS_PER_CHUNK):
		var px := rng.randf_range(0.5, CHUNK_SIZE - 0.5)
		var pz := rng.randf_range(0.5, CHUNK_SIZE - 0.5)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		# Keep only a tiny clear spot at spawn and keep vegetation out of the lake.
		if Vector2(wx, wz).length() < 0.42 or _is_lake_water(wx, wz):
			continue
		var base := Vector3(px, _height(wx, wz) + 0.51, pz)
		for blade_index in range(3):
			var yaw := rng.randf_range(0.0, TAU)
			var scale_factor := rng.randf_range(0.72, 1.42)
			var basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale_factor, scale_factor, scale_factor))
			transforms.append(Transform3D(basis, base + Vector3(rng.randf_range(-0.14, 0.14), 0.0, rng.randf_range(-0.14, 0.14))))
			colors.append(Color(rng.randf_range(0.14, 0.30), rng.randf_range(0.34, 0.62), rng.randf_range(0.08, 0.22)))
	# Extra close-range grass keeps the foreground lush instead of leaving a bare ring around the explorer.
	if is_instance_valid(player) and player.global_position.x >= chunk.position.x - 9.0 and player.global_position.x <= chunk.position.x + CHUNK_SIZE + 9.0 and player.global_position.z >= chunk.position.z - 9.0 and player.global_position.z <= chunk.position.z + CHUNK_SIZE + 9.0:
		for near_index in range(300):
			var angle := rng.randf_range(0.0, TAU)
			var radius := sqrt(rng.randf()) * 10.5
			var px := player.global_position.x - chunk.position.x + cos(angle) * radius
			var pz := player.global_position.z - chunk.position.z + sin(angle) * radius
			if px < 0.5 or px > CHUNK_SIZE - 0.5 or pz < 0.5 or pz > CHUNK_SIZE - 0.5:
				continue
			var wx := chunk.position.x + px
			var wz := chunk.position.z + pz
			if _is_lake_water(wx, wz):
				continue
			var base := Vector3(px, _height(wx, wz) + 0.51, pz)
			for blade_index in range(3):
				var yaw := rng.randf_range(0.0, TAU)
				var scale_factor := rng.randf_range(0.78, 1.38)
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_factor)
				transforms.append(Transform3D(basis, base + Vector3(rng.randf_range(-0.14, 0.14), 0.0, rng.randf_range(-0.14, 0.14))))
				colors.append(Color(rng.randf_range(0.14, 0.30), rng.randf_range(0.34, 0.62), rng.randf_range(0.08, 0.22)))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = blade
	multi.instance_count = transforms.size()
	multi.custom_aabb = AABB(Vector3(0.0, -5.0, 0.0), Vector3(CHUNK_SIZE, 12.0, CHUNK_SIZE))
	for i in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
		multi.set_instance_color(i, colors[i])
	var grass := MultiMeshInstance3D.new()
	grass.name = "DetailedGrass"
	grass.multimesh = multi
	var grass_material := ShaderMaterial.new()
	grass_material.shader = GRASS_WIND_SHADER
	grass_material.set_shader_parameter("wind_strength", 0.16)
	grass_material.set_shader_parameter("wind_speed", 1.12)
	grass.material_override = grass_material
	chunk.add_child(grass)


func _add_undergrowth(chunk: Node3D, key: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(key.x * 19349663 + key.y * 83492791) + 6317
	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 0.5
	shrub_mesh.height = 1.0
	var shrub_multi := MultiMesh.new()
	shrub_multi.transform_format = MultiMesh.TRANSFORM_3D
	shrub_multi.use_colors = true
	shrub_multi.mesh = shrub_mesh
	shrub_multi.instance_count = SHRUBS_PER_CHUNK
	for i in range(SHRUBS_PER_CHUNK):
		var px := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var pz := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		if _is_lake_water(wx, wz):
			shrub_multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -100, 0)))
			continue
		var scale_xz := rng.randf_range(0.38, 0.82)
		var scale_y := rng.randf_range(0.30, 0.68)
		var at := Vector3(px, _height(wx, wz) + scale_y * 0.42, pz)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_xz, scale_y, scale_xz))
		shrub_multi.set_instance_transform(i, Transform3D(basis, at))
		shrub_multi.set_instance_color(i, Color(rng.randf_range(0.08, 0.18), rng.randf_range(0.22, 0.38), rng.randf_range(0.07, 0.16)))
	var shrubs := MultiMeshInstance3D.new()
	shrubs.name = "ForestUndergrowth"
	shrubs.multimesh = shrub_multi
	var shrub_material := StandardMaterial3D.new()
	shrub_material.vertex_color_use_as_albedo = true
	shrub_material.roughness = 0.96
	shrubs.material_override = shrub_material
	chunk.add_child(shrubs)
	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.12
	flower_mesh.height = 0.22
	var flower_multi := MultiMesh.new()
	flower_multi.transform_format = MultiMesh.TRANSFORM_3D
	flower_multi.use_colors = true
	flower_multi.mesh = flower_mesh
	flower_multi.instance_count = FLOWER_PATCHES_PER_CHUNK
	var flower_colors := [Color(0.94, 0.78, 0.32), Color(0.86, 0.83, 0.76), Color(0.82, 0.48, 0.60), Color(0.72, 0.67, 0.88)]
	for i in range(FLOWER_PATCHES_PER_CHUNK):
		var px := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var pz := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		if _is_lake_water(wx, wz):
			flower_multi.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -100, 0)))
			continue
		var scale_factor := rng.randf_range(0.55, 1.25)
		var at := Vector3(px, _height(wx, wz) + 0.13, pz)
		flower_multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_factor, scale_factor, scale_factor)), at))
		flower_multi.set_instance_color(i, flower_colors[rng.randi_range(0, flower_colors.size() - 1)])
	var flowers := MultiMeshInstance3D.new()
	flowers.name = "WildflowerPatches"
	flowers.multimesh = flower_multi
	var flower_material := StandardMaterial3D.new()
	flower_material.vertex_color_use_as_albedo = true
	flower_material.roughness = 0.72
	flowers.material_override = flower_material
	chunk.add_child(flowers)


func _add_forest_floor_details(chunk: Node3D, key: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(key.x * 92837111 + key.y * 689287499) + 44119

	# Irregular mossy stones, rendered as one batched mesh.
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.5
	rock_mesh.height = 1.0
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.use_colors = true
	rocks.mesh = rock_mesh
	rocks.instance_count = ROCKS_PER_CHUNK
	for i in range(ROCKS_PER_CHUNK):
		var px := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var pz := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		if _is_lake_water(wx, wz):
			rocks.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -100, 0)))
			continue
		var sx := rng.randf_range(0.22, 0.85)
		var sy := rng.randf_range(0.18, 0.58)
		var sz := rng.randf_range(0.24, 0.78)
		var at := Vector3(px, _height(wx, wz) + sy * 0.32, pz)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sz))
		rocks.set_instance_transform(i, Transform3D(basis, at))
		var shade := rng.randf_range(0.25, 0.48)
		rocks.set_instance_color(i, Color(shade * 0.88, shade, shade * 0.91))
	var rock_node := MultiMeshInstance3D.new()
	rock_node.name = "MossyFieldStones"
	rock_node.multimesh = rocks
	var rock_material := StandardMaterial3D.new()
	rock_material.vertex_color_use_as_albedo = true
	rock_material.roughness = 1.0
	rock_node.material_override = rock_material
	chunk.add_child(rock_node)

	# Fallen timber with tapered-looking ends and varied lengths.
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.19
	log_mesh.bottom_radius = 0.25
	log_mesh.height = 1.0
	var logs := MultiMesh.new()
	logs.transform_format = MultiMesh.TRANSFORM_3D
	logs.mesh = log_mesh
	logs.instance_count = FALLEN_LOGS_PER_CHUNK
	for i in range(FALLEN_LOGS_PER_CHUNK):
		var px := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var pz := rng.randf_range(3.0, CHUNK_SIZE - 3.0)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		if _is_lake_water(wx, wz):
			logs.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -100, 0)))
			continue
		var length := rng.randf_range(1.5, 3.8)
		var yaw := rng.randf_range(0.0, TAU)
		var axis := Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, PI * 0.5)
		var basis := axis.scaled(Vector3(1.0, length, 1.0))
		var at := Vector3(px, _height(wx, wz) + 0.22, pz)
		logs.set_instance_transform(i, Transform3D(basis, at))
	var log_node := MultiMeshInstance3D.new()
	log_node.name = "FallenForestTimber"
	log_node.multimesh = logs
	var log_material := StandardMaterial3D.new()
	log_material.albedo_color = Color(0.24, 0.13, 0.075)
	log_material.roughness = 0.98
	log_node.material_override = log_material
	chunk.add_child(log_node)

	# Small mushroom groups add readable ground-level detail.
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.035
	stem_mesh.bottom_radius = 0.05
	stem_mesh.height = 0.18
	var cap_mesh := SphereMesh.new()
	cap_mesh.radius = 0.12
	cap_mesh.height = 0.11
	var stems := MultiMesh.new()
	stems.transform_format = MultiMesh.TRANSFORM_3D
	stems.mesh = stem_mesh
	var caps := MultiMesh.new()
	caps.transform_format = MultiMesh.TRANSFORM_3D
	caps.use_colors = true
	caps.mesh = cap_mesh
	var mushroom_count := MUSHROOM_CLUSTERS_PER_CHUNK * 3
	stems.instance_count = mushroom_count
	caps.instance_count = mushroom_count
	for i in range(mushroom_count):
		var px := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var pz := rng.randf_range(1.0, CHUNK_SIZE - 1.0)
		var wx := chunk.position.x + px
		var wz := chunk.position.z + pz
		if _is_lake_water(wx, wz):
			stems.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -100, 0)))
			caps.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0, -100, 0)))
			continue
		var scale_factor := rng.randf_range(0.65, 1.25)
		var ground_y := _height(wx, wz)
		var at := Vector3(px, ground_y + 0.09 * scale_factor, pz)
		stems.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_factor), at))
		var cap_at := at + Vector3(0.0, 0.12 * scale_factor, 0.0)
		caps.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_factor), cap_at))
		var cap_color := Color(0.62, 0.24, 0.16) if rng.randf() > 0.42 else Color(0.72, 0.63, 0.43)
		caps.set_instance_color(i, cap_color)
	var mushroom_stems := MultiMeshInstance3D.new()
	mushroom_stems.name = "MushroomStems"
	mushroom_stems.multimesh = stems
	var stem_material := StandardMaterial3D.new()
	stem_material.albedo_color = Color(0.78, 0.72, 0.58)
	mushroom_stems.material_override = stem_material
	chunk.add_child(mushroom_stems)
	var mushroom_caps := MultiMeshInstance3D.new()
	mushroom_caps.name = "MushroomCaps"
	mushroom_caps.multimesh = caps
	var cap_material := StandardMaterial3D.new()
	cap_material.vertex_color_use_as_albedo = true
	cap_material.roughness = 0.78
	mushroom_caps.material_override = cap_material
	chunk.add_child(mushroom_caps)

func set_quality(level: int) -> void:
	quality_level = clampi(level, 0, 3)
	for chunk in chunks.values():
		if is_instance_valid(chunk):
			_apply_quality(chunk)

func set_weather_wetness(amount: float) -> void:
	weather_wetness = clampf(amount, 0.0, 1.0)
	for chunk in chunks.values():
		if not is_instance_valid(chunk):
			continue
		for child in chunk.get_children():
			if child is MeshInstance3D and child.material_override is ShaderMaterial:
				var material := child.material_override as ShaderMaterial
				material.set_shader_parameter("rain_wetness", weather_wetness)

func _apply_quality(chunk: Node3D) -> void:
	var factors := [0.42, 0.62, 0.82, 1.0]
	var factor: float = factors[quality_level]
	for child in chunk.get_children():
		if child is MultiMeshInstance3D and child.multimesh:
			var instance_factor := maxf(factor, 0.90) if child.name == "DetailedGrass" else factor
			child.multimesh.visible_instance_count = int(child.multimesh.instance_count * instance_factor)
