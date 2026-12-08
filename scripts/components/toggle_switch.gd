extends HBoxContainer
class_name RFToggleSwitch

signal toggled(value: bool)
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
@export var label_text := "OPTION"
@export var button_pressed := false
@onready var _toggle: CheckButton = $Toggle

func _ready() -> void:
	$Caption.text = label_text
	_toggle.set_pressed_no_signal(button_pressed)
	_toggle.text = "ON" if button_pressed else "OFF"

func _on_toggled(value: bool) -> void:
	button_pressed = value
	_toggle.text = "ON" if value else "OFF"
	var target := Vector2.ONE * (1.04 if value else 1.0)
	create_tween().tween_property(_toggle, "scale", target, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	toggled.emit(value)
