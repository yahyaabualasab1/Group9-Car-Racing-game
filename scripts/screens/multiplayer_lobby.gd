extends Control
## Interaction signals for the authored two-driver lobby.

signal copy_requested
signal invite_requested
signal leave_requested
signal configure_requested
signal ready_requested
signal start_requested

func _on_copy() -> void:
	copy_requested.emit()

func _on_invite() -> void:
	invite_requested.emit()

func _on_leave() -> void:
	leave_requested.emit()

func _on_configure() -> void:
	configure_requested.emit()

func _on_ready() -> void:
	ready_requested.emit()

func _on_start() -> void:
	start_requested.emit()
