extends CanvasLayer
class_name FrontierSettings

const SAVE_PATH := "user://wild_frontier_settings.cfg"
var player: Node3D
var world: Node
var panel: PanelContainer
var quality_option: OptionButton
var adaptive_toggle: CheckButton
var fps_toggle: CheckButton
var fps_limit: OptionButton
var sensitivity_slider: HSlider
var fov_slider: HSlider
var volume_slider: HSlider
var status_label: Label

func open_for(target_player: Node3D, target_world: Node, _fps_label: Label) -> void:
	player = target_player
	world = target_world
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_build_ui()
	_load_settings()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.015, 0.025, 0.04, 0.88)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 12
	panel.offset_top = 12
	panel.offset_right = -12
	panel.offset_bottom = -12
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.065, 0.085, 0.98)
	style.border_color = Color(0.30, 0.63, 0.67, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 7)
	scroll.add_child(content)
	var heading := Label.new()
	heading.text = "WILD FRONTIER  /  SETTINGS"
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color(0.55, 0.88, 0.88))
	content.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = "Customize visuals, camera and sound"
	subtitle.add_theme_color_override("font_color", Color(0.70, 0.78, 0.80))
	content.add_child(subtitle)
	content.add_child(HSeparator.new())
	quality_option = _add_option(content, "Graphics quality", ["Mobile", "Medium", "High", "Ultra"])
	adaptive_toggle = _add_check(content, "Adaptive graphics (recommended)")
	fps_limit = _add_option(content, "FPS limit", ["30 FPS", "45 FPS", "60 FPS", "90 FPS", "Unlimited"])
	fps_toggle = _add_check(content, "Show performance monitor")
	sensitivity_slider = _add_slider(content, "Camera sensitivity", 0.5, 2.0, 0.05)
	fov_slider = _add_slider(content, "Camera field of view", 60.0, 90.0, 1.0)
	volume_slider = _add_slider(content, "Master volume", 0.0, 100.0, 1.0)
	status_label = Label.new()
	status_label.text = "Settings are saved on this device."
	status_label.add_theme_color_override("font_color", Color(0.65, 0.80, 0.74))
	content.add_child(status_label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	content.add_child(buttons)
	var defaults := Button.new()
	defaults.text = "DEFAULTS"
	defaults.pressed.connect(_reset_defaults)
	buttons.add_child(defaults)
	var close := Button.new()
	close.text = "SAVE & CLOSE"
	close.pressed.connect(_save_and_close)
	buttons.add_child(close)

func _add_option(parent: VBoxContainer, caption: String, choices: Array) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Label.new()
	label.text = caption
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var option := OptionButton.new()
	option.custom_minimum_size.x = 170
	for choice in choices:
		option.add_item(str(choice))
	row.add_child(option)
	return option

func _add_check(parent: VBoxContainer, caption: String) -> CheckButton:
	var check := CheckButton.new()
	check.text = caption
	parent.add_child(check)
	return check

func _add_slider(parent: VBoxContainer, caption: String, low: float, high: float, step: float) -> HSlider:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 1)
	parent.add_child(row)
	var label := Label.new()
	label.text = caption
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	return slider

func _load_settings() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	quality_option.select(clampi(int(config.get_value("graphics", "quality", 3)), 0, 3))
	adaptive_toggle.button_pressed = bool(config.get_value("graphics", "adaptive", true))
	fps_limit.select(clampi(int(config.get_value("graphics", "fps_limit", 2)), 0, 4))
	fps_toggle.button_pressed = bool(config.get_value("display", "show_fps", false))
	sensitivity_slider.value = float(config.get_value("controls", "sensitivity", 1.0))
	fov_slider.value = float(config.get_value("controls", "fov", 76.0))
	volume_slider.value = float(config.get_value("audio", "master", 80.0))
	_apply_settings()

func _apply_settings() -> void:
	if is_instance_valid(world) and world.has_method("set_quality"):
		world.set_quality(quality_option.selected)
	if is_instance_valid(world):
		world.set("adaptive_quality_enabled", adaptive_toggle.button_pressed)
	if is_instance_valid(player):
		player.set("camera_sensitivity_multiplier", sensitivity_slider.value)
		if is_instance_valid(player.get("camera")):
			player.get("camera").fov = fov_slider.value
		if is_instance_valid(player.get("perf_label")):
			player.get("perf_label").visible = fps_toggle.button_pressed
	var fps_values := [30, 45, 60, 90, 0]
	Engine.max_fps = fps_values[fps_limit.selected]
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(0.001, volume_slider.value / 100.0)))
		AudioServer.set_bus_mute(master_bus, volume_slider.value <= 0.0)

func _save_and_close() -> void:
	_apply_settings()
	var config := ConfigFile.new()
	config.set_value("graphics", "quality", quality_option.selected)
	config.set_value("graphics", "adaptive", adaptive_toggle.button_pressed)
	config.set_value("graphics", "fps_limit", fps_limit.selected)
	config.set_value("display", "show_fps", fps_toggle.button_pressed)
	config.set_value("controls", "sensitivity", sensitivity_slider.value)
	config.set_value("controls", "fov", fov_slider.value)
	config.set_value("audio", "master", volume_slider.value)
	var result := config.save(SAVE_PATH)
	GameState.notification.emit("Settings saved." if result == OK else "Could not save settings.")
	get_tree().paused = false
	queue_free()

func _exit_tree() -> void:
	if get_tree().paused:
		get_tree().paused = false

func _reset_defaults() -> void:
	quality_option.select(3)
	adaptive_toggle.button_pressed = true
	fps_limit.select(2)
	fps_toggle.button_pressed = false
	sensitivity_slider.value = 1.0
	fov_slider.value = 76.0
	volume_slider.value = 80.0
	_apply_settings()
	status_label.text = "Defaults restored. Tap SAVE & CLOSE."

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		player.set("camera_sensitivity_multiplier", sensitivity_slider.value)
		var active_camera = player.get("camera")
		if is_instance_valid(active_camera):
			active_camera.fov = fov_slider.value
