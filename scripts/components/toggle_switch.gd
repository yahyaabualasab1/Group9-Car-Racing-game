extends HBoxContainer
class_name RFToggleSwitch

signal toggled(value: bool)
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
@export var label_text := "OPTION"
@export var button_pressed := false
var _toggle: CheckButton

func _ready() -> void:
	add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 17)
	add_child(label)
	_toggle = CheckButton.new()
	_toggle.button_pressed = button_pressed
	_toggle.custom_minimum_size = Vector2(76, 36)
	_toggle.add_theme_font_override("font", FONT)
	_toggle.add_theme_font_size_override("font_size", 13)
	_toggle.text = "ON" if button_pressed else "OFF"
	_toggle.toggled.connect(_on_toggled)
	add_child(_toggle)

func _on_toggled(value: bool) -> void:
	button_pressed = value
	_toggle.text = "ON" if value else "OFF"
	var target := Vector2.ONE * (1.04 if value else 1.0)
	create_tween().tween_property(_toggle, "scale", target, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	toggled.emit(value)
