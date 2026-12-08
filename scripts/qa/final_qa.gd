extends Node
## Cross-screen acceptance tour and screenshot evidence from the actual Godot viewport.

const MAIN := preload("res://scenes/main/main.tscn")
const CATALOG := preload("res://scripts/data/vehicle_catalog.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")
const RACE := preload("res://scripts/data/race_configuration.gd")
const LOBBY := preload("res://scripts/lobby/lobby_limits.gd")
var router: Control
var graphical := false

func _ready() -> void:
	main.call_deferred()

func main() -> void:
	check(ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/phase10_qa/"), "isolated player profile")
	graphical = DisplayServer.get_name() != "headless"
	var args := OS.get_cmdline_user_args()
	if "--verify-garage" in args:
		check(UIState.selected_vehicle_id == "inferno_rs" and UIState.selected_color_id == "white", "Garage and paint restored in a second process")
		router = MAIN.instantiate()
		add_child(router)
		check(router._menu._car.texture.resource_path == CATALOG.by_id("inferno_rs").art, "second-process Main Menu uses the saved car")
		await stop()
		return

	check(GameSettings.commit(GameSettings.DEFAULTS) == OK, "English from isolated defaults")
	print("WINDOW ", DisplayServer.window_get_size(), " MODE ", DisplayServer.window_get_mode())
	for folder in ["res://scenes/main", "res://scenes/ui", "res://scenes/demos"]:
		inspect_scenes(folder)
	router = MAIN.instantiate()
	add_child(router)
	await frame("01_main_menu")
	pick(&"quit")
	check(router._menu._modal_scrim.visible and router._menu._dialog.visible, "exit shows its confirmation before quitting")
	router._menu._dialog.cancelled.emit()
	check(not router._menu._modal_scrim.visible, "cancel leaves the game open")
	pick(&"quit")
	check(router._menu._dialog.confirmed.get_connections().size() == 1, "reopening Exit does not stack quit signals")
	router._menu._dialog.cancelled.emit()
	await get_tree().process_frame

	pick(&"car_selection")
	var garage: Control = router._garage
	for index in range(CATALOG.VEHICLES.size()):
		var vehicle: Dictionary = CATALOG.VEHICLES[index]
		if index > 0:
			garage._cycle_vehicle(1)
		await frame("0%d_garage_%s" % [index + 2, vehicle.id])
		check(garage._pending_vehicle_id == vehicle.id and garage._car_art.texture.resource_path == vehicle.art, vehicle.name + " artwork and cycling")
		var art: Image = garage._car_art.texture.get_image()
		check(art.get_width() >= 960 and art.detect_alpha() != Image.ALPHA_NONE, vehicle.name + " art has usable size and alpha")
	garage._cycle_vehicle(-1)
	check(garage._pending_vehicle_id == "phantom_rx", "previous Garage direction stays logical")
	garage._cycle_vehicle(1)
	garage._select_paint("white")
	garage._confirm_selection()
	if graphical:
		await get_tree().create_timer(.28).timeout
	else:
		await get_tree().create_timer(.24).timeout
	check(router._menu.visible and UIState.selected_vehicle_id == "inferno_rs" and UIState.selected_color_id == "white", "Garage confirmation updates Main Menu and persists paint")

	pick(&"multiplayer_lobby")
	var lobby: Control = router._multiplayer
	check(LOBBY.MAX_PLAYERS == 2 and LOBBY.MIN_PLAYERS == 2 and not lobby.demo.visible, "1v1 capacity and development panel hidden")
	await frame("05_multiplayer_entry")
	await lobby._connect_room(false)
	check(lobby.room.players.size() == 1 and lobby.start.disabled, "waiting room requires the second player")
	await frame("06_multiplayer_waiting")
	lobby._copy()
	check(lobby.room_notice.text.contains(lobby.room.code), "copy feedback retains the room code")
	lobby._invite()
	check(lobby.scrim.visible, "invite opens the local preview")
	lobby.popup.cancelled.emit()
	await get_tree().create_timer(.20).timeout
	lobby.service.simulate_join()
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()
	check(not lobby.start.disabled and lobby.room.players.size() == 2, "ready 1v1 room starts")
	await frame("07_multiplayer_lobby")
	lobby.configure_button.pressed.emit()
	check(router._race != null and not router._race.read_only, "host can configure")
	await frame("08_race_configuration")
	router._race.back_requested.emit()
	check(lobby.room.players.all(func(p: Dictionary): return p.ready), "unchanged configuration preserves readiness")
	lobby.start.pressed.emit()
	var preview := freeze_preview()
	preview.provider.advance(12)
	await frame("12_multiplayer_hud")
	preview.provider.demo_finish_as(preview.provider.state.local_id)
	await frame("14_victory")
	check(router._results.heading.text == "VICTORY", "correct local victory")
	router._results.return_to_lobby_requested.emit()
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()
	lobby.start.pressed.emit()
	preview = freeze_preview()
	preview.provider.advance(8)
	preview.provider.demo_finish_as(preview.provider.state.players[1].id)
	await frame("15_defeat")
	check(router._results.heading.text == "DEFEAT", "correct local defeat")
	router._results.return_to_main_menu_requested.emit()
	await get_tree().process_frame

	for i in range(TRACKS.TRACKS.size()):
		var mode: String = ["circuit", "sprint", "time_trial"][i]
		pick(&"race_configuration")
		router._race._select_track(TRACKS.TRACKS[i].id)
		router._race._select_mode(mode)
		if mode == "time_trial":
			router._race._set_limit(180)
		router._race.confirm.pressed.emit()
		preview = freeze_preview()
		preview.provider.advance(12)
		await frame("%02d_%s_hud" % [9 + i, mode])
		check(preview.provider.state.configuration.mode_id == mode, "solo HUD mode " + mode)
		if mode == "circuit":
			preview.hud.toggle_pause()
			await frame("13_pause")
			preview.hud.toggle_pause()
		preview.provider.advance(preview.provider.duration + 4)
		check(router._results != null, "completed solo " + mode)
		if mode == "circuit":
			await frame("16_single_player_results")
		router._results.return_to_main_menu_requested.emit()
		await get_tree().process_frame

	pick(&"settings")
	await frame("17_settings")
	var settings: Control = router._settings
	settings._select("LANGUAGE")
	settings._change("language", "ar")
	settings.apply()
	check(TranslationServer.get_locale() == "ar", "language changed through Settings")
	var arabic: Control = router._settings
	arabic._select("AUDIO")
	await frame("18_arabic_interface")
	arabic.back_requested.emit()
	await get_tree().process_frame

	pick(&"ai_assistant")
	var assistant: Control = router._assistant
	assistant.provider.delay = .1
	check(assistant.submit("اشرح إحصائيات سيارتي المختارة."), "Arabic coach accepts local query")
	await get_tree().create_timer(.35).timeout
	check(assistant.history.size() == 3 and "INFERNO RS" in str(assistant.history.back().message), "coach uses the saved vehicle and selected language")
	await frame("19_fusion_ai_conversation")
	assistant._back()
	router.hide()

	for i in range(TRACKS.TRACKS.size()):
		var track: String = TRACKS.TRACKS[i].id
		var demo: Node2D = load("res://scenes/demos/%s_tileset_demo.tscn" % track).instantiate()
		add_child(demo)
		await frame("%02d_tiles_%s" % [20 + i, track])
		remove_child(demo)
		demo.queue_free()
		await get_tree().process_frame
	await stop()

func pick(id: StringName) -> void:
	if id == &"ai_assistant":
		router._menu._assistant_button.pressed.emit()
	else:
		router._menu._navigation.buttons[id].pressed.emit()

func freeze_preview() -> Node2D:
	var view: Node2D = router._preview
	check(view != null and view.dev_panel == null, "preview opened with normal controls")
	view.set_process(false)
	return view

func inspect_scenes(folder: String) -> void:
	for subfolder in DirAccess.get_directories_at(folder):
		inspect_scenes(folder.path_join(subfolder))
	for entry in DirAccess.get_files_at(folder):
		if entry.ends_with(".tscn"):
			check(ResourceLoader.load(folder.path_join(entry)) is PackedScene, "resource " + entry, false)

func frame(name: String) -> void:
	if not graphical:
		await get_tree().create_timer(.38 if name.contains("garage") else .02).timeout
		return
	await get_tree().create_timer(1.15 if name.begins_with("01_") else .75).timeout
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	var out := ProjectSettings.globalize_path("res://qa_screens/final")
	DirAccess.make_dir_recursive_absolute(out)
	var file := "%s_%dx%d.jpg" % [name, shot.get_width(), shot.get_height()]
	check(shot.save_jpg(out.path_join(file), .94) == OK, "captured " + file)

func check(ok: bool, description: String, verbose := true) -> void:
	if not ok:
		push_error("FAIL: " + description)
		get_tree().quit(1)
		assert(ok, description)
	elif verbose:
		print("PASS: " + description)

func stop() -> void:
	await GameAudio.stop_and_flush()
	print("FINAL QA PASSED")
	get_tree().quit()

