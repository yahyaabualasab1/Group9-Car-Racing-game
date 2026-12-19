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

func _ready() -> void:
	_resize_fonts(self)


func _resize_fonts(node: Node) -> void:
	if node is Label or node is Button:
		var original_size = node.get_theme_font_size("font_size")
		node.add_theme_font_size_override("font_size", roundi(original_size * 0.8))

	for child in node.get_children():
		_resize_fonts(child)
