extends Control
## Native, editable Garage and car customization UI.

signal back_to_menu

const DESIGN := preload("res://themes/race_fusion_design.gd")
const CATALOG := preload("res://scripts/data/vehicle_catalog.gd")
const FONT_REGULAR := preload("res://assets/fonts/Rajdhani-Regular.ttf")
const FONT_SEMIBOLD := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const FONT_BOLD := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const STATS_CARD := preload("res://scripts/components/car_stats_card.gd")
const PROFILE_CARD := preload("res://scripts/components/player_profile_card.gd")
const PRIMARY_BUTTON := preload("res://scripts/components/primary_button.gd")
const SECONDARY_BUTTON := preload("res://scripts/components/secondary_button.gd")
const PAINT_SHADER := preload("res://scripts/components/vehicle_paint.gdshader")

var _vehicle_index := 0
var _color_id := "cyan"
var _card_buttons: Array[Button] = []
var _color_buttons: Dictionary = {}
var _car_art: TextureRect
var _vehicle_brief: Label
var _name_label: Label
var _class_label: Label
var _stats: CarStatsCard
var _info_label: Label
var _dialog: PanelContainer
var _scrim: ColorRect
var _paint_material: ShaderMaterial
var _background: TextureRect
var _time := 0.0
var car_transition: Tween
var _car_base_top := 0.0
var _car_base_bottom := 0.0
var _pending_vehicle_id := "vortex_gt"
var _pending_color_id := "cyan"

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh_from_saved_selection()
	if not GameSettings.live.motion:
		return
	modulate.a = 0.0
	var intro := create_tween()
	intro.tween_property(self, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _build() -> void:
	_build_backdrop()
	_build_brand_and_profile()
	_build_heading_and_showcase()
	_build_lower_panels()
	_build_dialog()

func _build_backdrop() -> void:
	_background = TextureRect.new()
	_background.texture = load("res://assets/backgrounds/neon_garage.png")
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.offset_left = -24
	_background.offset_right = 24
	_background.offset_top = -12
	_background.offset_bottom = 12
	_background.modulate = Color(0.76, 0.78, 0.92, 0.88)
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_background)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.025, 0.06, 0.36)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var left_veil := ColorRect.new()
	left_veil.color = Color(0.025, 0.025, 0.06, 0.60)
	left_veil.anchor_right = 0.36
	left_veil.anchor_bottom = 1.0
	left_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_veil)

func _build_brand_and_profile() -> void:
	var slash := _label("///", 28, DESIGN.CYAN, FONT_BOLD)
	slash.position = Vector2(86, 36)
	slash.size = Vector2(76, 38)
	add_child(slash)
	var race := _label("RACE", 42, DESIGN.TEXT, FONT_BOLD)
	race.position = Vector2(86, 55)
	race.size = Vector2(138, 48)
	add_child(race)
	var fusion := _label("FUSION", 42, DESIGN.PRIMARY, FONT_BOLD)
	fusion.position = Vector2(221, 55)
	fusion.size = Vector2(186, 48)
	add_child(fusion)
	var back := SECONDARY_BUTTON.new()
	back.text = "‹   BACK TO MENU"
	back.custom_minimum_size = Vector2(240, 48)
	back.position = Vector2(86, 126)
	add_child(back)
	back.custom_minimum_size = Vector2.ZERO
	back.position = Vector2(86, 126)
	back.size = Vector2(240, 48)
	back.pressed.connect(_on_back_pressed)
	var profile: Control = PROFILE_CARD.new()
	profile.anchor_left = 1.0
	profile.anchor_right = 1.0
	profile.offset_left = -438
	profile.offset_right = -82
	profile.offset_top = 30
	profile.offset_bottom = 126
	add_child(profile)

