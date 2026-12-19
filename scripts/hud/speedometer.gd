@tool
extends Control

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN
@export var maximum := 340.0
@export_range(0, 340) var editor_speed := 142:
	set(value):
		editor_speed = value
		if is_node_ready() and Engine.is_editor_hint():
			_refresh_preview()
@onready var speed_value: Label = $SpeedValue
@onready var speed_unit: Label = $SpeedUnit
var speed_target := 0.0
var displayed := 0.0

func _ready() -> void:
	resized.connect(queue_redraw)
	if Engine.is_editor_hint():
		set_process(false)
		_refresh_preview()

func _refresh_preview() -> void:
	displayed = editor_speed
	_refresh_labels()
	queue_redraw()

func _refresh_labels() -> void:
	speed_value.text = "%03d" % roundi(displayed)
	speed_unit.add_theme_color_override("font_color", DESIGN.PRIMARY if displayed / maximum >= 0.79 else DESIGN.CYAN)

func set_speed(kmh: float, max_kmh: float) -> void:
	maximum = maxf(max_kmh, 1.0)
	speed_target = clampf(kmh, 0.0, maximum)

func _process(delta: float) -> void:
	displayed = lerpf(displayed, speed_target, 1.0 - exp(-12.0 * delta))
	_refresh_labels()
	queue_redraw()

func _draw() -> void:
	var center := Vector2(size.x * 0.5, 113.0)
	var ratio := displayed / maximum
	var accent := DESIGN.PRIMARY if ratio >= 0.79 else DESIGN.CYAN
	var start_angle := deg_to_rad(155.0)
	var arc_length := deg_to_rad(230.0)
	draw_arc(center, 102, start_angle, start_angle + arc_length, 64, Color("#394c63"), 6.0, true)
	if ratio > 0.003:
		draw_arc(center, 102, start_angle, start_angle + arc_length * ratio, 64, Color(accent, 0.19), 14, true)
		draw_arc(center, 102, start_angle, start_angle + arc_length * ratio, 64, accent, 6, true)
	for tick in range(24):
		var normal := Vector2.from_angle(start_angle + arc_length * float(tick) / 23.0)
		draw_line(center + normal * (85.0 if tick % 3 == 0 else 90.0), center + normal * 95.0,
			accent if float(tick) / 23.0 <= ratio else Color("#65768b"), 2.0, true)
