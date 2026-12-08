extends RefCounted

const UI := preload("res://scripts/components/phase8_ui.gd")
const HUD := preload("res://scripts/hud/hud_theme.gd")

static func slider(parent: Control, region: Rect2, value: int, changed: Callable) -> void:
	var current := UI.caption(parent, "%d%%" % value, 23, Rect2(region.position + Vector2(360, 5), Vector2(80, 36)), UI.DESIGN.CYAN)
	var control := HSlider.new()
	control.max_value = 100
	control.step = 1
	control.value = value
	control.add_theme_stylebox_override("slider", _track(Color("#28364d")))
	control.add_theme_stylebox_override("grabber_area", _track(Color("#159ab7")))
	control.add_theme_stylebox_override("grabber_area_highlight", _track(UI.DESIGN.CYAN))
	HUD.place(parent, control, Rect2(region.position + Vector2(0, 7), Vector2(334, 34)))
	control.value_changed.connect(func(level: float):
		current.text = "%d%%" % level
		changed.call(int(level)))

static func toggle(parent: Control, region: Rect2, enabled: bool, changed: Callable, rtl: bool) -> void:
	var control := CheckButton.new()
	control.button_pressed = enabled
	control.text = TranslationServer.translate("ON" if enabled else "OFF")
	_style(control, rtl)
	HUD.place(parent, control, region)
	control.toggled.connect(func(state: bool):
		control.text = TranslationServer.translate("ON" if state else "OFF")
		changed.call(state))

static func dropdown(parent: Control, region: Rect2, labels: Array, current: int, changed: Callable, rtl: bool) -> void:
	var control := OptionButton.new()
	_style(control, rtl)
	if rtl:
		control.get_popup().add_theme_font_override("font", GameSettings.arabic_font)
	for label in labels:
		control.add_item(TranslationServer.translate(label))
	control.select(current)
	HUD.place(parent, control, region)
	control.item_selected.connect(changed)

static func audio_icon(parent: Control, at: Vector2, muted: bool) -> void:
	var icon := Control.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HUD.place(parent, icon, Rect2(at, Vector2(28, 28)))
	icon.draw.connect(func():
		var color: Color = UI.DESIGN.CYAN
		icon.draw_colored_polygon(PackedVector2Array([Vector2(2, 10), Vector2(8, 10), Vector2(15, 4),
			Vector2(15, 24), Vector2(8, 18), Vector2(2, 18)]), color)
		if muted:
			icon.draw_line(Vector2(19, 10), Vector2(26, 18), color, 2.0, true)
			icon.draw_line(Vector2(26, 10), Vector2(19, 18), color, 2.0, true)
		else:
			icon.draw_arc(Vector2(14, 14), 8, -0.9, 0.9, 12, color, 1.5, true)
			icon.draw_arc(Vector2(14, 14), 12, -0.9, 0.9, 12, color, 1.5, true))

static func _style(control: Button, rtl: bool) -> void:
	control.add_theme_font_size_override("font_size", 24)
	control.add_theme_font_override("font", GameSettings.arabic_font if rtl else HUD.FONT)
	control.add_theme_stylebox_override("normal", HUD.surface(Color("#111c2d"), Color("#4b6383")))
	control.add_theme_stylebox_override("hover", HUD.surface(Color("#1b3048"), Color("#00def5")))
	control.add_theme_stylebox_override("pressed", HUD.surface(Color("#183141"), Color("#00def5")))
	control.add_theme_stylebox_override("focus", UI.DESIGN.focus_style())

static func _track(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(4)
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