func _build_heading_and_showcase() -> void:
	_vehicle_brief = _label("", 23, Color("#d6def1"), FONT_SEMIBOLD)
	_vehicle_brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_anchored_rect(_vehicle_brief, 0.055, 0.335, 0.28, 0.65)
	add_child(_vehicle_brief)
	var eyebrow := _label("YOUR COLLECTION   /   03 VEHICLES", 16, DESIGN.CYAN, FONT_SEMIBOLD)
	eyebrow.anchor_left = 0.055
	eyebrow.anchor_top = 0.205
	eyebrow.anchor_right = 0.45
	eyebrow.anchor_bottom = 0.205
	eyebrow.offset_bottom = 24
	add_child(eyebrow)
	var title := _label("THE GARAGE", 50, DESIGN.TEXT, FONT_BOLD)
	title.anchor_left = 0.055
	title.anchor_top = 0.23
	title.anchor_right = 0.43
	title.anchor_bottom = 0.23
	title.offset_bottom = 63
	add_child(title)
	_name_label = _label("VORTEX GT", 37, DESIGN.TEXT, FONT_BOLD)
	_name_label.anchor_left = 0.36
	_name_label.anchor_top = 0.175
	_name_label.anchor_right = 0.72
	_name_label.anchor_bottom = 0.175
	_name_label.offset_bottom = 48
	add_child(_name_label)
	_class_label = _label("A  /  STREET SPEC", 16, DESIGN.PRIMARY, FONT_SEMIBOLD)
	_class_label.anchor_left = 0.36
	_class_label.anchor_top = 0.225
	_class_label.anchor_right = 0.75
	_class_label.anchor_bottom = 0.225
	_class_label.offset_bottom = 25
	add_child(_class_label)
	_car_art = TextureRect.new()
	_car_art.anchor_left = 0.31
	_car_art.anchor_top = 0.27
	_car_art.anchor_right = 0.96
	_car_art.anchor_bottom = 0.705
	_car_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_car_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_car_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_car_art.offset_left = 12
	_car_art.offset_right = -26
	_car_art.offset_top = 2
	_car_art.offset_bottom = -4
	_car_base_top = _car_art.offset_top
	_car_base_bottom = _car_art.offset_bottom
	add_child(_car_art)
	var left_arrow := _arrow_button("←")
	left_arrow.tooltip_text = "Previous vehicle"
	left_arrow.anchor_left = 0.30
	left_arrow.anchor_top = 0.45
	left_arrow.anchor_right = 0.30
	left_arrow.anchor_bottom = 0.45
	left_arrow.offset_left = -8
	left_arrow.offset_top = -30
	left_arrow.offset_right = 48
	left_arrow.offset_bottom = 30
	add_child(left_arrow)
	left_arrow.pressed.connect(func(): _cycle_vehicle(-1))
	var right_arrow := _arrow_button("→")
	right_arrow.tooltip_text = "Next vehicle"
	right_arrow.anchor_left = 0.96
	right_arrow.anchor_top = 0.45
	right_arrow.anchor_right = 0.96
	right_arrow.anchor_bottom = 0.45
	right_arrow.offset_left = -52
	right_arrow.offset_top = -30
	right_arrow.offset_right = 4
	right_arrow.offset_bottom = 30
	add_child(right_arrow)
	right_arrow.pressed.connect(func(): _cycle_vehicle(1))
	var info := _label("SELECT A MACHINE TO VIEW ITS SPECIFICATION", 13, Color("#C4C9D6"), FONT_SEMIBOLD)
	info.anchor_left = 0.58
	info.anchor_top = 0.685
	info.anchor_right = 0.97
	info.anchor_bottom = 0.685
	info.offset_bottom = 22
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(info)

