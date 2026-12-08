extends CanvasLayer
## Render-only subscriber. Accepts telemetry, map geometry and projected positions.

signal pause_requested(open: bool)
signal return_requested
signal race_resumed
signal restart_requested
signal settings_requested
signal leave_race_requested
signal return_to_main_menu_requested

const UI := preload("res://scripts/hud/hud_theme.gd")
const MODEL := preload("res://scripts/race/race_hud_state.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")
const RACE := preload("res://scripts/data/race_configuration.gd")
const PRIMARY := preload("res://scripts/components/primary_button.gd")
const SECONDARY := preload("res://scripts/components/secondary_button.gd")
const DESIGN := UI.DESIGN

const SPEED := preload("res://scenes/ui/hud/speedometer.tscn")
const NITRO := preload("res://scenes/ui/hud/nitro_bar.tscn")
const CLOCK := preload("res://scenes/ui/hud/race_timer.tscn")
const POSITION := preload("res://scenes/ui/hud/race_position_indicator.tscn")
const LAP := preload("res://scenes/ui/hud/lap_counter.tscn")
const PROGRESS := preload("res://scenes/ui/hud/race_progress_indicator.tscn")
const MAP := preload("res://scenes/ui/hud/mini_map.tscn")
const COUNTDOWN := preload("res://scenes/ui/hud/race_countdown.tscn")
const NOTICE := preload("res://scenes/ui/hud/race_notification.tscn")
const LOCAL_NAME := preload("res://scenes/ui/hud/player_name_indicator.tscn")
const OPPONENT := preload("res://scenes/ui/hud/opponent_indicator.tscn")
const PAUSE := preload("res://scenes/ui/hud/pause_button.tscn")

var surface: Control
var world_labels: Control
var speedometer: Control
var nitro_bar: Control
var timer: Panel
var race_position: Panel
var lap_counter: Panel
var race_progress: Panel
var minimap: Control
var counter: Panel
var notification: Panel
var pause: Button
var track_label: Label
var context_label: Label
var scrim: ColorRect
var overlay_title: Label
var overlay_detail: Label
var resume_action: Button
var return_action: Button
var markers: Dictionary = {}
var current: MODEL
var pause_open := false
var finished := false
var show_preview_label := false
var overlay_tween: Tween
var pause_panel: Panel
var pause_summary: Label
var pause_vehicle: Label
var restart_action: Button
var settings_action: Button
var leave_action: Button
var modal: ColorRect

func _ready() -> void:
	surface = Control.new()
	surface.theme = preload("res://themes/race_fusion_theme.tres")
	surface.layout_direction = Control.LAYOUT_DIRECTION_LTR
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_labels = Control.new()
	world_labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(world_labels)
	world_labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_readouts()
	_build_minimap()
	_build_speed()
	_build_announcements()
	_build_overlay()
	surface.modulate.a = 0.0
	create_tween().tween_property(surface, "modulate:a", 1.0, 0.42)

func _build_readouts() -> void:
	race_position = POSITION.instantiate()
	_pin(surface, race_position, Vector2.ZERO, Rect2(42, 32, 182, 86))
	timer = CLOCK.instantiate()
	_pin(surface, timer, Vector2(0.5, 0.0), Rect2(-137, 29, 274, 88))
	lap_counter = LAP.instantiate()
	_pin(surface, lap_counter, Vector2(1.0, 0.0), Rect2(-321, 32, 161, 86))
	race_progress = PROGRESS.instantiate()
	_pin(surface, race_progress, Vector2(1.0, 0.0), Rect2(-321, 32, 161, 86))
	pause = PAUSE.instantiate()
	pause.ready.connect(func(): pause.custom_minimum_size = Vector2.ZERO, CONNECT_ONE_SHOT)
	_pin(surface, pause, Vector2(1.0, 0.0), Rect2(-149, 32, 107, 50))
	pause.pressed.connect(toggle_pause)
	context_label = UI.label("", 17, DESIGN.PRIMARY)
	context_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pin(surface, context_label, Vector2(1.0, 0.0), Rect2(-630, 120, 588, 30))

