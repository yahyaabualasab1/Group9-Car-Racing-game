extends RefCounted
## Scripted race telemetry for the UI preview. No steering, contacts or checkpoints.

signal telemetry_updated(state: RefCounted)
signal countdown_started
signal countdown_updated(value: int)
signal race_started(state: RefCounted)
signal race_notification_requested(message: String, detail: String)
signal race_finished(result: Dictionary)
signal opponent_disconnected(player_id: String)

const MODEL := preload("res://scripts/race/race_hud_state.gd")
const ROUTE := preload("res://scripts/race/preview_route.gd")
const LAP_SECONDS := 14.0
const SPRINT_SECONDS := 31.0
const UNLIMITED_DEMO_SECONDS := 39.0

var state: MODEL
var route: ROUTE
var duration := 0.0
var countdown_elapsed := 0.0
var result: Dictionary = {}
var order: Array[String] = []
var peak_speed := 0.0

func _init(settings: Dictionary, roster: Array[Dictionary], local_id: String, room_code := "") -> void:
	state = MODEL.new(settings, roster, local_id, room_code)
	route = ROUTE.new(settings)
	match settings.mode_id:
		"circuit": duration = LAP_SECONDS * state.total_laps
		"sprint": duration = SPRINT_SECONDS
		"time_trial": duration = state.remaining if state.remaining > 0.0 else UNLIMITED_DEMO_SECONDS
	_update_positions()

func begin() -> void:
	countdown_started.emit()
	countdown_updated.emit(3)
	telemetry_updated.emit(state)

func advance(delta: float) -> void:
	if state.status == MODEL.Status.PAUSED or state.status == MODEL.Status.FINISHED or delta <= 0.0:
		return
	if state.status == MODEL.Status.COUNTDOWN:
		countdown_elapsed += delta
		var next_count := maxi(0, 3 - int(countdown_elapsed))
		if next_count != state.countdown:
			state.countdown = next_count
			countdown_updated.emit(next_count)
		if next_count == 0:
			state.status = MODEL.Status.RUNNING
			race_started.emit(state)
			race_notification_requested.emit("RACE STARTED", "GET ON THE PACE")
		telemetry_updated.emit(state)
		delta = maxf(0.0, countdown_elapsed - 3.0) if next_count == 0 else 0.0
		if delta == 0.0:
			return
	_run_for(delta)

func _run_for(delta: float) -> void:
	var previous_lap := state.lap
	var previous_rank := state.position
	var previous_nitro := state.nitro
	var previous_elapsed := state.elapsed
	state.elapsed = minf(state.elapsed + delta, duration)
	state.progress = state.elapsed / duration
	if state.remaining >= 0.0:
		state.remaining = maxf(0.0, duration - state.elapsed)
	if state.total_laps > 0:
		state.lap = mini(1 + int(state.elapsed / LAP_SECONDS), state.total_laps)
	if state.elapsed >= 0.68:
		state.countdown = -1
	var fuel_phase := fposmod(state.elapsed, 18.0)
	state.nitro_active = fuel_phase >= 4.0 and fuel_phase < 9.0
	if fuel_phase >= 4.0 and fuel_phase < 9.0:
		state.nitro = 1.0 - (fuel_phase - 4.0) / 5.0
	elif fuel_phase >= 9.0:
		state.nitro = clampf((fuel_phase - 10.0) / 6.0, 0.0, 1.0)
	else:
		state.nitro = 1.0
	var cruise := 167.0 + 53.0 * sin(state.elapsed * 0.62) + 18.0 * sin(state.elapsed * 1.6)
	state.speed = clampf((cruise + (98.0 if state.nitro_active else 0.0)) * minf(1.0, state.elapsed / 3.0),
		0.0, state.max_speed)
	peak_speed = maxf(peak_speed, state.speed)
	_update_positions()
	if state.elapsed >= duration:
		finish()
		return
	if (state.lap != previous_lap and state.lap == state.total_laps) or (state.total_laps == 1 and previous_elapsed < 1.2 and state.elapsed >= 1.2):
		race_notification_requested.emit("FINAL LAP", "ONE LAP TO THE LINE")
	elif previous_nitro > 0.0 and state.nitro == 0.0:
		race_notification_requested.emit("NITRO EMPTY", "RESERVE RECHARGING")
	elif previous_nitro < 1.0 and state.nitro == 1.0:
		race_notification_requested.emit("NITRO READY", "FULL RESERVE")
	elif previous_rank != state.position:
		race_notification_requested.emit("POSITION CHANGED", "NOW P%d" % state.position)
	telemetry_updated.emit(state)

