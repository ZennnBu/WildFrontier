extends Control
class_name FrontierMapView

var player_position := Vector2.ZERO
var discovered: Dictionary = {}

const LOCATIONS := {
	"village": {"name":"VILLAGE", "position":Vector2(-132.0, 18.0)},
	"lake": {"name":"LAKE", "position":Vector2(-42.0, 28.0)},
	"cave": {"name":"CAVE", "position":Vector2(55.0, -48.0)},
	"sanctum": {"name":"SANCTUM", "position":Vector2(132.0, -78.0)}
}

func _ready() -> void:
	custom_minimum_size = Vector2(260, 250)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	queue_redraw()

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	draw_rect(bounds, Color(0.025, 0.075, 0.085, 0.96), true)
	draw_rect(bounds, Color(0.24, 0.52, 0.56, 0.9), false, 2.0)
	for index in range(1, 6):
		var x := size.x * float(index) / 6.0
		var y := size.y * float(index) / 6.0
		draw_line(Vector2(x, 8), Vector2(x, size.y - 8), Color(0.22, 0.38, 0.39, 0.35), 1.0)
		draw_line(Vector2(8, y), Vector2(size.x - 8, y), Color(0.22, 0.38, 0.39, 0.35), 1.0)
	var center := _to_map(Vector2.ZERO)
	draw_line(Vector2(12, center.y), Vector2(size.x - 12, center.y), Color(0.28, 0.48, 0.43, 0.55), 2.0)
	draw_line(Vector2(center.x, 12), Vector2(center.x, size.y - 12), Color(0.28, 0.48, 0.43, 0.55), 2.0)
	var font := ThemeDB.fallback_font
	for key in LOCATIONS:
		var entry: Dictionary = LOCATIONS[key]
		var point := _to_map(entry["position"])
		var known := bool(discovered.get(key, false))
		var tint := Color(0.45, 0.91, 0.76) if known else Color(0.42, 0.48, 0.48)
		draw_circle(point, 5.5 if known else 4.0, tint)
		if known:
			draw_string(font, point + Vector2(8, -6), str(entry["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.82, 0.91, 0.86))
	var player_point := _to_map(player_position)
	draw_circle(player_point, 8.0, Color(0.98, 0.78, 0.32, 0.25))
	draw_circle(player_point, 4.5, Color(1.0, 0.82, 0.35))
	draw_string(font, Vector2(10, size.y - 10), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.84, 0.46))

func _to_map(world_point: Vector2) -> Vector2:
	return Vector2(
		clampf((world_point.x + 180.0) / 360.0, 0.04, 0.96) * size.x,
		clampf((world_point.y + 180.0) / 360.0, 0.04, 0.96) * size.y
	)
