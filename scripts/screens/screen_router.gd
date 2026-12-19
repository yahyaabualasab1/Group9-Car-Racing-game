extends Control
## Routes between screens without recreating the active lobby.

signal race_start_requested(settings: Dictionary, loadout: Dictionary)
signal race_finished(result: Dictionary)
signal results_presented(result: Dictionary)
signal leave_race_requested(session_id: String, destination: String)

const GARAGE_SCENE := preload("res://scenes/main/garage.tscn")
const MULTIPLAYER_SCENE := preload("res://scenes/main/multiplayer.tscn")
const RACE_SCENE := preload("res://scenes/main/race_configuration.tscn")
const RACE := preload("res://scripts/data/race_configuration.gd")
const DIFFICULTY_SCENE := preload("res://scenes/main/difficulty_selection.tscn")
const PREVIEW := preload("res://scenes/main/race_preview.tscn")
const RESULTS := preload("res://scenes/main/race_results.tscn")
const RULES := preload("res://scripts/lobby/lobby_rules.gd")

const SETTINGS := preload("res://scenes/main/settings.tscn")
const ASSISTANT := preload("res://scenes/main/fusion_ai.tscn")

var _settings: Control
var _assistant: Control
@onready var _menu: Control = $MainMenu
var _garage: Control
var _multiplayer: Control
var _difficulty: Control
var _race: Control
var _race_return: Control
var _preview: Node2D
var _preview_return: Control
var last_race_result: Dictionary = {}
var _results: Control
var _session: Dictionary = {}

func _ready() -> void:
	get_tree().auto_accept_quit = false
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_watch_score(_menu, "menu")
	RaceNet.aborted.connect(_close_preview)
	_menu.screen_requested.connect(_on_screen_requested)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		GameAudio.quit_game()

func _watch_score(screen: CanvasItem, section: String) -> void:
	screen.visibility_changed.connect(func():
		if screen.is_visible_in_tree():
			GameAudio.score(section))
	if screen.is_visible_in_tree():
		GameAudio.score(section)

func _on_screen_requested(screen_id: StringName) -> void:
	GameAudio.cue("navigation")
	if screen_id == &"settings":
		_open_settings()
		return
	if screen_id == &"ai_assistant":
		_open_assistant()
		return
	if screen_id == &"race_configuration":
		_open_difficulty()
		return
	if screen_id == &"multiplayer_lobby":
		_multiplayer = MULTIPLAYER_SCENE.instantiate()
		_multiplayer.back_to_menu.connect(_return_to_menu)
		_multiplayer.race_configuration_requested.connect(_open_lobby_race)
		_multiplayer.room_snapshot_changed.connect(_on_room_snapshot)
		_multiplayer.start_race_requested.connect(_forward_lobby_start)
		add_child(_multiplayer)
		_menu.hide()
		return
	if screen_id != &"car_selection":
		return
	if _garage == null:
		_garage = GARAGE_SCENE.instantiate()
		_garage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_garage.back_to_menu.connect(_return_to_menu)
		add_child(_garage)
	else:
		_garage.refresh_from_saved_selection()
	_garage.visible = true
	_menu.visible = false

func _open_settings() -> void:
	if is_instance_valid(_settings):
		return
	_settings = SETTINGS.instantiate()
	if is_instance_valid(_preview):
		_settings.race_mode = _session.settings.entry_context
		_preview.hud.hide()
	else:
		_menu.hide()
	_settings.back_requested.connect(_close_settings)
	add_child(_settings)

func _close_settings(restore := true) -> void:
	if not is_instance_valid(_settings):
		return
	_settings.cleanup()
	_settings.hide()
	_settings.process_mode = Node.PROCESS_MODE_DISABLED
	_settings.queue_free()
	_settings = null
	if not restore:
		return
	if is_instance_valid(_preview):
		_preview.hud.show()
		_preview.hud.settings_action.grab_focus()
	else:
		_menu.show()
		_menu._navigation.buttons[&"settings"].grab_focus()

func _open_assistant() -> void:
	_menu.hide()
	if not is_instance_valid(_assistant):
		_assistant = ASSISTANT.instantiate()
		_assistant.back_requested.connect(func():
			_assistant.hide()
			_menu.show()
			_menu._assistant_button.grab_focus())
		add_child(_assistant)
	_assistant.show()
	_assistant.activate()

func _open_lobby_race(settings: Dictionary) -> void:
	var room: Dictionary = _multiplayer.room
	if not room.is_empty() and RACE.is_valid(settings, RACE.MULTIPLAYER):
		_open_race(settings, RACE.MULTIPLAYER, room.local_id != room.host_id, _multiplayer)