func _build_minimap() -> void:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.surface())
	_pin(surface, panel, Vector2(0.0, 1.0), Rect2(42, -237, 272, 201))
	var caption := UI.label("TRACK MAP", 16, DESIGN.CYAN)
	UI.place(panel, caption, Rect2(12, 7, 243, 25))
	minimap = MAP.instantiate()
	UI.place(panel, minimap, Rect2(11, 38, 250, 119))
	track_label = UI.label("", 20)
	UI.place(panel, track_label, Rect2(12, 162, 247, 29))

func _build_speed() -> void:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UI.surface())
	_pin(surface, panel, Vector2.ONE, Rect2(-348, -246, 306, 210))
	speedometer = SPEED.instantiate()
	UI.place(panel, speedometer, Rect2(9, 9, 288, 155))
	nitro_bar = NITRO.instantiate()
	UI.place(panel, nitro_bar, Rect2(16, 163, 274, 42))

func _build_announcements() -> void:
	counter = COUNTDOWN.instantiate()
	_pin(surface, counter, Vector2(0.5, 0.5), Rect2(-116, -105, 232, 177))
	notification = NOTICE.instantiate()
	_pin(surface, notification, Vector2(0.5, 0), Rect2(-234, 143, 468, 83))

func _build_overlay() -> void:
	scrim = ColorRect.new()
	scrim.color = Color("#070a18b3")
	surface.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UI.surface(Color("#0d1729f7"), DESIGN.CYAN))
	pause_panel = panel
	_pin(scrim, panel, Vector2(0.5, 0.5), Rect2(-540, -315, 1080, 630))
	UI.place(panel, UI.label("RACE FUSION   ///", 27, DESIGN.CYAN), Rect2(42, 42, 500, 45))
	overlay_title = UI.label("", 88, DESIGN.PRIMARY)
	UI.place(panel, overlay_title, Rect2(35, 100, 570, 105))
	pause_summary = UI.label("", 31)
	UI.place(panel, pause_summary, Rect2(42, 237, 557, 155))
	pause_vehicle = UI.label("", 22, DESIGN.CYAN)
	UI.place(panel, pause_vehicle, Rect2(42, 395, 557, 40))
	overlay_detail = UI.label("", 23)
	overlay_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.place(panel, overlay_detail, Rect2(42, 488, 525, 92))
	resume_action = _button("RESUME RACE", true)
	UI.place(panel, resume_action, Rect2(631, 118, 402, 66))
	resume_action.pressed.connect(toggle_pause)
	restart_action = _button("RESTART RACE", false)
	UI.place(panel, restart_action, Rect2(631, 200, 402, 64))
	restart_action.pressed.connect(func():
		if not current.is_multiplayer():
			modal.ask("RESTART RACE?", "Start again with the same configuration. Current progress will be lost.", "RESTART", restart_requested.emit, pause_panel))
	settings_action = _button("SETTINGS", false)
	UI.place(panel, settings_action, Rect2(631, 280, 402, 64))
	settings_action.pressed.connect(settings_requested.emit)
	leave_action = _button("LEAVE RACE", false)
	UI.place(panel, leave_action, Rect2(631, 360, 402, 64))
	leave_action.pressed.connect(func(): modal.ask("LEAVE RACE?", "Return to the existing room." if current.is_multiplayer() else "Return to Race Configuration. This run will end.", "LEAVE RACE", leave_race_requested.emit, pause_panel))
	return_action = _button("RETURN TO MAIN MENU", false)
	UI.place(panel, return_action, Rect2(631, 440, 402, 64))
	return_action.pressed.connect(func():
		if finished:
			return_requested.emit()
		else:
			modal.ask("RETURN TO MAIN MENU?", "This closes the preview and leaves the mock room." if current.is_multiplayer() else "This ends the current run and returns to the menu.", "RETURN", return_to_main_menu_requested.emit, pause_panel))
	modal = preload("res://scripts/components/race_modal.gd").new()
	scrim.add_child(modal)
	scrim.hide()

