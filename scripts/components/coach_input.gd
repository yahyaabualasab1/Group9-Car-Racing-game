extends TextEdit
signal submitted

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not event.shift_pressed and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		accept_event()
		submitted.emit()