func _open_difficulty(track_id := "") -> void:
	if is_instance_valid(_difficulty):
		return
	_difficulty = DIFFICULTY_SCENE.instantiate()
	for level: Dictionary in RACE.DIFFICULTY.LEVELS:
		if level.track_id == track_id:
			_difficulty.select_difficulty(RACE.DIFFICULTY.LEVELS.find(level))
	_difficulty.back_requested.connect(_close_difficulty)
	_difficulty.level_confirmed.connect(_start_fixed_preview)
	_menu.hide()
	add_child(_difficulty)

func _close_difficulty() -> void:
	_difficulty.hide()
	_difficulty.queue_free()
	_difficulty = null
	_menu.show()
	_menu._navigation.buttons[&"race_configuration"].grab_focus()

func _start_fixed_preview(level: Dictionary) -> void:
	var settings := RACE.fixed_preview(level)
	if not settings.valid:
		return
	_close_difficulty()
	_start_solo_preview(settings, UIState.local_loadout())

func _open_race(settings: Dictionary, context: String, locked: bool, source: Control) -> void:
	if is_instance_valid(_race):
		return
	_race_return = source
	_race = RACE_SCENE.instantiate()
	_race.setup(settings, context, locked)
	_race.back_requested.connect(_close_race)
	_race.race_configuration_confirmed.connect(_commit_race)
	_race.race_start_requested.connect(_start_solo_preview)
	add_child(_race)
	source.hide()

func _commit_race(settings: Dictionary) -> void:
	if _race_return == _multiplayer:
		if _multiplayer.service.configure(settings):
			_close_race()
		else:
			_race.show_feedback("SETTINGS NOT APPLIED", "Check the room connection and host permissions, then try again.")
		return
	if UIState.commit_solo_race(settings) == OK:
		_race.notify_solo_committed()
	else:
		_race.show_feedback("SAVE FAILED", "Godot could not save the race settings. Try again.")

func _on_room_snapshot(room: Dictionary) -> void:
	if is_instance_valid(_results) and _preview_return == _multiplayer:
		if not _rematch_room_valid(room):
			_results.rematch.mark_unavailable()
	elif is_instance_valid(_preview) and _preview_return == _multiplayer and _multiplayer.service != RaceNet:
		_preview.sync_room(room)
	if not is_instance_valid(_race) or _race_return != _multiplayer:
		return
	if room.is_empty() or not RACE.is_valid(room.settings, RACE.MULTIPLAYER):
		_close_race()
	else:
		_race.update_room_settings(room.settings, room.local_id != room.host_id)

func _forward_lobby_start(room: Dictionary) -> void:
	var rules := preload("res://scripts/lobby/lobby_rules.gd")
	if is_instance_valid(_preview) or (not RaceNet.running and not rules.start_reason(room).is_empty()):
		return
	if is_instance_valid(_race):
		_close_race()
	if not is_instance_valid(_multiplayer):
		return
	var roster: Array[Dictionary] = []
	for player: Dictionary in room.players:
		if player.connected:
			roster.append(player)
			if player.id == room.local_id:
				race_start_requested.emit(room.settings.duplicate(), {"vehicle_id": player.vehicle_id, "paint_id": player.paint_id})
	_open_preview(room.settings, roster, room.local_id, _multiplayer, room.code)

func _start_solo_preview(settings: Dictionary, loadout: Dictionary) -> void:
	race_start_requested.emit(settings.duplicate(), loadout.duplicate())
	var racer := UIState.local_loadout()
	racer.merge({"id": UIState.LOCAL_PLAYER_ID, "connected": true})
	_close_race()
	_open_preview(settings, [racer], racer.id, _menu)

func _open_preview(settings: Dictionary, roster: Array[Dictionary], local_id: String, source: Control, code := "") -> void:
	last_race_result.clear()
	_session = {"settings": settings.duplicate(true), "roster": roster.duplicate(true), "local_id": local_id, "code": code}
	_preview_return = source
	source.hide()
	_preview = PREVIEW.instantiate()
	_preview.setup(settings, roster, local_id, code)
	_preview.return_requested.connect(_close_preview)
	_preview.race_finished.connect(_record_result)
	add_child(_preview)
	_watch_score(_preview, "race")
	_preview.hud.settings_requested.connect(_open_settings)
	_preview.hud.restart_requested.connect(_restart_preview)
	_preview.hud.leave_race_requested.connect(_leave_preview)
	_preview.hud.return_to_main_menu_requested.connect(_preview_to_menu)

