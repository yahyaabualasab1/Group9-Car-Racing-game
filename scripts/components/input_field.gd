extends LineEdit
class_name RFInputField

const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Rajdhani-Regular.ttf")
@export var field_label := ""

func _ready() -> void:
	placeholder_text = field_label if field_label != "" else placeholder_text
	custom_minimum_size.y = 52
	add_theme_font_override("font", FONT)
	add_theme_font_size_override("font_size", 18)
	add_theme_color_override("font_color", DESIGN.TEXT)
	add_theme_color_override("font_placeholder_color", DESIGN.MUTED)
	add_theme_stylebox_override("normal", _box(false))
	add_theme_stylebox_override("focus", _box(true))

func _box(focused: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#121722")
	style.border_color = DESIGN.CYAN if focused else DESIGN.OUTLINE
	style.set_border_width_all(1 if focused else 1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	return style
