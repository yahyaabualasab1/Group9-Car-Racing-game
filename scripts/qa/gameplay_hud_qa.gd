extends Control

const GAME := preload("res://scenes/main/main.tscn")
const MODEL := preload("res://scripts/race/race_hud_state.gd")
const RULES := preload("res://scripts/lobby/lobby_rules.gd")
const CATALOG := preload("res://scripts/data/vehicle_catalog.gd")

var router: Control
var demo: Node2D
var hud: CanvasLayer
var render := false
var results: Array[Dictionary] = []
var notices: Array[String] = []
var counts: Array[int] = []

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var folder := ProjectSettings.globalize_path("user://").replace("\\", "/")
	check(folder.contains("/phase6_qa/"), "Uses an isolated QA save path")
	render = DisplayServer.get_name() != "headless"
	router = GAME.instantiate()
	add_child(router)
	router.race_finished.connect(func(result: Dictionary): results.append(result))
	await get_tree().process_frame
	router._menu._navigation.buttons[&"car_selection"].pressed.emit()
	router._garage._on_back_pressed()
	_enter_solo("neon_district", "circuit", "vortex_gt", "cyan")
	check(demo.provider.state.status == MODEL.Status.COUNTDOWN and demo.provider.state.countdown == 3
		and hud.counter.visible, "Countdown starts at 3 via Main Menu")
	check(demo.world.track.id == "neon_district" and _profile_matches("vortex_gt", "cyan"), "Neon world and saved cyan Vortex")
	await capture("countdown", 0.42)
	demo.provider.advance(1.01)
	demo.provider.advance(1.0)
	demo.provider.advance(1.0)
	check(counts == [2,1,0] and hud.counter.title.text == "GO!"
		and "RACE STARTED" in notices, "Countdown emits 2, 1, GO and the start notice")
	var initial: Vector2 = demo.provider.state.map_positions[demo.provider.state.local_id]
	demo.provider.advance(3.4)
	check(demo.provider.state.elapsed > 3.0 and demo.provider.state.speed > 0.0
		and hud.speedometer.speed_target > 0.0 and hud.lap_counter.visible
		and hud.lap_counter.value_label.text == "1 / 3", "Circuit timer, speed and laps")
	check(initial.distance_to(hud.minimap.markers[demo.provider.state.local_id]) > 0.05
		and hud.markers[demo.provider.state.local_id].visible, "Vehicle name and minimap marker track scripted movement")
	await capture("circuit_neon", 2.30)
	await capture("neon_district", 0.20)
	check(hud.speedometer.displayed > 0.0, "Speedometer interpolates toward telemetry")
	demo.provider.advance(1.7)
	check(hud.nitro_bar.active and hud.nitro_bar.capacity < 1, "Nitro boosts and drains")
	await capture("nitro_active", 0.38)
	demo.provider.advance(4.2)
	check(hud.nitro_bar.capacity == 0.0 and "NITRO EMPTY" in notices, "Empty nitro and warning")
	demo.provider.advance(7.0)
	check(hud.nitro_bar.capacity == 1.0 and "NITRO READY" in notices, "Nitro recharges and posts ready")
	var before_pause: float = demo.provider.state.elapsed
	var before_point: Vector2 = demo.sprites[demo.provider.state.local_id].position
	await _escape()
	check(hud.scrim.visible and hud.pause_open, "Escape opens solo pause")
	demo.provider.advance(2.0)
	check(demo.provider.state.elapsed == before_pause and demo.sprites[demo.provider.state.local_id].position == before_point
		and hud.timer.caption_label.text == "PAUSED", "Solo pause freezes timing and motion")
	hud.resume_action.pressed.emit()
	demo.provider.advance(13.0)
	check(hud.lap_counter.value_label.text == "3 / 3" and "FINAL LAP" in notices, "Final lap notification and lap count")
	await capture("final_lap", 0.35)
	demo.provider.advance(14.0)
	check(demo.provider.state.status == MODEL.Status.FINISHED and hud.finished and results.size() == 1
		and hud.timer.caption_label.text == "FINAL TIME", "Finish freezes progression and emits one result")
	var finish: Dictionary = router.last_race_result
	check(finish.session_id == demo.provider.state.session_id and finish.track_id == "neon_district"
		and finish.rankings[0].best_lap_seconds > 0.0 and finish.rankings[0].finish_status == "finished", "Circuit result payload includes best lap")
	await capture("finish", 0.4)
	hud.return_action.pressed.emit()
	check(router._menu.visible and router._preview == null, "Finish returns to Main Menu")
	await get_tree().process_frame

	_enter_solo("port_after_dark", "sprint", "inferno_rs", "yellow")
	demo.provider.advance(16.0)
	check(demo.world.track.id == "port_after_dark" and _profile_matches("inferno_rs", "yellow")
		and not hud.lap_counter.visible and hud.race_progress.caption_label.text == "POINT TO POINT"
		and hud.race_progress.value_label.text != "0%" and not demo.provider.route.closed, "Harbor Sprint shows progress with the selected Inferno paint")
	await capture("sprint_port", 2.30)
	demo.provider.advance(8.0)
	await capture("port_after_dark")
	demo.provider.advance(30.0)
	check(results[-1].rankings[0].best_lap_seconds == null, "Sprint result omits best lap")
	hud.return_action.pressed.emit()
	await get_tree().process_frame

	_enter_solo("midnight_ridge", "time_trial", "phantom_rx", "black")
	demo.provider.advance(14.0)
	check(demo.world.track.id == "midnight_ridge" and _profile_matches("phantom_rx", "black")
		and demo.provider.state.remaining < 180.0 and hud.timer.caption_label.text == "TIME REMAINING"
		and not hud.lap_counter.visible, "Mountain Time Trial shows remaining time and the Matte Black Phantom")
	await capture("time_trial_ridge", 2.30)
	demo.provider.advance(78.0)
	await capture("midnight_ridge")
	demo.provider.advance(200.0)
	check(demo.provider.state.remaining == 0.0 and results[-1].rankings[0].best_lap_seconds == null,
		"Time Trial stops at the configured limit")
	hud.return_action.pressed.emit()
	await get_tree().process_frame

	router._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	var lobby: Control = router._multiplayer
	await lobby._connect_room(false)
	lobby.start.pressed.emit()
	check(router._preview == null and lobby.start.disabled, "Start rejects an unready room")
	lobby.service.simulate_join()
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()
	var room: Dictionary = lobby.room.duplicate(true)
	check(RULES.start_reason(room).is_empty(), "Both connected racers are ready")
	lobby.start.pressed.emit()
	_bind_demo()
	demo.provider.advance(6.0)
	check(demo.provider.state.is_multiplayer() and demo.provider.state.room_code == room.code and hud.markers.size() == room.players.size()
		and demo.provider.state.players == room.players and hud.race_position.value_label.text.ends_with("/ 2"), "1v1 keeps both identities, room code, vehicles and paints")
	var positions: Dictionary = {}
	for step in range(14):
		demo.provider.advance(0.55)
		positions[demo.provider.state.position] = true
	check(positions.has(1) and positions.has(2) and "POSITION CHANGED" in notices, "1v1 demonstrates position changes")
	await capture("multiplayer_1v1")
	var multiplayer_time: float = demo.provider.state.elapsed
	if render:
		await get_tree().process_frame
		var at: Vector2 = hud.pause.get_global_rect().get_center()
		var motion := InputEventMouseMotion.new()
		motion.position = at
		motion.global_position = at
		get_viewport().push_input(motion, true)
		for pressed: bool in [true, false]:
			var mouse := InputEventMouseButton.new()
			mouse.position = at
			mouse.global_position = at
			mouse.button_index = MOUSE_BUTTON_LEFT
			mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
			mouse.pressed = pressed
			get_viewport().push_input(mouse, true)
		await get_tree().process_frame
	else:
		hud.pause.pressed.emit()
	demo.provider.advance(2.0)
	check(hud.scrim.visible and hud.overlay_detail.text.to_lower().contains("continues")
		and demo.provider.state.elapsed > multiplayer_time, "1v1 overlay leaves simulation running")
	await capture("multiplayer_pause", 0.36)
	hud.resume_action.pressed.emit()
	var remote_id: String = room.players[1].id
	demo.provider.disconnect_opponent(remote_id)
	check(not hud.markers[remote_id].visible and not hud.minimap.markers.has(remote_id)
		and "OPPONENT DISCONNECTED" in notices, "Opponent disconnection removes the two markers and posts notice")
	await capture("opponent_disconnected", 0.36)
	demo.provider.advance(45.0)
	check(results[-1].rankings[1].disconnected and results[-1].rankings[1].finish_status == "dnf"
		and results[-1].rankings[1].rank == null, "Results carry disconnected DNF")
	hud.return_action.pressed.emit()
	check(router._multiplayer == lobby and lobby.visible and lobby.room.code == room.code
		and lobby.room.settings == room.settings and not lobby.room.players[0].ready, "Returning preserves the room and resets readiness")
	lobby.code_input.text = "NEON01"
	lobby.service.leave_room()
	await lobby._connect_room(true)
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()
	lobby.start.pressed.emit()
	check(router._preview == null and lobby.start.disabled, "Ready guest cannot start a race")
	lobby.service.leave_room()
	lobby._back()
	await get_tree().process_frame
	_enter_solo("neon_district", "circuit", "vortex_gt", "cyan")
	demo.set_process(true)
	await get_tree().create_timer(3.5).timeout
	check(demo.provider.state.elapsed > 0.15 and demo.provider.state.status == MODEL.Status.RUNNING,
		"Normal preview advances automatically without manual developer actions")
	await GameAudio.stop_and_flush()
	print("PHASE 6 QA PASSED")
	get_tree().quit()

