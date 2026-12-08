extends Control
## Input signals for the create and join page.

signal create_requested
signal join_requested(code: String)

func _request_create() -> void:
	create_requested.emit()

func _request_join() -> void:
	join_requested.emit($RoomAccess/Code.text)

func _submit_code(code: String) -> void:
	join_requested.emit(code)
