extends Node

const GAME := preload("res://scenes/main/main.tscn")
const THEMED := ["neon_district", "port_after_dark", "midnight_ridge"]
const ROADS := preload("res://resources/tilesets/racing_road_tileset.tres")
const SIDES := [TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_RIGHT_SIDE,
	TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_LEFT_SIDE]
const KEYS := ["surface_type", "is_drivable", "traction_multiplier", "speed_multiplier", "is_hazard", "is_track_boundary"]
var router: Control
var graphical := false

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	check(ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/phase9_qa/"), "Isolated save profile")
	graphical = DisplayServer.get_name() != "headless"
	test_atlas(ROADS, 41)
	for track: String in THEMED:
		var tiles: TileSet = load("res://resources/tilesets/%s_tileset.tres" % track)
		test_atlas(tiles, 42)
		var demo := load("res://scenes/demos/%s_tileset_demo.tscn" % track).instantiate() as Node2D
		add_child(demo)
		check(demo.get_node("Ground").get_used_cells().size() == 324 and demo.get_node("Boundaries") is TileMapLayer, track + " layers loaded")
		var layer: TileMapLayer = demo.get_node("Road")
		var test_cell := Vector2i(2,2)
		var data := layer.get_cell_tile_data(test_cell)
		check(data.get_custom_data("surface_type") == "asphalt" and data.get_custom_data("is_drivable"), track + " road metadata")
		check(data.get_terrain_peering_bit(SIDES[1]) == 0 and data.get_terrain_peering_bit(SIDES[2]) == 0 and data.get_terrain_peering_bit(SIDES[0]) == -1, track + " curve connects east and south")
		check(layer.get_cell_atlas_coords(Vector2i(12,2)) == Vector2i(6,1), track + " T junction")
		var fixture: Array[Vector2i] = [Vector2i(28,2), Vector2i(29,2), Vector2i(30,2)]
		layer.set_cells_terrain_connect(fixture,0,0,false)
		check(layer.get_cell_atlas_coords(fixture[1]) == Vector2i(2,1), "Terrain brush picks horizontal strip")
		layer.set_cells_terrain_connect(fixture,0,-1,false)
		check(layer.get_cell_source_id(fixture[1]) == -1, "Terrain brush erases outside demo")
		check(demo.get_node("Boundaries").get_cell_tile_data(Vector2i(7,1)).get_custom_data("is_track_boundary"), "Boundary metadata")
		var themed_ground: TileMapLayer = demo.get_node("Ground")
		check(themed_ground.get_cell_tile_data(Vector2i(23,10)).terrain == 1, "Themed terrain painted on ground")
		await capture("tiles_" + track)
		demo.queue_free()
		await get_tree().process_frame

	var bench := load("res://scenes/demos/asset_workbench.tscn").instantiate() as Control
	add_child(bench)
	bench._inspect(Vector2i(2,1))
	check(bench.details.get_child_count() == 7, "Workbench reads all metadata")
	await capture("tileset_terrain_and_components")
	bench._inspect(Vector2i(4,4))
	await capture("tileset_boundary_data")
	bench.queue_free()
	await get_tree().process_frame

	var en := GameSettings.DEFAULTS.duplicate(true)
	check(GameSettings.commit(en) == OK and TranslationServer.get_locale() == "en", "English default")
	router = GAME.instantiate()
	add_child(router)
	await capture("menu_en")
	var instances: Array[AudioStreamPlayer] = GameAudio.decks
	var menu_deck: AudioStreamPlayer = instances[GameAudio.active]
	check(GameAudio.current == "menu" and menu_deck.stream is AudioStreamWAV and menu_deck.bus == &"Music" and (not graphical or menu_deck.playing), "Menu music playing on Music")
	if graphical:
		await check_signal(&"Music")
	router._menu._navigation.buttons[&"car_selection"].pressed.emit()
	check(GameAudio.decks[GameAudio.active] == menu_deck and GameAudio.current == "menu", "Garage shares the playing menu track")
	await capture("garage_en")
	router._garage.back_to_menu.emit()
	var settings := en.duplicate(true)
	settings.music = 35
	settings.sfx = 0
	settings.mute = true
	settings.language = "ar"
	settings.motion = false
	check(GameSettings.commit(settings) == OK, "Save applied settings")
	check(AudioServer.is_bus_mute(0) and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), "Master mute and zero SFX")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")), linear_to_db(0.35)), "Independent Music gain")
	check(GameSettings.read_settings().language == "ar" and TranslationServer.get_locale() == "ar", "Arabic activated and persists")
	settings.mute = false
	settings.sfx = 85
	GameSettings.commit(settings)
	var next: int = GameAudio.next_voice
	GameAudio.cue("notification")
	check(GameAudio.voices[next].bus == &"SFX" and GameAudio.voices[next].stream is AudioStreamWAV and (not graphical or GameAudio.voices[next].playing), "UI cue playing on SFX")
	if graphical:
		await check_signal(&"SFX")
	for key in ["THE GARAGE", "READY UP", "RACE CONFIGURATION", "RACE TIMER", "VICTORY", "CLEAR CONVERSATION", "LEAVE RACE?"]:
		check(TranslationServer.translate(key) != key, "Arabic key: " + key)
	check(GameSettings.arabic_font.has_char(0x0639), "Bundled Arabic font has Arabic glyphs")
	await capture("menu_ar")
	router._menu._navigation.buttons[&"car_selection"].pressed.emit()
	await capture("garage_ar")
	router._garage.back_to_menu.emit()

	router._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	var lobby: Control = router._multiplayer
	await capture("multiplayer_entry_ar")
	await lobby._connect_room(false)
	lobby.service.simulate_join()
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()
	check(GameAudio.active == instances.find(menu_deck), "Lobby retains menu deck")
	await capture("lobby_ar")
	lobby.configure_button.pressed.emit()
	check(router._race != null, "Host configuration is still available")
	await capture("race_configuration_ar")
	router._race.back_requested.emit()
	lobby.start.pressed.emit()
	var preview: Node2D = router._preview
	preview.set_process(false)
	preview.provider.advance(8)
	check(GameAudio.current == "race" and GameAudio.previous_track == "menu", "Race music crossfade requested")
	await capture("hud_ar")
	preview.hud.toggle_pause()
	await capture("pause_ar")
	preview.hud.settings_action.pressed.emit()
	check(GameAudio.current == "race", "Settings overlay preserves race music")
	await capture("settings_ar")
	router._settings.back_requested.emit()
	preview.provider.demo_finish_as(preview.provider.state.local_id)
	await capture("results_ar")
	await get_tree().create_timer(.7).timeout
	check(GameAudio.current == "results" and (not graphical or (instances[GameAudio.active].playing and not instances[1 - GameAudio.active].playing)), "Crossfade leaves a single Results track")
	router._preview_to_menu()

	router._on_screen_requested(&"ai_assistant")
	var ai: Control = router._assistant
	ai.provider.delay = .14
	check(ai.submit("أي سيارة سرعتها القصوى أعلى؟"), "Arabic message submitted")
	await get_tree().create_timer(.27).timeout
	check(ai.history.size() == 3 and str(ai.history.back().message).begins_with("تتصدّر") and "VORTEX GT" in str(ai.history.back().message), "Localized reply uses catalog data")
	await capture("assistant_ar")
	ai.provider.next_fault = "error"
	ai.submit("كيف يعمل النيترو؟")
	await get_tree().create_timer(.27).timeout
	check(ai.retry.visible and str(ai.notice.text).contains("غير متاحة"), "Localized mock error")
	ai.retry.pressed.emit()
	await get_tree().create_timer(.27).timeout
	check(str(ai.history.back().message).contains("النيترو"), "Arabic retry")
	ai._back()

	if "--all-en" in OS.get_cmdline_user_args():
		GameSettings.commit(en)
		await english_tour()
	await GameAudio.stop_and_flush()
	print("PHASE 9 QA PASSED")
	get_tree().quit()