func _enter_solo(track: String, mode: String, vehicle: String, paint: String) -> void:
	UIState.commit_vehicle(vehicle, paint)
	router._menu._navigation.buttons[&"race_configuration"].pressed.emit()
	var editor: Control = router._race
	editor._select_track(track)
	editor._select_mode(mode)
	if mode == "circuit":
		editor._set_laps(3)
	elif mode == "time_trial":
		editor._set_limit(180)
	editor.confirm.pressed.emit()
	_bind_demo()

func _bind_demo() -> void:
	demo = router._preview
	check(demo != null, "Configuration launches a real preview scene")
	demo.set_process(false)
	hud = demo.hud
	check((demo.dev_panel != null) == ("--developer-mode" in OS.get_cmdline_user_args()), "HUD Dev Mode respects launch arguments")
	notices.clear()
	counts.clear()
	demo.provider.race_notification_requested.connect(func(message: String, _detail: String): notices.append(message))
	demo.provider.countdown_updated.connect(func(value: int): counts.append(value))

func _profile_matches(vehicle: String, paint: String) -> bool:
	var player: Dictionary = demo.provider.state.player(demo.provider.state.local_id)
	var car: Node2D = demo.sprites[player.id]
	return player.vehicle_id == vehicle and player.paint_id == paint and player.username == UIState.PLAYER_NAME and (
		car.sprite.texture.resource_path.ends_with(vehicle + ".png") and car.sprite.material.get_shader_parameter("paint") == CATALOG.paint_by_id(paint).swatch)

func _escape() -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_ESCAPE
		key.pressed = pressed
		Input.parse_input_event(key)
		await get_tree().process_frame

func capture(label: String, delay := 0.60) -> void:
	await get_tree().create_timer(delay if render else 0.12).timeout
	if not render:
		return
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	var output := ProjectSettings.globalize_path("res://qa_screens/phase6")
	DirAccess.make_dir_recursive_absolute(output)
	var filename := "%s_%dx%d.png" % [label, picture.get_width(), picture.get_height()]
	check(picture.save_png(output.path_join(filename)) == OK, "Captured " + filename)

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("FAIL: " + message)
		get_tree().quit(1)
		assert(condition, message)
	print("PASS: " + message)

