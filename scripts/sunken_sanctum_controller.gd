extends Node3D
class_name SunkenSanctumController

var _sequence: Array[int] = [2, 0, 1]
var _progress := 0
var _vault_open := false
var _treasure_claimed := false
var _vault_gate: Node3D

func _ready() -> void:
	_vault_gate = get_node_or_null("VaultGate") as Node3D

func activate_rune(index: int) -> void:
	if _vault_open:
		return
	if index == _sequence[_progress]:
		_progress += 1
		GameState.notification.emit("Sanctum rune aligned: %d/3" % _progress)
		if _progress >= _sequence.size():
			_vault_open = true
			GameState.unlock_achievement("sunken_sanctum")
			GameState.notification.emit("The Sunken Sanctum vault is unlocked!")
			if is_instance_valid(_vault_gate):
				var tween := create_tween()
				tween.tween_property(_vault_gate, "position:y", 6.5, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_progress = 0
		GameState.notification.emit("Wrong rune order. The sequence resets.")

func claim_treasure() -> void:
	if not _vault_open:
		GameState.notification.emit("The vault is sealed. Align the three runes first.")
		return
	if _treasure_claimed:
		GameState.notification.emit("The sanctum cache is empty.")
		return
	_treasure_claimed = true
	GameState.add_item("herb", 6)
	GameState.add_item("berries", 4)
	GameState.add_item("stone", 5)
	GameState.unlock_achievement("sanctum_treasure")
	GameState.notification.emit("Ancient supplies recovered from the vault.")