func _record_result(result: Dictionary) -> void:
	if not is_instance_valid(_preview) or is_instance_valid(_results) or result.session_id != _preview.provider.state.session_id:
		return
	_close_settings(false)
	last_race_result = result.duplicate(true)
	_preview.hud.hide()
	_preview.hide()
	_preview.process_mode = Node.PROCESS_MODE_DISABLED
	_results = RESULTS.instantiate()
	var display_result := result.duplicate(true)
	if _session.settings.has("difficulty_id"):
		display_result.difficulty_id = _session.settings.difficulty_id
	_results.setup(display_result)
	_results.results_presented.connect(results_presented.emit)
	_results.race_again_requested.connect(_restart_preview)
	_results.change_settings_requested.connect(_edit_last_race)
	_results.return_to_lobby_requested.connect(_close_preview)
	_results.return_to_main_menu_requested.connect(_preview_to_menu)
	_results.rematch_start_requested.connect(_start_rematch)
	add_child(_results)
	if _preview_return == _multiplayer and is_instance_valid(_multiplayer) and _multiplayer.service == RaceNet:
		_results.rematch_action.hide()
		_results.rematch_label.hide()
	_watch_score(_results, "results")
	var winner: String = result.get("winner_id", "")
	GameAudio.cue("finish" if winner.is_empty() or result.entry_context == RACE.SOLO else ("victory" if winner == result.local_id else "defeat"))
	race_finished.emit(result.duplicate(true))

func _restart_preview() -> void:
	if _session.is_empty() or _session.settings.entry_context != RACE.SOLO:
		return
	_reopen_session()

func _reopen_session() -> void:
	var previous := _session
	var source := _preview_return
	_dispose_race_views()
	_open_preview(previous.settings, previous.roster, previous.local_id, source, previous.code)

func _edit_last_race() -> void:
	var settings: Dictionary = _session.settings.duplicate()
	_close_preview()
	if settings.has("difficulty_id"):
		_open_difficulty(settings.track_id)
	else:
		_open_race(settings, RACE.SOLO, false, _menu)

func _leave_preview() -> void:
	var online: bool = _session.settings.entry_context == RACE.MULTIPLAYER
	_record_leave("lobby" if online else "race_configuration")
	if online and RaceNet.running:
		RaceNet.cancel()
	elif online:
		_close_preview()
	else:
		_edit_last_race()

func _preview_to_menu() -> void:
	_record_leave("main_menu")
	_dispose_race_views()
	if is_instance_valid(_multiplayer):
		_multiplayer.service.leave_room()
	_preview_return = null
	_session.clear()
	_return_to_menu()

func _record_leave(destination: String) -> void:
	if is_instance_valid(_preview) and _results == null:
		_preview.provider.finish("left", false)
		last_race_result = _preview.provider.result.duplicate(true)
		leave_race_requested.emit(last_race_result.session_id, destination)

func _rematch_room_valid(room: Dictionary) -> bool:
	if room.is_empty() or room.code != _session.code or room.host_id != room.local_id or room.settings != _session.settings:
		return false
	if not RACE.is_valid(room.settings, RACE.MULTIPLAYER) or RULES.connected_count(room.players) != RULES.MIN_PLAYERS:
		return false
	var previous_ids: Array = _session.roster.map(func(player: Dictionary): return player.id)
	return room.players.all(func(player: Dictionary): return player.connected and player.id in previous_ids)

func _start_rematch() -> void:
	if is_instance_valid(_results) and is_instance_valid(_multiplayer) and _rematch_room_valid(_multiplayer.room) and _results.rematch.consume():
		_reopen_session()

func _close_preview() -> void:
	if not is_instance_valid(_preview):
		return
	var returning := _preview_return
	_dispose_race_views()
	returning.show()
	GameAudio.score("menu")
	if returning == _multiplayer:
		if _multiplayer.service != RaceNet:
			_multiplayer.service.reset_readiness()
		_multiplayer.configure_button.grab_focus()
	else:
		_menu._navigation.buttons[&"race_configuration"].grab_focus()
	_preview_return = null
	_session.clear()

func _dispose_race_views() -> void:
	_close_settings(false)
	if is_instance_valid(_results):
		_results.hide()
		_results.process_mode = Node.PROCESS_MODE_DISABLED
		_results.queue_free()
		_results = null
	if is_instance_valid(_preview):
		_preview.hud.hide()
		_preview.hide()
		_preview.process_mode = Node.PROCESS_MODE_DISABLED
		_preview.queue_free()
		_preview = null

func _close_race() -> void:
	if not is_instance_valid(_race):
		return
	_race.hide()
	_race.queue_free()
	_race = null
	_race_return.show()
	if _race_return == _multiplayer:
		_multiplayer.configure_button.grab_focus()
	else:
		_menu._navigation.buttons[&"race_configuration"].grab_focus()
	_race_return = null

func _return_to_menu() -> void:
	_menu.refresh_from_saved_selection()
	_menu.visible = true
	if _garage:
		_garage.visible = false
	if _multiplayer:
		_multiplayer.hide()
		_multiplayer.queue_free()
		_multiplayer = null

