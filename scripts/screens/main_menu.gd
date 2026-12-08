extends Control

signal screen_requested(screen_id: StringName)

const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT_REGULAR := preload("res://assets/fonts/Rajdhani-Regular.ttf")
const FONT_SEMIBOLD := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const FONT_BOLD := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const PROFILE_CARD := preload("res://scripts/components/player_profile_card.gd")
const STATS_CARD := preload("res://scripts/components/car_stats_card.gd")
const NAV_BAR := preload("res://scripts/components/navigation_bar.gd")
const DIALOG := preload("res://scripts/components/popup_dialog.gd")
const ICON_BUTTON := preload("res://scripts/components/icon_button.gd")
const SECONDARY_BUTTON := preload("res://scripts/components/secondary_button.gd")
const AMBIENT_FX := preload("res://scripts/components/ambient_fx.gd")
const CATALOG := preload("res://scripts/data/vehicle_catalog.gd")
const PAINT_SHADER := preload("res://scripts/components/vehicle_paint.gdshader")

var _background: TextureRect
var _fx: Control
var _car: TextureRect
var _car_name_label: Label
var _car_class_label: Label
var _stats_card: CarStatsCard
var _paint_material: ShaderMaterial
var _car_glow: Panel
var _navigation: VBoxContainer
var _modal_scrim: ColorRect
var _dialog: PanelContainer
var _time := 0.0
var _mouse_target := Vector2.ZERO
var _car_base_offset_top := 0.0
var _glow_pulse: Tween

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_menu()
	refresh_from_saved_selection()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	visibility_changed.connect(_sync_glow)
	GameSettings.changed.connect(_sync_glow)
	_sync_glow()
	if not GameSettings.live.motion:
		return
	modulate.a = 0.0
	var intro := create_tween()
	intro.tween_property(self, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _build_menu() -> void:
	_build_backdrop()
	_build_header()
	_build_navigation()
	_build_car_showcase()
	_build_footer()
	_build_popup_layer()

func _build_backdrop() -> void:
	_background = TextureRect.new()
	_background.texture = load("res://assets/backgrounds/neon_garage.png")
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_SCALE
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background.offset_left = -30
	_background.offset_top = -20
	_background.offset_right = 30
	_background.offset_bottom = 20
	_background.modulate = Color(0.92, 0.91, 1.0, 1.0)
	add_child(_background)
	var cinematic_tint := ColorRect.new()
	cinematic_tint.color = Color(0.025, 0.018, 0.055, 0.22)
	cn_full_rect(cinematic_tint)
	cinematic_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cinematic_tint)
	_fx = AMBIENT_FX.new()
	cn_full_rect(_fx)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	# Local dark veil keeps the navigation readable while leaving the garage visible.
	var nav_veil := ColorRect.new()
	nav_veil.color = Color(0.025, 0.025, 0.055, 0.58)
	nav_veil.anchor_right = 0.43
	nav_veil.anchor_bottom = 1.0
	nav_veil.offset_right = 70
	nav_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nav_veil)
	# The lower edge of the scene gets a restrained light-catching floor line.
	var floor_rule := ColorRect.new()
	floor_rule.color = Color(0.0, 0.89, 1.0, 0.20)
	floor_rule.anchor_left = 0.41
	floor_rule.anchor_top = 0.765
	floor_rule.anchor_right = 0.97
	floor_rule.anchor_bottom = 0.765
	floor_rule.offset_bottom = 1
	floor_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor_rule)