func english_tour() -> void:
	router._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	var lobby: Control = router._multiplayer
	await capture("multiplayer_entry_en")
	await lobby._connect_room(false)
	lobby.service.simulate_join()
	await capture("lobby_en")
	router._return_to_menu()
	router._menu._navigation.buttons[&"race_configuration"].pressed.emit()
	await capture("race_configuration_en")
	router._race.confirm.pressed.emit()
	var preview: Node2D = router._preview
	preview.set_process(false)
	preview.provider.advance(5)
	await capture("hud_en")
	preview.hud.toggle_pause()
	await capture("pause_en")
	preview.hud.settings_action.pressed.emit()
	await capture("settings_en")
	router._settings.back_requested.emit()
	preview.hud.toggle_pause()
	preview.provider.advance(preview.provider.duration + 4)
	await capture("results_en")
	router._results.return_to_main_menu_requested.emit()
	router._on_screen_requested(&"ai_assistant")
	router._assistant._clear()
	await capture("assistant_en")
	router._assistant._back()

func check_signal(bus: StringName) -> void:
	var bus_index := AudioServer.get_bus_index(bus)
	var slot := AudioServer.get_bus_effect_count(bus_index)
	var recorder := AudioEffectCapture.new()
	AudioServer.add_bus_effect(bus_index, recorder)
	if bus == &"SFX":
		GameAudio.cue("victory")
	await get_tree().create_timer(.25).timeout
	var samples := recorder.get_buffer(recorder.get_frames_available())
	var peak := 0.0
	for sample in samples:
		peak = maxf(peak, absf(sample.x))
	AudioServer.remove_bus_effect(bus_index, slot)
	check(peak > 0.0003, "Nonzero mixed output on " + str(bus))

