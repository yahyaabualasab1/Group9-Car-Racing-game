extends Control

signal track_selected(track_id: String)
signal race_mode_changed(mode_id: String)
signal race_settings_changed(settings: Dictionary)
signal race_configuration_confirmed(settings: Dictionary)
signal race_configuration_cancelled
signal race_start_requested(settings: Dictionary, loadout: Dictionary)
signal back_requested

const RACE := preload("res://scripts/data/race_configuration.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")
const VEHICLES := preload("res://scripts/data/vehicle_catalog.gd")
const VEHICLE_PREVIEW := preload("res://scripts/components/lobby_player_card.gd")
const TRACK_CARD := preload("res://scenes/ui/components/track_card.tscn")
const ROUTE := preload("res://scripts/components/track_route_preview.gd")
const DESIGN := preload("res://themes/race_fusion_design.gd")
const BOLD := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const MEDIUM := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const PRIMARY := preload("res://scripts/components/primary_button.gd")
const SECONDARY := preload("res://scripts/components/secondary_button.gd")

var context := RACE.SOLO
var read_only := false
var saved: Dictionary
var draft: Dictionary
var tier_laps := 3
var tier_limit := 0
var track_cards: Dictionary = {}
var mode_buttons: Dictionary = {}
var lap_buttons: Dictionary = {}
var duration_buttons: Dictionary = {}

var content: Control
var backdrop: TextureRect
var hero: TextureRect
var track_name: Label
var track_description: Label
var track_difficulty: Label
var route_view: Control
var route_label: Label
var mode_hint: Label
var option_title: Label
var lap_row: HBoxContainer
var duration_row: HBoxContainer
var summary_label: Label
var context_label: Label
var confirm: Button
var scrim: ColorRect
var popup: RFPopupDialog
var preview_tween: Tween
var summary_tween: Tween
var previous_focus: Control

func setup(initial: Dictionary, entry_context: String, locked: bool) -> void:
	context = entry_context
	read_only = locked
	saved = initial.duplicate() if RACE.is_valid(initial, context) else RACE.defaults(context)
	draft = saved.duplicate()
	tier_laps = int(draft.laps) if draft.laps != null else 3
	tier_limit = int(draft.time_limit_seconds) if draft.time_limit_seconds != null else 0

func update_room_settings(settings: Dictionary, locked: bool) -> void:
	if read_only == locked and saved == settings:
		return
	setup(settings, context, locked)
	_refresh(true, false)

func _ready() -> void:
	layout_direction = LAYOUT_DIRECTION_LTR
	if draft.is_empty():
		setup(UIState.solo_race(), RACE.SOLO, false)
	content = Control.new()
	_place(self, content, Rect2(0, 0, 1920, 1080))
	_build_backdrop()
	_build_header()
	_build_showcase()
	_build_track_cards()
	_build_settings()
	_build_footer()
	_build_popup()
	_refresh(true, false)
	content.modulate.a = 0.0
	create_tween().tween_property(content, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC)
	track_cards[draft.track_id].grab_focus.call_deferred()

func _build_backdrop() -> void:
	backdrop = _image(load("res://assets/backgrounds/neon_garage.png"))
	_place(content, backdrop, Rect2(-22, -12, 1964, 1104))
	var veil := ColorRect.new()
	veil.color = Color("#090c18d9")
	_place(content, veil, Rect2(0, 0, 1920, 1080))

func _build_header() -> void:
	_place(content, _button("‹  BACK", _cancel), Rect2(64, 49, 165, 50))
	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 12)
	_place(content, brand, Rect2(262, 26, 470, 48))
	brand.add_child(_label("RACE", 25))
	brand.add_child(_label("FUSION", 25, DESIGN.PRIMARY))
	brand.add_child(_label("///", 22, DESIGN.CYAN))
	_place(content, _label("RACE CONFIGURATION", 54), Rect2(258, 61, 960, 62))
	_place(content, PlayerProfileCard.new(), Rect2(1482, 28, 374, 96))