func _build_header() -> void:
	var speed_markers: Array[Control] = []
	for marker in [[78, 46, 30, DESIGN.PRIMARY], [84, 56, 24, DESIGN.CYAN], [90, 66, 18, Color(1, 1, 1, 0.82)]]:
		var speed_mark := ColorRect.new()
		speed_mark.position = Vector2(marker[0], marker[1])
		speed_mark.size = Vector2(marker[2], 4)
		speed_mark.color = marker[3]
		add_child(speed_mark)
		speed_markers.append(speed_mark)
	var race := _label("RACE", 43, DESIGN.TEXT, FONT_BOLD)
	race.position = Vector2(118, 36)
	race.size = Vector2(145, 56)
	add_child(race)
	var fusion := _label("FUSION", 43, DESIGN.PRIMARY, FONT_BOLD)
	fusion.position = Vector2(260, 36)
	fusion.size = Vector2(215, 56)
	add_child(fusion)
	var speed_suffix := _label("///", 30, DESIGN.CYAN, FONT_BOLD)
	speed_suffix.position = Vector2(463, 43)
	speed_suffix.size = Vector2(58, 44)
	add_child(speed_suffix)
	var slash := ColorRect.new()
	slash.color = DESIGN.CYAN
	slash.position = Vector2(120, 93)
	slash.size = Vector2(36, 3)
	add_child(slash)
	var tagline := _label("NIGHT RUN  /  UNDERGROUND SERIES", 14, Color("#C3C3D4"), FONT_SEMIBOLD)
	tagline.position = Vector2(120, 100)
	tagline.size = Vector2(330, 23)
	add_child(tagline)
	for mark in speed_markers + [race, fusion, speed_suffix, slash, tagline]:
		_animate_entry(mark, Vector2(0, -10), 0.08)

	var profile: Control = PROFILE_CARD.new()
	profile.anchor_left = 1.0
	profile.anchor_right = 1.0
	profile.anchor_top = 0.0
	profile.anchor_bottom = 0.0
	profile.offset_left = -438
	profile.offset_right = -82
	profile.offset_top = 36
	profile.offset_bottom = 132
	add_child(profile)
	_animate_entry(profile, Vector2(0, -12), 0.2)

func _build_navigation() -> void:
	var eyebrow := _label("YOUR CITY. YOUR RULES.", 16, DESIGN.CYAN, FONT_SEMIBOLD)
	eyebrow.position = Vector2(98, 266)
	eyebrow.size = Vector2(390, 28)
	add_child(eyebrow)
	var headline := _label("OWN THE\nNIGHT.", 66, DESIGN.TEXT, FONT_BOLD)
	headline.position = Vector2(92, 294)
	headline.size = Vector2(500, 158)
	add_child(headline)
	GameSettings.changed.connect(_size_headline.bind(headline))
	_size_headline(headline)
	var underline := ColorRect.new()
	underline.color = DESIGN.PRIMARY
	underline.position = Vector2(98, 454)
	underline.size = Vector2(52, 4)
	add_child(underline)
	var subtitle := _label("OWN THE STREETS. WRITE YOUR LEGEND.", 17, Color("#CFD0DB"), FONT_REGULAR)
	subtitle.position = Vector2(98, 470)
	subtitle.size = Vector2(400, 32)
	add_child(subtitle)
	var nav_title := _label("SELECT YOUR NEXT MOVE", 13, Color("#9299A8"), FONT_SEMIBOLD)
	nav_title.position = Vector2(100, 517)
	nav_title.size = Vector2(360, 20)
	add_child(nav_title)
	_navigation = NAV_BAR.new()
	_navigation.position = Vector2(96, 544)
	_navigation.size = Vector2(370, 348)
	_navigation.custom_minimum_size = Vector2(370, 348)
	add_child(_navigation)
	_navigation.item_selected.connect(_on_menu_selected)
	_animate_entry(eyebrow, Vector2(-14, 0), 0.16)
	_animate_entry(headline, Vector2(-14, 0), 0.23)
	_animate_entry(subtitle, Vector2(-12, 0), 0.31)
	_animate_entry(nav_title, Vector2(-12, 0), 0.37)
	if not GameSettings.live.motion:
		return
	_navigation.modulate.a = 0
	_navigation.position.x -= 16
	var nav_in := create_tween().set_parallel(true)
	nav_in.tween_property(_navigation, "position:x", 96.0, 0.55).set_delay(0.43).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	nav_in.tween_property(_navigation, "modulate:a", 1.0, 0.36).set_delay(0.43)

