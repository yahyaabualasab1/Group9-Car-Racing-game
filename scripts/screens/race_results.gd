@tool
extends Control

signal results_presented(result: Dictionary)
signal race_again_requested
signal change_settings_requested
signal return_to_lobby_requested
signal return_to_main_menu_requested
signal rematch_start_requested
signal rematch_requested
signal rematch_cancelled
signal rematch_accepted
signal rematch_declined

const UI := preload("res://scripts/hud/hud_theme.gd")
const VEHICLES := preload("res://scripts/data/vehicle_catalog.gd")
const VEHICLE_ART := preload("res://scripts/components/lobby_player_card.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")
const RACE := preload("res://scripts/data/race_configuration.gd")
const REMATCH := preload("res://scripts/race/mock_rematch.gd")

@export_enum("Solo", "Victory", "Defeat", "DNF", "Disconnection", "Rematch waiting")
var editor_result := 0:
	set(value):
		editor_result = value
		if Engine.is_editor_hint() and is_node_ready():
			_preview_result()

@export_enum("Legacy", "Easy", "Medium", "Hard", "Extreme") var editor_difficulty := 0:
	set(value):
		editor_difficulty = value
		if Engine.is_editor_hint() and is_node_ready():
			_preview_result()

var result: Dictionary
var room_mode: bool
var rematch := REMATCH.new()
var request_version := 0

@onready var rematch_action: Button = $Actions/Room/Rematch
@onready var launch_action: Button = $Actions/Room/Launch
@onready var decline_action: Button = $Actions/Room/Decline
@onready var rematch_label: Label = $Actions/Room/RematchStatus
@onready var modal: ColorRect = $Confirmation
@onready var actions: Control = $Actions
@onready var heading: Label = $Heading

func setup(payload: Dictionary) -> void:
	result = payload.duplicate(true)
	room_mode = result.get("entry_context") == RACE.MULTIPLAYER

