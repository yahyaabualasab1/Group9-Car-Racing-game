class_name RaceTelemetry
extends Node
## Collects race stats for the AI Race Engineer and detects race events for the AI Commentator.
##
## RACE FUSION wires this through scripts/ai/ai_race_bridge.gd; gameplay code can also
## call the record_* functions directly.
##
##   telemetry.start_race("race-001", "Desert Loop", 3, [{"player_id": "p1", "name": "Lina"}, ...])
##   telemetry.record_lap("p1", 61.2)
##   telemetry.record_corner("p1", "T1", "Hairpin", entry_speed_kmh, time_in_corner_s)
##   telemetry.record_nitro("p1", car_is_in_corner)
##   telemetry.update_standings(standings_array)   # every ~0.5 s from the host
##   var stats := telemetry.build_stats("p1")       # send to AIClient.analyze_race()

## Emitted when something worth commenting happens. Connect it to AIClient.send_race_event().
signal race_event(event: Dictionary)

## Gap (seconds) under which two cars count as "battling".
@export var close_battle_gap_s: float = 0.5
## Don't repeat a close_battle event for the same pair within this many seconds.
@export var close_battle_cooldown_s: float = 12.0
## Gap at the finish line under which we call it a photo finish.
@export var photo_finish_gap_s: float = 0.3

## Optional race clock (seconds). Defaults to wall time since start_race(); set it to the
## game's own race timer so pauses are not counted.
var clock := Callable()
var race_id := ""
var track := ""
var total_laps := 0
var players: Dictionary = {}       # player_id -> per-player stats Dictionary
var standings: Array = []          # last standings: [{player_id, name, position, lap, gap_to_leader_s}]
var _race_start_ms := 0
var _last_order: Array = []
var _battle_cooldown: Dictionary = {}  # "p1|p2" -> time_s
var _final_lap_announced := false
var _finish_times: Dictionary = {}     # player_id -> race time at finish


func start_race(p_race_id: String, p_track: String, p_total_laps: int, player_list: Array) -> void:
	race_id = p_race_id
	track = p_track
	total_laps = p_total_laps
	players.clear()
	standings.clear()
	_last_order.clear()
	_battle_cooldown.clear()
	_finish_times.clear()
	_final_lap_announced = false
	_race_start_ms = Time.get_ticks_msec()
	for p in player_list:
		var pid := str(p.get("player_id"))
		players[pid] = {
			"name": str(p.get("name", pid)),
			"position": 0, "finished": false, "total_time_s": 0.0,
			"lap_times_s": [], "top_speed_kmh": 0.0, "_speed_sum": 0.0, "_speed_n": 0,
			"accel_0_100_s": 0.0, "collisions": 0, "wall_hits": 0, "off_track_s": 0.0,
			"overtakes": 0,
			"nitro": {"uses": 0, "used_on_straight": 0, "used_in_corner": 0, "wasted_full_tank_s": 0.0},
			"_corners": {},  # id -> {name, entries:[speed], times:[s]}
		}
	_emit("race_start", [])


func race_time_s() -> float:
	if clock.is_valid():
		return float(clock.call())
	return (Time.get_ticks_msec() - _race_start_ms) / 1000.0


# ------------------------------------------------------------------ recording

func record_lap(pid: String, lap_time_s: float) -> void:
	var p = players.get(pid)
	if p == null:
		return
	p.lap_times_s.append(snappedf(lap_time_s, 0.01))
	var best := INF
	for other in players.values():
		for t in other.lap_times_s:
			best = min(best, t)
	if lap_time_s <= best and players.size() > 1:
		_emit("fastest_lap", [pid], {"lap_time_s": snappedf(lap_time_s, 0.01)})


func record_corner(pid: String, corner_id: String, corner_name: String, entry_speed_kmh: float, time_s: float) -> void:
	var p = players.get(pid)
	if p == null:
		return
	var c: Dictionary = p._corners.get(corner_id, {"name": corner_name, "entries": [], "times": []})
	c.entries.append(entry_speed_kmh)
	c.times.append(time_s)
	p._corners[corner_id] = c


