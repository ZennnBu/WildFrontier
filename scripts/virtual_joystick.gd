extends Control
class_name VirtualJoystick

var vector := Vector2.ZERO
var _touch_index := -1
var _origin := Vector2.ZERO
var _knob := Vector2.ZERO
@export var radius := 72.0

func _ready() -> void:
	custom_minimum_size = Vector2(170, 170)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_update_stick(event.position)
		elif not event.pressed and event.index == _touch_index:
			_release_stick()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_stick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_touch_index = -2
			_update_stick(event.position)
		elif _touch_index == -2:
			_release_stick()
	elif event is InputEventMouseMotion and _touch_index == -2:
		_update_stick(event.position)

func _update_stick(local_position: Vector2) -> void:
	var center := size * 0.5
	var offset := local_position - center
	if offset.length() > radius:
		offset = offset.normalized() * radius
	_knob = center + offset
	vector = offset / radius
	queue_redraw()

func _release_stick() -> void:
	_touch_index = -1
	vector = Vector2.ZERO
	_knob = size * 0.5
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	if _knob == Vector2.ZERO:
		_knob = center
	draw_circle(center, radius, Color(0.03, 0.05, 0.06, 0.42))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.82, 0.86, 0.83, 0.65), 3.0)
	draw_circle(_knob, 31.0, Color(0.88, 0.78, 0.55, 0.78))
	draw_arc(_knob, 31.0, 0.0, TAU, 32, Color(1.0, 0.93, 0.77, 0.9), 2.0)