func _build_showcase() -> void:
	var stage := Panel.new()
	stage.clip_contents = true
	_place(content, stage, Rect2(64, 154, 1169, 572))
	hero = _image(null)
	_place(stage, hero, Rect2(0, 0, 1169, 572))
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("#070a1400"), Color("#070a14ef"), Color("#070a14")])
	gradient.offsets = PackedFloat32Array([0.0, 0.64, 1.0])
	var shade_texture := GradientTexture2D.new()
	shade_texture.gradient = gradient
	shade_texture.fill_to = Vector2(0, 1)
	_place(stage, _image(shade_texture), Rect2(0, 307, 1169, 265))
	track_difficulty = _label("", 20, DESIGN.CYAN)
	_place(stage, track_difficulty, Rect2(30, 388, 780, 34))
	track_name = _label("", 69)
	_place(stage, track_name, Rect2(24, 419, 1115, 92))
	track_description = _label("", 25, Color("#e7effc"), MEDIUM)
	track_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(stage, track_description, Rect2(31, 506, 1068, 55))
	var map_panel := _panel(Color("#0c1323e8"), Color("#5b829a"))
	_place(stage, map_panel, Rect2(877, 19, 270, 189))
	route_label = _label("ROUTE PREVIEW", 17, DESIGN.CYAN)
	_place(map_panel, route_label, Rect2(15, 8, 239, 28))
	route_view = ROUTE.new()
	_place(map_panel, route_view, Rect2(14, 42, 242, 132))
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.border_color = Color("#6591ad")
	outline.set_border_width_all(1)
	var rim := Panel.new()
	rim.add_theme_stylebox_override("panel", outline)
	_place(stage, rim, Rect2(0, 0, 1169, 572))

func _build_track_cards() -> void:
	_place(content, _label("TRACK SELECT", 22, DESIGN.CYAN), Rect2(64, 744, 1169, 29))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_place(content, row, Rect2(64, 782, 1169, 141))
	for track in TRACKS.TRACKS:
		var card := TRACK_CARD.instantiate()
		card.track = track
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(card)
		card.pressed.connect(_select_track.bind(str(track.id)))
		track_cards[track.id] = card

func _build_settings() -> void:
	var rail := _panel(Color("#101626f7"), Color("#50617d"))
	_place(content, rail, Rect2(1260, 154, 596, 769))
	_place(rail, _label("RACE MODE", 24, DESIGN.CYAN), Rect2(23, 15, 545, 34))
	context_label = _label("", 18, Color("#c5d0e5"))
	context_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(rail, context_label, Rect2(166, 17, 405, 30))
	var mode_row := _row(rail, Rect2(23, 62, 550, 50))
	for mode: String in RACE.MODES:
		var pick := _button(RACE.MODES[mode].to_upper(), _select_mode.bind(mode))
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		mode_row.add_child(pick)
		mode_buttons[mode] = pick
	mode_hint = _label("", 20, Color("#e3ecfc"), MEDIUM)
	mode_hint.add_theme_constant_override("line_spacing", -4)
	mode_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(rail, mode_hint, Rect2(23, 123, 547, 66))
	option_title = _label("", 21)
	_place(rail, option_title, Rect2(23, 194, 550, 32))
	lap_row = _row(rail, Rect2(23, 233, 550, 51))
	duration_row = _row(rail, Rect2(23, 233, 550, 51))
	for laps: int in RACE.LAPS:
		var pick := _button(str(laps), _set_laps.bind(laps))
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		lap_row.add_child(pick)
		lap_buttons[laps] = pick
	for limit: int in RACE.LIMITS:
		var pick := _button(RACE.duration_label(limit).to_upper(), _set_limit.bind(limit))
		pick.size_flags_horizontal = SIZE_EXPAND_FILL
		duration_row.add_child(pick)
		duration_buttons[limit] = pick
	var separator := ColorRect.new()
	separator.color = Color("#41516d")
	_place(rail, separator, Rect2(23, 318, 550, 1))
	_place(rail, _label("GARAGE LOADOUT", 23, DESIGN.CYAN), Rect2(23, 337, 547, 32))
	var vehicle := VEHICLES.by_id(UIState.selected_vehicle_id)
	var paint := VEHICLES.paint_by_id(UIState.selected_color_id)
	_place(rail, _label(vehicle.name, 37), Rect2(23, 372, 547, 48))
	_place(rail, _label(tr("%s  /  CLASS %s") % [tr(paint.name), vehicle.get("class").substr(0, 1)], 19, Color("#c6d1e8")), Rect2(24, 417, 546, 28))
	_place(rail, VEHICLE_PREVIEW.vehicle_stage(), Rect2(50, 448, 496, 210))
	var car := _image(null)
	car.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	VEHICLE_PREVIEW.show_vehicle(car, UIState.selected_vehicle_id, UIState.selected_color_id)
	_place(rail, car, Rect2(37, 447, 520, 210))
	var stats := _row(rail, Rect2(23, 668, 550, 75))
	for stat: String in ["SPEED", "ACCELERATION", "HANDLING", "NITRO"]:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		stats.add_child(column)
		column.add_child(_label(stat, 18, Color("#d9e4fa")))
		column.add_child(_label(str(vehicle.stats[stat]), 30, DESIGN.PRIMARY if stat == "NITRO" else DESIGN.TEXT))

