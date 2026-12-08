@tool
extends Control

@export var muted := false:
	set(value):
		muted = value
		queue_redraw()

func _draw() -> void:
	var cyan := Color("#00e5ff")
	draw_colored_polygon(PackedVector2Array([Vector2(2, 10), Vector2(8, 10), Vector2(15, 4),
		Vector2(15, 24), Vector2(8, 18), Vector2(2, 18)]), cyan)
	if muted:
		draw_line(Vector2(19, 10), Vector2(26, 18), cyan, 2.0, true)
		draw_line(Vector2(26, 10), Vector2(19, 18), cyan, 2.0, true)
	else:
		draw_arc(Vector2(14, 14), 8, -0.9, 0.9, 12, cyan, 1.5, true)
		draw_arc(Vector2(14, 14), 12, -0.9, 0.9, 12, cyan, 1.5, true)
