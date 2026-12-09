extends Node
signal stats_changed
signal inventory_changed
signal notification(text: String)

const PLAYER_NAME := "Arin"
const PLAYER_GENDER := "Male"
const PLAYER_OUTFIT := "Field jacket, outdoor trousers, hiking boots and expedition backpack"
const SAVE_PATH := "user://wild_frontier_save.json"
const SAVE_VERSION := 3
var health := 100.0
var hunger := 100.0
var thirst := 100.0
var stamina := 100.0
var inventory: Dictionary = {"wood": 0, "stone": 0, "berries": 2, "water": 1, "herb": 0, "campfire_kit": 0, "shelter_kit": 0, "meat": 0, "hide": 0}
var backpack_level := 0
const BACKPACK_CAPACITIES := [30.0, 55.0, 80.0, 110.0]
const ITEM_WEIGHTS := {"wood": 1.2, "stone": 2.0, "berries": 0.25, "water": 1.0, "herb": 0.15, "campfire_kit": 3.0, "shelter_kit": 6.0, "meat": 0.8, "hide": 0.6}
var day := 1
var world_time := 8.0
var quest_stage := 0
var elapsed := 0.0
var achievements: Dictionary = {}
var daily_trades: Dictionary = {}
var placed_structures: Array[Dictionary] = []
var discovered_locations: Dictionary = {}

func _process(delta: float) -> void:
	elapsed += delta
	world_time += delta * 0.025
	if world_time >= 24.0:
		world_time -= 24.0
		day += 1
	if elapsed >= 12.0:
		elapsed = 0.0
		hunger = maxf(0.0, hunger - 0.28)
		thirst = maxf(0.0, thirst - 0.42)
		if hunger <= 0.0 or thirst <= 0.0:
			health = maxf(0.0, health - 1.0)
		stats_changed.emit()

func spend_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina = maxf(0.0, stamina - amount)
	return true

func restore_stamina(amount: float) -> void:
	stamina = minf(100.0, stamina + amount)

func get_backpack_capacity() -> float:
	return BACKPACK_CAPACITIES[clampi(backpack_level, 0, BACKPACK_CAPACITIES.size() - 1)]

func get_inventory_weight() -> float:
	var total := 0.0
	for item in inventory:
		total += float(ITEM_WEIGHTS.get(item, 1.0)) * float(inventory[item])
	return total

func add_item(item: String, amount: int = 1) -> void:
	var item_weight := float(ITEM_WEIGHTS.get(item, 1.0))
	if get_inventory_weight() + item_weight * amount > get_backpack_capacity():
		notification.emit("Backpack full! Upgrade your pack or use stored supplies.")
		return
	inventory[item] = int(inventory.get(item, 0)) + amount
	inventory_changed.emit()
	notification.emit("+%d %s" % [amount, item.capitalize()])
	if item == "wood" and int(inventory[item]) >= 4:
		unlock_achievement("wood_collector")
	if item == "stone" and int(inventory[item]) >= 3:
		unlock_achievement("stone_collector")

func exchange_items(costs: Dictionary, rewards: Dictionary, daily_key: String) -> bool:
	if int(daily_trades.get(daily_key, -1)) == day:
		notification.emit("This villager has no more trades today. Come back tomorrow.")
		return false
	for item in costs:
		if int(inventory.get(item, 0)) < int(costs[item]):
			notification.emit("You don't have enough supplies for this trade.")
			return false
	var next_weight := get_inventory_weight()
	for item in costs:
		next_weight -= float(ITEM_WEIGHTS.get(item, 1.0)) * float(costs[item])
	for item in rewards:
		next_weight += float(ITEM_WEIGHTS.get(item, 1.0)) * float(rewards[item])
	if next_weight > get_backpack_capacity():
		notification.emit("Not enough backpack space for this trade.")
		return false
	for item in costs:
		inventory[item] = int(inventory.get(item, 0)) - int(costs[item])
	for item in rewards:
		inventory[item] = int(inventory.get(item, 0)) + int(rewards[item])
	daily_trades[daily_key] = day
	inventory_changed.emit()
	notification.emit("Trade complete! Your supplies have been updated.")
	return true

func craft_backpack_upgrade() -> bool:
	var next_level := backpack_level + 1
	if next_level >= BACKPACK_CAPACITIES.size():
		notification.emit("Expedition backpack is already max level.")
		return false
	var costs := [
		{"hide": 4, "wood": 6},
		{"hide": 8, "wood": 12, "stone": 4},
		{"hide": 12, "wood": 18, "stone": 8}
	]
	var cost: Dictionary = costs[next_level - 1]
	for item in cost:
		if int(inventory.get(item, 0)) < int(cost[item]):
			notification.emit("Not enough materials for the next backpack upgrade.")
			return false
	for item in cost:
		inventory[item] = int(inventory[item]) - int(cost[item])
	backpack_level = next_level
	inventory_changed.emit()
	notification.emit("Backpack upgraded! Capacity: %d kg." % int(get_backpack_capacity()))
	return true

