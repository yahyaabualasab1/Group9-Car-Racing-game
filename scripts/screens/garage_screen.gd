extends Control
## Garage interactions for the editable vehicle showroom scene.

signal back_to_menu

const DESIGN := preload("res://themes/race_fusion_design.gd")
const CATALOG := preload("res://scripts/data/vehicle_catalog.gd")
const PAINT_SHADER := preload("res://scripts/components/vehicle_paint.gdshader")

var _vehicle_index := 0
var _color_id := "cyan"
var _card_buttons: Dictionary = {}
var _color_buttons: Dictionary = {}
var _paint_material: ShaderMaterial
var _time := 0.0
var car_transition: Tween
var _pending_vehicle_id := "vortex_gt"
var _pending_color_id := "cyan"

@onready var _background: TextureRect = $Backdrop/GarageTexture
@onready var _car_art: TextureRect = $Showcase/VehicleArtwork
@onready var _vehicle_brief: Label = $Showcase/VehicleBrief
@onready var _name_label: Label = $Showcase/VehicleName
@onready var _class_label: Label = $Showcase/VehicleClass
@onready var _stats: CarStatsCard = $VehicleStats
@onready var _info_label: Label = $PaintSelection/Status
@onready var _scrim: ColorRect = $DiscardOverlay
@onready var _dialog: PanelContainer = $DiscardOverlay/Dialog
@onready var _car_base_top := _car_art.offset_top
@onready var _car_base_bottom := _car_art.offset_bottom
@onready var _background_left := _background.offset_left
@onready var _background_right := _background.offset_right

func _ready() -> void:
	$Showcase/Previous.pressed.connect(_cycle_vehicle.bind(-1))
	$Showcase/Next.pressed.connect(_cycle_vehicle.bind(1))
	for card: Button in $VehicleSelection/Cards.get_children():
		_card_buttons[card.get_meta("vehicle_id")] = card
	for swatch: Button in $PaintSelection/Swatches.get_children():
		var id: String = swatch.paint.id
		swatch.pressed.connect(_select_paint.bind(id))
		_color_buttons[id] = swatch
	refresh_from_saved_selection()
	if GameSettings.live.motion:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _hide_discard() -> void:
	_scrim.hide()

func _select_vehicle_card(vehicle_id: String) -> void:
	for index in range(CATALOG.VEHICLES.size()):
		if CATALOG.VEHICLES[index].id == vehicle_id:
			_select_vehicle(index)
			return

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
	for vehicle_id in _card_buttons:
		var button: Button = _card_buttons[vehicle_id]
		button.add_theme_stylebox_override("normal", _card_style(Color(0.045, 0.055, 0.08, 0.94), DESIGN.CYAN if vehicle_id == _pending_vehicle_id else Color(0.5, 0.6, 0.8, 0.30)))
		button.scale = Vector2.ONE
		if vehicle_id == _pending_vehicle_id:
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
		_background.offset_left = lerpf(_background.offset_left, _background_left + sway, delta * 0.7)
		_background.offset_right = lerpf(_background.offset_right, _background_right - sway, delta * 0.7)
	if _car_art:
		var bob := sin(_time * 0.7) * 2.0
		_car_art.offset_top = _car_base_top + bob
		_car_art.offset_bottom = _car_base_bottom + bob

func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_on_back_pressed()
		get_viewport().set_input_as_handled()

func _card_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	return style
