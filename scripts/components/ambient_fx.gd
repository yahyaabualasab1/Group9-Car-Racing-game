extends Control
class_name RFAmbientFX

var _clock := 0.0

func _process(delta: float) -> void:
	if GameSettings.live.animate:
		_clock += delta
	queue_redraw()

func _draw() -> void:
	var viewport := size
	if viewport.x <= 0 or viewport.y <= 0:
		return
	var glow := float(GameSettings.live.glow) / 75.0
	# A few low-contrast speed lines add depth without competing with the menu.
	for i in range([0, 4, 10, 16][GameSettings.live.quality]):
		var lane := float(i) / 10.0
		var drift := fposmod(_clock * (8.0 + float(i % 3) * 4.0) + float(i) * 128.0, 170.0)
		var x := viewport.x * 0.43 + lane * viewport.x * 0.65 + drift
		draw_line(Vector2(x, viewport.y * 0.20), Vector2(x - 105, viewport.y * 0.75), Color(0, 0.86, 1, 0.045 * glow), 1.0)
	# Slowly moving dust motes catch the colored garage lights.
	for i in range([0, 10, 30, 55][GameSettings.live.particles]):
		var phase := float(i) * 179.0
		var x := fposmod(phase + _clock * (8.0 + float(i % 4) * 3.5), viewport.x)
		var y := fposmod(float(i) * 109.0 + sin(_clock * 0.35 + float(i)) * 8.0, viewport.y)
		var alpha := 0.09 + (sin(_clock * 0.6 + float(i) * 0.7) + 1.0) * 0.025
		draw_circle(Vector2(x, y), 1.0 + float(i % 3) * 0.25, Color(0.55, 0.88, 1.0, alpha))
	# Wet-ground glints sweep across the bottom edge at an intentionally slow pace.
	var sweep_x := fposmod(_clock * 42.0, viewport.x + 240.0) - 120.0
	draw_line(Vector2(sweep_x, viewport.y * 0.82), Vector2(sweep_x + 76, viewport.y * 0.82), Color(0.0, 0.89, 1.0, 0.22 * glow), 2.0)

