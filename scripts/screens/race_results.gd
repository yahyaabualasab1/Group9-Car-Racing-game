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
const WIDGETS := preload("res://scripts/components/race_result_widgets.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")
const RACE := preload("res://scripts/data/race_configuration.gd")
const REMATCH := preload("res://scripts/race/mock_rematch.gd")

var result: Dictionary
var room_mode: bool
var rematch := REMATCH.new()
var rematch_action: Button
var launch_action: Button
var decline_action: Button
var rematch_label: Label
var modal: ColorRect
var actions: Control
var heading: Label
var request_version := 0

func setup(payload: Dictionary) -> void:
	result = payload.duplicate(true)
	room_mode = result.get("entry_context") == RACE.MULTIPLAYER

func _ready() -> void:
	layout_direction = LAYOUT_DIRECTION_LTR
	if result.is_empty():
		return
	var track := TRACKS.by_id(result.track_id)
	var backdrop := TextureRect.new()
	backdrop.texture = load(track.art)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var tint := ColorRect.new()
	tint.color = Color("#090c19ca")
	add_child(tint)
	tint.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var local := _player(result.local_id)
	var winner := _player(result.get("winner_id", ""))
	var won: bool = not winner.is_empty() and winner.player_id == result.local_id
	UI.place(self, UI.label("RACE FUSION   ///   RESULTS", 24, UI.DESIGN.CYAN), Rect2(78, 34, 820, 36))
	heading = UI.label(_headline(won, not winner.is_empty()), 73 if GameSettings.saved.language == "ar" else 88, UI.DESIGN.PRIMARY if won else (Color("#ff8ba7") if room_mode and not winner.is_empty() else UI.DESIGN.TEXT))
	UI.place(self, heading, Rect2(71, 61, 1670, 115))
	UI.place(self, UI.label("%s   /   %s" % [track.name, tr(RACE.MODES[result.mode_id].to_upper())], 26, UI.DESIGN.CYAN), Rect2(78, 185, 1350, 38))
	var hero := WIDGETS.panel()
	UI.place(self, hero, Rect2(76, 250, 1040, 563))
	if not winner.is_empty() or not local.is_empty():
		WIDGETS.showcase(hero, winner if not winner.is_empty() else local, room_mode and not winner.is_empty())
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	UI.place(self, stack, Rect2(1140, 250, 704, 312))
	if room_mode:
		for row in result.get("rankings", []):
			var host := Control.new()
			host.custom_minimum_size = Vector2(700, 144)
			stack.add_child(host)
			WIDGETS.row(host, row, 0, result.local_id, result.get("winner_id", ""))
			if GameSettings.live.motion:
				host.modulate.a = 0
				create_tween().tween_property(host, "modulate:a", 1.0, 0.33).set_delay(0.12 * stack.get_child_count())
	var stats := WIDGETS.panel()
	UI.place(self, stats, Rect2(1140, 568 if room_mode else 250, 704, 245 if room_mode else 563))
	WIDGETS.stats(stats, _statistics(local))
	_build_actions()
	if GameSettings.live.motion:
		stats.modulate.a = 0
		create_tween().tween_property(stats, "modulate:a", 1.0, 0.35).set_delay(0.20)
		modulate.a = 0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.32)
		heading.position.y += 13
		create_tween().tween_property(heading, "position:y", 61.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	results_presented.emit(result.duplicate(true))

func _headline(won: bool, has_winner: bool) -> String:
	match result.get("status", "incomplete"):
		"time_expired": return "TIME EXPIRED"
		"disconnected": return "OPPONENT DISCONNECTED"
		"host_disconnected": return "HOST DISCONNECTED"
		"left": return "RACE LEFT"
		"cancelled": return "RACE CANCELED"
		"incomplete": return "RACE INCOMPLETE"
		"draw": return "DRAW"
	if room_mode:
		return ("VICTORY" if won else "DEFEAT") if has_winner else "RESULT UNAVAILABLE"
	return "TIME TRIAL COMPLETE" if result.mode_id == "time_trial" else "RACE COMPLETE"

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
		items.append(["BEST LAP", UI.timecode(local.best_lap_seconds)])
	if result.get("peak_speed") != null:
		items.append(["TOP SPEED · YOU", tr("%d KM/H") % roundi(result.peak_speed)])
	items.append(["RUN STATUS", tr(str(result.get("status", "incomplete")).replace("_", " ").to_upper())])
	return items

func _player(id: String) -> Dictionary:
	for racer in result.get("rankings", []):
		if racer.player_id == id:
			return racer
	return {}

func _build_actions() -> void:
	actions = Control.new()
	UI.place(self, actions, Rect2(76, 837, 1768, 195))
	_button("RETURN TO MAIN MENU", Rect2(1352, 107, 416, 58), false, func():
		if room_mode:
			modal.ask("LEAVE ROOM?", "Return to the main menu and leave this mock room.", "LEAVE ROOM", return_to_main_menu_requested.emit, actions)
		else:
			return_to_main_menu_requested.emit())
	if room_mode:
		_button("BACK TO LOBBY", Rect2(964, 107, 365, 58), false, return_to_lobby_requested.emit)
		rematch_label = UI.label("", 25, UI.DESIGN.CYAN)
		UI.place(actions, rematch_label, Rect2(0, 0, 1260, 48))
		rematch_action = _button("REQUEST REMATCH", Rect2(0, 107, 310, 58), true, _toggle_rematch)
		launch_action = _button("START REMATCH", Rect2(330, 107, 293, 58), true, rematch_start_requested.emit)
		decline_action = _button("DECLINE", Rect2(330, 107, 235, 58), false, rematch.decline_incoming)
		rematch.rematch_requested.connect(rematch_requested.emit)
		rematch.rematch_cancelled.connect(rematch_cancelled.emit)
		rematch.rematch_accepted.connect(rematch_accepted.emit)
		rematch.rematch_declined.connect(rematch_declined.emit)
		rematch.updated.connect(_render_rematch)
		if result.get("status") in ["disconnected", "host_disconnected"]:
			rematch.mark_unavailable()
		_render_rematch()
		if "--developer-mode" in OS.get_cmdline_user_args():
			_button("DEV · ACCEPT", Rect2(1170, 0, 184, 43), false, func(): rematch.respond(true))
			_button("DEV · DECLINE", Rect2(1364, 0, 195, 43), false, func(): rematch.respond(false))
	else:
		_button("RACE AGAIN", Rect2(0, 107, 374, 58), true, race_again_requested.emit)
		_button("CHANGE RACE SETTINGS", Rect2(396, 107, 406, 58), false, change_settings_requested.emit)
	modal = preload("res://scripts/components/race_modal.gd").new()
	add_child(modal)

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

func _button(copy: String, rect: Rect2, primary: bool, callback: Callable) -> Button:
	var button: Button = preload("res://scripts/components/primary_button.gd").new() if primary else preload("res://scripts/components/secondary_button.gd").new()
	button.text = copy
	button.ready.connect(func(): button.custom_minimum_size = Vector2.ZERO, CONNECT_ONE_SHOT)
	UI.place(actions, button, rect)
	button.pressed.connect(callback)
	return button


