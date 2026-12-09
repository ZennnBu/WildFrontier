extends CharacterBody3D
class_name FrontierPlayer

const WALK_SPEED := 4.8
const SPRINT_SPEED := 7.2
const JUMP_VELOCITY := 5.2
var MOUSE_SENSITIVITY := 0.0025
var TOUCH_SENSITIVITY := 0.004
var camera_sensitivity_multiplier := 1.0
const SETTINGS_SCRIPT = preload("res://scripts/frontier_settings.gd")
const JOURNAL_SCRIPT = preload("res://scripts/frontier_journal.gd")
const JOYSTICK_SCRIPT = preload("res://scripts/virtual_joystick.gd")
const IMPORTED_RIG_LIBRARY = preload("res://scripts/imported_rig_library.gd")
const STAT_COMPONENT_SCRIPT = preload("res://addons/stats_skills_lite/stats_component_lite.gd")
const STAT_DEFINITION_SCRIPT = preload("res://addons/stats_skills_lite/stat_definition_lite.gd")
const EQUIPMENT_RIG_SCRIPT = preload("res://addons/equipment_lite/equipment_lite.gd")
const EQUIPMENT_ITEM_SCRIPT = preload("res://addons/equipment_lite/item_resource.gd")
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var underwater_environment: Environment
var joystick: Control
var first_person := false
var jump_requested := false
var jump_buffer_timer := 0.0
var coyote_timer := 0.0
var action_animation_timer := 0.0
var action_animation_duration := 0.0
var action_animation_state := ""
var sprint_requested := false
var sprint_toggled := false
var hud_label: Label
var quest_tracker_label: Label
var notice_label: Label
var context_button: Button
var action_menu: PopupMenu
var context_scan_timer := 0.0
var visual_root: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var walk_clock := 0.0
var settings_quality := 0
var hud_refresh_timer := 0.0
var was_grounded := true
var landing_bounce := 0.0
var animation_blend := 0.0
var torso_visual: MeshInstance3D
var head_visual: MeshInstance3D
var weapon_equipped := false
var character_stats: Node
var equipment_rig: Node
var hatchet_item: Resource
var attack_cooldown := 0.0
var equipped_tool: Node3D
var player_skeleton: Skeleton3D
var limb_bone_indices: Dictionary = {}
var imported_character: Node3D
var imported_animation_player: AnimationPlayer
var imported_skeleton: Skeleton3D
var tool_attachment: BoneAttachment3D
var imported_animation_state := ""
var perf_label: Label
var perf_refresh_timer := 0.0
var footstep_timer := 0.0
var movement_turn_amount := 0.0
var locomotion_intensity := 0.0
var idle_animation_clock := 0.0
var crouch_toggled := false
var dodge_requested := false
var dodge_timer := 0.0
var dodge_cooldown := 0.0
var dodge_direction := Vector3.ZERO
var oxygen := 100.0
var oxygen_damage_timer := 0.0
var underwater := false
var was_swimming := false
var _last_underwater_audio_state := false
var _camera_touch_indices: Dictionary = {}
var mobile_control_nodes: Array[Control] = []
var control_edit_mode := false
var control_drag_node: Control
var control_drag_pointer := Vector2.ZERO
var control_drag_offset := Vector2.ZERO
var control_drag_size := Vector2.ZERO
var default_mobile_control_layout: Dictionary = {}
var control_scale := 1.0
var control_opacity := 0.92
const CONTROL_LAYOUT_PATH := "user://wild_frontier_controls.cfg"
var oxygen_bar: ProgressBar
var oxygen_caption: Label
var player_collision: CollisionShape3D
var player_capsule: CapsuleShape3D

func _ready() -> void:
	add_to_group("player")
	if DisplayServer.is_touchscreen_available():
		Input.emulate_mouse_from_touch = false
	_build_body()
	_setup_character_systems()
	floor_snap_length = 0.72
	floor_max_angle = deg_to_rad(58.0)
	safe_margin = 0.025
	_build_camera()
	_build_mobile_hud()
	GameState.notification.connect(_show_notice)
	GameState.stats_changed.connect(_refresh_hud)
	GameState.inventory_changed.connect(_refresh_hud)
	GameState.inventory_changed.connect(refresh_backpack_appearance)
	_refresh_hud()

func _setup_character_systems() -> void:
	character_stats = Node.new()
	character_stats.name = "CharacterStats"
	character_stats.set_script(STAT_COMPONENT_SCRIPT)
	add_child(character_stats)
	var damage_stat: StatDefinitionLite = STAT_DEFINITION_SCRIPT.new()
	damage_stat.id = "melee_damage"
	damage_stat.display_name = "Melee Damage"
	damage_stat.base_value = 9.0
	damage_stat.min_value = 0.0
	damage_stat.max_value = 60.0
	var definitions: Array[StatDefinitionLite] = [damage_stat]
	character_stats.set("definitions", definitions)
	equipment_rig = Node.new()
	equipment_rig.name = "EquipmentRig"
	equipment_rig.set_script(EQUIPMENT_RIG_SCRIPT)
	add_child(equipment_rig)
	hatchet_item = EQUIPMENT_ITEM_SCRIPT.new()
	hatchet_item.set("id", "trail_hatchet")
	hatchet_item.set("name", "Trail Hatchet")
	hatchet_item.set("metadata", {"equip_slot": "weapon_main"})


func _build_body() -> void:
	visual_root = Node3D.new()
	visual_root.name = "PlayerVisual"
	add_child(visual_root)
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.32
	torso_mesh.height = 1.0
	torso.name = "Torso"
	torso_visual = torso
	torso.mesh = torso_mesh
	torso.position.y = 1.05
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.16, 0.25, 0.30)
	cloth.roughness = 0.86
	torso.material_override = cloth
	visual_root.add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head.name = "Head"
	head_visual = head
	head.mesh = head_mesh
	head.position.y = 1.72
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.68, 0.48, 0.34)
	head.material_override = skin
	visual_root.add_child(head)
	var neck := MeshInstance3D.new()
	var neck_mesh := CylinderMesh.new()
	neck_mesh.top_radius = 0.105
	neck_mesh.bottom_radius = 0.12
	neck_mesh.height = 0.18
	neck.mesh = neck_mesh
	neck.position = Vector3(0, 1.48, 0)
	neck.material_override = skin
	visual_root.add_child(neck)
	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.225
	hair_mesh.height = 0.19
	hair.mesh = hair_mesh
	hair.position = Vector3(0, 1.88, 0.015)
	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = Color(0.12, 0.085, 0.055)
	hair_mat.roughness = 0.94
	hair.material_override = hair_mat
	visual_root.add_child(hair)
	var brow_mat := StandardMaterial3D.new()
	brow_mat.albedo_color = Color(0.10, 0.065, 0.045)
	for side in [-1.0, 1.0]:
		var brow := _add_detail_box(Vector3(side * 0.078, 1.795, -0.196), Vector3(0.075, 0.018, 0.025), brow_mat, "Eyebrow")
		brow.rotation.z = side * -0.08
	var nose_detail := MeshInstance3D.new()
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.035
	nose_detail.mesh = nose_mesh
	nose_detail.position = Vector3(0, 1.69, -0.205)
	nose_detail.material_override = skin
	visual_root.add_child(nose_detail)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.035, 0.025, 0.018)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.025
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.078, 1.74, -0.195)
		eye.material_override = eye_mat
		visual_root.add_child(eye)
	var jacket_detail := StandardMaterial3D.new()
	jacket_detail.albedo_color = Color(0.24, 0.34, 0.37)
	jacket_detail.roughness = 0.82
	var strap_mat := StandardMaterial3D.new()
	strap_mat.albedo_color = Color(0.12, 0.095, 0.065)
	strap_mat.roughness = 0.9
	var buckle_mat := StandardMaterial3D.new()
	buckle_mat.albedo_color = Color(0.68, 0.48, 0.22)
	buckle_mat.metallic = 0.45
	buckle_mat.roughness = 0.42
	_add_detail_box(Vector3(0, 1.43, -0.315), Vector3(0.34, 0.10, 0.055), jacket_detail, "JacketCollar")
	var chest_strap := _add_detail_box(Vector3(0.10, 1.13, -0.305), Vector3(0.105, 0.78, 0.055), strap_mat, "ChestStrap")
	chest_strap.rotation.z = -0.28
	_add_detail_box(Vector3(0, 0.77, -0.015), Vector3(0.62, 0.12, 0.42), strap_mat, "UtilityBelt")
	_add_detail_box(Vector3(0, 0.78, -0.235), Vector3(0.13, 0.10, 0.035), buckle_mat, "BeltBuckle")
	_add_detail_box(Vector3(0.40, 1.13, 0.24), Vector3(0.48, 0.58, 0.25), strap_mat, "FieldBackpack")
	_add_detail_box(Vector3(0.40, 1.13, 0.105), Vector3(0.31, 0.25, 0.04), jacket_detail, "BackpackPocket")
	_add_detail_box(Vector3(0.40, 1.48, 0.13), Vector3(0.42, 0.09, 0.045), buckle_mat, "BackpackTopClip")
	for side in [-1.0, 1.0]:
		var harness := _add_detail_box(Vector3(side * 0.23, 1.18, -0.29), Vector3(0.07, 0.68, 0.045), buckle_mat, "HarnessStitch")
		harness.rotation.z = side * -0.18
		_add_detail_box(Vector3(side * 0.34, 0.72, -0.02), Vector3(0.18, 0.22, 0.18), jacket_detail, "UtilityPouch")
	for side in [-1.0, 1.0]:
		_add_detail_box(Vector3(side * 0.18, 0.14, -0.055), Vector3(0.27, 0.22, 0.42), strap_mat, "TrailBoot")
		_add_detail_box(Vector3(side * 0.44, 0.91, -0.015), Vector3(0.18, 0.16, 0.18), strap_mat, "Glove")
		var shoulder := MeshInstance3D.new()
		var shoulder_mesh := SphereMesh.new()
		shoulder_mesh.radius = 0.17
		shoulder.mesh = shoulder_mesh
		shoulder.scale = Vector3(1.0, 0.72, 1.0)
		shoulder.position = Vector3(side * 0.34, 1.43, 0.0)
		shoulder.material_override = cloth
		visual_root.add_child(shoulder)
	left_arm = _make_limb(Vector3(-0.43, 1.28, 0.0), Color(0.16, 0.25, 0.30), 0.12, 0.78)
	right_arm = _make_limb(Vector3(0.43, 1.28, 0.0), Color(0.16, 0.25, 0.30), 0.12, 0.78)
	left_leg = _make_limb(Vector3(-0.18, 0.55, 0.0), Color(0.13, 0.16, 0.18), 0.14, 0.78)
	right_leg = _make_limb(Vector3(0.18, 0.55, 0.0), Color(0.13, 0.16, 0.18), 0.14, 0.78)
	_build_player_skeleton()
	_load_imported_character()
	player_collision = CollisionShape3D.new()
	player_collision.name = "ExplorerCollision"
	player_capsule = CapsuleShape3D.new()
	player_capsule.radius = 0.38
	player_capsule.height = 1.8
	player_collision.shape = player_capsule
	player_collision.position.y = 0.9
	add_child(player_collision)

