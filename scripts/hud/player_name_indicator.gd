extends PanelContainer

const UI := preload("res://scripts/hud/hud_theme.gd")

@onready var caption: Label = $Row/Name

func setup(racer: Dictionary, is_local: bool) -> void:
	# Hide YOU, OPP and other icons
	for child in $Row.get_children():
		if child != caption and child is Control:
			child.hide()

	# Player name
	caption.text = str(racer.username)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 16)

	# Player and opponent colors
	var name_color := Color("#FFFFFF")
	caption.add_theme_color_override("font_color", name_color)

	# Background
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#09101ACC")
	style.set_corner_radius_all(5)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 3
	style.content_margin_bottom = 3

	add_theme_stylebox_override("panel", style)
