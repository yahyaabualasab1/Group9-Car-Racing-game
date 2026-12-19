extends Node
## One authoritative ENet room. All RPCs live at the same autoload path.
signal lobby_state_updated(room: Dictionary)
signal connection_error(message: String)
signal launched(room: Dictionary)
signal aborted
signal results(result: Dictionary)

const PORT := 7777
const RULES := preload("res://scripts/lobby/lobby_rules.gd")
const RACE := preload("res://scripts/data/race_configuration.gd")
const CARS := preload("res://scripts/data/vehicle_catalog.gd")
const DRIVER := preload("res://scripts/lobby/driver_state.gd")
var room := {}
var guest := 0
var choice := {}
var session := 0
var running := false
var loaded := false
var controls := 0
var received := 0
var deadline := 0
var drivers := Node.new()
var spawner := MultiplayerSpawner.new()

func _ready():
	drivers.name = "Drivers"
	add_child(drivers)
	spawner.name = "Spawner"
	spawner.spawn_path = NodePath("../Drivers")
	spawner.spawn_function = _make_driver
	add_child(spawner)
	multiplayer.connected_to_server.connect(_register_local)
	multiplayer.peer_disconnected.connect(_lost)
	multiplayer.server_disconnected.connect(_fail.bind("Host disconnected."))
	multiplayer.connection_failed.connect(_fail.bind("Could not connect to host."))

func _make_driver(id: String) -> Node:
	var driver := DRIVER.new()
	driver.name = id
	return driver

func _process(_delta):
	if deadline and Time.get_ticks_msec() > deadline:
		_fail("Connection timed out.")
	if controls and Time.get_ticks_msec() - received > 350:
		controls = 0

func _player(id: int, vehicle: String, paint: String) -> Dictionary:
	var p := UIState.local_loadout()
	p.merge({"id":str(id), "connected":true, "ready":false,
		"username":"HOST" if id == 1 else "GUEST",
		"vehicle_id":CARS.by_id(vehicle).id, "paint_id":CARS.paint_by_id(paint).id}, true)
	return p

func create_room(loadout: Dictionary):
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		connection_error.emit("UDP port 7777 is busy.")
		return
	multiplayer.multiplayer_peer = peer
	var ip := "127.0.0.1"
	for address in IP.get_local_addresses():
		if "." in address and ":" not in address and not address.begins_with("127."):
			ip = address
			break
	room = {"code":ip, "host_id":"1", "local_id":"1", "name":"LAN",
		"settings":RACE.defaults(RACE.MULTIPLAYER), "capacity":2, "notice":"",
		"players":[_player(1, loadout.vehicle_id, loadout.paint_id)]}
	_publish()

func join_room(address: String, loadout: Dictionary):
	address = address.strip_edges()
	var peer := ENetMultiplayerPeer.new()
	if not address.is_valid_ip_address() or peer.create_client(address, PORT) != OK:
		connection_error.emit("Enter the host IP, e.g. 127.0.0.1")
		return
	choice = loadout
	deadline = Time.get_ticks_msec() + 8000
	multiplayer.multiplayer_peer = peer

func _register_local():
	_register.rpc_id(1, choice.vehicle_id, choice.paint_id)

@rpc("any_peer", "reliable")
func _register(vehicle: String, paint: String):
	if not multiplayer.is_server() or guest or room.is_empty():
		return
	guest = multiplayer.get_remote_sender_id()
	room.players.append(_player(guest, vehicle, paint))
	_publish()

func _publish():
	if guest:
		_snapshot.rpc_id(guest, var_to_bytes(room))
	lobby_state_updated.emit(room.duplicate(true))

@rpc("authority", "reliable")
func _snapshot(data: PackedByteArray):
	deadline = 0
	room = bytes_to_var(data)
	room.local_id = str(multiplayer.get_unique_id())
	lobby_state_updated.emit(room.duplicate(true))

func configure(settings: Dictionary) -> bool:
	if running or not multiplayer.is_server() or room.is_empty() or not RACE.is_valid(settings, RACE.MULTIPLAYER):
		return false
	room.settings = settings.duplicate(true)
	reset_readiness()
	return true

func set_ready(value: bool):
	if room.is_empty() or running:
		return
	if multiplayer.is_server():
		room.players[0].ready = value
		_publish()
	else:
		_ready_guest.rpc_id(1, value, room.settings.track_id)

func _from_guest() -> bool:
	return multiplayer.is_server() and guest != 0 and multiplayer.get_remote_sender_id() == guest

@rpc("any_peer", "reliable")
func _ready_guest(value: bool, track: String):
	if _from_guest() and not running and track == room.settings.track_id:
		room.players[1].ready = value
		_publish()

func reset_readiness():
	if not room.is_empty() and multiplayer.is_server() and not running:
		for p in room.players:
			p.ready = false
		_publish()

func start():
	if running or not multiplayer.is_server() or room.is_empty() or not RULES.start_reason(room).is_empty():
		return
	for p in room.players:
		if not drivers.has_node(p.id):
			spawner.spawn(p.id)
		drivers.get_node(p.id).frame = {}
	_launch.rpc(randi_range(1, 2147483647))

@rpc("authority", "call_local", "reliable")
func _launch(key: int):
	session = key
	running = true
	loaded = false
	controls = 0
	launched.emit(room.duplicate(true))
	if not multiplayer.is_server():
		_loaded.rpc_id(1, key)

@rpc("any_peer", "reliable")
func _loaded(key: int):
	if _from_guest() and running and session == key:
		loaded = true

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func drive(key: int, mask: int):
	if _from_guest() and running and session == key and mask >= 0 and mask < 32:
		controls = mask
		received = Time.get_ticks_msec()

func complete(result: Dictionary):
	if running and multiplayer.is_server():
		running = false
		_result.rpc_id(guest, var_to_bytes(result))
		reset_readiness()

@rpc("authority", "reliable")
func _result(data: PackedByteArray):
	if not running:
		return
	running = false
	var result: Dictionary = bytes_to_var(data)
	result.local_id = room.local_id
	results.emit(result)

func cancel():
	if running:
		if multiplayer.is_server():
			_stop.rpc()
		else:
			_request_stop.rpc_id(1, session)

@rpc("any_peer", "reliable")
func _request_stop(key: int):
	if _from_guest() and key == session:
		cancel()

@rpc("authority", "call_local", "reliable")
func _stop():
	running = false
	aborted.emit()
	reset_readiness()

func _clear_drivers():
	for driver in drivers.get_children():
		drivers.remove_child(driver)
		driver.queue_free()

func _lost(id: int):
	if id != guest:
		return
	guest = 0
	_clear_drivers()
	room.players.resize(1)
	if running:
		running = false
		aborted.emit()
	reset_readiness()

func leave_room():
	deadline = 0
	guest = 0
	room = {}
	running = false
	_clear_drivers()
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	lobby_state_updated.emit({})

func _fail(message: String):
	var in_race := running
	leave_room()
	if in_race:
		aborted.emit()
	connection_error.emit(message)