func _build_player_skeleton() -> void:
	player_skeleton = Skeleton3D.new()
	player_skeleton.name = "ExplorerSkeleton"
	visual_root.add_child(player_skeleton)
	var root_bone := player_skeleton.add_bone("Root")
	player_skeleton.set_bone_rest(root_bone, Transform3D.IDENTITY)
	var limb_parts := {
		"left_arm": left_arm,
		"right_arm": right_arm,
		"left_leg": left_leg,
		"right_leg": right_leg
	}
	for limb_name in limb_parts.keys():
		var pivot: Node3D = limb_parts[limb_name]
		var bone_index := player_skeleton.add_bone(str(limb_name).capitalize())
		player_skeleton.set_bone_parent(bone_index, root_bone)
		player_skeleton.set_bone_rest(bone_index, Transform3D(Basis.IDENTITY, pivot.position))
		var attachment := BoneAttachment3D.new()
		attachment.name = str(limb_name).capitalize() + "Attachment"
		attachment.bone_name = player_skeleton.get_bone_name(bone_index)
		player_skeleton.add_child(attachment)
		pivot.reparent(attachment, true)
		limb_bone_indices[limb_name] = bone_index

func _load_imported_character() -> void:
	var model := IMPORTED_RIG_LIBRARY.instantiate_character()
	if model == null:
		return
	var animation_player := IMPORTED_RIG_LIBRARY.find_animation_player(model)
	if animation_player == null:
		model.queue_free()
		return
	for child in visual_root.get_children():
		if child is Node3D:
			child.visible = false
	imported_character = Node3D.new()
	imported_character.name = "ImportedExplorer"
	visual_root.add_child(imported_character)
	IMPORTED_RIG_LIBRARY.fit_model(model, 1.72)
	# Imported explorer already faces the gameplay forward axis; avoid the old 180-degree flip.
	imported_character.rotation.y = 0.0
	imported_character.add_child(model)
	imported_animation_player = animation_player
	imported_skeleton = _find_character_skeleton(model)
	_dress_imported_explorer(model)
	_update_imported_animation("idle")


func _dress_imported_explorer(model: Node3D) -> void:
	# Attach clothing to the imported rig so the outfit follows authored animations.
	var skeleton := _find_character_skeleton(model)
	if skeleton == null:
		return
	_attach_rigged_clothing(skeleton, ["spine_02", "spine_01", "chest"], "FieldJacket", Vector3(0.0, 0.08, 0.0), Vector3(0.48, 0.58, 0.27), Color(0.105, 0.19, 0.19))
	_attach_rigged_clothing(skeleton, ["pelvis", "hips"], "UtilityWaist", Vector3(0.0, 0.0, 0.0), Vector3(0.43, 0.25, 0.25), Color(0.105, 0.13, 0.14))
	_attach_rigged_clothing(skeleton, ["upperarm_l", "upper_arm_l"], "LeftSleeve", Vector3(0.0, -0.12, 0.0), Vector3(0.19, 0.40, 0.20), Color(0.12, 0.22, 0.21))
	_attach_rigged_clothing(skeleton, ["upperarm_r", "upper_arm_r"], "RightSleeve", Vector3(0.0, -0.12, 0.0), Vector3(0.19, 0.40, 0.20), Color(0.12, 0.22, 0.21))
	_attach_rigged_clothing(skeleton, ["thigh_l", "upperleg_l"], "LeftFieldTrousers", Vector3(0.0, -0.20, 0.0), Vector3(0.22, 0.48, 0.24), Color(0.075, 0.105, 0.12))
	_attach_rigged_clothing(skeleton, ["thigh_r", "upperleg_r"], "RightFieldTrousers", Vector3(0.0, -0.20, 0.0), Vector3(0.22, 0.48, 0.24), Color(0.075, 0.105, 0.12))
	_attach_rigged_clothing(skeleton, ["spine_02", "spine_01", "chest"], "ExplorerBackpack", Vector3(0.0, 0.08, -0.19), Vector3(0.34, 0.46, 0.16), Color(0.075, 0.095, 0.075))
	# Field-kit details are bone-attached and follow Arin's authored animations.
	_attach_outfit_detail(skeleton, ["spine_02", "spine_01", "chest"], "JacketFrontZip", Vector3(0.0, 0.08, -0.142), Vector3(0.018, 0.40, 0.018), Color(0.36, 0.40, 0.37))
	_attach_outfit_detail(skeleton, ["spine_02", "spine_01", "chest"], "JacketLeftPocket", Vector3(-0.135, -0.105, -0.145), Vector3(0.12, 0.13, 0.025), Color(0.075, 0.135, 0.13))
	_attach_outfit_detail(skeleton, ["spine_02", "spine_01", "chest"], "JacketRightPocket", Vector3(0.135, -0.105, -0.145), Vector3(0.12, 0.13, 0.025), Color(0.075, 0.135, 0.13))
	_attach_outfit_detail(skeleton, ["pelvis", "hips"], "UtilityBeltBuckle", Vector3(0.0, -0.02, -0.135), Vector3(0.09, 0.07, 0.025), Color(0.48, 0.39, 0.22))
	_attach_outfit_detail(skeleton, ["thigh_l", "upperleg_l"], "LeftCargoPocket", Vector3(0.0, -0.18, -0.13), Vector3(0.16, 0.17, 0.035), Color(0.065, 0.09, 0.105))
	_attach_outfit_detail(skeleton, ["thigh_r", "upperleg_r"], "RightCargoPocket", Vector3(0.0, -0.18, -0.13), Vector3(0.16, 0.17, 0.035), Color(0.065, 0.09, 0.105))
	# Expedition harness, field-kit storage and footwear complete the outdoor silhouette.
	_attach_outfit_detail(skeleton, ["spine_02", "spine_01", "chest"], "LeftShoulderHarness", Vector3(-0.18, 0.16, -0.145), Vector3(0.075, 0.46, 0.045), Color(0.055, 0.075, 0.065))
	_attach_outfit_detail(skeleton, ["spine_02", "spine_01", "chest"], "RightShoulderHarness", Vector3(0.18, 0.16, -0.145), Vector3(0.075, 0.46, 0.045), Color(0.055, 0.075, 0.065))
	_attach_outfit_detail(skeleton, ["spine_02", "spine_01", "chest"], "BackpackTopBedroll", Vector3(0.0, 0.31, -0.19), Vector3(0.34, 0.12, 0.15), Color(0.34, 0.25, 0.16))
	_attach_outfit_detail(skeleton, ["spine_02", "spine_01", "chest"], "BackpackLeftSidePouch", Vector3(-0.19, -0.06, -0.17), Vector3(0.12, 0.22, 0.14), Color(0.10, 0.14, 0.10))
	_attach_outfit_detail(skeleton, ["spine_02", "spine_01", "chest"], "BackpackRightSidePouch", Vector3(0.19, -0.06, -0.17), Vector3(0.12, 0.22, 0.14), Color(0.10, 0.14, 0.10))
	_attach_outfit_detail(skeleton, ["thigh_l", "upperleg_l"], "LeftKneePad", Vector3(0.0, -0.39, -0.13), Vector3(0.20, 0.12, 0.055), Color(0.16, 0.19, 0.17))
	_attach_outfit_detail(skeleton, ["thigh_r", "upperleg_r"], "RightKneePad", Vector3(0.0, -0.39, -0.13), Vector3(0.20, 0.12, 0.055), Color(0.16, 0.19, 0.17))
	_attach_outfit_detail(skeleton, ["foot_l", "leftfoot", "ankle_l"], "LeftHikingBoot", Vector3(0.0, -0.035, -0.045), Vector3(0.22, 0.15, 0.31), Color(0.12, 0.085, 0.055))
	_attach_outfit_detail(skeleton, ["foot_r", "rightfoot", "ankle_r"], "RightHikingBoot", Vector3(0.0, -0.035, -0.045), Vector3(0.22, 0.15, 0.31), Color(0.12, 0.085, 0.055))


