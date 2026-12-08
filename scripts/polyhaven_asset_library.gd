extends RefCounted
class_name PolyHavenAssetLibrary

static var _manifest_loaded := false
static var _asset_manifest: Dictionary = {}
static var _texture_manifest: Dictionary = {}

static func _load_manifest() -> void:
	if _manifest_loaded:
		return
	_manifest_loaded = true
	var manifest_path := "res://assets/polyhaven/manifest.json"
	if not FileAccess.file_exists(manifest_path):
		return
	var file := FileAccess.open(manifest_path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var assets = parsed.get("assets", {})
	var textures = parsed.get("textures", {})
	if typeof(assets) == TYPE_DICTIONARY:
		_asset_manifest = assets
	if typeof(textures) == TYPE_DICTIONARY:
		_texture_manifest = textures

static func instantiate_asset(asset_id: String) -> Node3D:
	_load_manifest()
	var entry = _asset_manifest.get(asset_id, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return null
	var scene_path := str(entry.get("scene", ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return null
	var packed = ResourceLoader.load(scene_path)
	if not packed is PackedScene:
		return null
	var instance = packed.instantiate()
	if instance is Node3D:
		return instance
	var wrapper := Node3D.new()
	wrapper.add_child(instance)
	return wrapper

static func texture_for_biome(biome: String, map_name := "Diffuse", variant := 0) -> Texture2D:
	_load_manifest()
	var matches: Array = []
	for entry in _texture_manifest.values():
		if typeof(entry) != TYPE_DICTIONARY or str(entry.get("biome", "")) != biome:
			continue
		var maps = entry.get("maps", {})
		if typeof(maps) != TYPE_DICTIONARY:
			continue
		var path := str(maps.get(map_name, ""))
		if not path.is_empty() and ResourceLoader.exists(path):
			matches.append(path)
	if variant < 0 or variant >= matches.size():
		return null
	var loaded = ResourceLoader.load(str(matches[variant]))
	return loaded if loaded is Texture2D else null

static func available_assets() -> PackedStringArray:
	_load_manifest()
	var ids := PackedStringArray()
	for key in _asset_manifest.keys():
		ids.append(str(key))
	return ids

static func available_textures() -> PackedStringArray:
	_load_manifest()
	var ids := PackedStringArray()
	for key in _texture_manifest.keys():
		ids.append(str(key))
	return ids
