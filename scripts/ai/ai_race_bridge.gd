extends Node
## AIRaceBridge — connects a running race (race_preview.gd) to the Role 4 AI features.
##
##  * Live: samples the cars into RaceTelemetry, turns lead changes, overtakes, close
##    battles, crashes, fastest laps and the final lap into commentator events, and shows
##    the AI commentary on the HUD.
##  * After the finish: asks the AI Race Engineer for tips and the commentator for a
##    summary. AIClient.last_debrief holds both for the Results screen.
##  * LAN races (RaceNet): only the host simulates, so only the host samples and talks
##    to the backend. Lines, the summary and each player's own tips reach the guest
##    through AIClient's RPCs. The guest only shows them.
##
## race_preview.gd adds it with:  add_child(AI_BRIDGE.new(self))

const TELEMETRY := preload("res://scripts/ai/race_telemetry.gd")
const TICKER := preload("res://scripts/ai/commentary_ticker.gd")
const MODEL := preload("res://scripts/race/race_hud_state.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")

const SECTORS := 8
const TURN_ANGLE := 0.7          # radians of heading change that make a sector a "turn"
const STANDINGS_EVERY_S := 0.5
const CRASH_COOLDOWN_S := 6.0
const MAX_PLAUSIBLE_SPEED := 1200.0

var race: Node        # race_preview.gd
var provider          # mock_race_provider.gd
var telemetry: TELEMETRY
var local_id := ""
var track_name := ""
var _turn_sectors: Array[bool] = []
var _sector: Dictionary = {}       # id -> current sector index
var _sector_enter: Dictionary = {} # id -> [elapsed, speed] at sector entry
var _last_pos: Dictionary = {}     # id -> Vector2
var _speed: Dictionary = {}        # id -> px/s (shown as km/h by the HUD)
var _laps_seen: Dictionary = {}
var _lap_started: Dictionary = {}
var _accel_done: Dictionary = {}
var _was_nitro: Dictionary = {}    # id -> bool
var _was_hit: Dictionary = {}      # id -> bool
var _last_crash := -100.0
var _standings_timer := 0.0
var _running := false
var _finished := false
var _networked := false


func _init(p_race: Node) -> void:
	race = p_race
	name = "AIRaceBridge"


func _ready() -> void:
	provider = race.provider
	local_id = provider.state.local_id
	_networked = bool(race.get("networked"))
	AIClient.local_player_id = local_id
	track_name = str(TRACKS.by_id(provider.state.configuration.track_id).name)
	telemetry = TELEMETRY.new()
	telemetry.clock = func(): return provider.state.elapsed
	add_child(telemetry)
	telemetry.race_event.connect(_on_race_event)
	_turn_sectors = _find_turn_sectors()

	var ticker := TICKER.new()
	race.hud.surface.add_child(ticker)
	ticker.anchor_left = 0.5
	ticker.anchor_right = 0.5
	ticker.offset_left = -560
	ticker.offset_right = 560
	ticker.offset_top = 150
	ticker.grow_horizontal = Control.GROW_DIRECTION_BOTH

	if _networked and not multiplayer.is_server():
		set_process(false)  # the guest only displays what the host sends
		return
	provider.race_started.connect(func(_state): _start())
	provider.race_finished.connect(_on_race_finished)


func _start() -> void:
	var roster := []
	for racer in provider.state.players:
		roster.append({"player_id": str(racer.id), "name": str(racer.username)})
		_laps_seen[str(racer.id)] = 0
		_lap_started[str(racer.id)] = 0.0
	_running = true
	telemetry.start_race(provider.state.session_id, track_name, provider.state.total_laps, roster)


func _process(delta: float) -> void:
	if not _running or _finished or delta <= 0.0:
		return
	if provider.state.status != MODEL.Status.RUNNING:
		return
	var now: float = provider.state.elapsed
	for id in race.sprites:
		var car: Node2D = race.sprites[id]
		if not car.visible:
			continue
		var pid := str(id)
		var first_sample := not _last_pos.has(pid)
		var speed := 0.0 if first_sample else car.position.distance_to(_last_pos[pid]) / delta
		_last_pos[pid] = car.position
		if first_sample or speed > MAX_PLAUSIBLE_SPEED:
			continue  # spawn teleports and respawns are not real speed
		_speed[pid] = speed
		telemetry.record_speed(pid, speed)
		if not _accel_done.get(pid, false) and speed >= 100.0:
			_accel_done[pid] = true
			telemetry.record_accel(pid, now)
		_track_sector(pid, car, speed, now)
		_track_laps(pid, now)
		_track_driver(pid, car, delta)
	_standings_timer += delta
	if _standings_timer >= STANDINGS_EVERY_S:
		_standings_timer = 0.0
		telemetry.update_standings(_standings())


# ------------------------------------------------------------- sampling

func _progress(car: Node2D) -> float:
	var curve: Curve2D = provider.route.curve
	var length := curve.get_baked_length()
	if length <= 0.0:
		return 0.0
	var p := curve.get_closest_offset(car.position) / length
	if provider.state.configuration.track_id == "midnight_ridge":
		p = fposmod(1.0 - p, 1.0)  # Hard runs the route in reverse
	return p


func _track_sector(pid: String, car: Node2D, speed: float, now: float) -> void:
	var s := mini(SECTORS - 1, int(_progress(car) * SECTORS))
	if not _sector.has(pid):
		_sector[pid] = s
		_sector_enter[pid] = [now, speed]
		return
	var prev: int = _sector[pid]
	if s == prev:
		return
	if s == (prev + 1) % SECTORS:  # only clean forward moves count as a sector time
		var entered: Array = _sector_enter[pid]
		telemetry.record_corner(pid, "S%d" % (prev + 1), _sector_name(prev), entered[1], now - float(entered[0]))
	_sector[pid] = s
	_sector_enter[pid] = [now, speed]


