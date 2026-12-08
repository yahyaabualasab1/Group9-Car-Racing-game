extends Node2D

var color := Color("#a3d7ef")
var elapsed := 0.0
var style := "neon_district"

func _process(delta: float) -> void:
	if GameSettings.live.animate:
		elapsed += delta
	queue_redraw()

func _draw() -> void:
	for index in range([0, 20, 56, 90][GameSettings.live.particles]):
		var x := fposmod(index * 113.0 + elapsed * 41.0, 1930.0)
		var y := fposmod(index * 67.0 + elapsed * 92.0, 1090.0)
		var at := Vector2(x, y)
		if style == "midnight_ridge":
			draw_circle(at, 1.6, Color(color, 0.19), true, -1, true)
		elif style == "port_after_dark":
			draw_line(at, at + Vector2(14, 1), Color(color, 0.13), 1, true)
		else:
			draw_line(at, at + Vector2(-5, 14), Color(color, 0.16), 1, true)