func test_atlas(tiles: TileSet, count: int) -> void:
	check(tiles != null and tiles.tile_size == Vector2i(64,64), "TileSet has 64 px grid")
	var atlas := tiles.get_source(0) as TileSetAtlasSource
	check(atlas.texture_region_size == tiles.tile_size and atlas.texture.get_size() == Vector2(512,384) and atlas.get_tiles_count() == count, "Atlas regions and tile count")
	check(tiles.get_terrain_sets_count() == 1 and tiles.get_terrain_set_mode(0) == TileSet.TERRAIN_MODE_MATCH_SIDES and tiles.get_terrains_count(0) == 2, "Terrain configuration")
	check(tiles.get_custom_data_layers_count() == KEYS.size(), "Six metadata fields")
	for index in range(KEYS.size()):
		check(tiles.get_custom_data_layer_name(index) == KEYS[index], "Metadata name: " + KEYS[index])
	for cell_index in range(32):
		@warning_ignore("integer_division")
		var entry := atlas.get_tile_data(Vector2i(cell_index % 8,cell_index / 8),0)
		@warning_ignore("integer_division")
		var terrain: int = cell_index / 16
		check(entry.terrain == terrain, "Terrain assignment " + str(cell_index), false)
		for direction in range(SIDES.size()):
			var expected := terrain if (cell_index & (1 << direction)) else -1
			check(entry.get_terrain_peering_bit(SIDES[direction]) == expected, "Terrain mask " + str(cell_index), false)

func capture(name: String) -> void:
	if not graphical:
		await get_tree().process_frame
		return
	await get_tree().create_timer(.94 if name.begins_with("menu") else .57).timeout
	await RenderingServer.frame_post_draw
	var view := get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://qa_screens/phase9")
	DirAccess.make_dir_recursive_absolute(dir)
	var filename := "%s_%dx%d.jpg" % [name,view.get_width(),view.get_height()]
	check(view.save_jpg(dir.path_join(filename),.93) == OK, "Captured " + filename)

func check(condition: bool, description: String, verbose := true) -> void:
	if not condition:
		push_error("FAIL: " + description)
		get_tree().quit(1)
		assert(condition, description)
	elif verbose:
		print("PASS: " + description)

