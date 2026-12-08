extends CharacterBody3D
class_name FrontierPlayer
const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.0
const JUMP_VELOCITY := 5.2
const MOUSE_SENSITIVITY := 0.0025
const TOUCH_SENSITIVITY := 0.004
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var first_person := false
var jump_requested := false
func _ready() -> void:
	_build_body()
	_build_camera()
	_build_mobile_hud()
func _build_body() -> void:
	var visual := MeshInstance3D.new()
	visual.name = "PlayerVisual"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	visual.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.25, 0.30)
	material.roughness = 0.82
	visual.material_override = material
	visual.position.y = 0.9
	add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)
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
func _build_mobile_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var switch_button := Button.new()
	switch_button.text = "VIEW"
	switch_button.custom_minimum_size = Vector2(94, 48)
	switch_button.anchor_left = 1.0
	switch_button.anchor_right = 1.0
	switch_button.offset_left = -112
	switch_button.offset_right = -18
	switch_button.offset_top = 18
	switch_button.offset_bottom = 66
	switch_button.pressed.connect(toggle_view)
	layer.add_child(switch_button)
	var jump_button := Button.new()
	jump_button.text = "JUMP"
	jump_button.custom_minimum_size = Vector2(100, 58)
	jump_button.anchor_left = 1.0
	jump_button.anchor_top = 1.0
	jump_button.anchor_right = 1.0
	jump_button.anchor_bottom = 1.0
	jump_button.offset_left = -126
	jump_button.offset_top = -92
	jump_button.offset_right = -20
	jump_button.offset_bottom = -24
	jump_button.pressed.connect(func(): jump_requested = true)
	layer.add_child(jump_button)
	var hint := Label.new()
	hint.text = "WASD: MOVE  •  DRAG: LOOK"
	hint.position = Vector2(18, 18)
	hint.add_theme_font_size_override("font_size", 16)
	layer.add_child(hint)
func toggle_view() -> void:
	first_person = not first_person
	spring_arm.spring_length = 0.0 if first_person else 4.5
	$PlayerVisual.visible = not first_person
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view(event.relative, MOUSE_SENSITIVITY)
	elif event is InputEventScreenDrag and event.position.x > get_viewport().get_visible_rect().size.x * 0.35:
		_rotate_view(event.relative, TOUCH_SENSITIVITY)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_V:
		toggle_view()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _rotate_view(relative: Vector2, sensitivity: float) -> void:
	rotate_y(-relative.x * sensitivity)
	camera_pivot.rotate_x(-relative.y * sensitivity)
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-65), deg_to_rad(55))
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var input_vector := Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_forward") - Input.get_action_strength("move_back"))
	input_vector = input_vector.normalized()
	var direction := (transform.basis * Vector3(input_vector.x, 0, input_vector.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED * 5.0 * delta)
	if (Input.is_action_just_pressed("jump") or jump_requested) and is_on_floor():
		velocity.y = JUMP_VELOCITY
	jump_requested = false
	move_and_slide()
