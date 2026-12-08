extends Node3D
class_name SunkenSanctumController

var _sequence: Array[int] = [2, 0, 1]
var _progress := 0
var _vault_open := false
var _treasure_claimed := false
var _vault_gate: Node3D
var _echo_sequence: Array[int] = [2, 0, 3, 1]
var _echo_progress := 0
var _echo_reward_claimed := false

func _ready() -> void:
	_vault_open = bool(GameState.achievements.get("sunken_sanctum", false))
	_treasure_claimed = bool(GameState.achievements.get("sanctum_treasure", false))
	_echo_reward_claimed = bool(GameState.achievements.get("echo_chamber", false))
	call_deferred("_resolve_vault_gate")

func _resolve_vault_gate() -> void:
	_vault_gate = get_node_or_null("VaultGate") as Node3D
	if _vault_open and is_instance_valid(_vault_gate):
		_vault_gate.position.y = 6.5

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


func activate_echo_stone(index: int) -> void:
	if not _vault_open:
		GameState.notification.emit("Open the main vault before solving the echo stones.")
		return
	if _echo_reward_claimed:
		GameState.notification.emit("The echo chamber has already been restored.")
		return
	if index == _echo_sequence[_echo_progress]:
		_echo_progress += 1
		GameState.notification.emit("Echo resonance aligned: %d/4" % _echo_progress)
		if _echo_progress >= _echo_sequence.size():
			_echo_reward_claimed = true
			GameState.add_item("herb", 4)
			GameState.add_item("meat", 2)
			GameState.add_item("stone", 8)
			GameState.unlock_achievement("echo_chamber")
			GameState.notification.emit("The hidden echo cache awakens. Ancient supplies recovered!")
	else:
		_echo_progress = 0
		GameState.notification.emit("The echo sequence breaks. Read the wall inscription and try again.")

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
	GameState.add_item("ancient_relic", 1)
	GameState.unlock_achievement("sanctum_treasure")
	GameState.notification.emit("Ancient supplies recovered from the vault.")