func _attach_outfit_detail(skeleton: Skeleton3D, bone_candidates: Array, part_name: String, local_position: Vector3, dimensions: Vector3, tint: Color) -> void:
	var bone_name := ""
	for candidate in bone_candidates:
		if skeleton.find_bone(str(candidate)) >= 0:
			bone_name = str(candidate)
			break
	if bone_name.is_empty():
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = part_name + "Attachment"
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var detail := MeshInstance3D.new()
	detail.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	detail.mesh = mesh
	detail.position = local_position
	detail.scale = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.86
	detail.material_override = material
	attachment.add_child(detail)


func refresh_backpack_appearance() -> void:
	if not is_instance_valid(imported_skeleton):
		return
	var attachment := imported_skeleton.get_node_or_null("ExplorerBackpackAttachment")
	if attachment == null:
		return
	var pack := attachment.get_node_or_null("ExplorerBackpack") as MeshInstance3D
	if pack == null:
		return
	var tier := clampi(GameState.backpack_level, 0, 3)
	pack.scale = Vector3(0.34, 0.46, 0.16) * [1.0, 1.08, 1.16, 1.24][tier]
	var colors := [Color(0.075, 0.095, 0.075), Color(0.12, 0.19, 0.13), Color(0.16, 0.13, 0.085), Color(0.12, 0.17, 0.21)]
	if pack.material_override is StandardMaterial3D:
		(pack.material_override as StandardMaterial3D).albedo_color = colors[tier]
	var roll := pack.get_node_or_null("Bedroll")
	if is_instance_valid(roll):
		roll.visible = tier >= 1

func _find_character_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_character_skeleton(child)
		if found != null:
			return found
	return null


func _attach_equipped_tool() -> void:
	if is_instance_valid(imported_skeleton):
		var hand_index := imported_skeleton.find_bone("hand_r")
		if hand_index < 0:
			hand_index = imported_skeleton.find_bone("hand.R")
		if hand_index >= 0:
			tool_attachment = BoneAttachment3D.new()
			tool_attachment.name = "RightHandToolAttachment"
			tool_attachment.bone_name = imported_skeleton.get_bone_name(hand_index)
			imported_skeleton.add_child(tool_attachment)
			tool_attachment.add_child(equipped_tool)
			equipped_tool.position = Vector3(0.0, -0.10, 0.02)
			return
	if is_instance_valid(right_arm):
		right_arm.add_child(equipped_tool)
		equipped_tool.position = Vector3(0.02, -0.38, -0.13)
func _attach_rigged_clothing(skeleton: Skeleton3D, bone_candidates: Array, part_name: String, local_position: Vector3, dimensions: Vector3, tint: Color) -> void:
	var bone_name := ""
	for candidate in bone_candidates:
		if skeleton.find_bone(str(candidate)) >= 0:
			bone_name = str(candidate)
			break
	if bone_name.is_empty():
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = part_name + "Attachment"
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var clothing := MeshInstance3D.new()
	clothing.name = part_name
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.92
	material.metallic = 0.02
	if part_name == "ExplorerBackpack":
		var pack_mesh := BoxMesh.new()
		pack_mesh.size = Vector3.ONE
		clothing.mesh = pack_mesh
		var tier := clampi(GameState.backpack_level, 0, 3)
		var tier_scale: float = [1.0, 1.08, 1.16, 1.24][tier]
		clothing.scale = dimensions * tier_scale
		var pack_colors := [Color(0.075, 0.095, 0.075), Color(0.12, 0.19, 0.13), Color(0.16, 0.13, 0.085), Color(0.12, 0.17, 0.21)]
		material.albedo_color = pack_colors[tier]
		material.roughness = 0.94
		var pocket := MeshInstance3D.new()
		var pocket_mesh := BoxMesh.new()
		pocket_mesh.size = Vector3(0.72, 0.34, 0.20)
		pocket.mesh = pocket_mesh
		pocket.position = Vector3(0.0, -0.20, 0.52)
		pocket.material_override = material
		clothing.add_child(pocket)
		for side in [-1.0, 1.0]:
			var side_pocket := MeshInstance3D.new()
			var side_mesh := CapsuleMesh.new()
			side_mesh.radius = 0.11
			side_mesh.height = 0.34
			side_pocket.mesh = side_mesh
			side_pocket.position = Vector3(side * 0.53, -0.04, 0.0)
			side_pocket.material_override = material
			clothing.add_child(side_pocket)
		var bedroll := MeshInstance3D.new()
		bedroll.name = "Bedroll"
		var roll_mesh := CylinderMesh.new()
		roll_mesh.top_radius = 0.105
		roll_mesh.bottom_radius = 0.105
		roll_mesh.height = 0.82
		bedroll.mesh = roll_mesh
		bedroll.rotation.z = deg_to_rad(90.0)
		bedroll.position = Vector3(0.0, 0.42, 0.16)
		bedroll.visible = tier >= 1
		var roll_mat := StandardMaterial3D.new()
		roll_mat.albedo_color = Color(0.42, 0.31, 0.20)
		roll_mat.roughness = 1.0
		bedroll.material_override = roll_mat
		clothing.add_child(bedroll)
	else:
		var fitted_mesh := CapsuleMesh.new()
		fitted_mesh.radius = 0.5
		fitted_mesh.height = 1.0
		clothing.mesh = fitted_mesh
		clothing.scale = dimensions
	clothing.position = local_position
	clothing.material_override = material
	attachment.add_child(clothing)

func _update_imported_animation(state: String) -> void:
	if not is_instance_valid(imported_animation_player):
		imported_animation_state = ""
		return
	var clip := IMPORTED_RIG_LIBRARY.choose_clip(imported_animation_player, state)
	if clip.is_empty():
		imported_animation_player.stop()
		imported_animation_state = ""
		return
	if clip == imported_animation_state:
		return
	imported_animation_state = clip
	imported_animation_player.play(clip, 0.10 if state in ["attack", "equip", "use", "interact", "land"] else 0.22, 1.0 if state != "run" else 1.08)

func _play_action_animation(state: String, duration: float) -> void:
	action_animation_state = state
	action_animation_timer = duration
	action_animation_duration = duration
	imported_animation_state = ""
	_update_imported_animation(state)

func _add_detail_box(at: Vector3, dimensions: Vector3, material: Material, part_name: String) -> MeshInstance3D:
	var detail := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	detail.mesh = mesh
	detail.position = at
	detail.material_override = material
	detail.name = part_name
	visual_root.add_child(detail)
	return detail

