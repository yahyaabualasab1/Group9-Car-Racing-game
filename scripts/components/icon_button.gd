extends Button
class_name RFIconButton

const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")
@export var icon_text := "×"
@export var accessible_description := "Icon action"
var _motion: Tween

func _ready() -> void:
	text = icon_text
	tooltip_text = accessible_description
	custom_minimum_size = Vector2(44, 44)
	focus_mode = Control.FOCUS_ALL
	add_theme_font_override("font", FONT)
	add_theme_font_size_override("font_size", 24)
	add_theme_color_override("font_color", DESIGN.TEXT)
	add_theme_color_override("font_hover_color", DESIGN.CYAN)
	add_theme_stylebox_override("normal", DESIGN.button_style(&"secondary", &"normal"))
	add_theme_stylebox_override("hover", DESIGN.button_style(&"secondary", &"hover"))
	add_theme_stylebox_override("pressed", DESIGN.button_style(&"secondary", &"pressed"))
	add_theme_stylebox_override("focus", DESIGN.focus_style())
	mouse_entered.connect(func(): _animate(Vector2.ONE * 1.06, 0.14))
	mouse_exited.connect(func(): _animate(Vector2.ONE, 0.14))
	button_down.connect(func(): _animate(Vector2.ONE * 0.94, 0.06))
	button_up.connect(func(): _animate(Vector2.ONE * (1.06 if is_hovered() else 1.0), 0.12))

func _animate(target: Vector2, duration: float) -> void:
	if _motion and _motion.is_running():
		_motion.kill()
	_motion = create_tween()
	_motion.tween_property(self, "scale", target, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
