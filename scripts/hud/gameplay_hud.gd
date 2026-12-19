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
const DESIGN := UI.DESIGN

const LOCAL_NAME := preload("res://scenes/ui/hud/player_name_indicator.tscn")
const OPPONENT := preload("res://scenes/ui/hud/opponent_indicator.tscn")

var markers: Dictionary = {}
var current: MODEL
var pause_open := false
var finished := false
var show_preview_label := false
var overlay_tween: Tween

@onready var surface: Control = $Surface
@onready var world_labels: Control = $Surface/DriverMarkers
@onready var speedometer: Control = $Surface/SpeedAndNitro/Speedometer
@onready var nitro_bar: Control = $Surface/SpeedAndNitro/NitroBar
@onready var timer: Panel = $Surface/RaceTimer
@onready var race_position: Panel = $Surface/RacePosition
@onready var lap_counter: Panel = $Surface/LapCounter
@onready var race_progress: Panel = $Surface/RaceProgress
@onready var minimap: Control = $Surface/TrackMap/Minimap
@onready var counter: Panel = $Surface/Countdown
@onready var notification: Panel = $Surface/Notifications
@onready var pause: Button = $Surface/Pause
@onready var track_label: Label = $Surface/TrackMap/TrackName
@onready var context_label: Label = $Surface/Context
@onready var scrim: ColorRect = $Surface/PauseOverlay
@onready var overlay_title: Label = $Surface/PauseOverlay/PausePanel/Title
@onready var overlay_detail: Label = $Surface/PauseOverlay/PausePanel/Detail
@onready var resume_action: Button = $Surface/PauseOverlay/PausePanel/Resume
@onready var return_action: Button = $Surface/PauseOverlay/PausePanel/Return
@onready var pause_panel: Panel = $Surface/PauseOverlay/PausePanel
@onready var pause_summary: Label = $Surface/PauseOverlay/PausePanel/Summary
@onready var pause_vehicle: Label = $Surface/PauseOverlay/PausePanel/Vehicle
@onready var restart_action: Button = $Surface/PauseOverlay/PausePanel/Restart
@onready var settings_action: Button = $Surface/PauseOverlay/PausePanel/Settings
@onready var leave_action: Button = $Surface/PauseOverlay/PausePanel/Leave
@onready var modal: ColorRect = $Surface/PauseOverlay/Confirmation

func _ready() -> void:
	surface.modulate.a = 0.0
	create_tween().tween_property(surface, "modulate:a", 1.0, 0.42)

func _request_restart() -> void:
	if not current.is_multiplayer():
		modal.ask("RESTART RACE?", "Start again with the same configuration. Current progress will be lost.",
			"RESTART", restart_requested.emit, pause_panel)

func _request_settings() -> void:
	settings_requested.emit()

func _request_leave() -> void:
	modal.ask("LEAVE RACE?", "Return to the existing room." if current.is_multiplayer() else
		"Return to Race Configuration. This run will end.", "LEAVE RACE", leave_race_requested.emit, pause_panel)

func _request_return() -> void:
	if finished:
		return_requested.emit()
	else:
		modal.ask("RETURN TO MAIN MENU?", "This closes the race and leaves the room." if current.is_multiplayer() else
			"This ends the current run and returns to the menu.", "RETURN", return_to_main_menu_requested.emit, pause_panel)

func setup(state: MODEL, map_layout: PackedVector2Array, show_demo_label := false) -> void:
	show_preview_label = show_demo_label
	var track := TRACKS.by_id(state.configuration.track_id)
	track_label.text = track.name
	context_label.text = ("SIMULATED 1V1" if state.is_multiplayer() else "RACE UI PREVIEW") if show_preview_label else ""
	var level := RACE.DIFFICULTY.by_id(str(state.configuration.get("difficulty_id", "")))
	if level.get("id") == "extreme":
		context_label.text = ("SIMULATED 1V1" if show_preview_label else "LAN 1V1") if state.is_multiplayer() else "PLAYER VS COMPUTER"
		# Leave both the upper bends and the speed readout clear.
		notification.custom_minimum_size.y = 72
		notification.size.y = 72
		notification.position.y = 922
		notification.title.add_theme_font_size_override("font_size", 26)
		speedometer.speed_value.add_theme_font_size_override("font_size", 50)
		speedometer.speed_value.position.y = 24
		speedometer.speed_unit.position.y = 99
		nitro_bar.percentage.position.y = -13
		nitro_bar.status.position.y = -8
		$Surface/TimePolicy.position.y = -5
	$Surface/TimePolicy.visible = not level.is_empty()
	if not level.is_empty():
		$Surface/TimePolicy.text = level.limit_label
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
	var value := UI.ordinal(state.position)
	if state.configuration.get("difficulty_id") == "extreme" and TranslationServer.get_locale() == "ar":
		value = str(state.position)
	if race_position.visible:
		race_position.present("POSITION", value, true)
	else:
		race_position.show()
		var level := RACE.DIFFICULTY.by_id(str(state.configuration.get("difficulty_id", "")))
		race_position.present("SOLO PREVIEW" if show_preview_label else "RACE MODE",
			mode_name.to_upper() if level.is_empty() else level.title)
		race_position.size.x = 235 if level.is_empty() else 390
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
	var level := RACE.DIFFICULTY.by_id(str(current.configuration.get("difficulty_id", "")))
	if not level.is_empty():
		pause_summary.text = "%s\n%s\n%s · %s\n%s" % [track.name, tr(level.title), tr(level.lap_label), tr(level.limit_label), UI.timecode(current.elapsed)]
		pause_summary.add_theme_font_size_override("font_size", 23)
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
		if not current.is_multiplayer() and current.configuration.get("difficulty_id") == "extreme":
			copy = tr("PLAYER VS COMPUTER")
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