func _make_limb(at: Vector3, tint: Color, radius: float, height: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	var mesh_instance := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	mesh_instance.mesh = capsule
	mesh_instance.position.y = -height * 0.34
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.9
	mesh_instance.material_override = material
	pivot.add_child(mesh_instance)
	visual_root.add_child(pivot)
	return pivot

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position.y = 1.55
	add_child(camera_pivot)
	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 4.5
	spring_arm.margin = 0.15
	camera_pivot.add_child(spring_arm)
	camera = Camera3D.new()
	camera.fov = 76.0
	spring_arm.add_child(camera)
	camera.current = true
	underwater_environment = Environment.new()
	underwater_environment.background_mode = Environment.BG_COLOR
	underwater_environment.background_color = Color(0.012, 0.085, 0.14)
	underwater_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	underwater_environment.ambient_light_color = Color(0.08, 0.30, 0.38)
	underwater_environment.ambient_light_energy = 0.48
	underwater_environment.fog_enabled = true
	underwater_environment.fog_light_color = Color(0.035, 0.22, 0.30)
	underwater_environment.fog_density = 0.042

func _build_mobile_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileHUD"
	add_child(layer)
	hud_label = Label.new()
	hud_label.position = Vector2(18, 14)
	hud_label.add_theme_font_size_override("font_size", 15)
	hud_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	layer.add_child(hud_label)
	notice_label = Label.new()
	notice_label.position = Vector2(18, 82)
	notice_label.add_theme_font_size_override("font_size", 17)
	notice_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
	layer.add_child(notice_label)
	oxygen_caption = Label.new()
	oxygen_caption.name = "OxygenCaption"
	oxygen_caption.position = Vector2(18, 112)
	oxygen_caption.text = "OXYGEN"
	oxygen_caption.add_theme_font_size_override("font_size", 10)
	oxygen_caption.add_theme_color_override("font_color", Color(0.66, 0.91, 0.96))
	layer.add_child(oxygen_caption)
	oxygen_bar = ProgressBar.new()
	oxygen_bar.name = "OxygenBar"
	oxygen_bar.position = Vector2(18, 128)
	oxygen_bar.size = Vector2(210, 10)
	oxygen_bar.min_value = 0.0
	oxygen_bar.max_value = 100.0
	oxygen_bar.value = 100.0
	oxygen_bar.show_percentage = false
	var oxygen_background := StyleBoxFlat.new()
	oxygen_background.bg_color = Color(0.025, 0.055, 0.075, 0.82)
	oxygen_background.set_corner_radius_all(5)
	oxygen_bar.add_theme_stylebox_override("background", oxygen_background)
	var oxygen_fill := StyleBoxFlat.new()
	oxygen_fill.bg_color = Color(0.22, 0.78, 0.88)
	oxygen_fill.set_corner_radius_all(5)
	oxygen_bar.add_theme_stylebox_override("fill", oxygen_fill)
	layer.add_child(oxygen_bar)
	oxygen_caption.visible = false
	oxygen_bar.visible = false
	var desktop_help := Label.new()
	desktop_help.name = "DesktopControlsHint"
	desktop_help.text = "WASD MOVE  •  SHIFT SPRINT  •  SPACE JUMP  •  C CROUCH  •  X DODGE\nE INTERACT  •  F / LMB HIT  •  Q EQUIP  •  R USE  •  TAB MENU  •  V VIEW  •  ESC CURSOR"
	desktop_help.anchor_left = 0.5
	desktop_help.anchor_right = 0.5
	desktop_help.offset_left = -310
	desktop_help.offset_right = 310
	desktop_help.offset_top = 14
	desktop_help.offset_bottom = 58
	desktop_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desktop_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desktop_help.add_theme_font_size_override("font_size", 12)
	desktop_help.add_theme_color_override("font_color", Color(0.86, 0.94, 0.93, 0.9))
	desktop_help.visible = not DisplayServer.is_touchscreen_available()
	layer.add_child(desktop_help)
	var quest_panel := PanelContainer.new()
	quest_panel.name = "QuestTrackerPanel"
	quest_panel.position = Vector2(18, 142)
	quest_panel.size = Vector2(300, 58)
	var quest_style := StyleBoxFlat.new()
	quest_style.bg_color = Color(0.018, 0.045, 0.055, 0.78)
	quest_style.border_color = Color(0.22, 0.48, 0.49, 0.72)
	quest_style.set_border_width_all(1)
	quest_style.set_corner_radius_all(8)
	quest_style.content_margin_left = 9
	quest_style.content_margin_right = 9
	quest_style.content_margin_top = 6
	quest_style.content_margin_bottom = 6
	quest_panel.add_theme_stylebox_override("panel", quest_style)
	layer.add_child(quest_panel)
	quest_tracker_label = Label.new()
	quest_tracker_label.name = "QuestTracker"
	quest_tracker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_tracker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_tracker_label.add_theme_font_size_override("font_size", 13)
	quest_tracker_label.add_theme_color_override("font_color", Color(0.82, 0.91, 0.88))
	quest_panel.add_child(quest_tracker_label)
	perf_label = Label.new()
	perf_label.name = "DevicePerformanceOverlay"
	perf_label.anchor_left = 1.0
	perf_label.anchor_top = 0.0
	perf_label.anchor_right = 1.0
	perf_label.anchor_bottom = 0.0
	perf_label.offset_left = -220
	perf_label.offset_top = 64
	perf_label.offset_right = -16
	perf_label.offset_bottom = 164
	perf_label.visible = false
	perf_label.add_theme_font_size_override("font_size", 14)
	perf_label.add_theme_color_override("font_color", Color(0.72, 0.95, 1.0))
	layer.add_child(perf_label)
	var perf_button := Button.new()
	perf_button.text = "FPS"
	perf_button.anchor_left = 1.0
	perf_button.anchor_top = 0.0
	perf_button.anchor_right = 1.0
	perf_button.anchor_bottom = 0.0
	perf_button.offset_left = -86
	perf_button.offset_top = 16
	perf_button.offset_right = -16
	perf_button.offset_bottom = 54
	perf_button.name = "Touch_FPS"
	perf_button.pressed.connect(_run_mobile_action.bind(_toggle_performance_overlay))
	layer.add_child(perf_button)
	mobile_control_nodes.append(perf_button)
	perf_button.gui_input.connect(func(event: InputEvent): _on_mobile_control_gui_input(event, perf_button))
	joystick = Control.new()
	joystick.set_script(JOYSTICK_SCRIPT)
	joystick.name = "MoveJoystick"
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 24
	joystick.offset_top = -194
	joystick.offset_right = 194
	joystick.offset_bottom = -24
	layer.add_child(joystick)
	mobile_control_nodes.append(joystick)
	joystick.gui_input.connect(func(event: InputEvent): _on_mobile_control_gui_input(event, joystick))
	_add_left_button(layer, "SPRINT", Vector2(34, -258), Vector2(142, -208), func(): sprint_toggled = not sprint_toggled)
	_add_left_button(layer, "CROUCH", Vector2(34, -312), Vector2(142, -268), _toggle_crouch)
	_add_action_circle_button(layer, "DODGE", Vector2(-214, -322), Vector2(-126, -234), _request_dodge, Color(0.18, 0.28, 0.38, 0.94))
	_add_button(layer, "JUMP", Vector2(-126, -122), Vector2(-22, -22), func(): jump_requested = true)
	_add_button(layer, "VIEW", Vector2(-104, 60), Vector2(-22, 108), toggle_view)
	_add_button(layer, "MENU", Vector2(-112, 114), Vector2(-22, 162), _open_action_menu)
	_add_action_circle_button(layer, "HIT", Vector2(-112, -322), Vector2(-24, -234), _hit_nearby, Color(0.48, 0.16, 0.12, 0.92))
	_add_action_circle_button(layer, "EQUIP", Vector2(-214, -222), Vector2(-126, -134), _toggle_equipment, Color(0.16, 0.25, 0.29, 0.94))
	_add_action_circle_button(layer, "USE", Vector2(-112, -222), Vector2(-24, -134), _use_item, Color(0.20, 0.34, 0.22, 0.94))
	context_button = Button.new()
	context_button.text = "INTERACT"
	context_button.visible = false
	context_button.custom_minimum_size = Vector2(172, 54)
	context_button.anchor_left = 1.0
	context_button.anchor_top = 1.0
	context_button.anchor_right = 1.0
	context_button.anchor_bottom = 1.0
	context_button.offset_left = -220
	context_button.offset_top = -402
	context_button.offset_right = -20
	context_button.offset_bottom = -352
	context_button.add_theme_font_size_override("font_size", 16)
	context_button.name = "Touch_INTERACT"
	context_button.pressed.connect(_run_mobile_action.bind(interact_nearby))
	layer.add_child(context_button)
	mobile_control_nodes.append(context_button)
	context_button.gui_input.connect(func(event: InputEvent): _on_mobile_control_gui_input(event, context_button))
	action_menu = PopupMenu.new()
	action_menu.add_item("Craft Campfire", 1)
	action_menu.add_item("Place Campfire", 2)
	action_menu.add_item("Craft Shelter", 3)
	action_menu.add_item("Place Shelter", 4)
	action_menu.add_separator()
	action_menu.add_item("Eat Berries", 5)
	action_menu.add_item("Drink Water", 6)
	action_menu.add_separator()
	action_menu.add_item("Save Game", 7)
	action_menu.add_item("Load Game", 8)
	action_menu.add_item("Graphics Quality", 9)
	action_menu.add_separator()
	action_menu.add_item("Credits & Licenses", 10)
	action_menu.add_item("Settings", 11)
	action_menu.add_item("Field Journal", 12)
	action_menu.add_separator()
	action_menu.add_item("Customize Touch Controls", 13)
	action_menu.add_item("Save Control Layout", 14)
	action_menu.add_item("Reset Control Layout", 15)
	action_menu.add_item("Button Size +", 16)
	action_menu.add_item("Button Size -", 17)
	action_menu.add_item("Opacity +", 18)
	action_menu.add_item("Opacity -", 19)
	for control in mobile_control_nodes:
		if is_instance_valid(control):
			default_mobile_control_layout[control.name] = {
				"left": control.offset_left, "top": control.offset_top,
				"right": control.offset_right, "bottom": control.offset_bottom
			}
	_load_mobile_control_layout()
	action_menu.id_pressed.connect(_on_action_menu_selected)
	layer.add_child(action_menu)

func _add_action_circle_button(parent: Node, caption: String, top_left: Vector2, bottom_right: Vector2, action: Callable, tint: Color) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = bottom_right - top_left
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = top_left.x
	button.offset_top = top_left.y
	button.offset_right = bottom_right.x
	button.offset_bottom = bottom_right.y
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = tint
	normal.border_color = Color(0.82, 0.66, 0.36, 0.95)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(48)
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	normal.shadow_size = 5
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = tint.lightened(0.18)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = tint.darkened(0.18)
	button.add_theme_stylebox_override("pressed", pressed)
	button.name = "Touch_" + caption
	button.pressed.connect(_run_mobile_action.bind(action))
	parent.add_child(button)
	mobile_control_nodes.append(button)
	button.gui_input.connect(func(event: InputEvent): _on_mobile_control_gui_input(event, button))

func _add_left_button(parent: Node, caption: String, top_left: Vector2, bottom_right: Vector2, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = bottom_right - top_left
	button.anchor_left = 0.0
	button.anchor_top = 1.0
	button.anchor_right = 0.0
	button.anchor_bottom = 1.0
	button.offset_left = top_left.x
	button.offset_top = top_left.y
	button.offset_right = bottom_right.x
	button.offset_bottom = bottom_right.y
	button.name = "Touch_" + caption
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(_run_mobile_action.bind(action))
	parent.add_child(button)
	mobile_control_nodes.append(button)
	button.gui_input.connect(func(event: InputEvent): _on_mobile_control_gui_input(event, button))

func _open_action_menu() -> void:
	if not is_instance_valid(action_menu):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	action_menu.position = Vector2i(int(viewport_size.x - 250.0), int(viewport_size.y - 470.0))
	action_menu.popup()

func _on_action_menu_selected(id: int) -> void:
	if id >= 1 and id <= 6:
		_play_action_animation("interact" if id <= 4 else "use", 0.56)
	match id:
		1: GameState.craft_campfire()
		2: place_campfire()
		3: GameState.craft_shelter()
		4: place_shelter()
		5: GameState.consume("berries")
		6: GameState.consume("water")
		7: GameState.save_game(global_position)
		8: load_saved_game()
		9: cycle_graphics()
		10: GameState.notification.emit("Forest models: Poly Haven (CC0).")
		11: _open_settings()
		12: _open_journal()
		13: _toggle_control_edit_mode()
		14: _save_mobile_control_layout()
		15: _reset_mobile_control_layout()
		16: _adjust_control_scale(0.05)
		17: _adjust_control_scale(-0.05)
		18: _adjust_control_opacity(0.05)
		19: _adjust_control_opacity(-0.05)

func _run_mobile_action(action: Callable) -> void:
	if not control_edit_mode and action.is_valid():
		action.call()

func _toggle_control_edit_mode() -> void:
	control_edit_mode = not control_edit_mode
	control_drag_node = null
	for control in mobile_control_nodes:
		if is_instance_valid(control):
			control.modulate.a = minf(control_opacity, 1.0) if not control_edit_mode else 1.0
	GameState.notification.emit("HUD edit ON: drag buttons to move. Use MENU to resize, adjust opacity or save." if control_edit_mode else "HUD edit OFF.")

func _on_mobile_control_gui_input(event: InputEvent, control: Control) -> void:
	if not control_edit_mode or not is_instance_valid(control):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			control_drag_node = control
			control_drag_pointer = event.position
			control_drag_offset = Vector2(control.offset_left, control.offset_top)
			control_drag_size = control.size
			control.accept_event()
		else:
			if control_drag_node == control:
				control_drag_node = null
				control.accept_event()
	elif event is InputEventScreenDrag and control_drag_node == control:
		var delta: Vector2 = event.position - control_drag_pointer
		control.offset_left = control_drag_offset.x + delta.x
		control.offset_right = control.offset_left + control_drag_size.x
		control.offset_top = control_drag_offset.y + delta.y
		control.offset_bottom = control.offset_top + control_drag_size.y
		control.accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			control_drag_node = control
			control_drag_pointer = get_viewport().get_mouse_position()
			control_drag_offset = Vector2(control.offset_left, control.offset_top)
			control_drag_size = control.size
		else:
			control_drag_node = null
	elif event is InputEventMouseMotion and control_drag_node == control:
		var delta := get_viewport().get_mouse_position() - control_drag_pointer
		control.offset_left = control_drag_offset.x + delta.x
		control.offset_right = control.offset_left + control_drag_size.x
		control.offset_top = control_drag_offset.y + delta.y
		control.offset_bottom = control.offset_top + control_drag_size.y

func _apply_mobile_control_style() -> void:
	for control in mobile_control_nodes:
		if not is_instance_valid(control):
			continue
		control.scale = Vector2.ONE * control_scale
		control.modulate.a = 1.0 if control_edit_mode else control_opacity

func _save_mobile_control_layout(show_notice: bool = true) -> void:
	var config := ConfigFile.new()
	config.set_value("style", "scale", control_scale)
	config.set_value("style", "opacity", control_opacity)
	for control in mobile_control_nodes:
		if is_instance_valid(control):
			config.set_value("controls", control.name, {
				"left": control.offset_left, "top": control.offset_top,
				"right": control.offset_right, "bottom": control.offset_bottom
			})
	var result := config.save(CONTROL_LAYOUT_PATH)
	if show_notice:
		GameState.notification.emit("Control layout saved." if result == OK else "Could not save control layout.")

func _load_mobile_control_layout() -> void:
	var config := ConfigFile.new()
	if config.load(CONTROL_LAYOUT_PATH) != OK:
		_apply_mobile_control_style()
		return
	control_scale = clampf(float(config.get_value("style", "scale", 1.0)), 0.75, 1.4)
	control_opacity = clampf(float(config.get_value("style", "opacity", 0.92)), 0.35, 1.0)
	for control in mobile_control_nodes:
		if not is_instance_valid(control):
			continue
		var saved: Variant = config.get_value("controls", control.name, {})
		if saved is Dictionary and not saved.is_empty():
			control.offset_left = float(saved.get("left", control.offset_left))
			control.offset_top = float(saved.get("top", control.offset_top))
			control.offset_right = float(saved.get("right", control.offset_right))
			control.offset_bottom = float(saved.get("bottom", control.offset_bottom))
	_apply_mobile_control_style()

func _reset_mobile_control_layout() -> void:
	control_scale = 1.0
	control_opacity = 0.92
	control_drag_node = null
	for control in mobile_control_nodes:
		if not is_instance_valid(control):
			continue
		var defaults: Variant = default_mobile_control_layout.get(control.name, {})
		if defaults is Dictionary and not defaults.is_empty():
			control.offset_left = float(defaults.get("left", control.offset_left))
			control.offset_top = float(defaults.get("top", control.offset_top))
			control.offset_right = float(defaults.get("right", control.offset_right))
			control.offset_bottom = float(defaults.get("bottom", control.offset_bottom))
	_apply_mobile_control_style()
	_save_mobile_control_layout(false)
	GameState.notification.emit("Default control layout restored and saved.")

func _adjust_control_scale(amount: float) -> void:
	control_scale = clampf(control_scale + amount, 0.75, 1.4)
	_apply_mobile_control_style()
	GameState.notification.emit("Control button size: %d%%" % int(control_scale * 100.0))

func _adjust_control_opacity(amount: float) -> void:
	control_opacity = clampf(control_opacity + amount, 0.35, 1.0)
	_apply_mobile_control_style()
	GameState.notification.emit("Control opacity: %d%%" % int(control_opacity * 100.0))


func _update_context_prompt() -> void:
	if not is_instance_valid(context_button):
		return
	var nearest: Node = null
	var nearest_distance := 3.8
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not is_instance_valid(candidate) or not candidate is Node3D:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest != null:
		var prompt := str(nearest.call("get_interaction_prompt")) if nearest.has_method("get_interaction_prompt") else "INTERACT"
		context_button.text = prompt
		context_button.visible = true
	else:
		context_button.visible = false

func _open_journal() -> void:
	var journal := JOURNAL_SCRIPT.new()
	add_child(journal)
	journal.open_for(self)

func _open_settings() -> void:
	var settings := SETTINGS_SCRIPT.new()
	add_child(settings)
	var world_manager: Node = get_tree().get_first_node_in_group("world_manager")
	settings.open_for(self, world_manager, perf_label)

func _toggle_performance_overlay() -> void:
	if is_instance_valid(perf_label):
		perf_label.visible = not perf_label.visible
		perf_refresh_timer = 0.0

func _add_button(parent: Node, caption: String, top_left: Vector2, bottom_right: Vector2, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = bottom_right - top_left
	button.anchor_left = 1.0
	button.anchor_top = 0.0 if top_left.y >= 0.0 and bottom_right.y >= 0.0 else 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 0.0 if top_left.y >= 0.0 and bottom_right.y >= 0.0 else 1.0
	button.offset_left = top_left.x
	button.offset_top = top_left.y
	button.offset_right = bottom_right.x
	button.offset_bottom = bottom_right.y
	button.add_theme_font_size_override("font_size", 13)
	button.name = "Touch_" + caption
	if caption == "MENU":
		button.pressed.connect(action)
	else:
		button.pressed.connect(_run_mobile_action.bind(action))
	parent.add_child(button)
	if caption != "MENU":
		mobile_control_nodes.append(button)
		button.gui_input.connect(func(event: InputEvent): _on_mobile_control_gui_input(event, button))

func _hit_nearby() -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.48
	_play_action_animation("attack", 0.62)
	if weapon_equipped and is_instance_valid(equipped_tool):
		equipped_tool.rotation = Vector3.ZERO
		var tool_swing := create_tween()
		tool_swing.tween_property(equipped_tool, "rotation:z", deg_to_rad(-58.0), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tool_swing.tween_property(equipped_tool, "rotation:z", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var nearest: Node3D = null
	var nearest_distance := 3.8
	var forward := -visual_root.global_transform.basis.z
	for candidate in get_tree().get_nodes_in_group("wildlife"):
		if not is_instance_valid(candidate) or not candidate is Node3D:
			continue
		var offset: Vector3 = candidate.global_position - global_position
		var distance: float = offset.length()
		if distance < nearest_distance and distance > 0.1 and forward.dot(offset.normalized()) > -0.15:
			nearest = candidate
			nearest_distance = distance
	if nearest != null and nearest.has_method("receive_damage"):
		nearest.call("receive_damage", float(character_stats.call("get_stat", "melee_damage")) if is_instance_valid(character_stats) else (22.0 if weapon_equipped else 9.0))
		GameState.notification.emit("Hit! " + ("Hatchet strike" if weapon_equipped else "Unarmed strike"))
		if is_instance_valid(right_arm):
			right_arm.rotation.x = -1.15
			var arm_tween := create_tween()
			arm_tween.tween_property(right_arm, "rotation:x", 0.0, 0.22)
	else:
		GameState.notification.emit("No animal in melee range.")

func _toggle_equipment() -> void:
	_play_action_animation("equip", 0.58)
	weapon_equipped = not weapon_equipped
	if weapon_equipped:
		if is_instance_valid(equipment_rig):
			equipment_rig.call("equip", "weapon_main", hatchet_item)
		if is_instance_valid(character_stats):
			character_stats.call("add_modifier", {"stat": "melee_damage", "op": "flat", "amount": 13.0, "source_id": "trail_hatchet"})
		if not is_instance_valid(equipped_tool):
			equipped_tool = Node3D.new()
			equipped_tool.name = "EquippedTrailHatchet"
			var handle := MeshInstance3D.new()
			var handle_mesh := CylinderMesh.new()
			handle_mesh.top_radius = 0.035
			handle_mesh.bottom_radius = 0.045
			handle_mesh.height = 0.62
			handle.mesh = handle_mesh
			handle.rotation.z = deg_to_rad(18.0)
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.30, 0.17, 0.09)
			handle.material_override = wood
			equipped_tool.add_child(handle)
			var blade := MeshInstance3D.new()
			var blade_mesh := BoxMesh.new()
			blade_mesh.size = Vector3(0.34, 0.20, 0.07)
			blade.mesh = blade_mesh
			blade.position = Vector3(0.13, 0.23, 0.0)
			blade.rotation.z = deg_to_rad(-18.0)
			var metal := StandardMaterial3D.new()
			metal.albedo_color = Color(0.58, 0.64, 0.67)
			metal.metallic = 0.72
			metal.roughness = 0.28
			blade.material_override = metal
			equipped_tool.add_child(blade)
			_attach_equipped_tool()
		_play_action_animation("equip", 0.58)
		GameState.notification.emit("Trail hatchet equipped. Melee damage: 22.")
	else:
		if is_instance_valid(equipment_rig):
			equipment_rig.call("unequip", "weapon_main")
		if is_instance_valid(character_stats):
			character_stats.call("remove_modifier", "trail_hatchet")
		if is_instance_valid(equipped_tool):
			equipped_tool.queue_free()
			equipped_tool = null
		_play_action_animation("equip", 0.58)
		GameState.notification.emit("Hatchet unequipped. Melee damage: 9.")

func _use_item() -> void:
	_play_action_animation("use", 0.52)
	if GameState.health < 88.0 and int(GameState.inventory.get("herb", 0)) > 0:
		GameState.consume("herb")
	elif GameState.thirst < 82.0 and int(GameState.inventory.get("water", 0)) > 0:
		GameState.consume("water")
	elif GameState.hunger < 82.0 and int(GameState.inventory.get("berries", 0)) > 0:
		GameState.consume("berries")
	elif GameState.hunger < 82.0 and int(GameState.inventory.get("meat", 0)) > 0:
		GameState.consume("meat")
	else:
		interact_nearby()

func _request_dodge() -> void:
	dodge_requested = true


func _try_stand_from_crouch(show_notice: bool = true) -> bool:
	if not crouch_toggled:
		return true
	var standing_shape := CapsuleShape3D.new()
	standing_shape.radius = 0.38
	standing_shape.height = 1.76
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_shape
	query.transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.93, 0.0))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.margin = 0.015
	var overlaps := get_world_3d().direct_space_state.intersect_shape(query, 8)
	if not overlaps.is_empty():
		if show_notice:
			GameState.notification.emit("Low ceiling. Move to open space before standing.")
		return false
	crouch_toggled = false
	player_capsule.height = 1.8
	player_collision.position.y = 0.9
	sprint_toggled = false
	return true

func _toggle_crouch() -> void:
	if crouch_toggled:
		if not _try_stand_from_crouch():
			return
		GameState.notification.emit("Surfacing" if is_in_water_at_player() else "Standing")
	else:
		crouch_toggled = true
		player_capsule.height = 1.24
		player_collision.position.y = 0.62
		sprint_toggled = false
		GameState.notification.emit("Diving" if is_in_water_at_player() else "Crouching")


func toggle_view() -> void:
	first_person = not first_person
	spring_arm.spring_length = 0.0 if first_person else 4.5
	visual_root.visible = not first_person

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view(event.relative, MOUSE_SENSITIVITY * camera_sensitivity_multiplier)
	elif event is InputEventScreenTouch:
		if event.pressed:
			var viewport_width := get_viewport().get_visible_rect().size.x
			if event.position.x > viewport_width * 0.38:
				_camera_touch_indices[event.index] = true
		else:
			_camera_touch_indices.erase(event.index)
	elif event is InputEventScreenDrag and _camera_touch_indices.has(event.index):
		_rotate_view(event.relative, TOUCH_SENSITIVITY * camera_sensitivity_multiplier)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_V:
			toggle_view()
		elif event.keycode == KEY_C:
			_toggle_crouch()
		elif event.keycode == KEY_X:
			dodge_requested = true
		elif event.keycode == KEY_E:
			interact_nearby()
		elif event.keycode == KEY_F:
			_hit_nearby()
		elif event.keycode == KEY_Q:
			_toggle_equipment()
		elif event.keycode == KEY_R:
			_use_item()
		elif event.keycode == KEY_TAB:
			_open_action_menu()
		elif event.keycode == KEY_F5:
			GameState.save_game(global_position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_hit_nearby()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _rotate_view(relative: Vector2, sensitivity: float) -> void:
	rotate_y(-relative.x * sensitivity)
	camera_pivot.rotate_x(-relative.y * sensitivity)
	camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-65), deg_to_rad(55))

func _apply_steep_slope_slide(delta: float, swimming: bool) -> void:
	if swimming or is_on_floor() or velocity.y > 0.0:
		return
	var ray_from := global_position + Vector3.UP * 0.25
	var ray_to := global_position + Vector3.DOWN * 0.95
	var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to, collision_mask, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var surface_normal: Vector3 = hit.get("normal", Vector3.UP)
	if surface_normal.angle_to(Vector3.UP) <= floor_max_angle:
		return
	var downhill := Vector3.DOWN.slide(surface_normal)
	if downhill.length_squared() > 0.001:
		velocity += downhill.normalized() * gravity * 0.65 * delta

func _physics_process(delta: float) -> void:
	hud_refresh_timer += delta
	if is_instance_valid(perf_label) and perf_label.visible:
		perf_refresh_timer += delta
		if perf_refresh_timer >= 0.5:
			perf_refresh_timer = 0.0
			var fps := Performance.get_monitor(Performance.TIME_FPS)
			var frame_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			var video_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
			perf_label.text = "DEVICE PERFORMANCE\nFPS %d  |  Frame %.1f ms\nDraw calls %d  |  Video %.1f MB" % [int(fps), frame_ms, int(draw_calls), video_mb]
	context_scan_timer += delta
	action_animation_timer = maxf(0.0, action_animation_timer - delta)
	if context_scan_timer >= 0.18:
		context_scan_timer = 0.0
		_update_context_prompt()
	if hud_refresh_timer >= 0.25:
		hud_refresh_timer = 0.0
		_refresh_hud()
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	dodge_timer = maxf(0.0, dodge_timer - delta)
	var swimming := false
	underwater = false
	if is_on_floor():
		coyote_timer = 0.14
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)
	if Input.is_action_just_pressed("jump") or jump_requested:
		jump_buffer_timer = 0.16
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
	for manager in get_tree().get_nodes_in_group("world_manager"):
		if manager.has_method("is_in_water"):
			swimming = manager.is_in_water(global_position)
			if swimming and manager.has_method("is_underwater"):
				underwater = manager.is_underwater(global_position + Vector3(0.0, 1.62, 0.0))
	if swimming != was_swimming:
		_play_action_animation("swim_enter" if swimming else "swim_exit", 0.52)
		was_swimming = swimming
	if is_instance_valid(camera):
		camera.environment = underwater_environment if underwater else null
	if underwater != _last_underwater_audio_state:
		_last_underwater_audio_state = underwater
		for audio_node in get_tree().get_nodes_in_group("frontier_audio"):
			if audio_node.has_method("set_underwater_active"):
				audio_node.call("set_underwater_active", underwater)
	if swimming:
		var vertical_target := -1.65 if crouch_toggled else 0.0
		velocity.y = move_toward(velocity.y, vertical_target, delta * (3.2 if crouch_toggled else 2.0))
		if underwater:
			oxygen = maxf(0.0, oxygen - 12.0 * delta)
			if oxygen <= 0.0:
				oxygen_damage_timer += delta
				if oxygen_damage_timer >= 1.0:
					oxygen_damage_timer = 0.0
					receive_damage(4.0)
				velocity.y = maxf(velocity.y, 1.1)
				_try_stand_from_crouch(false)
		else:
			oxygen_damage_timer = 0.0
			oxygen = minf(100.0, oxygen + 24.0 * delta)
	else:
		oxygen_damage_timer = 0.0
		oxygen = minf(100.0, oxygen + 35.0 * delta)
	if not swimming and not is_on_floor():
		velocity.y -= gravity * delta
	var stick := Vector2.ZERO
	if is_instance_valid(joystick):
		stick = joystick.get("vector")
	var input_vector := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left") + stick.x,
		Input.get_action_strength("move_forward") - Input.get_action_strength("move_back") - stick.y
	).limit_length(1.0)
	# Move relative to the camera's flattened forward/right axes, not a potentially
	# reversed imported-model visual root.
	var camera_forward := -camera_pivot.global_transform.basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var camera_right := camera_pivot.global_transform.basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()
	var direction := (camera_right * input_vector.x + camera_forward * input_vector.y).normalized()
	if dodge_requested and dodge_cooldown <= 0.0 and not swimming and not crouch_toggled and GameState.spend_stamina(14.0):
		dodge_direction = direction if direction.length() > 0.05 else camera_forward
		dodge_timer = 0.32
		dodge_cooldown = 0.88
		velocity.x = dodge_direction.x * 8.8
		velocity.z = dodge_direction.z * 8.8
		_play_action_animation("dodge", 0.38)
	dodge_requested = false
	var wants_sprint := sprint_toggled or sprint_requested or Input.is_action_pressed("sprint")
	var speed := 2.8 if swimming else (1.85 if crouch_toggled else WALK_SPEED)
	var sprinting_in_water := false
	if swimming:
		if wants_sprint and input_vector.length() > 0.1 and GameState.spend_stamina(6.0 * delta):
			speed = 3.8
			sprinting_in_water = true
		elif dodge_timer <= 0.0:
			GameState.restore_stamina(7.2 * delta)
	elif wants_sprint and not crouch_toggled and input_vector.length() > 0.1 and GameState.spend_stamina(4.8 * delta):
		speed = SPRINT_SPEED
	elif dodge_timer <= 0.0:
		GameState.restore_stamina(7.2 * delta)
	var horizontal_speed_before_move := Vector2(velocity.x, velocity.z).length()
	if dodge_timer > 0.0:
		velocity.x = dodge_direction.x * 8.8
		velocity.z = dodge_direction.z * 8.8
	elif direction.length() > 0.05:
		# Acceleration and braking give the explorer weight instead of instant arcade movement.
		var acceleration := 13.5 if wants_sprint else 10.5
		if swimming:
			acceleration = 6.2 if sprinting_in_water else 4.8
		velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
		var target_yaw := 0.0 if weapon_equipped else atan2(-direction.x, -direction.z) - global_rotation.y
		var yaw_difference := wrapf(target_yaw - visual_root.rotation.y, -PI, PI)
		movement_turn_amount = lerpf(movement_turn_amount, clampf(yaw_difference * 0.72, -1.0, 1.0), delta * 5.5)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, delta * (7.0 if wants_sprint else 8.5))
		var gait_rate := lerpf(7.0, 14.0, clampf(horizontal_speed_before_move / SPRINT_SPEED, 0.0, 1.0))
		walk_clock += delta * gait_rate
		animation_blend = move_toward(animation_blend, 1.0, delta * 3.8)
		locomotion_intensity = move_toward(locomotion_intensity, clampf(speed / SPRINT_SPEED, 0.0, 1.0), delta * 2.8)
		_animate_limbs(sin(walk_clock) * (0.95 if wants_sprint else 0.68) * (0.28 if swimming else 1.0))
	else:
		animation_blend = move_toward(animation_blend, 0.0, delta * 4.2)
		locomotion_intensity = move_toward(locomotion_intensity, 0.0, delta * 3.2)
		movement_turn_amount = move_toward(movement_turn_amount, 0.0, delta * 4.0)
		_animate_limbs(0.0)
		velocity.x = move_toward(velocity.x, 0.0, 13.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 13.0 * delta)
		idle_animation_clock += delta
	if swimming and jump_buffer_timer > 0.0:
		velocity.y = 3.8
		_try_stand_from_crouch(false)
		jump_buffer_timer = 0.0
	elif jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		_try_stand_from_crouch(false)
		velocity.y = JUMP_VELOCITY
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
	jump_requested = false
	sprint_requested = false
	_apply_steep_slope_slide(delta, swimming)
	move_and_slide()
	if is_on_floor() and input_vector.length() > 0.1 and not swimming:
		footstep_timer -= delta
		if footstep_timer <= 0.0:
			var audio_nodes := get_tree().get_nodes_in_group("frontier_audio")
			if not audio_nodes.is_empty() and audio_nodes[0].has_method("play_footstep"):
				var surface_type := "grass"
				for manager in get_tree().get_nodes_in_group("world_manager"):
					if manager.has_method("surface_audio_at"):
						surface_type = str(manager.call("surface_audio_at", global_position))
						break
				audio_nodes[0].call("play_footstep", global_position, wants_sprint, surface_type)
			footstep_timer = 0.34 if wants_sprint else 0.48
	else:
		footstep_timer = minf(footstep_timer, 0.12)
	var imported_state := "idle"
	if swimming:
		imported_state = "swim"
	elif not is_on_floor():
		imported_state = "jump" if velocity.y > 0.0 else "fall"
	elif crouch_toggled:
		imported_state = "crouch_walk" if input_vector.length() > 0.1 else "crouch"
	elif input_vector.length() > 0.1:
		if weapon_equipped and input_vector.x < -0.25:
			imported_state = "strafe_left"
		elif weapon_equipped and input_vector.x > 0.25:
			imported_state = "strafe_right"
		elif weapon_equipped and input_vector.y < -0.25:
			imported_state = "strafe_back"
		else:
			imported_state = "run" if wants_sprint else "walk"
	if action_animation_timer > 0.0:
		_update_imported_animation(action_animation_state)
		_animate_imported_fallback(action_animation_state, delta)
	else:
		_update_imported_animation(imported_state)
		_animate_imported_fallback(imported_state, delta)
		if not action_animation_state.is_empty():
			action_animation_state = ""
	if was_grounded and not is_on_floor():
		landing_bounce = 0.0
	elif not was_grounded and is_on_floor():
		landing_bounce = 1.0
		_play_action_animation("land", 0.42)
	was_grounded = is_on_floor()
	landing_bounce = move_toward(landing_bounce, 0.0, delta * 3.8)
	if is_instance_valid(visual_root):
		var gait := sin(walk_clock * 2.0) * animation_blend
		visual_root.position.y = absf(gait) * 0.035 - landing_bounce * 0.10
		# Subtle banking and counter-rotation sell body weight during sharp turns.
		visual_root.rotation.z = lerpf(visual_root.rotation.z, -movement_turn_amount * 0.055 - gait * 0.022, delta * 6.5)
		if is_instance_valid(torso_visual):
			torso_visual.rotation.x = lerpf(torso_visual.rotation.x, -locomotion_intensity * 0.075 + landing_bounce * 0.12, delta * 6.0)
		if is_instance_valid(head_visual):
			head_visual.rotation.x = lerpf(head_visual.rotation.x, sin(idle_animation_clock * 1.3) * 0.012 + sin(walk_clock) * animation_blend * 0.018, delta * 5.0)

