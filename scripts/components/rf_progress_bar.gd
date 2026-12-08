extends ProgressBar
class_name RFProgressBar

const DESIGN := preload("res://themes/race_fusion_design.gd")
@export var fill_color := DESIGN.CYAN
@export var track_color := Color("#282633")
@export var animate_on_ready := true
var _target_value := 0.0

func _ready() -> void:
	show_percentage = false
	add_theme_stylebox_override("background", _flat(track_color))
	add_theme_stylebox_override("fill", _flat(fill_color))
	_target_value = value
	if animate_on_ready:
		value = min_value
		create_tween().tween_property(self, "value", _target_value, 0.8).set_delay(0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func animate_to(next_value: float, duration := 0.4) -> void:
	_target_value = clampf(next_value, min_value, max_value)
	create_tween().tween_property(self, "value", _target_value, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _flat(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	return style
