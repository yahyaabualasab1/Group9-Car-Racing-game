extends ColorRect
## The menu sends UI requests. The race controller owns pause and restart policy.

signal resume_requested
signal restart_requested
signal settings_requested
signal leave_requested
signal return_requested

func _on_resume() -> void:
	resume_requested.emit()

func _on_restart() -> void:
	restart_requested.emit()

func _on_settings() -> void:
	settings_requested.emit()

func _on_leave() -> void:
	leave_requested.emit()

func _on_return() -> void:
	return_requested.emit()