func _animate_imported_fallback(state: String, delta: float) -> void:
	if not is_instance_valid(imported_skeleton):
		return
	# Prefer authored clips. These bone poses are a smooth fallback for states
	# that the imported model does not contain.
	if is_instance_valid(imported_animation_player) and not IMPORTED_RIG_LIBRARY.choose_clip(imported_animation_player, state).is_empty():
		return
	var phase := walk_clock
	var swing := sin(phase) * (0.78 if state == "run" else 0.50) * maxf(locomotion_intensity, 0.25)
	var arm_l := 0.0
	var arm_r := 0.0
	var leg_l := 0.0
	var leg_r := 0.0
	var elbow_r := 0.0
	var elbow_l := 0.0
	var spine_lean := 0.0
	var head_tilt := 0.0
	var torso_twist := movement_turn_amount * 0.10
	var head_turn := -movement_turn_amount * 0.07
	match state:
		"walk", "run", "crouch_walk", "strafe_left", "strafe_right", "strafe_back":
			var crouch_factor := 0.48 if state == "crouch_walk" else 1.0
			arm_l = swing * crouch_factor
			arm_r = -swing * crouch_factor
			leg_l = -swing * crouch_factor + (0.42 if state == "crouch_walk" else 0.0)
			leg_r = swing * crouch_factor + (0.42 if state == "crouch_walk" else 0.0)
			if state == "crouch_walk":
				torso_twist -= 0.16
			elif state == "strafe_left":
				arm_l -= 0.12
				leg_l -= 0.18
				leg_r += 0.18
			elif state == "strafe_right":
				arm_r -= 0.12
				leg_l += 0.18
				leg_r -= 0.18
			elif state == "strafe_back":
				arm_l *= -0.65
				arm_r *= -0.65
				leg_l *= -0.72
				leg_r *= -0.72
			elbow_l = -0.10 - absf(swing) * 0.18
			elbow_r = -0.10 - absf(swing) * 0.18
		"crouch":
			arm_l = -0.18
			arm_r = -0.18
			leg_l = 0.58
			leg_r = 0.58
			torso_twist = -0.20
		"dodge":
			arm_l = -0.72
			arm_r = -0.52
			elbow_l = -0.38
			elbow_r = -0.52
			leg_l = 0.48
			leg_r = -0.48
			torso_twist = -0.32
			spine_lean = -0.18
			head_tilt = 0.10
		"jump":
			arm_l = -0.82
			arm_r = -0.82
			elbow_l = -0.22
			elbow_r = -0.22
			leg_l = 0.30
			leg_r = -0.30
			spine_lean = -0.12
		"fall":
			arm_l = -0.48
			arm_r = -0.48
			elbow_l = -0.18
			elbow_r = -0.18
			leg_l = 0.18
			leg_r = -0.18
			spine_lean = -0.08
		"attack":
			var p := 1.0 - clampf(action_animation_timer / maxf(action_animation_duration, 0.01), 0.0, 1.0)
			var strike := sin(p * PI)
			arm_r = -1.35 * strike
			arm_l = 0.20 * strike
			elbow_r = -0.72 * strike
			elbow_l = -0.16 * strike
			torso_twist = 0.18 * strike
			spine_lean = -0.10 * strike
			head_tilt = -0.06 * strike
		"equip":
			arm_r = -0.88
			elbow_r = -0.30
		"interact", "use":
			var p := 1.0 - clampf(action_animation_timer / maxf(action_animation_duration, 0.01), 0.0, 1.0)
			arm_r = -0.92 * sin(p * PI)
			elbow_r = -0.38 * sin(p * PI)
		"land":
			arm_l = 0.25
			arm_r = 0.25
			leg_l = -0.22
			leg_r = -0.22
		"hurt":
			arm_l = 0.62
			arm_r = 0.62
			leg_l = -0.12
			leg_r = -0.12
		"swim":
			arm_l = sin(phase * 0.7) * 0.68
			arm_r = -sin(phase * 0.7) * 0.68
			elbow_l = -0.26 - absf(arm_l) * 0.22
			elbow_r = -0.26 - absf(arm_r) * 0.22
			leg_l = sin(phase * 0.7) * 0.24
			leg_r = -sin(phase * 0.7) * 0.24
			spine_lean = -0.08
		"swim_enter":
			var splash_pose := sin((1.0 - clampf(action_animation_timer / maxf(action_animation_duration, 0.01), 0.0, 1.0)) * PI)
			arm_l = -0.95 * splash_pose
			arm_r = -0.95 * splash_pose
			leg_l = 0.38 * splash_pose
			leg_r = -0.38 * splash_pose
			torso_twist = -0.16 * splash_pose
		"swim_exit":
			var climb_pose := sin((1.0 - clampf(action_animation_timer / maxf(action_animation_duration, 0.01), 0.0, 1.0)) * PI)
			arm_l = 0.78 * climb_pose
			arm_r = 0.78 * climb_pose
			leg_l = -0.22 * climb_pose
			leg_r = -0.22 * climb_pose
			torso_twist = 0.12 * climb_pose
	_apply_imported_bone_pose(["upperarm_l", "upper_arm_l"], Vector3.RIGHT, arm_l, delta)
	_apply_imported_bone_pose(["upperarm_r", "upper_arm_r"], Vector3.RIGHT, arm_r, delta)
	_apply_imported_bone_pose(["thigh_l", "upperleg_l"], Vector3.RIGHT, leg_l, delta)
	_apply_imported_bone_pose(["thigh_r", "upperleg_r"], Vector3.RIGHT, leg_r, delta)
	_apply_imported_bone_pose(["lowerarm_r", "lower_arm_r"], Vector3.RIGHT, elbow_r, delta)
	_apply_imported_bone_pose(["lowerarm_l", "lower_arm_l"], Vector3.RIGHT, elbow_l, delta)
	_apply_imported_bone_pose(["spine_02", "spine_01", "chest"], Vector3.RIGHT, spine_lean, delta)
	_apply_imported_bone_pose(["spine_02", "spine_01", "chest"], Vector3.UP, torso_twist, delta)
	_apply_imported_bone_pose(["head", "head_end"], Vector3.UP, head_turn + head_tilt, delta)

