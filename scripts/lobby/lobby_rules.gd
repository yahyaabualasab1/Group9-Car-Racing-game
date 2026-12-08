extends RefCounted

const LIMITS := preload("res://scripts/lobby/lobby_limits.gd")
const RACE := preload("res://scripts/data/race_configuration.gd")
const MAX_PLAYERS := LIMITS.MAX_PLAYERS
const MIN_PLAYERS := LIMITS.MIN_PLAYERS
const REQUIRE_ALL_READY := true

static func connected_count(players: Array) -> int:
	return players.filter(func(player: Dictionary): return player.connected).size()

static func start_reason(room: Dictionary) -> String:
	if room.host_id.is_empty():
		return "The host disconnected. Leave this room to play again."
	if room.local_id != room.host_id:
		return "Only the host can start the race."
	var count := connected_count(room.players)
	if count < MIN_PLAYERS:
		return "Waiting for an opponent."
	if count > MAX_PLAYERS:
		return "Room capacity exceeded."
	if not RACE.is_valid(room.settings, RACE.MULTIPLAYER):
		return "Select valid race settings."
	if REQUIRE_ALL_READY:
		for player in room.players:
			if player.connected and not player.ready:
				return "Mark yourself as ready." if player.id == room.local_id else "Waiting for your opponent to be ready."
	return ""

