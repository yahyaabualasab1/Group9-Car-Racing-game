@tool
extends Control

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN
@export_range(0, 100) var editor_percentage := 72:
	set(value):
		editor_percentage = value
		if is_node_ready() and Engine.is_editor_hint():
			_refresh_preview()
@onready var status: Label = $Status
@onready var percentage: Label = $Percentage
var capacity := 1.0
var fill := 1.0
var active := false

func _ready() -> void:
	resized.connect(queue_redraw)
	if Engine.is_editor_hint():
		set_process(false)
		_refresh_preview()

func _refresh_preview() -> void:
	set_nitro(editor_percentage / 100.0, false)
	fill = capacity
	queue_redraw()

func set_nitro(amount: float, boosting: bool) -> void:
	capacity = clampf(amount, 0.0, 1.0)
	active = boosting and capacity > 0.0
	var state := "BOOST ACTIVE" if active else ("UNAVAILABLE" if capacity <= 0.0 else ("LOW RESERVE" if capacity < 0.23 else ("FULL" if capacity == 1.0 else "RESERVE")))
	var color := DESIGN.PRIMARY if active or capacity > 0.23 else Color("#ffb368")
	status.text = tr("NITRO") + "  /  " + tr(state)
	status.add_theme_color_override("font_color", color)
	percentage.text = "%d%%" % roundi(capacity * 100.0)

func _process(delta: float) -> void:
	fill = lerpf(fill, capacity, 1.0 - exp(-11.0 * delta))
	queue_redraw()

func _draw() -> void:
	var width := (size.x - 30.0) / 7.0
	for index in range(7):
		var x := index * (width + 5.0)
		draw_rect(Rect2(x, 25, width, 9), Color("#364459"))
		var fraction := clampf(fill * 7.0 - index, 0.0, 1.0)
		if fraction > 0.0:
			if active:
				draw_rect(Rect2(x, 22, width * fraction, 15), Color(DESIGN.PRIMARY, 0.18))
			draw_rect(Rect2(x, 25, width * fraction, 9), DESIGN.PRIMARY)
