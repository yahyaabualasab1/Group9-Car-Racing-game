extends Control

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN
var capacity := 1.0
var fill := 1.0
var active := false

func set_nitro(amount: float, boosting: bool) -> void:
	capacity = clampf(amount, 0.0, 1.0)
	active = boosting and capacity > 0.0

func _process(delta: float) -> void:
	fill = lerpf(fill, capacity, 1.0 - exp(-11.0 * delta))
	queue_redraw()

func _draw() -> void:
	var state := "BOOST ACTIVE" if active else ("UNAVAILABLE" if capacity <= 0.0 else ("LOW RESERVE" if capacity < 0.23 else ("FULL" if capacity == 1.0 else "RESERVE")))
	var color := DESIGN.PRIMARY if active or capacity > 0.23 else Color("#ffb368")
	draw_string(GameSettings.localized_font(UI.FONT), Vector2(0, 16), tr("NITRO") + "  /  " + tr(state), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
	draw_string(UI.FONT, Vector2(0, 16), "%d%%" % roundi(capacity * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, size.x, 19, DESIGN.TEXT)
	var width := (size.x - 30.0) / 7.0
	for index in range(7):
		var x := index * (width + 5.0)
		draw_rect(Rect2(x, 25, width, 9), Color("#364459"))
		var fraction := clampf(fill * 7.0 - index, 0.0, 1.0)
		if fraction > 0.0:
			if active:
				draw_rect(Rect2(x, 22, width * fraction, 15), Color(DESIGN.PRIMARY, 0.18))
			draw_rect(Rect2(x, 25, width * fraction, 9), DESIGN.PRIMARY)