func _build_car_showcase() -> void:
	var showroom_tag := _label("FEATURED MACHINE     /     001", 13, DESIGN.CYAN, FONT_SEMIBOLD)
	showroom_tag.anchor_left = 0.59
	showroom_tag.anchor_top = 0.205
	showroom_tag.anchor_right = 0.59
	showroom_tag.anchor_bottom = 0.205
	showroom_tag.offset_right = 320
	showroom_tag.offset_bottom = 22
	add_child(showroom_tag)
	_car_name_label = _label("VORTEX GT", 38, DESIGN.TEXT, FONT_BOLD)
	_car_name_label.anchor_left = 0.59
	_car_name_label.anchor_top = 0.23
	_car_name_label.anchor_right = 0.59
	_car_name_label.anchor_bottom = 0.23
	_car_name_label.offset_top = 0
	_car_name_label.offset_right = 420
	_car_name_label.offset_bottom = 52
	add_child(_car_name_label)
	_car_class_label = _label("A  /  STREET SPEC  •  AWD / TWIN TURBO", 15, DESIGN.PRIMARY, FONT_SEMIBOLD)
	_car_class_label.anchor_left = 0.59
	_car_class_label.anchor_top = 0.278
	_car_class_label.anchor_right = 0.59
	_car_class_label.anchor_bottom = 0.278
	_car_class_label.offset_right = 510
	_car_class_label.offset_bottom = 22
	add_child(_car_class_label)
	for entry in [[showroom_tag, Vector2(0, -10), 0.24], [_car_name_label, Vector2(0, -10), 0.29], [_car_class_label, Vector2(0, -8), 0.34]]:
		_animate_entry(entry[0], entry[1], entry[2])

	_car_glow = Panel.new()
	_car_glow.anchor_left = 0.52
	_car_glow.anchor_top = 0.69
	_car_glow.anchor_right = 0.96
	_car_glow.anchor_bottom = 0.69
	_car_glow.offset_top = -4
	_car_glow.offset_bottom = 5
	_car_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var floor_glow := StyleBoxFlat.new()
	floor_glow.bg_color = Color(0, 0.8, 1, 0.02)
	floor_glow.shadow_color = Color(0, 0.75, 1, 0.48)
	floor_glow.shadow_size = 28
	floor_glow.set_corner_radius_all(8)
	_car_glow.add_theme_stylebox_override("panel", floor_glow)
	add_child(_car_glow)
	_car = TextureRect.new()
	_car.anchor_left = 0.47
	_car.anchor_top = 0.30
	_car.anchor_right = 0.975
	_car.anchor_bottom = 0.755
	_car.offset_left = 0
	_car.offset_top = 0
	_car.offset_right = 0
	_car.offset_bottom = 0
	_car.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_car.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_car.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_car.material = ShaderMaterial.new()
	_paint_material = _car.material as ShaderMaterial
	_paint_material.shader = PAINT_SHADER
	add_child(_car)
	_car_base_offset_top = _car.offset_top
	if GameSettings.live.motion:
		_car.modulate.a = 0
		_car.offset_left = 78
		var car_entry := create_tween().set_parallel(true)
		car_entry.tween_property(_car, "modulate:a", 1.0, 0.7).set_delay(0.22)
		car_entry.tween_property(_car, "offset_left", 0.0, 0.8).set_delay(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var stats: Control = STATS_CARD.new()
	var selected_vehicle: Dictionary = CATALOG.by_id(str(UIState.selected_vehicle_id))
	stats.stats = selected_vehicle.stats
	_stats_card = stats as CarStatsCard
	stats.anchor_left = 0.64
	stats.anchor_top = 0.765
	stats.anchor_right = 0.975
	stats.anchor_bottom = 0.96
	stats.offset_left = 0
	stats.offset_right = 0
	stats.custom_minimum_size = Vector2(590, 205)
	add_child(stats)
	_animate_entry(stats, Vector2(0, 15), 0.52)
	_animate_entry(_car_glow, Vector2(0, 10), 0.18)

var _assistant_button: Button

func _build_footer() -> void:
	var info := HBoxContainer.new()
	info.position = Vector2(96, 1008)
	info.size = Vector2(600, 34)
	info.add_theme_constant_override("separation", 12)
	add_child(info)
	var dot := ColorRect.new()
	dot.color = Color("#39E58C")
	dot.custom_minimum_size = Vector2(8, 8)
	info.add_child(dot)
	var status := _label("SYSTEM ONLINE", 13, Color("#D0D2DF"), FONT_SEMIBOLD)
	info.add_child(status)
	var divider := _label("/", 13, Color("#55596B"), FONT_REGULAR)
	info.add_child(divider)
	var time_label := _label("NEON DISTRICT  •  04:27 AM", 13, Color("#9299A8"), FONT_REGULAR)
	info.add_child(time_label)
	var assist: Button = SECONDARY_BUTTON.new()
	_assistant_button = assist
	assist.text = "◉   FUSION AI"
	assist.tooltip_text = "Open AI Racing Assistant"
	assist.anchor_left = 0.05
	assist.anchor_right = 0.05
	assist.anchor_top = 0.86
	assist.anchor_bottom = 0.86
	assist.offset_right = 310
	assist.offset_bottom = 50
	add_child(assist)
	assist.pressed.connect(func(): screen_requested.emit(&"ai_assistant"))
	_animate_entry(info, Vector2(0, 8), 0.58)

func _build_popup_layer() -> void:
	_modal_scrim = ColorRect.new()
	cn_full_rect(_modal_scrim)
	_modal_scrim.color = Color(0.015, 0.015, 0.04, 0.76)
	_modal_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_scrim.visible = false
	add_child(_modal_scrim)
	_dialog = DIALOG.new()
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_modal_scrim.add_child(_dialog)
	_dialog.cancelled.connect(_cancel_exit)
	_dialog.confirmed.connect(GameAudio.quit_game)

func _cancel_exit() -> void:
	_modal_scrim.hide()
	_navigation.buttons[&"quit"].grab_focus()

func _on_menu_selected(screen_id: StringName) -> void:
	if screen_id == &"quit":
		_show_exit_dialog()
		return
	screen_requested.emit(screen_id)

func refresh_from_saved_selection() -> void:
	if _car == null:
		return
	var vehicle: Dictionary = CATALOG.by_id(str(UIState.selected_vehicle_id))
	var paint: Dictionary = CATALOG.paint_by_id(str(UIState.selected_color_id))
	_car.texture = load(vehicle.art)
	_car_name_label.text = vehicle.name
	_car_class_label.text = vehicle.class
	_paint_material.set_shader_parameter("source_hue", float(vehicle.source_hue))
	_paint_material.set_shader_parameter("hue_tolerance", 0.28 if vehicle.id == "phantom_rx" else 0.21)
	_paint_material.set_shader_parameter("target_hue", float(paint.hue))
	_paint_material.set_shader_parameter("target_saturation", float(paint.saturation))
	_paint_material.set_shader_parameter("target_value", float(paint.value))
	_stats_card.set_stats(vehicle.stats)

func _show_exit_dialog() -> void:
	if _modal_scrim.visible:
		return
	_modal_scrim.visible = true
	_dialog.present("LEAVE THE GRID?", "Your next run will be waiting when you return.", "QUIT GAME", "STAY")

func _animate_entry(control: Control, offset: Vector2, delay: float) -> void:
	if not GameSettings.live.motion:
		return
	var target_position := control.position
	control.position = target_position + offset
	control.modulate.a = 0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(control, "position", target_position, 0.58).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, 0.42).set_delay(delay)