func _ready() -> void:
	if Engine.is_editor_hint():
		_preview_result()
		return
	if result.is_empty():
		return
	var track := TRACKS.by_id(result.track_id)
	var local := _player(result.local_id)
	var winner := _player(result.get("winner_id", ""))
	var won: bool = not winner.is_empty() and winner.player_id == result.local_id
	$Backdrop.texture = load(track.art)
	heading.text = _headline(won, not winner.is_empty())
	heading.add_theme_font_size_override("font_size", 73 if GameSettings.saved.language == "ar" else 88)
	heading.add_theme_color_override("font_color", Color("#00FF88") if won else
		(Color("#FF4444") if not winner.is_empty() else UI.DESIGN.TEXT))
	$TrackAndMode.text = "%s   /   %s" % [track.name, tr(RACE.MODES[result.mode_id].to_upper())]
	_present_difficulty(RACE.DIFFICULTY.by_id(str(result.get("difficulty_id", ""))))
	var has_winner := not winner.is_empty()
	_present_vehicle(winner if not winner.is_empty() else local, has_winner)
	$Leaderboard.visible = room_mode
	$SoloTelemetry.visible = not room_mode
	$RoomTelemetry.visible = room_mode
	var stats: Control = $RoomTelemetry if room_mode else $SoloTelemetry
	_present_statistics(stats, _statistics(local))
	if room_mode:
		_present_leaderboard()
	_bind_actions()
	# Role 4: AI commentator summary and race engineer tips for this race.
	add_child(preload("res://scripts/ai/race_ai_debrief.gd").new(str(result.get("session_id", ""))))
	if GameSettings.live.motion:
		stats.modulate.a = 0.0
		create_tween().tween_property(stats, "modulate:a", 1.0, 0.35).set_delay(0.20)
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.32)
		var title_y := heading.position.y
		heading.position.y += 13
		create_tween().tween_property(heading, "position:y", title_y, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	results_presented.emit(result.duplicate(true))

func _preview_result() -> void:
	const TITLES := ["RACE COMPLETE", "VICTORY", "DEFEAT", "RACE INCOMPLETE",
		"OPPONENT DISCONNECTED", "RACE COMPLETE"]
	var online := editor_result in [1, 2, 4, 5]
	heading.text = TITLES[editor_result]
	heading.add_theme_color_override("font_color", UI.DESIGN.PRIMARY if editor_result == 1 else
		(Color("#ff8ba7") if editor_result == 2 else UI.DESIGN.TEXT))
	$Leaderboard.visible = online
	$Actions/Room.visible = online
	$Actions/Solo.visible = not online
	$RoomTelemetry.visible = online
	$SoloTelemetry.visible = not online
	$SoloTelemetry/Metrics/Metric5/Value.text = "DNF" if editor_result == 3 else "FINISHED"
	$Leaderboard/SecondPlace/Status.text = "DISCONNECTED · DNF" if editor_result == 4 else "FINISHED"
	rematch_label.text = "WAITING FOR OPPONENT" if editor_result == 5 else "REQUEST A REMATCH"
	if editor_difficulty > 0 and not online:
		var level: Dictionary = RACE.DIFFICULTY.LEVELS[editor_difficulty - 1]
		_present_difficulty(level)
		$Backdrop.texture = load(TRACKS.by_id(level.track_id).art)
		$SoloTelemetry/Metrics/Metric2/Value.text = "0 / %d" % level.laps
	else:
		$DifficultyPolicy.hide()
		$TrackAndMode.text = "NEON DISTRICT   /   CIRCUIT RACE"
		$Backdrop.texture = load(TRACKS.by_id("neon_district").art)
		$Actions/Solo/ChangeRaceSettings.text = "CHANGE RACE SETTINGS"

func _present_difficulty(level: Dictionary) -> void:
	$DifficultyPolicy.visible = not level.is_empty()
	if level.is_empty():
		return
	var track := TRACKS.by_id(level.track_id)
	$TrackAndMode.text = "%s   /   %s" % [track.name, tr(level.title)]
	$DifficultyPolicy.text = "%s   ·   %s" % [tr(level.lap_label), tr(level.limit_label)]
	$Actions/Solo/ChangeRaceSettings.text = "CHANGE DIFFICULTY"
	$SoloTelemetry/Title.text = "RACE STATISTICS"

func _present_vehicle(racer: Dictionary, winner: bool) -> void:
	$VehicleShowcase.visible = not racer.is_empty()
	if racer.is_empty():
		return
	var vehicle := VEHICLES.by_id(racer.vehicle_id)
	var paint := VEHICLES.paint_by_id(racer.paint_id)
	$VehicleShowcase/Driver.text = tr("WINNER  /  " if winner else "LOADOUT  /  ") + racer.username
	$VehicleShowcase/Driver.add_theme_color_override("font_color", UI.DESIGN.PRIMARY if winner else UI.DESIGN.CYAN)
	$VehicleShowcase/Vehicle.text = "%s   /   %s" % [vehicle.name, tr(paint.name)]
	var art: TextureRect = $VehicleShowcase/Artwork
	VEHICLE_ART.show_vehicle(art, racer.vehicle_id, racer.paint_id)
	if GameSettings.live.motion:
		art.modulate.a = 0.0
		create_tween().tween_property(art, "modulate:a", 1.0, 0.52)

func _present_statistics(panel: Control, items: Array) -> void:
	var cells := panel.get_node("Metrics").get_children()
	for index in range(cells.size()):
		var cell: Control = cells[index]
		cell.visible = index < items.size()
		if cell.visible:
			cell.get_node("Caption").text = items[index][0]
			cell.get_node("Value").text = items[index][1]
			if result.get("difficulty_id") == "extreme" and items[index][0] == "LAPS COMPLETED":
				cell.get_node("Value").text_direction = Control.TEXT_DIRECTION_LTR

func _present_leaderboard() -> void:
	var rankings: Array = result.get("rankings", [])
	var rows := $Leaderboard.get_children()
	for index in range(rows.size()):
		var row: Control = rows[index]
		row.visible = index < rankings.size()
		if not row.visible:
			continue
		row.present(rankings[index], result.local_id, result.get("winner_id", ""))
		if GameSettings.live.motion:
			row.modulate.a = 0.0
			create_tween().tween_property(row, "modulate:a", 1.0, 0.33).set_delay(0.12 * (index + 1))

func _headline(won: bool, has_winner: bool) -> String:
	match result.get("status", "incomplete"):
		"blast_hit": return "GAME OVER"
		"time_expired": return "TIME EXPIRED"
		"disconnected": return "OPPONENT DISCONNECTED"
		"host_disconnected": return "HOST DISCONNECTED"
		"left": return "RACE LEFT"
		"cancelled": return "RACE CANCELED"
		"incomplete": return "RACE INCOMPLETE"
		"draw": return "DRAW"

	if has_winner:
		return "YOU WIN" if won else "YOU LOSE"

	return "RACE COMPLETE"

func _statistics(local: Dictionary) -> Array:
	var items := []
	var finished: Variant = local.get("finish_time_seconds")

	if finished != null:
		items.append(["ELAPSED TIME" if result.mode_id == "time_trial" else "FINAL TIME", UI.timecode(finished)])
	elif result.has("elapsed"):
		items.append(["ELAPSED TIME", UI.timecode(result.elapsed)])

	if result.mode_id == "circuit" and result.get("completed_laps") != null and result.get("total_laps") != null:
		items.append(["LAPS COMPLETED", "%d / %d" % [result.completed_laps, result.total_laps]])

	if result.mode_id == "sprint" and result.get("progress") != null:
		items.append(["FINAL PROGRESS", "%d%%" % roundi(result.progress * 100)])

	if result.mode_id == "time_trial" and result.get("remaining") != null and result.remaining >= 0:
		items.append(["TIME REMAINING", UI.timecode(result.remaining)])

	if local.get("best_lap_seconds") != null:
		var lap_number = local.get("best_lap_number")
		var caption := "BEST LAP"

		if lap_number != null:
			caption = "BEST LAP · LAP %d" % int(lap_number)
			if result.get("difficulty_id") == "extreme":
				caption = "%s · %s %d" % [tr("BEST LAP"), tr("LAP"), int(lap_number)]

		items.append([caption, UI.timecode(local.best_lap_seconds)])

	if result.get("peak_speed") != null:
		items.append(["TOP SPEED · YOU", tr("%d KM/H") % roundi(result.peak_speed)])

	var run_status: String = str(result.get("status", "incomplete"))

	if run_status == "finished":
		run_status = str(local.get("finish_status", "dnf"))

	items.append(["RUN STATUS", tr(run_status.replace("_", " ").to_upper())])

	return items

func _player(id: String) -> Dictionary:
	for racer in result.get("rankings", []):
		if racer.player_id == id:
			return racer
	return {}

func _bind_actions() -> void:
	$Actions/Solo.visible = not room_mode
	$Actions/Room.visible = room_mode
	if not room_mode:
		return
	rematch.rematch_requested.connect(rematch_requested.emit)
	rematch.rematch_cancelled.connect(rematch_cancelled.emit)
	rematch.rematch_accepted.connect(rematch_accepted.emit)
	rematch.rematch_declined.connect(rematch_declined.emit)
	rematch.updated.connect(_render_rematch)
	if result.get("status") in ["disconnected", "host_disconnected"]:
		rematch.mark_unavailable()
	_render_rematch()
	if "--developer-mode" in OS.get_cmdline_user_args():
		$Actions/Room/DevAccept.show()
		$Actions/Room/DevDecline.show()
		$Actions/Room/DevAccept.pressed.connect(rematch.respond.bind(true))
		$Actions/Room/DevDecline.pressed.connect(rematch.respond.bind(false))

func _return_to_menu() -> void:
	if room_mode:
		modal.ask("LEAVE ROOM?", "Return to the main menu and leave this room.",
			"LEAVE ROOM", return_to_main_menu_requested.emit, actions)
	else:
		return_to_main_menu_requested.emit()

func _return_to_lobby() -> void:
	return_to_lobby_requested.emit()

func _race_again() -> void:
	race_again_requested.emit()

func _change_settings() -> void:
	change_settings_requested.emit()

func _start_rematch() -> void:
	rematch_start_requested.emit()

func _decline_rematch() -> void:
	rematch.decline_incoming()

func _toggle_rematch() -> void:
	rematch.toggle_local()
	request_version += 1
	var request := request_version
	if rematch.local and not rematch.opponent and not "--developer-mode" in OS.get_cmdline_user_args():
		await get_tree().create_timer(3.5).timeout
		if request == request_version and rematch.local and not rematch.opponent:
			rematch.respond(true)

func _render_rematch() -> void:
	var headline := "REQUEST A REMATCH"
	if not rematch.available:
		headline = "OPPONENT UNAVAILABLE"
	elif rematch.can_start():
		headline = "BOTH PLAYERS ACCEPTED"
	elif rematch.local:
		headline = "WAITING FOR OPPONENT"
	elif rematch.opponent:
		headline = "OPPONENT REQUESTED REMATCH"
	elif rematch.declined:
		headline = "REMATCH DECLINED"
	rematch_label.text = tr("%s   /   YOU: %s   /   OPPONENT: %s") % [tr(headline),
		tr("ACCEPTED" if rematch.local else "IDLE"), tr("ACCEPTED" if rematch.opponent else ("IDLE" if rematch.available else "OFFLINE"))]
	rematch_action.disabled = not rematch.available
	rematch_action.text = "CANCEL REQUEST" if rematch.local else ("ACCEPT REMATCH" if rematch.opponent else "REQUEST REMATCH")
	launch_action.visible = rematch.can_start()
	decline_action.visible = rematch.available and rematch.opponent and not rematch.local