func _apply_imported_bone_pose(candidates: Array, axis: Vector3, angle: float, delta: float) -> void:
	for candidate in candidates:
		var index := imported_skeleton.find_bone(str(candidate))
		if index < 0:
			continue
		var current := imported_skeleton.get_bone_pose_rotation(index)
		var target := Quaternion(axis, angle)
		imported_skeleton.set_bone_pose_rotation(index, current.slerp(target, clampf(delta * 12.0, 0.0, 1.0)))
		return

func _animate_limbs(amount: float) -> void:
	if not is_instance_valid(player_skeleton):
		return
	_pose_limb_bone("left_arm", amount)
	_pose_limb_bone("right_arm", -amount)
	_pose_limb_bone("left_leg", -amount)
	_pose_limb_bone("right_leg", amount)

func _pose_limb_bone(limb_name: String, angle: float) -> void:
	if not limb_bone_indices.has(limb_name):
		return
	var bone_index: int = limb_bone_indices[limb_name]
	var current := player_skeleton.get_bone_pose_rotation(bone_index)
	var target := Quaternion(Vector3.RIGHT, angle)
	player_skeleton.set_bone_pose_rotation(bone_index, current.slerp(target, 0.28))

func load_saved_game() -> void:
	var data := GameState.load_game()
	if data.has("player_position"):
		var saved: Array = data["player_position"]
		if saved.size() == 3:
			global_position = Vector3(float(saved[0]), float(saved[1]), float(saved[2]))
	for manager in get_tree().get_nodes_in_group("world_manager"):
		if manager.has_method("restore_saved_structures"):
			manager.restore_saved_structures()