func setup(state: MODEL, map_layout: PackedVector2Array, show_demo_label := false) -> void:
	show_preview_label = show_demo_label
	var track := TRACKS.by_id(state.configuration.track_id)
	track_label.text = track.name
	context_label.text = ("SIMULATED 1V1" if state.is_multiplayer() else "RACE UI PREVIEW") if show_preview_label else ""
	minimap.set_layout(map_layout)
	for node in markers.values():
		node.queue_free()
	markers.clear()
	for racer in state.players:
		var local: bool = racer.id == state.local_id
		var marker: Control = LOCAL_NAME.instantiate() if local else OPPONENT.instantiate()
		world_labels.add_child(marker)
		marker.setup(racer, local)
		markers[racer.id] = marker
		marker.hide()
	apply_state(state)

func set_map_layout(points: PackedVector2Array) -> void:
	minimap.set_layout(points)

func apply_state(state: MODEL) -> void:
	current = state
	var mode: String = state.configuration.mode_id
	speedometer.set_speed(state.speed, state.max_speed)
	nitro_bar.set_nitro(state.nitro, state.nitro_active)
	if state.countdown < 0 and counter.visible:
		counter.dismiss()
	race_position.visible = state.total_racers > 1
	var mode_name: String = RACE.MODES[mode]
	var value := "%s / %d" % [UI.ordinal(state.position), state.total_racers]
	if race_position.visible:
		race_position.present("POSITION", value, true)
	else:
		race_position.show()
		race_position.present("SOLO PREVIEW" if show_preview_label else "RACE MODE", mode_name.to_upper())
		race_position.size.x = 235
	lap_counter.visible = mode == "circuit"
	race_progress.visible = mode != "circuit"
	if lap_counter.visible:
		lap_counter.present("LAP", "%d / %d" % [state.lap, state.total_laps], true)
	else:
		race_progress.present("POINT TO POINT" if mode == "sprint" else "TIME TRIAL", "%d%%" % roundi(state.progress * 100))
	var title := "TIME REMAINING" if state.remaining >= 0.0 else "ELAPSED TIME"
	match state.status:
		MODEL.Status.COUNTDOWN: title = "COUNTDOWN"
		MODEL.Status.PAUSED: title = "PAUSED"
		MODEL.Status.FINISHED: title = "FINAL TIME"
	var seconds := state.remaining if state.remaining >= 0.0 and state.status != MODEL.Status.FINISHED else state.elapsed
	timer.present(title, UI.timecode(seconds))
	minimap.set_markers(state.map_positions, state.local_id)
	if pause_open:
		_update_pause_summary()

func _update_pause_summary() -> void:
	var track := TRACKS.by_id(current.configuration.track_id)
	var mode: String = RACE.MODES[current.configuration.mode_id]
	var phase := "LAP %d / %d" % [current.lap, current.total_laps] if current.total_laps > 0 else "%d%% PROGRESS" % roundi(current.progress * 100)
	pause_summary.text = "%s\n%s\n%s   /   %s" % [track.name, tr(mode.to_upper()), tr(phase), UI.timecode(current.elapsed)]
	var driver := current.player(current.local_id)
	var catalog := preload("res://scripts/data/vehicle_catalog.gd")
	pause_vehicle.text = "%s   /   %s" % [catalog.by_id(driver.vehicle_id).name, tr(catalog.paint_by_id(driver.paint_id).name)]

