extends CanvasLayer

func _ready() -> void:
	layer = 100
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.018, 0.035, 0.047, 0.96)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/branding/wildfrontier_logo.svg")
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.anchor_left = 0.12
	logo.anchor_right = 0.88
	logo.anchor_top = 0.22
	logo.anchor_bottom = 0.78
	logo.offset_left = 0.0
	logo.offset_right = 0.0
	logo.offset_top = 0.0
	logo.offset_bottom = 0.0
	logo.modulate.a = 0.0
	add_child(logo)

	var tween := create_tween()
	tween.tween_property(logo, "modulate:a", 1.0, 0.9)
	tween.tween_interval(1.5)
	tween.tween_property(logo, "modulate:a", 0.0, 0.8)
	tween.parallel().tween_property(backdrop, "color:a", 0.0, 0.8)
	tween.tween_callback(queue_free)