func _track_laps(pid: String, now: float) -> void:
	var laps := int(race.completed_laps.get(pid, 0))
	if laps > int(_laps_seen.get(pid, 0)):
		_laps_seen[pid] = laps
		telemetry.record_lap(pid, now - float(_lap_started.get(pid, 0.0)))
		_lap_started[pid] = now


## Nitro and collisions for every human-driven car (the solo computer car has neither).
func _track_driver(pid: String, car: Node2D, delta: float) -> void:
	if pid != local_id and not _networked:
		return
	var nitro_on: bool = car.nitro_active
	if nitro_on and not _was_nitro.get(pid, false):
		var in_turn: bool = _turn_sectors[_sector.get(pid, 0)] if _sector.has(pid) else false
		telemetry.record_nitro(pid, in_turn)
	_was_nitro[pid] = nitro_on
	if float(car.nitro_amount) >= 1.0 and not nitro_on:
		telemetry.record_nitro_full(pid, delta)

	var hit: bool = car is CharacterBody2D and car.get_slide_collision_count() > 0
	if hit and not _was_hit.get(pid, false):
		var other := ""
		var collider = car.get_slide_collision(0).get_collider()
		for id in race.sprites:
			if race.sprites[id] == collider:
				other = str(id)
		telemetry.record_collision(pid, other)
	_was_hit[pid] = hit


func _standings() -> Array:
	var out := []
	var leader_progress := -1.0
	var lap_s := _typical_lap_s()
	var order: Array = provider.order if not provider.order.is_empty() else race.sprites.keys()
	for i in order.size():
		var pid := str(order[i])
		if not race.sprites.has(pid):
			continue
		var laps := int(race.completed_laps.get(pid, 0))
		var progress := float(laps) + _progress(race.sprites[pid])
		if pid != local_id and not _networked:  # solo computer car: its own route travel
			var length: float = provider.route.curve.get_baked_length()
			if length > 0.0:
				progress = maxf(0.0, float(race.sprites[pid].get_meta("ai_travel", 0.0))) / length
		if leader_progress < 0.0:
			leader_progress = progress
		out.append({
			"player_id": pid, "name": telemetry.players.get(pid, {}).get("name", pid),
			"position": i + 1,
			"lap": mini(laps + 1, maxi(1, provider.state.total_laps)),
			"gap_to_leader_s": snappedf(maxf(0.0, leader_progress - progress) * lap_s, 0.01),
		})
	return out


func _typical_lap_s() -> float:
	var p = telemetry.players.get(local_id)
	if p and p.lap_times_s.size() > 0:
		return float(p.lap_times_s.min())
	return 20.0


# ------------------------------------------------------------ events/finish

func _on_race_event(event: Dictionary) -> void:
	if _finished and event.get("type") not in ["finish", "photo_finish"]:
		return
	if event.get("type") == "crash":
		if provider.state.elapsed - _last_crash < CRASH_COOLDOWN_S:
			return
		_last_crash = provider.state.elapsed
	AIClient.send_race_event(telemetry.race_id, event, telemetry.standings, provider.state.total_laps)


func _on_race_finished(result: Dictionary) -> void:
	if _finished or not _running:
		return
	_finished = true
	var order: Array = provider.order
	var statuses := {}
	for row in result.get("rankings", []):
		statuses[str(row.player_id)] = str(row.finish_status)
	for i in order.size():
		var pid := str(order[i])
		if statuses.get(pid, "") == "finished":
			telemetry.record_finish(pid, i + 1)
		elif telemetry.players.has(pid):
			telemetry.players[pid].position = i + 1
	var results := telemetry.build_results()
	for row in results:
		row["finish_status"] = statuses.get(row.player_id, "dnf")
	var race_result := {
		"status": result.get("status", ""), "mode": result.get("mode_id", ""),
		"winner": telemetry.players.get(str(result.get("winner_id", "")), {}).get("name", ""),
		"difficulty": result.get("difficulty_id", provider.state.configuration.get("difficulty_id", "")),
	}
	# Engineer tips for every human driver: the local one, plus the guest in a LAN race.
	var stats_by_player := {}
	for pid in telemetry.players:
		if pid == local_id or _networked:
			var stats := telemetry.build_stats(pid)
			stats["race_result"] = race_result
			stats_by_player[pid] = stats
	AIClient.start_debrief(str(result.get("session_id", telemetry.race_id)), stats_by_player, results,
		telemetry.build_summary_stats(), track_name)


func _sector_name(index: int) -> String:
	return "Sector %d (%s)" % [index + 1, "turn" if _turn_sectors[index] else "straight"]


## Marks each of the SECTORS slices of the route as a turn or a straight by how much
## the racing line changes heading inside it.
func _find_turn_sectors() -> Array[bool]:
	var out: Array[bool] = []
	var curve: Curve2D = provider.route.curve
	var length := curve.get_baked_length()
	for i in SECTORS:
		var turning := 0.0
		if length > 0.0:
			var steps := 12
			var prev_dir := Vector2.ZERO
			for k in steps + 1:
				var a := length * (float(i) + float(k) / steps) / SECTORS
				var p1 := curve.sample_baked(minf(a, length))
				var p2 := curve.sample_baked(minf(a + 6.0, length))
				var dir := (p2 - p1).normalized()
				if prev_dir != Vector2.ZERO and dir != Vector2.ZERO:
					turning += absf(prev_dir.angle_to(dir))
				prev_dir = dir
		out.append(turning >= TURN_ANGLE)
	if provider.state.configuration.track_id == "midnight_ridge":
		out.reverse()  # sectors follow race progress, which runs the curve backwards here
	return out
