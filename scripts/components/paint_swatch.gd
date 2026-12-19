@tool
extends Button
## A selectable Garage finish backed by its shared paint resource.

const PAINT := preload("res://scripts/data/vehicle_paint.gd")

@export var paint: PAINT:
	set(value):
		if paint and paint.changed.is_connected(_apply_paint):
			paint.changed.disconnect(_apply_paint)
		paint = value
		if paint:
			paint.changed.connect(_apply_paint)
		if is_node_ready():
			_apply_paint()

func _ready() -> void:
	_apply_paint()

func _apply_paint() -> void:
	if paint:
		text = tr(paint.display_name)
		add_theme_font_size_override("font_size", 13)
		alignment = HORIZONTAL_ALIGNMENT_CENTER
		var caption := Color("#bcc6db") if paint.id == "black" else paint.swatch.lightened(0.20)
		add_theme_color_override("font_color", caption)