func cycle_graphics() -> void:
	settings_quality = (settings_quality + 1) % 4
	var preset_name := "MEDIUM"
	for manager in get_tree().get_nodes_in_group("world_manager"):
		if manager.has_method("set_quality"):
			preset_name = manager.set_quality(settings_quality)
	GameState.notification.emit("Graphics: " + preset_name)

func place_campfire() -> void:
	var target := global_position - global_transform.basis.z * 2.2
	for manager in get_tree().get_nodes_in_group("world_manager"):
		if manager.has_method("place_campfire"):
			target.y = manager._terrain_height(target.x, target.z)
			manager.place_campfire(target)
			return

func place_shelter() -> void:
	var target := global_position - global_transform.basis.z * 3.0
	for manager in get_tree().get_nodes_in_group("world_manager"):
		if manager.has_method("place_shelter"):
			target.y = manager._terrain_height(target.x, target.z)
			manager.place_shelter(target)
			return

func interact_nearby() -> void:
	_play_action_animation("interact", 0.68)
	var nearest: Node = null
	var nearest_distance := 3.8
	for candidate in get_tree().get_nodes_in_group("interactable"):
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest and nearest.has_method("interact"):
		nearest.interact()
	else:
		GameState.notification.emit("Nothing nearby to interact with.")

