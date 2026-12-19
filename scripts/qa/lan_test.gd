extends Node

func _ready():
	var game = preload("res://scenes/main/main.tscn").instantiate()
	add_child(game)
	game._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	var host := "--host" in OS.get_cmdline_user_args()
	var lobby = game._multiplayer
	lobby._connect_room(not host, "127.0.0.1")
	while RaceNet.room.get("players", []).size() != 2:
		await get_tree().process_frame
	print("LOBBY ", RaceNet.room.local_id)
	if "--drop-host" in OS.get_cmdline_user_args():
		if host:
			RaceNet.set_ready(true)
			var settings := RaceNet.RACE.build("neon_chaos", "circuit", 5, 0, "multiplayer")
			var accepted := RaceNet.configure(settings)
			assert(accepted and not RaceNet.room.players[0].ready)
		while RaceNet.room.settings.track_id != "neon_chaos":
			await get_tree().process_frame
		print("TRACK ", RaceNet.room.settings.track_id)
	lobby._toggle_ready()
	if host:
		while lobby.start.disabled:
			await get_tree().process_frame
		lobby._start_race()
	while not RaceNet.running:
		await get_tree().process_frame
	var race = game._preview
	var remote: String = RaceNet.room.players[1].id
	var car = race.sprites[remote]
	var origin: Vector2 = car.position
	print("GRID ", RaceNet.session, " ", origin)
	if not host:
		Input.action_press("accelerate")
	while car.position.distance_to(origin) < 12:
		await get_tree().physics_frame
	print("MOTION ", car.position)
	if "--drop-host" in OS.get_cmdline_user_args():
		if host:
			await get_tree().create_timer(0.5).timeout
			RaceNet.leave_room()
		else:
			while RaceNet.running:
				await get_tree().process_frame
			assert(lobby.visible and lobby.entry.visible)
			print("HOST LOSS OK")
		get_tree().quit()
		return
	if host:
		await get_tree().create_timer(0.35).timeout
		# Use real Area2D signals. Only the test moves the car between gates.
		for gate in ["Checkpoint2", "Checkpoint1", "Checkpoint2", "Checkpoint3", "StartFinish"]:
			car.global_position = race.world.get_node("Gates/" + gate).global_position
			for tick in 4:
				await get_tree().physics_frame
	while game.last_race_result.is_empty():
		await get_tree().process_frame
	var result: Dictionary = game.last_race_result
	assert(result.winner_id == remote and result.local_id == RaceNet.room.local_id)
	print("WINNER ", result.winner_id, " ", result.elapsed)
	game._close_preview()
	if not host:
		await get_tree().create_timer(0.35).timeout
		RaceNet.leave_room()
	else:
		while RaceNet.guest != 0:
			await get_tree().process_frame
		print("DISCONNECT ", RaceNet.room.players.size())
		RaceNet.leave_room()
	get_tree().quit()
