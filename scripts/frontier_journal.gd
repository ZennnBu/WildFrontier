extends CanvasLayer
class_name FrontierJournal

const MAP_SCRIPT = preload("res://scripts/frontier_map_view.gd")

var _content: VBoxContainer
var _title: Label
var _player: Node3D
var _active_tab := "STATUS"

func open_for(player: Node3D) -> void:
	_player = player
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_build()
	_show_tab("STATUS")

func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.018, 0.028, 0.91)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 14
	panel.offset_top = 18
	panel.offset_right = -14
	panel.offset_bottom = -18
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.065, 0.085, 0.99)
	style.border_color = Color(0.28, 0.62, 0.66, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(15)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	panel.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	_title = Label.new()
	_title.text = "FIELD JOURNAL"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(0.55, 0.88, 0.88))
	header.add_child(_title)
	var close := Button.new()
	close.text = "CLOSE"
	close.pressed.connect(_close)
	header.add_child(close)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	layout.add_child(tabs)
	for tab in ["STATUS", "INVENTORY", "QUESTS", "MAP", "RECORDS"]:
		var button := Button.new()
		button.text = tab
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_show_tab.bind(tab))
		tabs.add_child(button)
	layout.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	scroll.add_child(_content)

func _show_tab(tab: String) -> void:
	_active_tab = tab
	_title.text = "FIELD JOURNAL  /  " + tab
	for child in _content.get_children():
		child.queue_free()
	match tab:
		"STATUS":
			_add_heading("EXPLORER PROFILE")
			_add_line("Name", GameState.PLAYER_NAME)
			_add_line("Gender", GameState.PLAYER_GENDER)
			_add_line("Outfit", GameState.PLAYER_OUTFIT)
			_add_heading("SURVIVAL STATUS")
			_add_line("Health", "%d / 100" % int(GameState.health))
			_add_line("Hunger", "%d / 100" % int(GameState.hunger))
			_add_line("Thirst", "%d / 100" % int(GameState.thirst))
			_add_line("Stamina", "%d / 100" % int(GameState.stamina))
			_add_line("World time", "Day %d  •  %02d:%02d" % [GameState.day, int(GameState.world_time), int(fposmod(GameState.world_time * 60.0, 60.0))])
			_add_heading("FIELD NOTES")
			_add_paragraph("Explore carefully, watch wildlife behaviour, gather supplies and return to the Frontier Guide for new objectives.")
		"INVENTORY":
			_add_heading("BACKPACK CONTENTS")
			var labels := {"wood":"Wood","stone":"Stone","berries":"Berries","water":"Fresh water","herb":"Healing herbs","meat":"Meat","hide":"Animal hide","campfire_kit":"Campfire kits","shelter_kit":"Shelter kits"}
			for key in labels:
				_add_line(labels[key], str(int(GameState.inventory.get(key, 0))))
			_add_heading("BACKPACK")
			_add_line("Pack tier", ["Starter", "Trail", "Ranger", "Expedition"][clampi(GameState.backpack_level, 0, 3)])
			_add_line("Carry weight", "%.1f / %.0f kg" % [GameState.get_inventory_weight(), GameState.get_backpack_capacity()])
			var upgrade := Button.new()
			upgrade.text = "CRAFT NEXT BACKPACK UPGRADE"
			upgrade.custom_minimum_size.y = 48
			upgrade.disabled = GameState.backpack_level >= 3
			upgrade.pressed.connect(_craft_backpack)
			_content.add_child(upgrade)
			_add_paragraph("Trail: 4 hide + 6 wood  •  Ranger: 8 hide + 12 wood + 4 stone  •  Expedition: 12 hide + 18 wood + 8 stone")
			_add_heading("VILLAGE TRADE BOARD")
			_add_paragraph("Mara • Herbalist: 2 berries → 1 healing herb")
			_add_paragraph("Tomas • Carpenter: 3 wood → 2 stone")
			_add_paragraph("Edda • Trader: 3 berries → 2 fresh water")
			_add_paragraph("Each villager offers one trade per in-game day. Trades require enough backpack space.")
		"QUESTS":
			_add_heading("CURRENT OBJECTIVE")
			var objectives := [
				"Find the Frontier Guide to begin your journey.",
				"Gather 4 wood and 3 stone, then return to the guide.",
				"Craft and place a campfire, then speak with the guide.",
				"Discover the lake and cave, then report back.",
				"Valley exploration complete. Trade supplies and explore freely."
			]
			_add_paragraph(objectives[clampi(GameState.quest_stage, 0, objectives.size() - 1)])
			_add_line("Quest progress", "%d / 4" % GameState.quest_stage)
			_add_paragraph("Tip: The guide is marked by a floating interaction prompt when you are nearby.")
		"MAP":
			_add_heading("VALLEY EXPLORATION MAP")
			var map_view := Control.new()
			map_view.set_script(MAP_SCRIPT)
			map_view.set("player_position", Vector2(_player.global_position.x, _player.global_position.z) if is_instance_valid(_player) else Vector2.ZERO)
			map_view.set("discovered", GameState.discovered_locations.duplicate())
			_content.add_child(map_view)
			_add_heading("DISCOVERED LOCATIONS")
			var places := {"lake":"Western lake","cave":"Eastern ridge cave","village":"Frontier village","sanctum":"Sunken sanctum"}
			for key in places:
				var found := bool(GameState.discovered_locations.get(key, false))
				_add_line(places[key], "DISCOVERED" if found else "Unknown")
			_add_paragraph("Keep exploring to reveal more of the valley.")
		"RECORDS":
			_add_heading("ACHIEVEMENTS")
			if GameState.achievements.is_empty():
				_add_paragraph("No records yet. Explore, gather and complete quests to earn achievements.")
			else:
				for key in GameState.achievements:
					if bool(GameState.achievements[key]):
						_add_line(str(key).replace("_", " ").capitalize(), "UNLOCKED")
	_add_paragraph("Progress is stored in your local save when you save the game.")

func _craft_backpack() -> void:
	if GameState.craft_backpack_upgrade():
		if is_instance_valid(_player) and _player.has_method("refresh_backpack_appearance"):
			_player.call("refresh_backpack_appearance")
		_show_tab("INVENTORY")

func _add_heading(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.add_theme_color_override("font_color", Color(0.56, 0.84, 0.86))
	label.add_theme_font_size_override("font_size", 17)
	_content.add_child(label)

func _add_line(label_text: String, value_text: String) -> void:
	var row := HBoxContainer.new()
	_content.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var value := Label.new()
	value.text = value_text
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_color_override("font_color", Color(0.78, 0.88, 0.82))
	row.add_child(value)

func _add_paragraph(value: String) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color(0.78, 0.82, 0.83))
	_content.add_child(label)

func _close() -> void:
	get_tree().paused = false
	queue_free()

func _exit_tree() -> void:
	if get_tree().paused:
		get_tree().paused = false