func _build_lower_panels() -> void:
	var car_panel := _panel(Vector4(0.035, 0.735, 0.35, 0.945))
	add_child(car_panel)
	var car_heading := _label("YOUR VEHICLES", 15, DESIGN.TEXT, FONT_SEMIBOLD)
	_set_anchored_rect(car_heading, 0.043, 0.744, 0.20, 0.768)
	add_child(car_heading)
	for index in range(CATALOG.VEHICLES.size()):
		var vehicle: Dictionary = CATALOG.VEHICLES[index]
		var button := Button.new()
		var left := 0.035 + float(12 + index * 192) / 1920.0
		_set_anchored_rect(button, left, 0.774, left + 0.095, 0.867)
		button.text = vehicle.name
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.icon = load(vehicle.art)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 123)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_override("font", FONT_SEMIBOLD)
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_color_override("font_color", DESIGN.TEXT)
		button.add_theme_color_override("font_hover_color", DESIGN.TEXT)
		button.add_theme_stylebox_override("normal", _card_style(Color(0.045, 0.055, 0.08, 0.92), Color(0.5, 0.6, 0.8, 0.30)))
		button.add_theme_stylebox_override("hover", _card_style(Color(0.08, 0.11, 0.15, 0.98), DESIGN.CYAN))
		button.add_theme_stylebox_override("pressed", _card_style(Color(0.07, 0.10, 0.14, 0.98), DESIGN.CYAN))
		button.add_theme_stylebox_override("focus", _focus_style())
		add_child(button)
		button.pressed.connect(_select_vehicle.bind(index))
		_card_buttons.append(button)
	var paint_panel := _panel(Vector4(0.365, 0.735, 0.635, 0.945))
	add_child(paint_panel)
	var paint_heading := _label("BODY FINISH", 15, DESIGN.TEXT, FONT_SEMIBOLD)
	_set_anchored_rect(paint_heading, 0.374, 0.744, 0.53, 0.768)
	add_child(paint_heading)
	for index in range(CATALOG.PAINTS.size()):
		var paint: Dictionary = CATALOG.PAINTS[index]
		var swatch := Button.new()
		var col := index % 3
		var row := floori(float(index) / 3.0)
		var swatch_left := 0.365 + float(14 + col * 158) / 1920.0
		var swatch_top := 0.735 + float(42 + row * 45) / 1080.0
		_set_anchored_rect(swatch, swatch_left, swatch_top, swatch_left + 0.076, swatch_top + 0.035)
		swatch.text = "●   " + tr(paint.name)
		swatch.alignment = HORIZONTAL_ALIGNMENT_LEFT
		swatch.add_theme_font_override("font", FONT_SEMIBOLD)
		swatch.add_theme_font_size_override("font_size", 15)
		swatch.add_theme_color_override("font_color", Color("#bcc6db") if paint.id == "black" else paint.swatch.lightened(0.20))
		swatch.add_theme_stylebox_override("normal", _card_style(Color(0.035, 0.04, 0.07, 0.90), Color(0.48, 0.54, 0.68, 0.24)))
		swatch.add_theme_stylebox_override("hover", _card_style(Color(0.09, 0.11, 0.15, 0.96), paint.swatch))
		swatch.add_theme_stylebox_override("pressed", _card_style(Color(0.09, 0.11, 0.15, 0.96), paint.swatch))
		swatch.add_theme_stylebox_override("focus", _focus_style())
		add_child(swatch)
		swatch.pressed.connect(_select_paint.bind(str(paint.id)))
		_color_buttons[paint.id] = swatch
	var confirm := PRIMARY_BUTTON.new()
	confirm.text = "CONFIRM VEHICLE"
	confirm.custom_minimum_size = Vector2(240, 47)
	_set_anchored_rect(confirm, 0.447, 0.864, 0.572, 0.907)
	add_child(confirm)
	confirm.pressed.connect(_confirm_selection)
	confirm.custom_minimum_size = Vector2.ZERO
	_info_label = _label("UNSAVED CHANGES", 12, DESIGN.CYAN, FONT_SEMIBOLD)
	_set_anchored_rect(_info_label, 0.374, 0.869, 0.445, 0.891)
	add_child(_info_label)
	var stats_panel: Control = STATS_CARD.new()
	stats_panel.anchor_left = 0.655
	stats_panel.anchor_top = 0.735
	stats_panel.anchor_right = 0.97
	stats_panel.anchor_bottom = 0.945
	stats_panel.offset_left = 0
	stats_panel.offset_right = 0
	stats_panel.offset_top = 0
	stats_panel.offset_bottom = 0
	stats_panel.custom_minimum_size = Vector2(580, 210)
	add_child(stats_panel)
	_stats = stats_panel as CarStatsCard
	_stats.show_title = true