func _build_footer() -> void:
	var footer := _panel(Color("#0c1424fa"), Color("#667895"))
	_place(content, footer, Rect2(64, 944, 1792, 93))
	_place(footer, _label("RACE SUMMARY", 17, DESIGN.CYAN), Rect2(20, 9, 1200, 29))
	summary_label = _label("", 29)
	_place(footer, summary_label, Rect2(20, 35, 1335, 47))
	confirm = _button("CONFIRM SETTINGS", _confirm, true)
	_place(footer, confirm, Rect2(1397, 17, 375, 59))

func _build_popup() -> void:
	scrim = ColorRect.new()
	scrim.color = Color("#040711dc")
	_place(self, scrim, Rect2(0, 0, 1920, 1080), false)
	var alignment := CenterContainer.new()
	scrim.add_child(alignment)
	alignment.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	popup = RFPopupDialog.new()
	popup.custom_minimum_size = Vector2(850, 260)
	alignment.add_child(popup)
	popup.confirmed.connect(_finish_popup)
	popup.cancelled.connect(_finish_popup)
	scrim.hide()

func _refresh(change_photo: bool, animated: bool = true) -> void:
	var track := TRACKS.by_id(draft.track_id)
	var online: bool = context == RACE.MULTIPLAYER
	if change_photo:
		hero.texture = load(track.art)
		if animated and GameSettings.live.motion:
			if preview_tween:
				preview_tween.kill()
			hero.modulate = Color("#7786a5")
			preview_tween = create_tween()
			preview_tween.tween_property(hero, "modulate", Color.WHITE, 0.32).set_trans(Tween.TRANS_CUBIC)
	track_name.text = track.name
	track_description.text = track.description
	track_difficulty.text = "%s   /   %s" % [tr(track.environment), tr(track.difficulty)]
	track_difficulty.add_theme_color_override("font_color", track.accent)
	var points: Array = track.get("sprint_route", track.route) if draft.mode_id == "sprint" else track.route
	route_view.set_route(points, track.accent)
	route_label.text = tr("LAYOUT  /  ") + tr("LOOP" if points[0] == points[-1] else "POINT TO POINT")
	context_label.text = tr("1V1  /  MIN %d · MAX %d") % [draft.min_players, draft.max_players] if online else "SINGLE PLAYER"
	var hint: String = {"circuit": "Complete the selected number of laps.",
		"sprint": "A single run from start to finish.", "time_trial": "Set a time limit or run with no cap."}[draft.mode_id]
	if read_only:
		hint = "Read-only. Only the room host can change settings."
	if online:
		hint = tr(hint) + "\n" + tr("Time Trial is available in single player.")
	mode_hint.text = hint
	for track_id in track_cards:
		track_cards[track_id].disabled = read_only
		track_cards[track_id].set_selected(track_id == draft.track_id)
	for mode in mode_buttons:
		var available := RACE.supported(track, mode, context)
		var pick: Button = mode_buttons[mode]
		pick.disabled = read_only or not available
		pick.tooltip_text = "Single player only." if online and mode == "time_trial" else (
			"This track does not support this mode." if not available else "")
		_mark(pick, mode == draft.mode_id)
	lap_row.visible = draft.mode_id == "circuit"
	duration_row.visible = draft.mode_id == "time_trial"
	option_title.text = "NUMBER OF LAPS" if lap_row.visible else ("TIME LIMIT" if duration_row.visible else "FORMAT  /  POINT TO POINT")
	for laps in lap_buttons:
		lap_buttons[laps].disabled = read_only
		_mark(lap_buttons[laps], laps == draft.laps)
	for limit in duration_buttons:
		duration_buttons[limit].disabled = read_only
		_mark(duration_buttons[limit], limit == draft.time_limit_seconds)
	confirm.text = "RETURN TO LOBBY" if read_only else "CONFIRM SETTINGS"
	confirm.disabled = not read_only and not RACE.is_valid(draft, context)
	summary_label.text = RACE.summary(draft)
	if animated and GameSettings.live.motion:
		if summary_tween:
			summary_tween.kill()
		summary_label.modulate.a = 0.55
		summary_tween = create_tween()
		summary_tween.tween_property(summary_label, "modulate:a", 1.0, 0.23)