func receive_damage(amount: float) -> void:
	_play_action_animation("hurt", 0.48)
	GameState.health = maxf(0.0, GameState.health - amount)
	GameState.stats_changed.emit()
	if GameState.health <= 0.0:
		GameState.health = 65.0
		GameState.hunger = maxf(15.0, GameState.hunger - 20.0)
		GameState.thirst = maxf(15.0, GameState.thirst - 20.0)
		global_position = Vector3(0, 5, 0)
		velocity = Vector3.ZERO
		crouch_toggled = false
		sprint_toggled = false
		sprint_requested = false
		dodge_requested = false
		dodge_timer = 0.0
		dodge_cooldown = 0.0
		jump_requested = false
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		was_swimming = false
		underwater = false
		oxygen = 100.0
		oxygen_damage_timer = 0.0
		for audio_node in get_tree().get_nodes_in_group("frontier_audio"):
			if audio_node.has_method("set_underwater_active"):
				audio_node.call("set_underwater_active", false)
		_last_underwater_audio_state = false
		player_capsule.height = 1.8
		player_collision.position.y = 0.9
		if is_instance_valid(camera):
			camera.environment = null
		GameState.notification.emit("You recovered at camp. Check your supplies.")
		GameState.stats_changed.emit()

func is_in_water_at_player() -> bool:
	for manager in get_tree().get_nodes_in_group("world_manager"):
		if manager.has_method("is_in_water"):
			return bool(manager.call("is_in_water", global_position))
	return false

func _show_notice(message: String) -> void:
	if is_instance_valid(notice_label):
		notice_label.text = message
		var timer := get_tree().create_timer(3.0)
		timer.timeout.connect(func():
			if is_instance_valid(notice_label) and notice_label.text == message:
				notice_label.text = ""
		)

func _refresh_hud() -> void:
	if not is_instance_valid(hud_label):
		return
	var water_status := ""
	var show_oxygen := underwater or oxygen < 99.9 or is_in_water_at_player()
	if is_instance_valid(oxygen_bar):
		oxygen_bar.value = oxygen
		oxygen_bar.visible = show_oxygen
	if is_instance_valid(oxygen_caption):
		oxygen_caption.visible = show_oxygen
		oxygen_caption.text = "UNDERWATER OXYGEN" if underwater else "OXYGEN"
	if underwater:
		water_status = "UNDERWATER  •  OXYGEN %d%%  •  JUMP TO SURFACE" % int(oxygen)
	elif oxygen < 100.0 or is_in_water_at_player():
		water_status = "SWIMMING  •  OXYGEN %d%%  •  C TO DIVE" % int(oxygen)
	hud_label.text = "%s  •  DAY %d  %02d:%02d\nHP %d  FOOD %d  WATER %d  STAMINA %d\nWOOD %d  STONE %d  BERRIES %d  HERBS %d  FIRE %d  SHELTER %d\nQUEST %d\n%s" % [
		GameState.PLAYER_NAME,
		GameState.day, int(GameState.world_time), int(fposmod(GameState.world_time * 60.0, 60.0)),
		int(GameState.health), int(GameState.hunger), int(GameState.thirst), int(GameState.stamina),
		int(GameState.inventory.get("wood", 0)), int(GameState.inventory.get("stone", 0)),
		int(GameState.inventory.get("berries", 0)), int(GameState.inventory.get("herb", 0)),
		int(GameState.inventory.get("campfire_kit", 0)), int(GameState.inventory.get("shelter_kit", 0)), GameState.quest_stage, water_status
	]
	if is_instance_valid(quest_tracker_label):
		var objectives := [
			"Find the Frontier Guide",
			"Gather supplies  •  Wood %d/4  Stone %d/3" % [int(GameState.inventory.get("wood", 0)), int(GameState.inventory.get("stone", 0))],
			"Craft and place a campfire",
			"Explore the lake and cave  •  %s / %s" % ["Lake found" if bool(GameState.discovered_locations.get("lake", false)) else "Lake unknown", "Cave found" if bool(GameState.discovered_locations.get("cave", false)) else "Cave unknown"],
			"Valley explored  •  Return to free exploration"
		]
		quest_tracker_label.text = "CURRENT OBJECTIVE\n" + objectives[clampi(GameState.quest_stage, 0, objectives.size() - 1)]
