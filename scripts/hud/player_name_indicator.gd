extends PanelContainer
## One screen-space marker, reusable for local and remote racers.

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN
var caption: Label

func setup(racer: Dictionary, is_local: bool) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var accent := DESIGN.PRIMARY if is_local else DESIGN.CYAN
	var panel := UI.surface(Color("#080d1df2"), Color(accent, 0.70))
	panel.set_content_margin_all(4)
	panel.content_margin_left = 8
	panel.content_margin_right = 8
	add_theme_stylebox_override("panel", panel)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(UI.label("YOU" if is_local else "OPP", 16, accent))
	caption = UI.label(racer.username, 21)
	if is_local:
		var helmet := preload("res://scripts/components/racing_avatar.gd").new()
		row.add_child(helmet)
		helmet.custom_minimum_size = Vector2(22, 22)
	row.add_child(caption)

