extends HBoxContainer
class_name PlayerStatusIndicator

enum Status { READY, NOT_READY, HOST, CONNECTED, DISCONNECTED }
const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")
@export var status := Status.CONNECTED
@onready var _lamp: Panel = $Lamp
@onready var _text: Label = $Text
const STATUS_DATA := {
	Status.READY: ["READY", Color("#86ffc4")], Status.NOT_READY: ["NOT READY", Color("#ffd091")],
	Status.HOST: ["HOST", DESIGN.PRIMARY], Status.CONNECTED: ["CONNECTED", DESIGN.CYAN],
	Status.DISCONNECTED: ["DISCONNECTED", Color("#FF4565")]
}

func _ready() -> void:
	set_status(status)

func set_status(next_status: Status) -> void:
	status = next_status
	if not is_node_ready():
		return
	var data: Array = STATUS_DATA[status]
	var lamp_style: StyleBoxFlat = _lamp.get_theme_stylebox("panel").duplicate()
	lamp_style.bg_color = data[1]
	_lamp.add_theme_stylebox_override("panel", lamp_style)
	_text.text = data[0]
	_text.add_theme_color_override("font_color", data[1])
