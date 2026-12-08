extends Node

const GAME := preload("res://scenes/main/main.tscn")
var router: Control
var hud: CanvasLayer
var graphical := false

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	check(ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/phase7_qa/"), "Isolated profile")
	graphical = DisplayServer.get_name() != "headless"
	router = GAME.instantiate()
	add_child(router)
	UIState.commit_vehicle("phantom_rx", "purple")
	await get_tree().process_frame
	solo("neon_district", "circuit")
	router._preview.provider.advance(8)
	await escape()
	var initial := state()
	var session: String = initial.session_id
	var elapsed: float = initial.elapsed
	var map: Dictionary = initial.map_positions.duplicate()
	router._preview.provider.advance(2)
	check(hud.pause_open and state().elapsed == elapsed and state().map_positions == map, "Escape freezes solo time and position")
	await capture("solo_pause")
	hud.settings_action.pressed.emit()
	check(router._settings != null and hud.pause_open, "Settings preserves the pause menu")
	router._settings.back_requested.emit()
	await escape()
	check(not hud.pause_open and state().session_id == session, "Escape resumes the same race")
	hud.toggle_pause()
	hud.restart_action.pressed.emit()
	await capture("restart_confirmation")
	hud.modal.dialog.cancelled.emit()
	check(state().session_id == session and state().elapsed == elapsed, "Cancel restart leaves session intact")
	hud.restart_action.pressed.emit()
	hud.modal.dialog.confirmed.emit()
	bind_hud()
	check(state().session_id != session and state().elapsed == 0 and state().countdown == 3 and state().lap == 1, "Restart resets countdown and telemetry")
	hud.toggle_pause()
	hud.leave_action.pressed.emit()
	await capture("leave_confirmation")
	hud.modal.dialog.cancelled.emit()
	check(hud.pause_open and state().elapsed == 0, "Cancel leave preserves the paused race")
	hud.leave_action.pressed.emit()
	hud.modal.dialog.confirmed.emit()
	check(router._race != null and router._race.draft.track_id == "neon_district" and router.last_race_result.status == "left", "Leave returns to configuration with a local incomplete record")
	router._race.confirm.pressed.emit()
	bind_hud()
	router._preview.provider.advance(60)
	check(router._results.heading.text == "RACE COMPLETE" and router.last_race_result.completed_laps == 3, "Circuit result has three completed laps")
	await capture("circuit_results")
	var stored: Dictionary = router.last_race_result.duplicate(true)
	router._results.race_again_requested.emit()
	bind_hud()
	check(state().session_id != stored.session_id and router.last_race_result.is_empty() and state().player(state().local_id).paint_id == "purple", "Race Again uses saved loadout and a fresh session")
	hud.toggle_pause()
	hud.return_action.pressed.emit()
	hud.modal.dialog.confirmed.emit()
	check(router._menu.visible and UIState.selected_vehicle_id == "phantom_rx", "Return preserves Garage preferences")
	solo("port_after_dark", "sprint")
	router._preview.provider.advance(50)
	check(router.last_race_result.progress == 1.0 and router.last_race_result.rankings[0].best_lap_seconds == null, "Sprint final progress without a fictional lap")
	await capture("sprint_results")
	router._results.change_settings_requested.emit()
	check(router._race.draft.mode_id == "sprint", "Change Race Settings keeps the last configuration")
	router._race._cancel()
	solo("midnight_ridge", "time_trial")
	router._preview.provider.advance(190)
	check(router._results.heading.text == "TIME EXPIRED" and router.last_race_result.remaining == 0, "Time Trial expiration")
	await capture("time_trial_results")
	router._results.return_to_main_menu_requested.emit()

	router._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	var lobby: Control = router._multiplayer
	await lobby._connect_room(false)
	lobby.service.simulate_join()
	ready_room(lobby)
	var room_code: String = lobby.room.code
	lobby.start.pressed.emit()
	bind_hud()
	hud.toggle_pause()
	var time: float = state().elapsed
	router._preview.provider.advance(9)
	check(hud.restart_action.disabled and state().elapsed > time and state().players.size() == 2, "1v1 races continue and restrict restart")
	await capture("multiplayer_pause")
	router._preview.provider.demo_finish_as(state().local_id)
	check(not hud.visible and router._results.heading.text == "VICTORY" and router.last_race_result.winner_id == state().local_id, "Finish over pause goes to Victory")
	await capture("victory")
	var results: Control = router._results
	results.rematch_action.pressed.emit()
	check(results.rematch.local and not results.rematch.can_start(), "One request cannot start a rematch")
	await capture("rematch_waiting")
	results.rematch_action.pressed.emit()
	check(not results.rematch.local and not results.rematch.can_start(), "Cancel rematch clears the request")
	results.rematch_action.pressed.emit()
	results.rematch.respond(false)
	check(not results.rematch.local and results.rematch_label.text.contains("DECLINED"), "Rematch decline returns to idle")
	results.rematch.respond(true)
	check(results.rematch_label.text.contains("OPPONENT REQUESTED"), "Incoming rematch is displayed")
	results.rematch_action.pressed.emit()
	check(results.rematch.can_start(), "Both accepted")
	await capture("rematch_accepted")
	var previous: String = state().session_id
	results.launch_action.pressed.emit()
	bind_hud()
	var rematch_id: String = state().session_id
	results.rematch_start_requested.emit()
	check(previous != rematch_id and state().session_id == rematch_id and state().room_code == room_code, "New rematch session starts only once in the same room")
	router._preview.provider.advance(12)
	var remote: String = state().players[1].id
	router._preview.provider.demo_finish_as(remote)
	check(router._results.heading.text == "DEFEAT" and router.last_race_result.rankings[0].player_id == remote, "Defeat uses the actual supplied winner")
	await capture("defeat")
	router._results.return_to_lobby_requested.emit()
	check(lobby.visible and lobby.room.code == room_code and not lobby.room.players[0].ready and not lobby.room.players[1].ready, "Back to Lobby keeps room and clears readiness")
	ready_room(lobby)
	lobby.start.pressed.emit()
	bind_hud()
	router._preview.provider.disconnect_opponent(remote)
	router._preview.provider.advance(48)
	check(router._results.heading.text == "OPPONENT DISCONNECTED" and router.last_race_result.winner_id == ""
		and not router._results.rematch.available and router.last_race_result.rankings[1].gap_seconds == null, "Disconnected result has no invented winner, gap or rematch")
	await capture("disconnected")
	var summary: Array = router._results._statistics({"finish_status": "dnf"})
	check(not summary.any(func(item: Array): return item[0] == "BEST LAP"), "Absent lap times are omitted")
	router._results.return_to_lobby_requested.emit()
	ready_room(lobby)
	lobby.start.pressed.emit()
	bind_hud()
	lobby.service.room.host_id = ""
	lobby.service._publish()
	check(router._results.heading.text == "HOST DISCONNECTED" and router.last_race_result.winner_id == "", "Host loss ends the demo without a winner")
	router._results.return_to_main_menu_requested.emit()
	check(router._menu.visible and router._multiplayer == null, "Results return safely to Main Menu")
	await GameAudio.stop_and_flush()
	print("PHASE 7 QA PASSED")
	get_tree().quit()

func ready_room(lobby: Control) -> void:
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()

func solo(track: String, mode: String) -> void:
	router._menu._navigation.buttons[&"race_configuration"].pressed.emit()
	router._race._select_track(track)
	router._race._select_mode(mode)
	if mode == "time_trial":
		router._race._set_limit(180)
	router._race.confirm.pressed.emit()
	bind_hud()

func bind_hud() -> void:
	router._preview.set_process(false)
	hud = router._preview.hud
	check((router._preview.dev_panel != null) == ("--developer-mode" in OS.get_cmdline_user_args()), "Developer tools are opt-in")

func state() -> RefCounted:
	return router._preview.provider.state

func escape() -> void:
	var motion := InputEventKey.new()
	motion.physical_keycode = KEY_ESCAPE
	motion.pressed = true
	Input.parse_input_event(motion)
	await get_tree().process_frame
	var release := InputEventKey.new()
	release.physical_keycode = KEY_ESCAPE
	Input.parse_input_event(release)

func capture(name: String) -> void:
	await get_tree().create_timer(0.51 if graphical else 0.08).timeout
	if graphical:
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		var folder := ProjectSettings.globalize_path("res://qa_screens/phase7")
		DirAccess.make_dir_recursive_absolute(folder)
		var filename := "%s_%dx%d.png" % [name, frame.get_width(), frame.get_height()]
		check(frame.save_png(folder.path_join(filename)) == OK, "Captured " + filename)

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("FAIL: " + message)
		get_tree().quit(1)
		assert(condition, message)
	print("PASS: " + message)

