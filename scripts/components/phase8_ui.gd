extends RefCounted

const PROFILE_CARD := preload("res://scenes/ui/components/player_profile_card.tscn")
const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN

static func panel(root: Control, rect: Rect2, fill := Color("#101827f4")) -> Panel:
	var result := Panel.new()
	result.add_theme_stylebox_override("panel", UI.surface(fill, Color("#46637b")))
	UI.place(root, result, rect)
	return result

static func caption(root: Control, copy: String, points: int, rect: Rect2, color := DESIGN.TEXT, rtl := false, wrap := false) -> Label:
	var label := UI.label(copy, points, color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true
	if rtl:
		label.text_direction = Control.TEXT_DIRECTION_RTL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.add_theme_font_override("font", GameSettings.arabic_font)
	UI.place(root, label, rect)
	return label

static func button(root: Control, copy: String, rect: Rect2, action: Callable, primary := false, rtl := false) -> Button:
	var node: Button = preload("res://scripts/components/primary_button.gd").new() if primary else preload("res://scripts/components/secondary_button.gd").new()
	node.text = copy
	node.ready.connect(func():
		node.custom_minimum_size = Vector2.ZERO
		if rtl:
			node.add_theme_font_override("font", GameSettings.arabic_font)
			node.text_direction = Control.TEXT_DIRECTION_RTL, CONNECT_ONE_SHOT)
	UI.place(root, node, rect)
	node.pressed.connect(action)
	return node

static func chrome(root: Control, title: String, sub: String, back: Callable, rtl := false) -> void:
	var background := TextureRect.new()
	background.texture = preload("res://assets/backgrounds/neon_garage.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash := ColorRect.new()
	wash.color = Color("#080b17bd")
	root.add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption(root, "RACE FUSION   ///", 26, Rect2(76, 37, 360, 39), DESIGN.CYAN)
	button(root, TranslationServer.translate("BACK") if rtl else "‹  BACK", Rect2(75, 97, 165, 50), back, false, rtl)
	caption(root, title, 55 if rtl else 69, Rect2(284, 48, 695, 91), DESIGN.TEXT, rtl)
	caption(root, sub, 21, Rect2(284, 146, 695, 40), DESIGN.CYAN, rtl)
	UI.place(root, PROFILE_CARD.instantiate(), Rect2(1482, 37, 363, 98))
	if GameSettings.saved.motion:
		root.modulate.a = 0.0
		root.create_tween().tween_property(root, "modulate:a", 1.0, 0.32)

