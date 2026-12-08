extends Node3D
class_name FrontierDoor

var is_open := false
var _busy := false
var _closed_rotation := 0.0

func _ready() -> void:
	add_to_group("interactable")
	_closed_rotation = rotation.y

func get_interaction_prompt() -> String:
	return "CLOSE DOOR" if is_open else "OPEN DOOR"

func interact() -> void:
	if _busy:
		return
	_busy = true
	is_open = not is_open
	var target := _closed_rotation + (deg_to_rad(92.0) if is_open else 0.0)
	var tween := create_tween()
	tween.tween_property(self, "rotation:y", target, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	_busy = false
