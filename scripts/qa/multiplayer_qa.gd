extends Control

const PROJECT := preload("res://scenes/main/main.tscn")
const RULES := preload("res://scripts/lobby/lobby_rules.gd")
var router: Control
var screen: Control
var dimensions := ""
var rendered := false

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	rendered = DisplayServer.get_name() != "headless"
	router = PROJECT.instantiate()
	add_child(router)
	await get_tree().process_frame
	await capture("main_menu")
	router._menu._navigation.buttons[&"car_selection"].pressed.emit()
	var garage: Control = router._garage
	await capture("garage")
	var original_id := UIState.selected_vehicle_id
	var original_color := UIState.selected_color_id
	var config := ConfigFile.new()
	var save_dir := ProjectSettings.globalize_path("user://")
	check(DirAccess.dir_exists_absolute(save_dir), "Godot has a user data directory")
	check(config.save("user://phase4_qa_probe.cfg") == OK, "user:// can be written")
	check(config.load("user://phase4_qa_probe.cfg") == OK, "user:// can be reopened")
	DirAccess.remove_absolute(save_dir.path_join("phase4_qa_probe.cfg"))
	garage._cycle_vehicle(1)
	garage._select_paint("yellow")
	check(garage._pending_color_id == "yellow" and garage._pending_vehicle_id != original_id, "Garage vehicle and paint selection")
	garage._on_back_pressed()
	check(garage._scrim.visible, "Garage unsaved confirmation")
	garage._discard_and_back()
	check(UIState.selected_vehicle_id == original_id and UIState.selected_color_id == original_color, "Garage preserves saved loadout after discard")
	router._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	screen = router._multiplayer
	check(screen.entry.visible and router._menu.visible == false, "Main Menu routes to Multiplayer Entry")
	await capture("entry")
	for example in [["", "Enter a room code."], ["ABCDE!", "Use exactly six letters or digits."],
			["AAAAAA", "Room not found."], ["FULL02", "Room is full."]]:
		screen.code_input.text = example[0]
		await screen._connect_room(true)
		check(screen.entry_notice.text.begins_with(example[1]), "Join feedback: " + example[1])
	await screen._connect_room(false)
	check(screen.room.code.length() == 6 and screen.room.host_id == screen.room.local_id, "Create room as host")
	check(screen.cards.size() == 2 and screen.room_status.text.begins_with("1/2") and screen.start.disabled, "Waiting state and start gate")
	await capture("waiting")
	if rendered:
		var clipboard := DisplayServer.clipboard_get()
		screen._invite()
		check(screen.scrim.visible, "Invite opens the share-code dialog")
		screen.popup.confirmed.emit()
		check(DisplayServer.clipboard_get() == screen.room.code, "Room code copied to clipboard")
		DisplayServer.clipboard_set(clipboard)
		await get_tree().create_timer(0.20).timeout
	screen.service.simulate_join()
	check(screen.room_status.text.begins_with("2/2"), "Opponent join updates count")
	check(screen.room.players[0].vehicle_id == original_id and screen.room.players[0].paint_id == original_color,
		"Lobby uses the Garage loadout")
	screen.service.simulate_join()
	check(screen.room.players.size() == 2 and screen.room_notice.text.begins_with("Room is full"), "Capacity enforced")
	screen._toggle_ready()
	check(screen.start.disabled, "One ready racer cannot start")
	await capture("mixed_ready")
	screen.service.simulate_remote_ready()
	check(not screen.start.disabled, "Both ready racers can start under host")
	await capture("both_ready")
	var started: Array[Dictionary] = []
	screen.start_race_requested.connect(func(value: Dictionary): started.append(value))
	screen.start.pressed.emit()
	check(started.size() == 1 and router._preview != null, "Start emits the room snapshot and opens the race preview")
	router._preview.return_requested.emit()
	await get_tree().create_timer(0.20).timeout
	var invalid: Dictionary = screen.room.duplicate(true)
	invalid.settings = {}
	check(not RULES.start_reason(invalid).is_empty(), "Invalid settings prevent start")
	screen.configure_button.pressed.emit()
	var configuration: Control = router._race
	check(configuration.visible and not configuration.read_only, "Configure Race opens the host editor")
	configuration._select_track("port_after_dark")
	configuration.confirm.pressed.emit()
	await get_tree().create_timer(0.20).timeout
	check(screen.start.disabled and not screen.room.players[0].ready and not screen.room.players[1].ready, "Settings reset both racers")
	screen.service.simulate_departure(false)
	check(screen.room_status.text.begins_with("1/2") and screen.cards[1].waiting, "Opponent leave vacates slot")
	screen.service.simulate_join()
	screen.service.simulate_departure(true)
	check(screen.start.disabled and screen.cards[1].waiting and screen.room_notice.text.contains("disconnected"), "Opponent disconnect disables start")
	screen._ask_leave()
	check(screen.scrim.visible, "Leave opens confirmation")
	screen.popup.confirmed.emit()
	check(screen.room.is_empty() and screen.entry.visible, "Leave returns to Entry")
	screen.code_input.text = " neon01 "
	await screen._connect_room(true)
	check(screen.start.disabled and screen.room.host_id != screen.room.local_id, "Guest permissions")
	screen.configure_button.pressed.emit()
	check(router._race.read_only, "Guest settings are read-only")
	router._race._cancel()
	screen._toggle_ready()
	screen.service.simulate_remote_ready()
	check(screen.start.disabled, "Ready guest still cannot start")
	await capture("guest")
	screen.service.simulate_departure(true)
	check(screen.start.disabled and screen.ready_button.disabled and screen.room_status.text.contains("HOST DISCONNECTED"), "Host disconnection")
	screen.service.leave_room()
	screen._back()
	check(router._menu.visible, "Entry returns to Main Menu")
	await GameAudio.stop_and_flush()
	print("PHASE 4 QA PASSED")
	get_tree().quit()

func capture(name: String) -> void:
	if not rendered:
		return
	await get_tree().create_timer(1.45).timeout
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	dimensions = "%dx%d" % [picture.get_width(), picture.get_height()]
	var folder := ProjectSettings.globalize_path("res://qa_screens/phase4")
	DirAccess.make_dir_recursive_absolute(folder)
	check(picture.save_png(folder.path_join(name + "_" + dimensions + ".png")) == OK, "Captured " + name + " " + dimensions)

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error("FAIL: " + message)
		get_tree().quit(1)
		assert(condition, message)
	print("PASS: " + message)