func record_nitro(pid: String, in_corner: bool) -> void:
	var p = players.get(pid)
	if p == null:
		return
	p.nitro.uses += 1
	if in_corner:
		p.nitro.used_in_corner += 1
	else:
		p.nitro.used_on_straight += 1


## Call every frame while the nitro tank is full and unused: add `delta`.
func record_nitro_full(pid: String, delta: float) -> void:
	if players.has(pid):
		players[pid].nitro.wasted_full_tank_s += delta


func record_speed(pid: String, speed_kmh: float) -> void:
	var p = players.get(pid)
	if p == null:
		return
	p.top_speed_kmh = max(p.top_speed_kmh, speed_kmh)
	p._speed_sum += speed_kmh
	p._speed_n += 1


## Time it took to go 0 -> 100 km/h (measure at the start, keep the best).
func record_accel(pid: String, seconds_0_100: float) -> void:
	var p = players.get(pid)
	if p and (p.accel_0_100_s == 0.0 or seconds_0_100 < p.accel_0_100_s):
		p.accel_0_100_s = snappedf(seconds_0_100, 0.01)


func record_collision(pid: String, other_pid: String = "") -> void:
	var p = players.get(pid)
	if p == null:
		return
	if other_pid.is_empty():
		p.wall_hits += 1
		_emit("crash", [pid])
	else:
		p.collisions += 1
		if pid < other_pid:  # report each car-to-car contact once
			_emit("collision", [pid, other_pid])


func record_off_track(pid: String, delta: float) -> void:
	if players.has(pid):
		players[pid].off_track_s += delta


func record_finish(pid: String, position: int) -> void:
	var p = players.get(pid)
	if p == null or p.finished:
		return
	p.finished = true
	p.position = position
	p.total_time_s = snappedf(race_time_s(), 0.01)
	_finish_times[pid] = race_time_s()
	_emit("finish", [pid], {"position": position})
	if position == 2:
		for other in _finish_times:
			if other != pid and players[other].position == 1:
				var gap: float = _finish_times[pid] - _finish_times[other]
				if gap <= photo_finish_gap_s:
					_emit("photo_finish", [other, pid], {"gap_s": snappedf(gap, 0.001)})


# ------------------------------------------------------------ event detection

## Call regularly (e.g. every 0.5 s) on the host with the live order.
## standings: [{player_id, name, position, lap, gap_to_leader_s}] sorted or not.
func update_standings(new_standings: Array) -> void:
	standings = new_standings.duplicate(true)
	standings.sort_custom(func(a, b): return int(a.position) < int(b.position))
	var order: Array = standings.map(func(s): return str(s.player_id))
	for s in standings:
		if players.has(str(s.player_id)):
			players[str(s.player_id)].position = int(s.position)

	if not _last_order.is_empty() and order.size() == _last_order.size():
		if order[0] != _last_order[0]:
			_emit("lead_change", [order[0], _last_order[0]])
		else:
			for i in range(1, order.size()):
				var pid: String = order[i]
				var old_i := _last_order.find(pid)
				if old_i > i:  # moved up
					players[pid].overtakes = players[pid].get("overtakes", 0) + 1
					_emit("overtake", [pid, _last_order[i]])
	_last_order = order

	# Close battles between neighbours.
	var now := race_time_s()
	for i in range(1, standings.size()):
		var ahead: Dictionary = standings[i - 1]
		var behind: Dictionary = standings[i]
		var gap := float(behind.get("gap_to_leader_s", 0.0)) - float(ahead.get("gap_to_leader_s", 0.0))
		var key := "%s|%s" % [ahead.player_id, behind.player_id]
		if gap > 0.0 and gap < close_battle_gap_s and now - _battle_cooldown.get(key, -999.0) > close_battle_cooldown_s:
			_battle_cooldown[key] = now
			_emit("close_battle", [str(behind.player_id), str(ahead.player_id)], {"gap_s": snappedf(gap, 0.01)})

	# Final lap.
	if not _final_lap_announced and total_laps > 0 and standings.size() > 0 and int(standings[0].get("lap", 0)) >= total_laps:
		_final_lap_announced = true
		_emit("final_lap", [order[0]])


