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
const DESIGN := preload("res://themes/race_fusion_design.gd")

var context := RACE.SOLO
var read_only := false
var saved: Dictionary
var draft: Dictionary
var tier_laps := 3
var tier_limit := 0
var track_cards: Dictionary = {}
var preview_tween: Tween
var summary_tween: Tween
var previous_focus: Control

@onready var content: Control = $Content
@onready var backdrop: TextureRect = $Content/Background
@onready var hero: TextureRect = $Content/TrackShowcase/TrackArtwork
@onready var track_name: Label = $Content/TrackShowcase/TrackName
@onready var track_description: Label = $Content/TrackShowcase/Description
@onready var track_difficulty: Label = $Content/TrackShowcase/Difficulty
@onready var route_view: Control = $Content/TrackShowcase/RouteMap/Route
@onready var route_label: Label = $Content/TrackShowcase/RouteMap/Title
@onready var mode_hint: Label = $Content/RaceOptions/ModeHint
@onready var option_title: Label = $Content/RaceOptions/OptionTitle
@onready var lap_row: HBoxContainer = $Content/RaceOptions/Laps
@onready var duration_row: HBoxContainer = $Content/RaceOptions/Duration
@onready var summary_label: Label = $Content/RaceSummary/Summary
@onready var context_label: Label = $Content/RaceOptions/Context
@onready var loadout: Control = $Content/RaceOptions/GarageLoadout
@onready var confirm: Button = $Content/RaceSummary/Confirm
@onready var scrim: ColorRect = $DialogOverlay
@onready var popup: RFPopupDialog = $DialogOverlay/Center/Dialog
@onready var backdrop_origin_x := backdrop.position.x
@onready var mode_buttons: Dictionary = {
	"circuit": $Content/RaceOptions/Modes/Circuit,
	"sprint": $Content/RaceOptions/Modes/Sprint,
	"time_trial": $Content/RaceOptions/Modes/TimeTrial,
}
@onready var lap_buttons: Dictionary = {
	1: $Content/RaceOptions/Laps/Laps1, 2: $Content/RaceOptions/Laps/Laps2,
	3: $Content/RaceOptions/Laps/Laps3, 5: $Content/RaceOptions/Laps/Laps5,
}
@onready var duration_buttons: Dictionary = {
	0: $Content/RaceOptions/Duration/Seconds0, 180: $Content/RaceOptions/Duration/Seconds180,
	300: $Content/RaceOptions/Duration/Seconds300, 600: $Content/RaceOptions/Duration/Seconds600,
}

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
	if draft.is_empty():
		setup(UIState.solo_race(), RACE.SOLO, false)
	for card in $Content/TrackSelect/Cards.get_children():
		if card.track_id == TRACKS.CHAOS.id and context != RACE.MULTIPLAYER:
			card.hide()
			continue
		card.pressed.connect(_select_track.bind(card.track_id))
		track_cards[card.track_id] = card
	for mode: String in mode_buttons:
		var pick: Button = mode_buttons[mode]
		pick.pressed.connect(_select_mode.bind(mode))
	for laps: int in lap_buttons:
		var pick: Button = lap_buttons[laps]
		pick.pressed.connect(_set_laps.bind(laps))
	for limit: int in duration_buttons:
		var pick: Button = duration_buttons[limit]
		pick.pressed.connect(_set_limit.bind(limit))
		duration_buttons[limit].text = RACE.duration_label(limit).to_upper()
	_refresh_loadout()
	_refresh(true, false)
	content.modulate.a = 0.0
	create_tween().tween_property(content, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC)
	track_cards[draft.track_id].grab_focus.call_deferred()

func _refresh_loadout() -> void:
	var vehicle := VEHICLES.by_id(UIState.selected_vehicle_id)
	var paint := VEHICLES.paint_by_id(UIState.selected_color_id)
	loadout.get_node("VehicleName").text = vehicle.name
	loadout.get_node("PaintAndClass").text = tr("%s  /  CLASS %s") % [tr(paint.name), vehicle.get("class").substr(0, 1)]
	VEHICLE_PREVIEW.show_vehicle(loadout.get_node("VehicleArtwork"), UIState.selected_vehicle_id, UIState.selected_color_id)
	for stat: VBoxContainer in loadout.get_node("Stats").get_children():
		stat.get_node("Value").text = str(vehicle.stats[str(stat.name).to_upper()])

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
	if track.id == TRACKS.CHAOS.id:
		route_view.show_authored_track(track.id)
	else:
		route_view.set_route(track.get("sprint_route", track.route) if draft.mode_id == "sprint" else track.route, track.accent)
	var points: Array = route_view.route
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
	$Content/TrackSelect/TrackNavigation/Previous.disabled = read_only
	$Content/TrackSelect/TrackNavigation/Next.disabled = read_only
	for mode in mode_buttons:
		var available := RACE.supported(track, mode, context)
		var pick: Button = mode_buttons[mode]
		pick.disabled = read_only or not available
		pick.tooltip_text = "Single player only." if online and mode == "time_trial" else (
			"This track does not support this mode." if not available else "")
		_mark(pick, mode == draft.mode_id)
	$Content/RaceOptions/Modes.visible = not online
	lap_row.visible = not online and draft.mode_id == "circuit"
	duration_row.visible = not online and draft.mode_id == "time_trial"
	if online:
		$Content/RaceOptions/Title.text = "RACE RULES"
		option_title.hide()

		var time_text: String = "NO TIME LIMIT" if draft.track_id == "neon_district" else "60 SECONDS"
		if track.id == TRACKS.CHAOS.id:
			time_text = RACE.DIFFICULTY.by_id(draft.difficulty_id).limit_label
			track_difficulty.text = tr(RACE.DIFFICULTY.by_id(draft.difficulty_id).title)

		mode_hint.text = "DIFFICULTY: %s\nRACE MODE: CIRCUIT RACE\nLAPS: %d\nTIME LIMIT: %s" % [
			str(track.difficulty).to_upper(),
			draft.laps,
			time_text
		]
	else:
		$Content/RaceOptions/Title.text = "RACE MODE"
		option_title.show()
		option_title.text = "NUMBER OF LAPS" if lap_row.visible else ("TIME LIMIT" if duration_row.visible else "FORMAT / POINT TO POINT")
	confirm.text = "RETURN TO LOBBY" if read_only else "CONFIRM SETTINGS"
	confirm.disabled = not read_only and not RACE.is_valid(draft, context)
	summary_label.text = RACE.summary(draft)
	if animated and GameSettings.live.motion:
		if summary_tween:
			summary_tween.kill()
		summary_label.modulate.a = 0.55
		summary_tween = create_tween()
		summary_tween.tween_property(summary_label, "modulate:a", 1.0, 0.23)

func _previous_track() -> void:
	_cycle_track(-1)

func _next_track() -> void:
	_cycle_track(1)

func _cycle_track(step: int) -> void:
	var ids := track_cards.keys()
	_select_track(ids[posmod(ids.find(draft.track_id) + step, ids.size())])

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
		backdrop.position.x = backdrop_origin_x + sin(Time.get_ticks_msec() * 0.00042) * 8.0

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