## Positions are in the HUD viewport coordinate space, after the game camera transforms them.
func apply_player_positions(projected: Dictionary) -> void:
	for id in markers:
		var marker: Control = markers[id]
		marker.visible = projected.has(id)
		if marker.visible:
			var point: Vector2 = projected[id]
			var x := clampf(point.x - marker.size.x * 0.5, 0.0, surface.size.x - marker.size.x)
			var y := point.y - 63.0
			if id != current.local_id and projected.has(current.local_id):
				var local: Vector2 = projected[current.local_id]
				if absf(point.x - local.x) < 145.0 and absf(point.y - local.y) < 42.0:
					y = minf(y, local.y - 105.0)
			marker.position = Vector2(x, maxf(y, 120.0))

func countdown_updated(value: int) -> void:
	GameAudio.cue("countdown" if value > 0 else "success")
	var headline := "GO!" if value == 0 else str(value)
	counter.announce(headline, "RACE START" if value == 0 else "GET READY", 0.98,
		DESIGN.CYAN if value == 0 else DESIGN.PRIMARY)

func notify(message: String, detail: String) -> void:
	if message != "FINISH":
		GameAudio.cue("notification")
	notification.announce(message, detail, 2.15)

func show_finish(result: Dictionary) -> void:
	finished = true
	pause_open = false
	pause.disabled = true
	var copy := "RESULTS RECORDED"
	for row in result.rankings:
		if row.player_id == current.local_id:
			if row.finish_time_seconds == null:
				copy = "DID NOT FINISH" + ("   ·   DISCONNECTED" if row.disconnected else "")
				break
			copy = "FINAL TIME   " + UI.timecode(row.finish_time_seconds)
			if current.is_multiplayer() and row.rank != null:
				copy += "     ·     " + UI.ordinal(row.rank)
			break
	_present_overlay("FINISH", copy, false)

func toggle_pause() -> void:
	if finished or current == null:
		return
	pause_open = not pause_open
	if pause_open:
		var copy := "RACE CONTINUES IN MULTIPLAYER\nRestart is handled through Rematch." if current.is_multiplayer() else "The race preview is paused."
		_update_pause_summary()
		_present_overlay("RACE MENU" if current.is_multiplayer() else "PAUSED", copy, true)
	else:
		if overlay_tween:
			overlay_tween.kill()
		overlay_tween = create_tween()
		overlay_tween.tween_property(scrim, "modulate:a", 0.0, 0.15)
		overlay_tween.tween_callback(scrim.hide)
		pause.grab_focus()
		race_resumed.emit()
	pause_requested.emit(pause_open)

func _present_overlay(title: String, copy: String, can_resume: bool) -> void:
	overlay_title.text = title
	overlay_detail.text = copy
	resume_action.visible = can_resume
	restart_action.visible = can_resume
	restart_action.disabled = current.is_multiplayer()
	settings_action.visible = can_resume
	leave_action.visible = can_resume
	return_action.text = "RETURN TO MAIN MENU"
	if can_resume:
		resume_action.grab_focus.call_deferred()
	else:
		return_action.grab_focus.call_deferred()
	scrim.show()
	if overlay_tween:
		overlay_tween.kill()
	if not GameSettings.live.motion:
		scrim.modulate.a = 1.0
		return
	scrim.modulate.a = 0.0
	overlay_tween = create_tween()
	overlay_tween.tween_property(scrim, "modulate:a", 1.0, 0.20)

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("race_pause") and current != null and not modal.visible:
		if finished:
			return_requested.emit()
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()

func _pin(parent: Control, node: Control, anchor: Vector2, rect: Rect2) -> void:
	parent.add_child(node)
	node.anchor_left = anchor.x
	node.anchor_right = anchor.x
	node.anchor_top = anchor.y
	node.anchor_bottom = anchor.y
	node.offset_left = rect.position.x
	node.offset_top = rect.position.y
	node.offset_right = rect.end.x
	node.offset_bottom = rect.end.y

func _button(text: String, primary: bool) -> Button:
	var button: Button = PRIMARY.new() if primary else SECONDARY.new()
	button.text = text
	button.ready.connect(func(): button.custom_minimum_size = Vector2.ZERO, CONNECT_ONE_SHOT)
	return button