func unlock_achievement(key: String) -> void:
	if bool(achievements.get(key, false)):
		return
	achievements[key] = true
	notification.emit("Achievement unlocked: %s" % key.replace("_", " ").capitalize())

func consume(item: String) -> bool:
	if int(inventory.get(item, 0)) <= 0:
		notification.emit("You don't have %s." % item)
		return false
	inventory[item] = int(inventory[item]) - 1
	match item:
		"berries":
			hunger = minf(100.0, hunger + 22.0)
		"water":
			thirst = minf(100.0, thirst + 35.0)
		"herb":
			health = minf(100.0, health + 18.0)
		"meat":
			hunger = minf(100.0, hunger + 32.0)
	inventory_changed.emit()
	stats_changed.emit()
	notification.emit("Used %s" % item)
	return true

func _can_fit_crafted_item(item: String, costs: Dictionary) -> bool:
	var next_weight := get_inventory_weight()
	for cost_item in costs:
		next_weight -= float(ITEM_WEIGHTS.get(cost_item, 1.0)) * float(costs[cost_item])
	next_weight += float(ITEM_WEIGHTS.get(item, 1.0))
	if next_weight > get_backpack_capacity():
		notification.emit("Backpack full! Free some space before crafting.")
		return false
	return true

func craft_campfire() -> bool:
	if int(inventory.get("wood", 0)) < 4 or int(inventory.get("stone", 0)) < 3:
		notification.emit("Campfire needs 4 wood and 3 stone.")
		return false
	if not _can_fit_crafted_item("campfire_kit", {"wood": 4, "stone": 3}):
		return false
	inventory["wood"] = int(inventory["wood"]) - 4
	inventory["stone"] = int(inventory["stone"]) - 3
	inventory["campfire_kit"] = int(inventory.get("campfire_kit", 0)) + 1
	inventory_changed.emit()
	notification.emit("Campfire kit crafted.")
	return true

func craft_shelter() -> bool:
	if int(inventory.get("wood", 0)) < 8 or int(inventory.get("stone", 0)) < 4:
		notification.emit("Field shelter needs 8 wood and 4 stone.")
		return false
	if not _can_fit_crafted_item("shelter_kit", {"wood": 8, "stone": 4}):
		return false
	inventory["wood"] = int(inventory["wood"]) - 8
	inventory["stone"] = int(inventory["stone"]) - 4
	inventory["shelter_kit"] = int(inventory.get("shelter_kit", 0)) + 1
	inventory_changed.emit()
	notification.emit("Field shelter kit crafted. Use BUILD to place it.")
	return true

func discover_location(key: String) -> void:
	if bool(discovered_locations.get(key, false)):
		return
	discovered_locations[key] = true
	notification.emit("Discovered: %s" % key.capitalize())
	if bool(discovered_locations.get("lake", false)) and bool(discovered_locations.get("cave", false)):
		unlock_achievement("frontier_explorer")

func save_game(player_position: Vector3) -> void:
	var data := {
		"version": SAVE_VERSION, "backpack_level": backpack_level, "health": health, "hunger": hunger, "thirst": thirst, "stamina": stamina,
		"inventory": inventory, "day": day, "world_time": world_time,
		"quest_stage": quest_stage, "achievements": achievements, "daily_trades": daily_trades,
		"placed_structures": placed_structures, "discovered_locations": discovered_locations,
		"player_position": [player_position.x, player_position.y, player_position.z]
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		notification.emit("Game saved.")

func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		notification.emit("No save found.")
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		notification.emit("Save file could not be read.")
		return {}
	backpack_level = clampi(int(parsed.get("backpack_level", 0)), 0, BACKPACK_CAPACITIES.size() - 1)
	health = float(parsed.get("health", 100.0))
	hunger = float(parsed.get("hunger", 100.0))
	thirst = float(parsed.get("thirst", 100.0))
	stamina = float(parsed.get("stamina", 100.0))
	var loaded_inventory: Dictionary = parsed.get("inventory", {})
	for key in inventory.keys():
		inventory[key] = int(loaded_inventory.get(key, inventory[key]))
	for key in loaded_inventory.keys():
		if not inventory.has(key):
			inventory[key] = int(loaded_inventory[key])
	day = maxi(1, int(parsed.get("day", 1)))
	world_time = fposmod(float(parsed.get("world_time", 8.0)), 24.0)
	quest_stage = clampi(int(parsed.get("quest_stage", 0)), 0, 4)
	discovered_locations = parsed.get("discovered_locations", {})
	achievements = parsed.get("achievements", {})
	daily_trades = parsed.get("daily_trades", {})
	# Migrate trade cooldowns from older saves without showing them as achievements.
	for key in achievements.keys().duplicate():
		if str(key).ends_with("_trade_day"):
			daily_trades[key] = int(achievements[key])
			achievements.erase(key)
	placed_structures.clear()
	var saved_structures: Array = parsed.get("placed_structures", [])
	for entry in saved_structures:
		if typeof(entry) == TYPE_DICTIONARY and entry.has("kind") and entry.has("position"):
			placed_structures.append(entry)
	stats_changed.emit()
	inventory_changed.emit()
	notification.emit("Save loaded.")
	return parsed