func _size_headline(headline: Label) -> void:
	var arabic: bool = GameSettings.saved.language == "ar"
	headline.add_theme_font_size_override("font_size", 57 if arabic else 66)
	headline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if arabic else VERTICAL_ALIGNMENT_TOP
	headline.size = Vector2(500, 131 if arabic else 158)

func _sync_glow() -> void:
	if _glow_pulse:
		_glow_pulse.kill()
	var alpha := float(GameSettings.live.glow) / 100.0
	_car_glow.modulate.a = alpha
	if is_visible_in_tree() and GameSettings.live.animate and GameSettings.live.motion and alpha > 0.0:
		_glow_pulse = create_tween().set_loops()
		_glow_pulse.tween_property(_car_glow, "modulate:a", alpha * 0.55, 1.4).set_trans(Tween.TRANS_SINE)
		_glow_pulse.tween_property(_car_glow, "modulate:a", alpha, 1.4).set_trans(Tween.TRANS_SINE)

func _process(delta: float) -> void:
	if not GameSettings.live.animate:
		return
	_time += delta
	if _background == null:
		return
	var mouse_norm := (get_viewport().get_mouse_position() / get_viewport_rect().size - Vector2(0.5, 0.5))
	_mouse_target = mouse_norm * Vector2(8, 5)
	_background.offset_left = lerpf(_background.offset_left, -30.0 + _mouse_target.x, delta * 1.2)
	_background.offset_right = lerpf(_background.offset_right, 30.0 - _mouse_target.x, delta * 1.2)
	_background.offset_top = lerpf(_background.offset_top, -20.0 + _mouse_target.y, delta * 1.2)
	_background.offset_bottom = lerpf(_background.offset_bottom, 20.0 - _mouse_target.y, delta * 1.2)
	if _car:
		_car.offset_top = _car_base_offset_top + sin(_time * 0.7) * 2.0

func _on_viewport_resized() -> void:
	if _background:
		_background.pivot_offset = get_viewport_rect().size * 0.5

func _label(text_value: String, font_size: int, color: Color, font: Font = FONT_REGULAR) -> Label:
	var label := Label.new()
	label.text = text_value
	label.layout_direction = Control.LAYOUT_DIRECTION_LTR
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func cn_full_rect(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

