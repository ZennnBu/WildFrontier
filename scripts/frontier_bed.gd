extends MeshInstance3D
class_name FrontierBed

func _ready() -> void:
	add_to_group("interactable")

func get_interaction_prompt() -> String:
	var hour := float(GameState.world_time)
	return "SLEEP • REST" if hour >= 19.0 or hour < 6.0 else "BED • REST AT NIGHT"

func interact() -> void:
	var hour := float(GameState.world_time)
	if hour < 19.0 and hour >= 6.0:
		GameState.notification.emit("You can only sleep at night.")
		return
	if hour >= 19.0:
		GameState.day += 1
	GameState.world_time = 6.5
	GameState.stamina = 100.0
	GameState.health = minf(100.0, GameState.health + 12.0)
	GameState.hunger = maxf(0.0, GameState.hunger - 8.0)
	GameState.thirst = maxf(0.0, GameState.thirst - 10.0)
	GameState.stats_changed.emit()
	GameState.notification.emit("Rested until morning. Stamina restored.")
