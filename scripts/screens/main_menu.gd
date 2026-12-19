extends Control

signal screen_requested(screen_id: StringName)

const CATALOG := preload("res://scripts/data/vehicle_catalog.gd")
const PAINT_SHADER := preload("res://scripts/components/vehicle_paint.gdshader")

@onready var _background: TextureRect = $Backdrop/GarageTexture
@onready var _car: TextureRect = $VehicleShowcase/VehicleArtwork
@onready var _car_name_label: Label = $VehicleShowcase/VehicleName
@onready var _car_class_label: Label = $VehicleShowcase/VehicleClass
@onready var _stats_card: CarStatsCard = $VehicleShowcase/Stats
@onready var _car_glow: Panel = $VehicleShowcase/FloorGlow
@onready var _navigation: NavigationBar = $Menu/Navigation
@onready var _modal_scrim: ColorRect = $ExitOverlay
@onready var _dialog: PanelContainer = $ExitOverlay/Dialog
@onready var _assistant_button: Button = $Footer/Assistant
@onready var _background_offsets := Vector4(_background.offset_left, _background.offset_top,
	_background.offset_right, _background.offset_bottom)
@onready var _car_base_offset_top := _car.offset_top
@onready var _headline: Label = $Menu/Headline
@onready var _headline_second_line: Label = $Menu/HeadlineSecondLine
@onready var _headline_default_text := _headline.text

var _paint_material: ShaderMaterial
var _time := 0.0
var _glow_pulse: Tween

func _ready() -> void:
	_paint_material = ShaderMaterial.new()
	_paint_material.shader = PAINT_SHADER
	_car.material = _paint_material
	refresh_from_saved_selection()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	visibility_changed.connect(_sync_glow)
	GameSettings.changed.connect(_sync_glow)
	GameSettings.changed.connect(_localize_headline)
	_localize_headline()
	_sync_glow()
	if not GameSettings.live.motion:
		return
	_animate_menu_entrance()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _animate_menu_entrance() -> void:
	for child: Control in $Header.get_children():
		var is_profile := child == $Header/Profile
		_animate_entry(child, Vector2(0, -12 if is_profile else -10), 0.2 if is_profile else 0.08)
	_animate_entry($Menu/Eyebrow, Vector2(-14, 0), 0.16)
	_animate_entry($Menu/Headline, Vector2(-14, 0), 0.23)
	_animate_entry(_headline_second_line, Vector2(-14, 0), 0.23)
	_animate_entry($Menu/Subtitle, Vector2(-12, 0), 0.31)
	_animate_entry($Menu/NavigationTitle, Vector2(-12, 0), 0.37)
	_animate_entry($VehicleShowcase/ShowroomTag, Vector2(0, -10), 0.24)
	_animate_entry(_car_name_label, Vector2(0, -10), 0.29)
	_animate_entry(_car_class_label, Vector2(0, -8), 0.34)
	_animate_entry(_stats_card, Vector2(0, 15), 0.52)
	_animate_entry(_car_glow, Vector2(0, 10), 0.18)
	_animate_entry($Footer/Status, Vector2(0, 8), 0.58)
	var navigation_x := _navigation.position.x
	_navigation.modulate.a = 0
	_navigation.position.x -= 16
	var nav_in := create_tween().set_parallel(true)
	nav_in.tween_property(_navigation, "position:x", navigation_x, 0.55).set_delay(0.43).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	nav_in.tween_property(_navigation, "modulate:a", 1.0, 0.36).set_delay(0.43)
	var car_left := _car.offset_left
	_car.modulate.a = 0
	_car.offset_left += 78
	var car_entry := create_tween().set_parallel(true)
	car_entry.tween_property(_car, "modulate:a", 1.0, 0.7).set_delay(0.22)
	car_entry.tween_property(_car, "offset_left", car_left, 0.8).set_delay(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _open_assistant() -> void:
	screen_requested.emit(&"ai_assistant")

func _confirm_exit() -> void:
	GameAudio.quit_game()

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
	_car_name_label.add_theme_font_override("font", preload("res://assets/fonts/Orbitron-Bold.ttf"))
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

func _localize_headline() -> void:
	var arabic: bool = GameSettings.saved.language == "ar"
	_headline.text = tr("OWN THE\nNIGHT.") if arabic else _headline_default_text
	_headline.add_theme_font_size_override("font_size", 57 if arabic else 66)
	_headline_second_line.visible = not arabic
	if not arabic:
		_headline.add_theme_font_override("font", preload("res://assets/fonts/Orbitron-Bold.ttf"))
		_headline_second_line.add_theme_font_override("font", preload("res://assets/fonts/Orbitron-Bold.ttf"))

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
	var mouse_target := mouse_norm * Vector2(8, 5)
	_background.offset_left = lerpf(_background.offset_left, _background_offsets.x + mouse_target.x, delta * 1.2)
	_background.offset_right = lerpf(_background.offset_right, _background_offsets.z - mouse_target.x, delta * 1.2)
	_background.offset_top = lerpf(_background.offset_top, _background_offsets.y + mouse_target.y, delta * 1.2)
	_background.offset_bottom = lerpf(_background.offset_bottom, _background_offsets.w - mouse_target.y, delta * 1.2)
	if _car:
		_car.offset_top = _car_base_offset_top + sin(_time * 0.7) * 2.0

func _on_viewport_resized() -> void:
	if _background:
		_background.pivot_offset = get_viewport_rect().size * 0.5
