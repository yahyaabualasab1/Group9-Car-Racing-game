extends Node
## FUSION AI provider backed by the Role 4 AI backend (ai_backend/) through AIClient.
## Same contract as mock_coach.gd (see docs/INTEGRATION_GUIDE.md, "FUSION AI adapter").
##
## When the backend gives a real LLM answer it is shown. When the backend is
## offline, has no API key (mock mode) or hits a limit, the local mock coach
## answers instead, so the chat always works.

signal request_started(id: int)
signal response_received(id: int, response: String)
signal request_failed(id: int, reason: String)
signal request_timed_out(id: int)
signal request_cancelled(id: int)

const MOCK := preload("res://scripts/assistant/mock_coach.gd")

var sequence := 0
var pending := 0
var history: Array = []   # [{role: player|engineer, text}]
var last_source := ""     # "llm", "fallback" or "offline" for the latest reply
## QA hooks kept from mock_coach.gd: minimum reply delay, and a one-shot "error"/"timeout" fault.
var delay := 0.0
var next_fault := ""
var _local: Node


func _ready() -> void:
	_local = MOCK.new()
	_local.delay = 0.0
	add_child(_local)


func request(message: String, context: Dictionary) -> int:
	sequence += 1
	var id := sequence
	pending = id
	var fault := next_fault
	next_fault = ""
	_run.call_deferred(id, message, context.duplicate(true), fault)
	return id


func cancel() -> void:
	if pending:
		var id := pending
		pending = 0
		request_cancelled.emit(id)


func clear_history() -> void:
	history.clear()


func _run(id: int, message: String, context: Dictionary, fault: String) -> void:
	if id != pending:
		return
	request_started.emit(id)
	var started := Time.get_ticks_msec()
	var res: Dictionary = {}
	if fault.is_empty():
		res = await AIClient.chat(UIState.LOCAL_PLAYER_ID, message, _slim(context), history)
	var wait := delay - (Time.get_ticks_msec() - started) / 1000.0
	if wait > 0.0 and is_inside_tree():
		await get_tree().create_timer(wait).timeout
	if id != pending:
		return  # cancelled or superseded while waiting
	pending = 0
	match fault:
		"error":
			request_failed.emit(id, _local._copy(context, "The AI service is unavailable. Try again."))
			return
		"timeout":
			request_timed_out.emit(id)
			return
	var reply := ""
	if str(res.get("source", "")) == "llm":
		reply = str(res.get("reply", ""))
		last_source = "llm"
	if reply.is_empty():
		reply = _local._answer(message, context)
		last_source = "offline" if res.is_empty() else "fallback"
		var reason := "cannot reach %s (is start_backend running?)" % AIClient.backend_url if res.is_empty() else str(res.get("reason", "?"))
		print("FUSION AI local reply. Reason: ", reason)
	history.append({"role": "player", "text": message})
	history.append({"role": "engineer", "text": reply})
	history = history.slice(-10)
	response_received.emit(id, reply)


## Keep only what the model needs (the context is already allowlisted by racing_context.gd).
func _slim(context: Dictionary) -> Dictionary:
	var out := context.duplicate(true)
	out.erase("screen")
	return out
