extends RefCounted
## Telemetry contract. The producer owns this model and mutates it between frames.

enum Status { COUNTDOWN, RUNNING, PAUSED, FINISHED }

var session_id: String
var configuration: Dictionary
var room_code := ""
var local_id: String
var players: Array[Dictionary] = []
var status := Status.COUNTDOWN
var countdown := 3
var speed := 0.0
var max_speed := 340.0
var nitro := 1.0
var nitro_active := false
var position := 1
var total_racers := 1
var lap := 1
var total_laps := 0
var elapsed := 0.0
var remaining := -1.0
var progress := 0.0
## Keys are racer IDs. Values are normalized Vector2 positions on the minimap.
var map_positions: Dictionary = {}

func _init(settings: Dictionary, roster: Array[Dictionary], player_id: String, code := "") -> void:
	session_id = Crypto.new().generate_random_bytes(10).hex_encode()
	configuration = settings.duplicate(true)
	players = roster.duplicate(true)
	local_id = player_id
	room_code = code
	total_racers = roster.size()
	total_laps = int(settings.laps) if settings.laps != null else 0
	if settings.time_limit_seconds != null and settings.time_limit_seconds > 0:
		remaining = settings.time_limit_seconds

func is_multiplayer() -> bool:
	return configuration.entry_context == "multiplayer"

func player(player_id: String) -> Dictionary:
	for racer in players:
		if racer.id == player_id:
			return racer
	return {}

