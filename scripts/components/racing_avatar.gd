extends Control

var accent := Color("#f5f500")

func _ready() -> void:
	custom_minimum_size = Vector2(56, 56)
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var side := minf(size.x, size.y)
	var center := size * 0.5
	draw_circle(center, side * 0.46, Color("#101622"))
	draw_arc(center, side * 0.44, -2.8, 2.75, 42, accent, 2.0, true)
	var helmet := PackedVector2Array()
	for point: Vector2 in [Vector2(.22,.61), Vector2(.23,.42), Vector2(.35,.27), Vector2(.58,.23), Vector2(.75,.33), Vector2(.81,.5), Vector2(.72,.68), Vector2(.55,.77), Vector2(.36,.73)]:
		helmet.append(center + (point - Vector2(.5,.5)) * side)
	draw_colored_polygon(helmet, accent)
	var visor := PackedVector2Array()
	for point: Vector2 in [Vector2(.35,.48), Vector2(.77,.39), Vector2(.81,.48), Vector2(.68,.59), Vector2(.45,.63)]:
		visor.append(center + (point - Vector2(.5,.5)) * side)
	draw_colored_polygon(visor, Color("#1b2134"))
	draw_line(center + Vector2(-.10,.01) * side, center + Vector2(.22,-.08) * side, Color("#f2ffff"), 1.5, true)