func _select_track(track_id: String) -> void:
	var track := TRACKS.by_id(track_id)
	if read_only or track.is_empty() or track_id == draft.track_id:
		return
	var old_mode: String = draft.mode_id
	var mode := old_mode
	if not RACE.supported(track, mode, context):
		for candidate: String in track.modes:
			if RACE.supported(track, candidate, context):
				mode = candidate
				break
	draft = RACE.build(track_id, mode, tier_laps, tier_limit, context)
	_refresh(true)
	track_selected.emit(track_id)
	if mode != old_mode:
		race_mode_changed.emit(mode)
	race_settings_changed.emit(draft.duplicate())

func _select_mode(mode: String) -> void:
	if read_only or mode == draft.mode_id or not RACE.supported(TRACKS.by_id(draft.track_id), mode, context):
		return
	draft = RACE.build(draft.track_id, mode, tier_laps, tier_limit, context)
	_refresh(false)
	race_mode_changed.emit(mode)
	race_settings_changed.emit(draft.duplicate())

func _set_laps(laps: int) -> void:
	if read_only or draft.mode_id != "circuit" or laps not in RACE.LAPS:
		return
	tier_laps = laps
	_change_option()

func _set_limit(limit: int) -> void:
	if read_only or draft.mode_id != "time_trial" or limit not in RACE.LIMITS:
		return
	tier_limit = limit
	_change_option()

func _change_option() -> void:
	draft = RACE.build(draft.track_id, draft.mode_id, tier_laps, tier_limit, context)
	_refresh(false)
	race_settings_changed.emit(draft.duplicate())

func _confirm() -> void:
	if scrim.visible:
		return
	if read_only:
		_cancel()
	elif RACE.is_valid(draft, context):
		race_configuration_confirmed.emit(draft.duplicate())

func notify_solo_committed() -> void:
	var loadout := {"vehicle_id": UIState.selected_vehicle_id, "paint_id": UIState.selected_color_id}
	race_start_requested.emit(draft.duplicate(), loadout)

func show_feedback(title: String, message: String) -> void:
	previous_focus = get_viewport().gui_get_focus_owner()
	content.process_mode = PROCESS_MODE_DISABLED
	scrim.show()
	popup.present(title, message, "OK", "BACK")

func _finish_popup() -> void:
	get_tree().create_timer(0.18).timeout.connect(func():
		scrim.hide()
		content.process_mode = PROCESS_MODE_INHERIT
		if is_instance_valid(previous_focus):
			previous_focus.grab_focus()
	)

func _cancel() -> void:
	race_configuration_cancelled.emit()
	back_requested.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if not scrim.visible and event.is_action_pressed("ui_cancel"):
		_cancel()
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if backdrop and GameSettings.live.animate:
		backdrop.position.x = -22.0 + sin(Time.get_ticks_msec() * 0.00042) * 8.0

func _mark(pick: Button, selected: bool) -> void:
	pick.set_meta("is_selected", selected)
	pick.queue_redraw()
	var edge := Color("#7388a5") if pick.disabled else DESIGN.CYAN
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#172d3e") if selected else Color("#101826")
	if pick.disabled and not selected:
		surface.bg_color = Color("#151923")
	surface.border_color = edge if selected else Color("#39475f")
	surface.set_border_width_all(2 if selected else 1)
	surface.set_corner_radius_all(5)
	pick.add_theme_stylebox_override("normal", surface)
	pick.add_theme_stylebox_override("disabled", surface)
	pick.add_theme_color_override("font_disabled_color", Color("#d6e4fd") if selected else Color("#8894a9"))

func _row(parent: Control, region: Rect2) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_place(parent, row, region)
	return row

func _place(parent: Control, child: Control, region: Rect2, ignore_mouse: bool = true) -> void:
	if ignore_mouse and not child is BaseButton:
		child.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(child)
	child.position = region.position
	child.size = region.size

func _button(copy: String, action: Callable, primary := false) -> Button:
	var result: Button = PRIMARY.new() if primary else SECONDARY.new()
	result.text = copy
	result.pressed.connect(action)
	result.ready.connect(func(): result.custom_minimum_size = Vector2(0, 46), CONNECT_ONE_SHOT)
	return result

func _label(copy: String, points: int, color: Color = DESIGN.TEXT, font: Font = BOLD) -> Label:
	var result := Label.new()
	result.text = copy
	result.add_theme_font_override("font", font)
	result.add_theme_font_size_override("font_size", points)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = MOUSE_FILTER_IGNORE
	return result

func _image(texture: Texture2D) -> TextureRect:
	var result := TextureRect.new()
	result.texture = texture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return result

func _panel(fill: Color, edge: Color) -> Panel:
	var result := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	result.add_theme_stylebox_override("panel", style)
	return result