# --------------------------------------------------------------- build output

## Telemetry for one player in the format the backend expects (docs/schemas.md).
func build_stats(pid: String) -> Dictionary:
	var p = players.get(pid)
	if p == null:
		return {}
	var corners := []
	for cid in p._corners:
		var c: Dictionary = p._corners[cid]
		var my_avg := _avg(c.times)
		var best_opp := INF
		for other_id in players:
			if other_id == pid:
				continue
			var oc = players[other_id]._corners.get(cid)
			if oc:
				best_opp = min(best_opp, _avg(oc.times))
		corners.append({
			"id": cid, "name": c.name,
			"avg_entry_speed_kmh": roundi(_avg(c.entries)),
			"avg_time_s": snappedf(my_avg, 0.01),
			"best_time_s": snappedf(c.times.min(), 0.01),
			"time_lost_vs_best_opponent_s": snappedf(my_avg - best_opp, 0.01) if best_opp < INF else 0.0,
		})
	var opponents := []
	for other_id in players:
		if other_id == pid:
			continue
		var o = players[other_id]
		opponents.append({
			"name": o.name, "position": o.position,
			"best_lap_s": o.lap_times_s.min() if o.lap_times_s.size() > 0 else null,
			"top_speed_kmh": roundi(o.top_speed_kmh), "accel_0_100_s": o.accel_0_100_s,
		})
	return {
		"track": track, "total_laps": total_laps,
		"player": {
			"name": p.name, "position": p.position, "finished": p.finished,
			"total_time_s": p.total_time_s if p.finished else snappedf(race_time_s(), 0.01),
			"lap_times_s": p.lap_times_s,
			"best_lap_s": p.lap_times_s.min() if p.lap_times_s.size() > 0 else null,
			"top_speed_kmh": roundi(p.top_speed_kmh),
			"avg_speed_kmh": roundi(p._speed_sum / max(1, p._speed_n)),
			"accel_0_100_s": p.accel_0_100_s,
			"collisions": p.collisions, "wall_hits": p.wall_hits,
			"off_track_s": snappedf(p.off_track_s, 0.1),
			"nitro": {
				"uses": p.nitro.uses, "used_on_straight": p.nitro.used_on_straight,
				"used_in_corner": p.nitro.used_in_corner,
				"wasted_full_tank_s": snappedf(p.nitro.wasted_full_tank_s, 0.1),
			},
			"corners": corners,
		},
		"opponents": opponents,
	}


## Final results for AIClient.request_race_summary().
func build_results() -> Array:
	var out := []
	for pid in players:
		var p = players[pid]
		out.append({"player_id": pid, "name": p.name, "position": p.position,
			"total_time_s": p.total_time_s,
			"best_lap_s": p.lap_times_s.min() if p.lap_times_s.size() > 0 else null})
	out.sort_custom(func(a, b): return int(a.position) < int(b.position))
	return out


## Short per-player stats for the post-race summary.
func build_summary_stats() -> Dictionary:
	var out := {}
	for pid in players:
		var p = players[pid]
		out[pid] = {"overtakes": p.get("overtakes", 0), "collisions": p.collisions + p.wall_hits,
			"nitro_uses": p.nitro.uses, "top_speed_kmh": roundi(p.top_speed_kmh)}
	return out


func _emit(type: String, pids: Array, data: Dictionary = {}) -> void:
	var lap := 0  # lap of the player the event is about (leader if none)
	for st in standings:
		if pids.is_empty() or str(st.get("player_id", "")) == str(pids[0]):
			lap = int(st.get("lap", 0))
			break
	race_event.emit({"type": type, "time_s": snappedf(race_time_s(), 0.1), "lap": lap,
		"players": pids, "data": data})


func _avg(arr: Array) -> float:
	if arr.is_empty():
		return 0.0
	var s := 0.0
	for v in arr:
		s += float(v)
	return s / arr.size()
