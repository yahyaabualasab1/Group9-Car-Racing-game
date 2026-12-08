extends RefCounted
## Local simulation only. A future room adapter can feed authoritative acceptance.
signal updated
signal rematch_requested
signal rematch_cancelled
signal rematch_accepted
signal rematch_declined

var local := false
var opponent := false
var available := true
var declined := false
var started := false

func toggle_local() -> void:
	if not available or started:
		return
	local = not local
	declined = false
	if not local:
		rematch_cancelled.emit()
	elif opponent:
		rematch_accepted.emit()
	else:
		rematch_requested.emit()
	updated.emit()

func respond(accept: bool) -> void:
	if not available or started:
		return
	opponent = accept
	declined = not accept
	if accept:
		rematch_accepted.emit()
	else:
		local = false
		rematch_declined.emit()
	updated.emit()

func decline_incoming() -> void:
	if opponent and not started:
		local = false
		opponent = false
		declined = true
		rematch_declined.emit()
		updated.emit()

func mark_unavailable() -> void:
	available = false
	local = false
	opponent = false
	updated.emit()

func can_start() -> bool:
	return available and local and opponent and not started

func consume() -> bool:
	if not can_start():
		return false
	started = true
	return true


