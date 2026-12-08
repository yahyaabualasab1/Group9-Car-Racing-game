extends RefCounted

signal lobby_state_updated(room: Dictionary)
signal player_joined(player: Dictionary)
signal player_left(player: Dictionary)
signal connection_error(message: String)
signal lobby_settings_updated(settings: Dictionary)

const RULES := preload("res://scripts/lobby/lobby_rules.gd")
const RACE := preload("res://scripts/data/race_configuration.gd")
const OPEN_CODE := "NEON01"
const FULL_CODE := "FULL02"
var room: Dictionary = {}

func create_room(loadout: Dictionary) -> void:
	var code := "%06X" % randi_range(0, 0xFFFFFF)
	if code == FULL_CODE:
		code = "RF2026"
	_open_room(code, loadout, true)

func join_room(raw_code: String, loadout: Dictionary) -> void:
	var code := raw_code.strip_edges().to_upper()
	var format := RegEx.new()
	format.compile("^[A-Z0-9]{6}$")
	if code.is_empty():
		connection_error.emit("Enter a room code.")
	elif format.search(code) == null:
		connection_error.emit("Use exactly six letters or digits.")
	elif code == FULL_CODE:
		connection_error.emit("Room is full. Both 1v1 slots are occupied.")
	elif code != OPEN_CODE:
		connection_error.emit("Room not found. Check the code and try again.")
	else:
		_open_room(code, loadout, false)

func _open_room(code: String, loadout: Dictionary, hosting: bool) -> void:
	var local := loadout.duplicate()
	local.merge({"id": _new_player_id(), "connected": true, "ready": false}, true)
	var players: Array[Dictionary] = [local]
	var host_id: String = local.id
	if not hosting:
		var host := _remote_player(loadout.vehicle_id)
		host_id = host.id
		players.push_front(host)
	room = {"name": "NIGHT RUN", "code": code, "players": players, "local_id": local.id,
		"host_id": host_id, "capacity": RULES.MAX_PLAYERS, "settings": RACE.defaults(RACE.MULTIPLAYER),
		"notice": "Room created. Share the code to invite a racer." if hosting else "Joined the demo room."}
	_publish()

func set_ready(ready: bool) -> void:
	if room.is_empty() or room.host_id.is_empty():
		return
	for player in room.players:
		if player.id == room.local_id:
			player.ready = ready
	room.notice = ""
	_publish()

func configure(settings: Dictionary) -> bool:
	if room.is_empty() or room.host_id != room.local_id or not RACE.is_valid(settings, RACE.MULTIPLAYER):
		return false
	var validated := RACE.build(settings.track_id, settings.mode_id, int(settings.laps) if settings.laps != null else 3, 0, RACE.MULTIPLAYER)
	if room.settings == validated:
		return true
	room.settings = validated
	for player in room.players:
		player.ready = false
	room.notice = "Race settings changed. Both racers must ready up again."
	_publish()
	lobby_settings_updated.emit(validated.duplicate())
	return true

func leave_room() -> void:
	room = {}
	_publish()

func reset_readiness() -> void:
	if room.is_empty():
		return
	for player in room.players:
		player.ready = false
	room.notice = "Back in the lobby. Ready up for the next race."
	_publish()

func simulate_join() -> void:
	if room.is_empty() or room.host_id.is_empty():
		return
	if RULES.connected_count(room.players) >= room.capacity:
		connection_error.emit("Room is full. Both slots are occupied.")
		return
	room.players = room.players.filter(func(player: Dictionary): return player.connected)
	var opponent := _remote_player(room.players[0].vehicle_id)
	room.players.append(opponent)
	room.notice = "Opponent connected."
	player_joined.emit(opponent.duplicate())
	_publish()

func simulate_remote_ready() -> void:
	if room.is_empty():
		return
	for player in room.players:
		if player.id != room.local_id and player.connected:
			player.ready = not player.ready
	room.notice = ""
	_publish()

func simulate_departure(disconnected: bool) -> void:
	if room.is_empty():
		return
	for index in range(room.players.size()):
		var player: Dictionary = room.players[index]
		if player.id == room.local_id or not player.connected:
			continue
		var host_lost: bool = player.id == room.host_id
		if host_lost:
			room.host_id = ""
		if disconnected:
			player.connected = false
			player.ready = false
		else:
			room.players.remove_at(index)
		room.notice = "Host disconnected. Leave this room to play again." if host_lost else (
			"Opponent disconnected. Waiting for another racer." if disconnected else "Opponent left the room.")
		player_left.emit(player.duplicate())
		_publish()
		return

func _publish() -> void:
	lobby_state_updated.emit(room.duplicate(true))

func _new_player_id() -> String:
	return Crypto.new().generate_random_bytes(12).hex_encode()

func _remote_player(local_vehicle: String) -> Dictionary:
	var use_inferno := local_vehicle == "phantom_rx"
	return {"id": _new_player_id(), "username": "GHOSTLINE", "level": 18, "rank": "NIGHT ELITE",
		"vehicle_id": "inferno_rs" if use_inferno else "phantom_rx",
		"paint_id": "red" if use_inferno else "purple", "connected": true, "ready": false}

