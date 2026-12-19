extends Node
## Run TwoInstances.tscn once with F6. Only the host launches a child.
const MAIN := preload("res://scenes/main/main.tscn")
const HOST := "--racefusion-local-host"
const GUEST := "--racefusion-local-guest"

func _ready() -> void:
	if not OS.has_feature("editor"):
		push_error("Run TwoInstances.tscn from the Godot editor.")
		get_tree().quit(1)
		return
	# An embedded editor window overrides game positioning. Start a standalone pair.
	if HOST not in OS.get_cmdline_user_args() and GUEST not in OS.get_cmdline_user_args():
		if _launch(HOST) < 0:
			push_error("Could not launch the local host.")
			get_tree().quit(1)
		else:
			get_tree().quit()
		return
	# Wait for saved display settings before arranging windows.
	await get_tree().process_frame
	var guest := GUEST in OS.get_cmdline_user_args()
	var window := get_window()
	window.title = "RaceFusion - Guest" if guest else "RaceFusion - Host"
	if DisplayServer.get_name() != "headless" and not window.is_embedded():
		var area := DisplayServer.screen_get_usable_rect(window.current_screen)
		var half := floori(area.size.x / 2.0)
		var width := mini(half - 32, floori((area.size.y - 90) * 16.0 / 9.0))
		window.mode = Window.MODE_WINDOWED
		window.size = Vector2i(width, floori(width * 9.0 / 16.0))
		window.position = area.position + Vector2i(16 + (half if guest else 0), floori((area.size.y - window.size.y) / 2.0))
	var game := MAIN.instantiate()
	add_child(game)
	game._on_screen_requested(&"multiplayer_lobby")
	var lobby: Control = game._multiplayer
	lobby.code_input.text = "127.0.0.1"
	await lobby._connect_room(guest, "127.0.0.1")
	if guest or RaceNet.room.is_empty():
		return
	# Wait until create_server succeeds so the guest cannot join another host.
	if _launch(GUEST) < 0:
		lobby.room_notice.text = "Guest launch failed. Start a second game and join 127.0.0.1."

func _launch(role: String) -> int:
	var args := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"),
		"res://TwoInstances.tscn", "--", role])
	return OS.create_process(OS.get_executable_path(), args)