func _build_dialog() -> void:
	_scrim = ColorRect.new()
	_scrim.color = Color(0.01, 0.015, 0.03, 0.78)
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.visible = false
	add_child(_scrim)
	_dialog = PanelContainer.new()
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_dialog.position = Vector2(-270, -105)
	_dialog.size = Vector2(540, 210)
	_dialog.add_theme_stylebox_override("panel", _card_style(Color("#11131D"), DESIGN.CYAN))
	_dialog.visible = false
	_scrim.add_child(_dialog)
	var body := VBoxContainer.new()
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 16)
	_dialog.add_child(body)
	var title := _label("DISCARD YOUR CHANGES?", 28, DESIGN.PRIMARY, FONT_BOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var detail := _label("Your current garage selection has not been saved.", 17, DESIGN.TEXT)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(detail)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	body.add_child(row)
	var discard := SECONDARY_BUTTON.new()
	discard.text = "DISCARD"
	discard.custom_minimum_size = Vector2(150, 46)
	row.add_child(discard)
	var stay := PRIMARY_BUTTON.new()
	stay.text = "KEEP EDITING"
	stay.custom_minimum_size = Vector2(170, 46)
	row.add_child(stay)
	discard.pressed.connect(_discard_and_back)
	stay.pressed.connect(func(): _scrim.visible = false)

func _panel(anchors: Vector4) -> Panel:
	var panel := Panel.new()
	panel.anchor_left = anchors.x
	panel.anchor_top = anchors.y
	panel.anchor_right = anchors.z
	panel.anchor_bottom = anchors.w
	panel.add_theme_stylebox_override("panel", _card_style(Color(0.025, 0.03, 0.06, 0.92), Color(0.0, 0.89, 1.0, 0.34)))
	return panel

func _set_anchored_rect(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0

func _arrow_button(glyph: String) -> Button:
	var button := Button.new()
	button.text = glyph
	button.custom_minimum_size = Vector2(56, 56)
	button.add_theme_font_size_override("font_size", 30)
	button.add_theme_font_override("font", FONT_SEMIBOLD)
	button.add_theme_color_override("font_color", DESIGN.TEXT)
	button.add_theme_stylebox_override("normal", _card_style(Color(0.045, 0.055, 0.08, 0.92), Color(0.0, 0.89, 1.0, 0.44)))
	button.add_theme_stylebox_override("hover", _card_style(Color(0.08, 0.11, 0.15, 0.98), DESIGN.CYAN))
	button.add_theme_stylebox_override("pressed", _card_style(Color(0.07, 0.10, 0.14, 0.98), DESIGN.CYAN))
	button.add_theme_stylebox_override("focus", _focus_style())
	return button

func _select_vehicle(index: int) -> void:
	GameAudio.cue("vehicle")
	_vehicle_index = posmod(index, CATALOG.VEHICLES.size())
	var vehicle: Dictionary = CATALOG.VEHICLES[_vehicle_index]
	_pending_vehicle_id = str(vehicle.id)
	_color_id = str(vehicle.default_color)
	_pending_color_id = _color_id
	if car_transition:
		car_transition.kill()
	if GameSettings.live.motion:
		car_transition = create_tween()
		car_transition.tween_property(_car_art, "modulate:a", 0.25, 0.10)
		car_transition.tween_callback(func():
			_car_art.texture = load(vehicle.art)
			_apply_paint())
		car_transition.tween_property(_car_art, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_car_art.texture = load(vehicle.art)
		_car_art.modulate.a = 1.0
		_apply_paint()
	_name_label.text = vehicle.name
	_class_label.text = vehicle.class
	_update_vehicle_brief(vehicle)
	if is_instance_valid(_stats):
		_stats.set_stats(vehicle.stats)
	_update_selection_feedback()
	_update_color_selection()
	_update_dirty_label()

func _cycle_vehicle(direction: int) -> void:
	_select_vehicle(_vehicle_index + direction)

func _select_paint(paint_id: String) -> void:
	GameAudio.cue("paint")
	_color_id = paint_id
	_pending_color_id = paint_id
	_apply_paint()
	_update_color_selection()
	_update_dirty_label()
	var button: Button = _color_buttons[paint_id]
	button.scale = Vector2(0.96, 0.96)
	var tween := create_tween()
	tween.tween_property(button, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _apply_paint() -> void:
	if _car_art == null or _car_art.texture == null:
		return
	var vehicle: Dictionary = CATALOG.VEHICLES[_vehicle_index]
	var paint: Dictionary = CATALOG.paint_by_id(_color_id)
	if _paint_material == null:
		_paint_material = ShaderMaterial.new()
		_paint_material.shader = PAINT_SHADER
	_car_art.material = _paint_material
	_paint_material.set_shader_parameter("source_hue", float(vehicle.source_hue))
	_paint_material.set_shader_parameter("hue_tolerance", 0.28 if _vehicle_index == 1 else 0.21)
	_paint_material.set_shader_parameter("target_hue", float(paint.hue))
	_paint_material.set_shader_parameter("target_saturation", float(paint.saturation))
	_paint_material.set_shader_parameter("target_value", float(paint.value))

func _update_selection_feedback() -> void:
	for index in range(_card_buttons.size()):
		var button := _card_buttons[index]
		button.add_theme_stylebox_override("normal", _card_style(Color(0.045, 0.055, 0.08, 0.94), DESIGN.CYAN if index == _vehicle_index else Color(0.5, 0.6, 0.8, 0.30)))
		button.scale = Vector2.ONE
		if index == _vehicle_index:
			button.scale = Vector2(1.015, 1.015)

func _update_color_selection() -> void:
	for paint_id in _color_buttons:
		var button: Button = _color_buttons[paint_id]
		var paint: Dictionary = CATALOG.paint_by_id(str(paint_id))
		button.add_theme_stylebox_override("normal", _card_style(Color(0.035, 0.04, 0.07, 0.90), paint.swatch if str(paint_id) == _color_id else Color(0.48, 0.54, 0.68, 0.24)))

func _update_dirty_label() -> void:
	_info_label.text = "UNSAVED CHANGES" if _pending_vehicle_id != UIState.selected_vehicle_id or _pending_color_id != UIState.selected_color_id else "SAVED LOADOUT"
	_info_label.add_theme_color_override("font_color", DESIGN.CYAN if _info_label.text == "UNSAVED CHANGES" else Color("#39E58C"))

func _confirm_selection() -> void:
	GameAudio.cue("confirm")
	UIState.commit_vehicle(_pending_vehicle_id, _pending_color_id)
	_update_dirty_label()
	if not GameSettings.live.motion:
		back_to_menu.emit()
		return
	var exit := create_tween()
	exit.tween_property(self, "modulate:a", 0.0, 0.2)
	exit.tween_callback(func(): back_to_menu.emit(); modulate.a = 1.0)

func _on_back_pressed() -> void:
	if _pending_vehicle_id != UIState.selected_vehicle_id or _pending_color_id != UIState.selected_color_id:
		_scrim.visible = true
		_dialog.visible = true
	else:
		back_to_menu.emit()

func _discard_and_back() -> void:
	_scrim.visible = false
	refresh_from_saved_selection()
	back_to_menu.emit()

func refresh_from_saved_selection() -> void:
	if _car_art == null:
		return
	var saved_id := str(UIState.selected_vehicle_id)
	for i in range(CATALOG.VEHICLES.size()):
		if str(CATALOG.VEHICLES[i].id) == saved_id:
			_vehicle_index = i
	_pending_vehicle_id = str(UIState.selected_vehicle_id)
	_color_id = str(UIState.selected_color_id)
	_pending_color_id = _color_id
	var vehicle: Dictionary = CATALOG.VEHICLES[_vehicle_index]
	if car_transition:
		car_transition.kill()
	_car_art.texture = load(vehicle.art)
	_car_art.modulate.a = 1.0
	for paint: Dictionary in CATALOG.PAINTS:
		_color_buttons[paint.id].text = "●   " + tr(paint.name)
	_name_label.text = vehicle.name
	_class_label.text = vehicle.class
	_update_vehicle_brief(vehicle)
	_apply_paint()
	if is_instance_valid(_stats):
		_stats.set_stats(vehicle.stats)
	_update_selection_feedback()
	_update_color_selection()
	_update_dirty_label()

func _update_vehicle_brief(vehicle: Dictionary) -> void:
	_vehicle_brief.text = "%s\n\n%s\n\n%s" % [tr(vehicle.tag), tr(vehicle.description), tr(vehicle.get("class"))]

func _process(delta: float) -> void:
	if not GameSettings.live.animate:
		return
	_time += delta
	if _background:
		var sway := sin(_time * 0.12) * 5.0
		_background.offset_left = lerpf(_background.offset_left, -24.0 + sway, delta * 0.7)
		_background.offset_right = lerpf(_background.offset_right, 24.0 - sway, delta * 0.7)
	if _car_art:
		var bob := sin(_time * 0.7) * 2.0
		_car_art.offset_top = _car_base_top + bob
		_car_art.offset_bottom = _car_base_bottom + bob

func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_on_back_pressed()
		get_viewport().set_input_as_handled()

func _label(value: String, size: int, color: Color, font: Font = FONT_REGULAR) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _card_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	return style

func _focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = DESIGN.CYAN
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style
