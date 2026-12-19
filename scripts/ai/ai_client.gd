extends Node
## AIClient (autoload) — Role 4 bridge between RACE FUSION and the AI backend in ai_backend/.
##
## The game never holds an LLM API key; it only knows the backend URL.
## Every call is async (await it), has a timeout, and always ends with a usable
## answer: when the backend is slow or offline a local fallback is used.
##
## Settings (override with command-line user args or in code):
##   -- --ai-backend=http://192.168.1.20:8000   backend URL (default http://127.0.0.1:8000)
##   -- --ai-token=secret                         must match GAME_TOKEN in ai_backend/.env
##   -- --ai-voice=off                            mute the spoken commentary

signal engineer_tips_received(result: Dictionary)          # {summary, tips:[{category, priority, text}], source}
signal commentary_received(line: String, excitement: int)  # emitted on every peer
signal race_summary_received(result: Dictionary)           # {headline, key_moment, players:[{player_id, summary}], source}
signal debrief_updated(debrief: Dictionary)                # last_debrief changed

var backend_url := "http://127.0.0.1:8000"
var game_token := ""
## Must stay above the backend's LLM_TIMEOUT_S (20 s) so the backend's own fallback wins.
var request_timeout_s := 25.0
var commentary_timeout_s := 10.0
## Commentary arriving later than this after its event is dropped (stale), except big moments.
var stale_commentary_s := 4.0

## Post-race AI output for the Results screen: {session_id, summary: Dictionary, tips: Dictionary, stats}
var last_debrief: Dictionary = {}
## This machine's racer id in the current race (set by AIRaceBridge on every peer).
var local_player_id := ""


func _ready() -> void:
	add_child(preload("res://scripts/ai/commentary_voice.gd").new())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ai-backend="):
			backend_url = arg.get_slice("=", 1).trim_suffix("/")
		elif arg.begins_with("--ai-token="):
			game_token = arg.get_slice("=", 1)


func language() -> String:
	var lang := str(GameSettings.saved.get("language", "en"))
	return "ar" if lang.begins_with("ar") else "en"


# --------------------------------------------------------------- Race Engineer

## Send one player's race telemetry (RaceTelemetry.build_stats) and get tips back.
func analyze_race(player_id: String, stats: Dictionary) -> Dictionary:
	var res := await post("/engineer/analyze", {"player_id": player_id, "lang": language(), "stats": stats})
	if res.is_empty() or not res.has("tips"):
		res = _local_tips()
	engineer_tips_received.emit(res)
	return res


## Text chatbot request. Returns {} when the backend cannot be reached.
func chat(player_id: String, message: String, context: Dictionary, history: Array) -> Dictionary:
	var body := {
		"player_id": player_id, "message": message.strip_edges().left(300), "lang": language(),
		"context": context, "history": history.slice(-6),
	}
	var stats: Dictionary = last_debrief.get("stats", {})
	if not stats.is_empty():
		body["stats"] = stats
	return await post("/engineer/chat", body)


# ------------------------------------------------------------ Race Commentator

## Host/solo only: send a race event; the line is broadcast to every peer.
func send_race_event(race_id: String, event: Dictionary, standings: Array, total_laps: int = 0) -> void:
	if not _is_authority():
		return
	var sent_at := Time.get_ticks_msec()
	var res := await post("/commentator/event", {
		"race_id": race_id, "lang": language(), "total_laps": total_laps,
		"event": event, "standings": standings,
	})
	var line: String = res.get("line", "")
	var excitement: int = int(res.get("excitement", 1))
	if line.is_empty():
		line = _local_commentary(event, standings)
		excitement = 2
	if (Time.get_ticks_msec() - sent_at) / 1000.0 > stale_commentary_s and excitement < 3:
		return
	_broadcast_commentary.rpc(line, excitement)


## Host/solo only: post-race summary, broadcast to every peer.
func request_race_summary(race_id: String, results: Array, player_stats: Dictionary = {}, track: String = "") -> void:
	if not _is_authority():
		return
	var res := await post("/commentator/summary", {
		"race_id": race_id, "lang": language(), "track": track,
		"results": results, "player_stats": player_stats,
	})
	if res.is_empty() or not res.has("headline"):
		res = _local_summary(results)
	res["session_id"] = race_id
	_broadcast_summary.rpc(res)


@rpc("authority", "call_local", "reliable")
func _broadcast_commentary(line: String, excitement: int) -> void:
	commentary_received.emit(line, excitement)


@rpc("authority", "call_local", "reliable")
func _broadcast_summary(result: Dictionary) -> void:
	if str(result.get("session_id", "")) == str(last_debrief.get("session_id", "")):
		last_debrief.summary = result
		debrief_updated.emit(last_debrief)
	race_summary_received.emit(result)


