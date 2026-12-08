extends Node

const GAME := preload("res://scenes/main/main.tscn")
var router: Control
var graphical: bool
var dimensions: Vector2i

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	check(ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/phase8_qa/"), "Isolated profile")
	graphical = DisplayServer.get_name() != "headless"
	var args := OS.get_cmdline_user_args()
	if "--verify-persistence" in args:
		check(GameSettings.saved.master == 62 and GameSettings.saved.keys.race_pause == KEY_P and GameSettings.saved.language == "ar", "Audio, bindings and language survive process restart")
		check(InputMap.action_get_events("race_pause")[0].physical_keycode == KEY_P, "Saved binding restored to InputMap")
		get_tree().quit()
		return
	dimensions = DisplayServer.window_get_size()
	router = GAME.instantiate()
	add_child(router)
	var loadout := UIState.local_loadout()
	var race := UIState.solo_race()
	await capture("14_main_menu")
	router._menu._navigation.buttons[&"settings"].pressed.emit()
	var settings: Control = router._settings
	check(settings.visible and not router._menu.visible, "Settings opens from Main Menu")
	await capture("01_audio")
	var slider: HSlider = settings.content.find_children("*", "HSlider", true, false)[0]
	var mute: CheckButton = settings.content.find_children("*", "CheckButton", true, false)[0]
	slider.value = 45
	mute.button_pressed = true
	check(AudioServer.is_bus_mute(0) and is_equal_approx(AudioServer.get_bus_volume_db(0), linear_to_db(0.45)), "Immediate preview reaches Master bus")
	settings._discard()
	check(not AudioServer.is_bus_mute(0) and is_zero_approx(AudioServer.get_bus_volume_db(0)), "Cancel restores audio")
	settings._sample("Music")
	check(settings.player.bus == "Music" and settings.player.stream != null, "Music sample")
	settings._sample("SFX")
	check(settings.player.bus == "SFX", "SFX sample")
	settings._select("GRAPHICS")
	await capture("02_graphics")
	settings._change("particles", 0)
	settings._change("quality", 0)
	settings._change("glow", 0)
	settings._change("motion", false)
	settings._change("animate", false)
	settings._change("vsync", false)
	settings._change("fps", 120)
	settings.apply()
	check(Engine.max_fps == 120 and not GameSettings.live.motion and not GameSettings.live.animate and GameSettings.live.glow == 0, "Graphics settings applied to runtime")
	if graphical:
		check(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED, "VSync disabled")
	settings._select("DISPLAY")
	await capture("03_display")
	var previous := GameSettings.window_snapshot()
	settings.display_timeout_seconds = 2
	settings._change("fullscreen", true)
	settings.apply()
	check(settings.modal.visible, "Display confirmation opened")
	if graphical:
		check(get_tree().root.mode == Window.MODE_FULLSCREEN, "Fullscreen applied")
	await capture("08_display_confirmation", true)
	await get_tree().create_timer(2.1).timeout
	check(settings.display_snapshot.is_empty() and not GameSettings.saved.fullscreen, "Fullscreen timeout restored settings")
	if graphical:
		check(GameSettings.window_snapshot() == previous, "Timeout restored actual window")
	settings._change("resolution", Vector2i(1280, 720))
	settings.apply()
	settings.modal.dialog.confirmed.emit()
	check(GameSettings.saved.resolution == Vector2i(1280,720), "Window resolution persisted only after confirmation")
	if graphical:
		check(get_tree().root.mode == Window.MODE_WINDOWED and get_tree().root.size == GameSettings.windowed_size(Vector2i(1280,720)), "Windowed mode and selected size applied")
		GameSettings.restore_display(previous)
		await get_tree().create_timer(0.30).timeout
	settings._select("CONTROLS")
	await capture("04_controls")
	settings._listen("race_pause")
	await capture("05_key_rebinding")
	bind(settings, KEY_W)
	check(settings.draft.keys.race_pause == KEY_ESCAPE and "already assigned" in settings.status.text, "Duplicate rejected")
	settings._listen("race_pause")
	bind(settings, KEY_ESCAPE)
	check(settings.listening.is_empty() and settings.draft.keys.race_pause == KEY_ESCAPE, "Escape cancels rebinding")
	settings._listen("race_pause")
	bind(settings, KEY_P)
	settings.apply()
	check(InputMap.action_get_events("race_pause")[0].physical_keycode == KEY_P, "New binding applied")
	settings._reset_keys()
	check(settings.draft.keys.race_pause == KEY_ESCAPE and GameSettings.saved.keys.race_pause == KEY_P, "Default controls are staged")
	settings._discard()
	settings._select("LANGUAGE")
	await capture("06_language")
	settings._change("language", "ar")
	settings.apply()
	check(settings.rtl and TranslationServer.translate("AUDIO") == "الصوت", "Arabic translation and direction enabled")
	await capture("07_arabic")
	settings._reset_prompt()
	settings.modal.dialog.confirmed.emit()
	check(settings.draft == GameSettings.DEFAULTS and GameSettings.saved.language == "ar", "Factory reset stages changes")
	settings._discard()
	settings._change("language","en")
	settings.apply()
	settings._change("master",15)
	settings._back()
	check(settings.modal.visible, "Back prompts on unsaved changes")
	settings.modal.dialog.confirmed.emit()
	check(router._settings == null and float(AudioServer.get_bus_volume_db(0)) == 0.0, "Discard on Back restores preview")
	check(UIState.local_loadout() == loadout and UIState.solo_race() == race, "Garage and race data preserved")

	router._on_screen_requested(&"ai_assistant")
	var ai: Control = router._assistant
	check(ai.history.size() == 1 and ai.editor.has_focus(), "Assistant welcome and input focus")
	await capture("09_assistant_welcome")
	check(not ai.submit("  ") and not ai.submit("x".repeat(481)), "Empty and overlength rejected")
	ai.provider.delay = 1.2 if graphical else 0.1
	var question: Button
	for node in ai.find_children("*", "Button", true, false):
		if node.text == ai.QUESTIONS[0]:
			question = node
	check(question != null, "Suggested questions are native buttons")
	question.grab_focus()
	await capture("11_suggested_questions")
	question.pressed.emit()
	check(ai.pending != 0 and ai.send.disabled and not ai.submit("duplicate"), "Suggested question triggers loading once")
	await capture("12_typing")
	await response(ai)
	check(ai.history.size() == 3 and "speed" in str(ai.history.back().message).to_lower(), "Catalog-based speed recommendation returned")
	ai.editor.text = "Which track is the most difficult?"
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	ai.editor._gui_input(enter)
	await response(ai)
	check(str(ai.history.back().message).contains("Hard"), "Catalog-based track answer via composer")
	await capture("10_chat")
	ai.provider.next_fault = "error"
	ai.submit("How does Nitro work?")
	await response(ai)
	check(ai.retry.visible and ai.notice.text.contains("unavailable"), "Error appears with retry")
	await capture("13_error_retry")
	var count: int = ai.history.size()
	ai.retry.pressed.emit()
	await response(ai)
	check(ai.history.size() == count + 1 and str(ai.history.back().message).contains("Nitro"), "Retry appends reply without duplicating question")
	ai.provider.delay = 0.08
	ai.provider.next_fault = "timeout"
	ai.submit("Explain race modes")
	await response(ai)
	check(ai.notice.text.contains("timed out"), "Timeout surfaced")
	check(ai.submit("x".repeat(480)), "Maximum-length question accepted")
	await response(ai)
	await get_tree().process_frame
	await get_tree().process_frame
	check(ai.scroll.scroll_vertical > 0 and ai.scroll.get_h_scroll_bar().max_value <= ai.scroll.size.x, "History scrolls vertically with wrapped content")
	count = ai.history.size()
	ai.submit("1v1?")
	ai._back()
	check(not ai.visible and ai.pending == 0 and ai.provider.pending == 0, "Leaving cancels in-flight request")
	router._on_screen_requested(&"ai_assistant")
	check(ai.history.size() == count + 1, "Reopening preserves conversation")
	ai._clear_prompt()
	ai.modal.dialog.confirmed.emit()
	check(ai.history.size() == 1, "Confirmed clear restores welcome")
	ai._back()

	router._menu._navigation.buttons[&"race_configuration"].pressed.emit()
	router._race.confirm.pressed.emit()
	var preview: Node2D = router._preview
	preview.set_process(false)
	preview.provider.advance(8)
	var hotkey := InputEventKey.new()
	hotkey.physical_keycode = KEY_P
	hotkey.pressed = true
	Input.parse_input_event(hotkey)
	await get_tree().process_frame
	hotkey = hotkey.duplicate()
	hotkey.pressed = false
	Input.parse_input_event(hotkey)
	check(preview.hud.pause_open, "Rebound Pause is operational")
	preview.hud.settings_action.pressed.emit()
	var elapsed: float = preview.provider.state.elapsed
	preview.provider.advance(10)
	check(router._settings.race_mode == "solo" and preview.provider.state.elapsed == elapsed, "Solo stays paused behind Settings")
	await capture("15_pause_settings")
	router._settings.back_requested.emit()
	check(preview.hud.visible and preview.hud.pause_open, "Returning restores Pause UI")
	preview.hud.toggle_pause()
	preview.provider.advance(preview.provider.duration + 4.0)
	check(router._results != null, "Solo results after returning from Settings")
	await capture("16_solo_results")
	router._results.return_to_main_menu_requested.emit()

	router._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	var lobby: Control = router._multiplayer
	await lobby._connect_room(false)
	lobby.service.simulate_join()
	lobby._toggle_ready()
	lobby.service.simulate_remote_ready()
	lobby.start.pressed.emit()
	preview = router._preview
	preview.set_process(false)
	preview.provider.advance(8)
	preview.hud.toggle_pause()
	preview.hud.settings_action.pressed.emit()
	elapsed = preview.provider.state.elapsed
	preview.provider.advance(3)
	check(router._settings.race_mode == "multiplayer" and preview.provider.state.elapsed > elapsed, "Multiplayer keeps progressing with Settings open")
	router._settings._change("mute", true)
	preview.provider.demo_finish_as(preview.provider.state.local_id)
	check(router._settings == null and router._results.visible and not AudioServer.is_bus_mute(0), "Race finish closes Settings and reverts preview")
	await capture("17_victory")
	router._results.return_to_main_menu_requested.emit()

	var persistence := GameSettings.saved.duplicate(true)
	persistence.master = 62
	persistence.language = "ar"
	check(GameSettings.commit(persistence) == OK and GameSettings.read_settings() == persistence, "Serialized preferences round-trip")
	await GameAudio.stop_and_flush()
	print("PHASE 8 QA PASSED")
	get_tree().quit()

func response(ai: Control) -> void:
	for attempt in range(50):
		if ai.pending == 0:
			return
		await get_tree().create_timer(0.05).timeout
	check(false, "Provider replied within QA deadline")

func bind(settings: Control, code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	settings._input(event)

func capture(name: String, alternate_size := false) -> void:
	if not graphical:
		await get_tree().process_frame
		return
	await get_tree().create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var folder := ProjectSettings.globalize_path("res://qa_screens/phase8")
	DirAccess.make_dir_recursive_absolute(folder)
	var suffix := "%dx%d" % [dimensions.x,dimensions.y]
	var filename := "%s_%s.png" % [name,suffix]
	check(alternate_size or frame.get_size() == dimensions, "Expected rendered size for " + filename)
	check(frame.save_png(folder.path_join(filename)) == OK, "Captured " + filename)

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("FAIL: " + message)
		get_tree().quit(1)
		assert(condition, message)
	print("PASS: " + message)