func _update_positions() -> void:
	var progress := state.progress
	if state.total_laps > 0:
		progress = 1.0 if state.progress >= 1.0 else fposmod(state.elapsed / LAP_SECONDS, 1.0)
	elif state.configuration.mode_id == "time_trial":
		progress = fposmod(state.elapsed / 22.0, 1.0) if route.closed else state.progress
	var projected_progress := {}
	for index in range(state.players.size()):
		var racer: Dictionary = state.players[index]
		if not racer.connected:
			state.map_positions.erase(racer.id)
			continue
		var local: bool = racer.id == state.local_id
		var offset := 0.0 if local else -0.022 + 0.056 * sin(state.elapsed * 0.62 + float(index) * 0.8)
		var point := progress + offset * minf(state.elapsed / 1.4, 1.0)
		projected_progress[racer.id] = point
		var lane := 25.0 if local else -24.0 + float(index) * 5.0
		var sampled := fposmod(point, 1.0) if route.closed and state.elapsed > 1.0 and state.progress < 1.0 else clampf(point, 0.0, 1.0)
		state.map_positions[racer.id] = route.map_position(sampled, lane)
	order.assign(projected_progress.keys())
	order.sort_custom(func(a: String, b: String):
		if projected_progress[a] == projected_progress[b]:
			return a == state.local_id and b != state.local_id
		return projected_progress[a] > projected_progress[b])
	state.position = maxi(1, order.find(state.local_id) + 1)

func set_paused(paused: bool) -> void:
	if state.is_multiplayer() or state.status == MODEL.Status.FINISHED:
		return
	if paused:
		state.status = MODEL.Status.PAUSED
	elif state.status == MODEL.Status.PAUSED:
		state.status = MODEL.Status.COUNTDOWN if countdown_elapsed < 3.0 else MODEL.Status.RUNNING
		if state.status == MODEL.Status.COUNTDOWN:
			countdown_updated.emit(state.countdown)
	telemetry_updated.emit(state)

func disconnect_opponent(player_id: String) -> void:
	if player_id == state.local_id or state.status == MODEL.Status.FINISHED:
		return
	for racer in state.players:
		if racer.id == player_id and racer.connected:
			racer.connected = false
			_update_positions()
			opponent_disconnected.emit(player_id)
			race_notification_requested.emit("OPPONENT DISCONNECTED", racer.username)
			telemetry_updated.emit(state)
			return

func demo_finish_as(winner: String) -> void:
	state.elapsed = duration
	if state.remaining >= 0.0:
		state.remaining = 0.0
	state.lap = maxi(1, state.total_laps)
	finish("finished", true, winner)

func finish(reason := "finished", publish := true, forced_winner := "") -> void:
	if state.status == MODEL.Status.FINISHED:
		return
	var completed := reason == "finished"
	var all_present := order.size() == state.players.size()
	var winner := ""
	if completed and all_present and state.is_multiplayer():
		if not forced_winner.is_empty() and forced_winner in order:
			order.erase(forced_winner)
			order.push_front(forced_winner)
			state.position = order.find(state.local_id) + 1
		winner = order[0]
	state.status = MODEL.Status.FINISHED
	if completed:
		state.progress = 1.0
	state.speed = 0.0
	state.nitro_active = false
	state.countdown = -1
	var rankings: Array[Dictionary] = []
	for racer in state.players:
		var rank := order.find(racer.id) + 1
		var gap := float(rank - 1) * 0.82
		var time := maxf(0.0, state.elapsed + gap - float(state.position - 1) * 0.82)
		var finished := completed and bool(racer.connected)
		rankings.append({"player_id": racer.id, "username": racer.username, "avatar_id": racer.get("avatar_id", "helmet"),
			"vehicle_id": racer.vehicle_id, "paint_id": racer.paint_id, "rank": rank if finished and all_present and state.is_multiplayer() else null,
			"finish_time_seconds": time if finished else null, "gap_seconds": gap if finished and all_present and state.is_multiplayer() else null,
			"best_lap_seconds": minf(LAP_SECONDS, time / state.total_laps) if finished and state.total_laps > 0 and state.elapsed >= LAP_SECONDS else null,
			"finish_status": "finished" if finished else "dnf", "disconnected": not racer.connected})
	rankings.sort_custom(func(a: Dictionary, b: Dictionary):
		if a.disconnected != b.disconnected:
			return not a.disconnected
		return int(a.rank if a.rank != null else 999) < int(b.rank if b.rank != null else 999))
	var status := "disconnected" if completed and not all_present else reason
	if completed and all_present and state.remaining == 0.0:
		status = "time_expired"
	result = {"session_id": state.session_id, "track_id": state.configuration.track_id, "mode_id": state.configuration.mode_id,
		"room_code": state.room_code, "rankings": rankings, "local_id": state.local_id, "winner_id": winner,
		"entry_context": state.configuration.entry_context, "status": status, "elapsed": state.elapsed, "remaining": state.remaining,
		"completed_laps": mini(int(state.elapsed / LAP_SECONDS), state.total_laps), "total_laps": state.total_laps,
		"progress": state.progress, "peak_speed": peak_speed}
	telemetry_updated.emit(state)
	if publish:
		race_notification_requested.emit("FINISH", "RESULTS RECORDED")
		race_finished.emit(result.duplicate(true))