## Host/solo, called by AIRaceBridge when a race ends: runs the commentator summary and
## the engineer analysis for every human driver, and sends each peer its own tips.
##   stats_by_player: {player_id: RaceTelemetry.build_stats(player_id)}
func start_debrief(session_id: String, stats_by_player: Dictionary, results: Array,
		summary_stats: Dictionary, track: String) -> void:
	if not _is_authority():
		return
	_begin_debrief.rpc(session_id)
	request_race_summary(session_id, results, summary_stats, track)
	for pid in stats_by_player:
		var res := await post("/engineer/analyze", {"player_id": pid, "lang": language(), "stats": stats_by_player[pid]})
		if res.is_empty() or not res.has("tips"):
			res = _local_tips()
		_deliver_tips.rpc(session_id, str(pid), res, stats_by_player[pid])


@rpc("authority", "call_local", "reliable")
func _begin_debrief(session_id: String) -> void:
	last_debrief = {"session_id": session_id, "stats": {}, "summary": {}, "tips": {}}
	debrief_updated.emit(last_debrief)


@rpc("authority", "call_local", "reliable")
func _deliver_tips(session_id: String, player_id: String, tips: Dictionary, stats: Dictionary) -> void:
	if session_id != str(last_debrief.get("session_id", "")) or player_id != local_player_id:
		return
	last_debrief.tips = tips
	last_debrief.stats = stats
	debrief_updated.emit(last_debrief)
	engineer_tips_received.emit(tips)


# ---------------------------------------------------------------------- HTTP

## POST JSON; returns the parsed Dictionary, or {} on any failure (timeout, offline, bad JSON).
func post(path: String, body: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = commentary_timeout_s if path == "/commentator/event" else request_timeout_s
	add_child(http)
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not game_token.is_empty():
		headers.append("X-Game-Token: " + game_token)
	var err := http.request(backend_url + path, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		http.queue_free()
		return {}
	var response: Array = await http.request_completed
	http.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		print_verbose("AIClient: %s -> result %d, HTTP %d" % [path, response[0], response[1]])
		return {}
	var parsed = JSON.parse_string((response[3] as PackedByteArray).get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


func _is_authority() -> bool:
	return multiplayer.multiplayer_peer == null or multiplayer.is_server()


# ----------------------------------------------- Local fallbacks (no backend)

func _local_tips() -> Dictionary:
	if language() == "ar":
		return {"summary": "المهندس مش متصل حالياً.", "source": "offline", "tips": [
			{"category": "corners", "priority": 1, "text": "فرمل قبل المنعطف مش جوّاته."},
			{"category": "nitro", "priority": 2, "text": "استعمل النيترو على المستقيمات."}]}
	return {"summary": "Engineer is offline.", "source": "offline", "tips": [
		{"category": "corners", "priority": 1, "text": "Brake before the corner, not inside it."},
		{"category": "nitro", "priority": 2, "text": "Use nitro on straights for the biggest gain."}]}


func _player_name(standings: Array, pid) -> String:
	for s in standings:
		if str(s.get("player_id", "")) == str(pid):
			return str(s.get("name", pid))
	return str(pid)


func _local_commentary(event: Dictionary, standings: Array) -> String:
	var players: Array = event.get("players", [])
	var a := _player_name(standings, players[0]) if players.size() > 0 else ""
	var b := _player_name(standings, players[1]) if players.size() > 1 else ""
	var ar := language() == "ar"
	match event.get("type", ""):
		"race_start": return "انطلق السباق!" if ar else "And they're off!"
		"lead_change": return ("%s صار بالصدارة!" if ar else "%s has taken the lead!") % a
		"overtake": return ("%s تجاوز %s!" if ar else "%s gets past %s!") % [a, b]
		"close_battle": return ("%s عم يقرّب!" if ar else "%s is catching up!") % a
		"final_lap": return "اللفة الأخيرة!" if ar else "Final lap!"
		"photo_finish": return "يا لها من نهاية!" if ar else "What a close finish!"
		"finish": return ("%s وصل خط النهاية!" if ar else "%s crosses the line!") % a
		"crash": return ("مشكلة لـ%s!" if ar else "Trouble for %s!") % a
	return "سباق نار!" if ar else "What a race!"


func _local_summary(results: Array) -> Dictionary:
	var players := []
	for r in results:
		players.append({"player_id": str(r.get("player_id", "")),
			"summary": "%s finished P%s." % [r.get("name", "?"), r.get("position", "?")]})
	var winner = results[0].get("name", "?") if results.size() > 0 else "?"
	return {"headline": "%s wins the race!" % winner, "key_moment": "", "players": players, "source": "offline"}
