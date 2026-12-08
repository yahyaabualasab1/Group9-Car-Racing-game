extends Control

const MAIN := preload("res://scenes/main/main.tscn")
const RACE := preload("res://scripts/data/race_configuration.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")
const VEHICLES := preload("res://scripts/data/vehicle_catalog.gd")

var router: Control
var race: Control
var lobby: Control
var graphical := false
var starts: Array[Dictionary] = []
var room_updates: Array[Dictionary] = []

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	graphical = DisplayServer.get_name() != "headless"
	var save_location := ProjectSettings.globalize_path("user://").replace("\\", "/")
	check(save_location.contains("/phase5_qa/"), "QA writes to its own profile")
	UIState.commit_vehicle("phantom_rx", "black")
	var original := UIState.solo_race()
	router = MAIN.instantiate()
	add_child(router)
	router.race_start_requested.connect(func(settings: Dictionary, loadout: Dictionary):
		starts.append({"race": settings, "loadout": loadout}))
	await get_tree().process_frame
	router._menu._navigation.buttons[&"car_selection"].pressed.emit()
	var garage: Control = router._garage
	check(garage._pending_vehicle_id == "phantom_rx" and garage._pending_color_id == "black", "Garage opens with the saved selection")
	garage._select_paint("purple")
	garage._on_back_pressed()
	check(garage._scrim.visible, "Garage still prompts before discarding")
	garage._discard_and_back()
	check(router._menu.visible and UIState.selected_color_id == "black", "Garage returns without saving discarded paint")

	_open_solo()
	check(race.visible and not router._menu.visible, "Start Racing opens the solo configuration")
	race._select_track("neon_district")
	race._select_mode("circuit")
	race._set_laps(3)
	await _capture("neon_district")
	await get_tree().process_frame
	var keyboard_card: Button = race.track_cards.port_after_dark
	keyboard_card.grab_focus()
	check(keyboard_card.has_focus(), "Track cards accept keyboard focus")
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame
	check(race.draft.track_id == "port_after_dark", "Keyboard activates a focused track")
	if graphical:
		var target: Button = race.track_cards.midnight_ridge
		var point := target.get_global_rect().get_center()
		for pressed: bool in [true, false]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = point
			click.global_position = point
			click.pressed = pressed
			get_viewport().push_input(click, true)
			await get_tree().process_frame
		check(race.draft.track_id == "midnight_ridge", "Mouse activates a visible track card")
	for track in TRACKS.TRACKS:
		race.track_cards[track.id].pressed.emit()
		check(race.hero.texture.resource_path == track.art and race.track_description.text == track.description
			and race.track_name.text == track.name and race.route_view.route == track.route
			and race.track_difficulty.text.contains(track.difficulty), "Preview, description, difficulty and route update for " + track.name)
	race.track_cards.port_after_dark.pressed.emit()
	race.mode_buttons.circuit.pressed.emit()
	for laps: int in RACE.LAPS:
		race.lap_buttons[laps].pressed.emit()
		check(race.draft.laps == laps and race.draft.time_limit_seconds == null and race.lap_row.visible
			and not race.duration_row.visible, "Circuit lap option %d" % laps)
	await _capture("port_after_dark")
	race.mode_buttons.sprint.pressed.emit()
	check(race.route_view.route == TRACKS.by_id("port_after_dark").sprint_route, "Port Sprint uses the point-to-point map")
	race.track_cards.midnight_ridge.pressed.emit()
	check(race.draft.mode_id == "sprint" and race.mode_buttons.circuit.disabled and not race.lap_row.visible
		and not race.duration_row.visible and race.draft.laps == null and race.draft.time_limit_seconds == null,
		"Sprint removes lap and duration controls, and Ridge prevents Circuit")
	await _capture("midnight_ridge_sprint")
	race.mode_buttons.time_trial.pressed.emit()
	for limit: int in RACE.LIMITS:
		race.duration_buttons[limit].pressed.emit()
		check(race.draft.time_limit_seconds == limit and race.duration_row.visible and not race.lap_row.visible,
			"Time Trial duration option %d" % limit)
	await _capture("time_trial")
	race._cancel()
	check(UIState.solo_race() == original and router._menu.visible, "Solo cancellation preserves preferences")
	_open_solo()
	race._select_track("port_after_dark")
	race._select_mode("time_trial")
	race._set_limit(300)
	race.confirm.pressed.emit()
	check(router._preview != null and starts.size() == 1 and starts[0].race.time_limit_seconds == 300
		and starts[0].loadout == {"vehicle_id": "phantom_rx", "paint_id": "black"}, "Confirm saves and sends validated race and Garage loadout")
	var persisted := ConfigFile.new()
	check(persisted.load(save_location.path_join("race_fusion.cfg")) == OK
		and persisted.get_value("solo_race", "settings") == UIState.solo_race()
		and persisted.get_value("garage", "vehicle_id") == "phantom_rx", "Both settings and Garage exist in the isolated save")
	router._preview.return_requested.emit()
	check(router._menu.visible, "Solo preview returns to Main Menu")

	router._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	lobby = router._multiplayer
	await lobby._connect_room(false)
	lobby.service.lobby_settings_updated.connect(func(value: Dictionary): room_updates.append(value))
	lobby.service.simulate_join()
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()
	var room_code: String = lobby.room.code
	var initial_players: Array = lobby.room.players.duplicate(true)
	var initial_settings: Dictionary = lobby.room.settings.duplicate()
	check(not lobby.start.disabled, "Host can start with two ready racers")
	_open_lobby_config()
	check(not race.read_only and race.mode_buttons.time_trial.disabled and race.mode_hint.text.contains("single player"),
		"Host can edit room settings and sees the Time Trial restriction")
	race._select_track("midnight_ridge")
	check(race.draft.mode_id == "sprint", "Unsupported mode falls back to a supported track mode")
	race._select_mode("time_trial")
	check(race.draft.mode_id == "sprint", "Multiplayer Time Trial rejected")
	await _capture("multiplayer_host")
	race._cancel()
	check(lobby.room.settings == initial_settings and lobby.room.players == initial_players and not lobby.start.disabled
		and room_updates.is_empty(), "Host cancellation preserves room state and readiness")
	_open_lobby_config()
	race.confirm.pressed.emit()
	check(lobby.room.players == initial_players and room_updates.is_empty(), "Unchanged confirmation preserves readiness")
	_open_lobby_config()
	race._select_track("port_after_dark")
	race._select_mode("circuit")
	race._set_laps(5)
	race.confirm.pressed.emit()
	check(lobby.visible and lobby.room.code == room_code and lobby.room.players[0].id == initial_players[0].id
		and lobby.room.players[1].id == initial_players[1].id and lobby.room.host_id == initial_players[0].id,
		"Returning preserves room code, players and host")
	check(lobby.summary.text.contains("PORT AFTER DARK") and lobby.summary.text.contains("5 LAPS")
		and lobby.start.disabled and not lobby.room.players[0].ready and not lobby.room.players[1].ready
		and room_updates.size() == 1, "Changed settings update summary and reset both racers once")
	check(UIState.solo_race().mode_id == "time_trial", "Room settings stay separate from solo preferences")
	await _capture("lobby_updated")
	if "--developer-mode" in OS.get_cmdline_user_args():
		check(lobby.grid.get_children().any(func(child: Node): return child is Button and child.text.contains("DEV MODE") and child.visible),
			"Explicit Developer Mode exposes simulation toggle")
	else:
		check(not lobby.grid.get_children().any(func(child: Node): return child is Button and child.text.contains("DEV MODE") and child.visible),
			"Normal player view hides simulation toggle")

	var invalid := RACE.build("neon_district", "circuit", 4, 0, RACE.MULTIPLAYER)
	invalid.valid = true
	check(not lobby.service.configure(invalid), "Service rejects invalid laps even with a forged validity flag")
	check(not lobby.service.configure(RACE.build("port_after_dark", "time_trial", 3, 180, RACE.MULTIPLAYER)),
		"Service rejects multiplayer Time Trial")
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()
	lobby._start_race()
	check(starts.size() == 2 and starts[-1].race.laps == 5, "Lobby start uses the confirmed room configuration")
	router._preview.return_requested.emit()
	await get_tree().create_timer(0.20).timeout
	lobby.service.leave_room()
	lobby.code_input.text = "NEON01"
	await lobby._connect_room(true)
	_open_lobby_config()
	var guest_settings: Dictionary = race.draft.duplicate()
	check(race.read_only and race.track_cards.port_after_dark.disabled and race.lap_buttons[5].disabled
		and race.mode_buttons.sprint.disabled and race.mode_hint.text.contains("Only the room host"),
		"Guest can view selected settings and all editing controls are disabled")
	race._select_track("port_after_dark")
	race._set_laps(5)
	check(race.draft == guest_settings and not lobby.service.configure(room_updates[0]), "Guest changes rejected by view and adapter")
	var incoming := RACE.build("midnight_ridge", "sprint", 3, 0, RACE.MULTIPLAYER)
	lobby.service.room.settings = incoming
	lobby.service._publish()
	check(race.draft == incoming and race.track_name.text == "MIDNIGHT RIDGE", "Guest view accepts an incoming room snapshot")
	await _capture("multiplayer_guest")
	race.confirm.pressed.emit()
	check(lobby.visible and lobby.start.disabled and lobby.summary.text.contains("POINT TO POINT"), "Guest returns to the same lobby")
	await GameAudio.stop_and_flush()
	print("PHASE 5 QA PASSED")
	get_tree().quit()

func _open_solo() -> void:
	router._menu._navigation.buttons[&"race_configuration"].pressed.emit()
	race = router._race

func _open_lobby_config() -> void:
	lobby.configure_button.pressed.emit()
	race = router._race

func _capture(capture_name: String) -> void:
	if not graphical:
		return
	await get_tree().create_timer(0.58).timeout
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	var folder := ProjectSettings.globalize_path("res://qa_screens/phase5")
	DirAccess.make_dir_recursive_absolute(folder)
	var filename := "%s_%dx%d.png" % [capture_name, picture.get_width(), picture.get_height()]
	check(picture.save_png(folder.path_join(filename)) == OK, "Captured " + filename)

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("FAIL: " + message)
		get_tree().quit(1)
		assert(condition, message)
	print("PASS: " + message)

