extends Node2D
## Static, deterministic track illustration. The path is only for the demo.

const TRACKS := preload("res://scripts/data/track_catalog.gd")
const WORLD_SIZE := Vector2(1920, 1080)
const ROAD_WIDTH := 114.0
const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const CONTAINER_COLORS := [Color("#295465"), Color("#58362e"), Color("#384856"), Color("#514053")]
var track: Dictionary
var route: RefCounted
var rng := RandomNumberGenerator.new()
var glow: GradientTexture2D

func _ready() -> void:
	GameSettings.changed.connect(queue_redraw)

func setup(settings: Dictionary, preview_route: RefCounted) -> void:
	track = TRACKS.by_id(settings.track_id)
	route = preview_route
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color("#ffffff35"), Color("#ffffff00")])
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	glow = GradientTexture2D.new()
	glow.width = 96
	glow.height = 96
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	queue_redraw()

func _draw() -> void:
	if track.is_empty():
		return
	rng.seed = 41821
	match track.id:
		"neon_district": _city()
		"port_after_dark": _port()
		"midnight_ridge": _ridge()
	_road()

func _city() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#161d31"))
	for x in range(-28, 1960, 184):
		draw_rect(Rect2(x, 0, 35, 1080), Color("#101524"))
	for y in range(0, 1160, 146):
		draw_rect(Rect2(0, y, 1920, 32), Color("#101524"))
		for x in range(0, 1930, 36):
			draw_line(Vector2(x, y + 16), Vector2(x + 12, y + 16), Color("#40516988"), 1)
	for y in range(-25, 1140, 146):
		for x in range(-110, 1990, 184):
			var origin := Vector2(x + rng.randi_range(18, 37), y + rng.randi_range(53, 64))
			var block := Rect2(origin, Vector2(rng.randi_range(79, 132), rng.randi_range(72, 105)))
			if not _clear_of_road(block.grow(8)):
				continue
			var kind := rng.randi_range(0, 4)
			if kind == 4:
				_city_plaza(block)
			else:
				_rooftop(block, kind)
	for number in range(88):
		var at := Vector2(rng.randf_range(0, 1920), rng.randf_range(0, 1080))
		if route.curve.get_closest_point(at).distance_to(at) > 90.0:
			var color := Color("#72cbf7") if number % 3 else Color("#c467fb")
			_light(at, 26.0, Color(color, 0.24))
			draw_rect(Rect2(at, Vector2(4, 2)), Color(color, 0.72))

func _rooftop(block: Rect2, kind: int) -> void:
	draw_rect(Rect2(block.position + Vector2(14 + kind * 3, 19 + kind * 2), block.size), Color("#0a0c18"))
	draw_rect(block.grow(5), Color("#121624"))
	draw_rect(block, Color("#252b44").lightened(kind * 0.035))
	draw_rect(block.grow(-6), Color("#191e32"))
	draw_rect(block.grow(-10), Color("#424b67"), false, 1.5)
	var neon := Color("#57d0ed") if kind % 2 == 0 else Color("#c665f6")
	draw_line(block.position, block.position + Vector2(block.size.x, 0), Color(neon, 0.20), 9)
	draw_line(block.position, block.position + Vector2(block.size.x, 0), Color(neon, 0.79), 2)
	for row in range(1 + kind % 2):
		var at := block.position + Vector2(17 + kind * 6, 17 + 29 * row)
		draw_rect(Rect2(at + Vector2(3, 4), Vector2(31, 18)), Color("#0f1424"))
		draw_rect(Rect2(at, Vector2(31, 18)), Color("#48546b"), false, 2)
		draw_line(at + Vector2(6, 6), at + Vector2(24, 6), Color("#7788a6"), 1)
		draw_line(at + Vector2(6, 11), at + Vector2(24, 11), Color("#7788a6"), 1)
	_light(block.position + Vector2(0, block.size.y * 0.48), 48, Color(neon, 0.34))

func _city_plaza(block: Rect2) -> void:
	draw_rect(block, Color("#253049"))
	for index in range(4):
		var spot := Rect2(block.position + Vector2(8 + 17 * index, 15), Vector2(13, 27))
		draw_rect(spot, Color("#70949c80"), false, 1.0)
		if index % 2:
			draw_rect(spot.grow(-2), Color("#437288"))
	for index in range(3):
		var at := block.position + Vector2(16 + 24 * index, block.size.y - 14)
		draw_circle(at, 9, Color("#2f5656"), true, -1, true)
		_light(at, 24, Color("#16dcff20"))

func _port() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#242a32"))
	draw_rect(Rect2(1680, 0, 240, 1080), Color("#101e32"))
	for index in range(100):
		var at := Vector2(rng.randf_range(1680, 1918), rng.randf_range(0, 1080))
		draw_line(at, at + Vector2(rng.randf_range(10, 36), 0), Color("#35678059"), 2)
	draw_rect(Rect2(1662, 0, 18, 1080), Color("#5a5961"))
	draw_rect(Rect2(1674, 0, 6, 1080), Color("#e4a454"))
	for y in range(74, 1060, 165):
		draw_rect(Rect2(1672, y, 34, 10), Color("#212739"))
	for y in range(15, 1080, 126):
		for x in range(8, 1680, 181):
			var at := Vector2(x, y)
			if not _clear_of_road(Rect2(at, Vector2(145, 107))):
				continue
			for index in range(rng.randi_range(2, 3)):
				var container := Rect2(at + Vector2(index * 41, 0), Vector2(32, 93))
				var paint: Color = CONTAINER_COLORS[rng.randi_range(0, CONTAINER_COLORS.size() - 1)]
				draw_rect(Rect2(container.position + Vector2(7, 8), container.size), Color("#141820"))
				draw_rect(container, paint)
				draw_rect(container.grow(-2), paint.lightened(0.35), false, 1.0)
				for line in range(6, 91, 7):
					draw_line(container.position + Vector2(4, line), container.position + Vector2(27, line), paint.darkened(0.40), 2)
	_cargo_ship(Vector2(1813, 542))
	for y in [204.0, 557.0, 874.0]:
		var base := Vector2(1654, y)
		draw_rect(Rect2(base - Vector2(13, 13), Vector2(26, 26)), Color("#d39758"), false, 4)
		draw_line(base + Vector2(3, 9), base + Vector2(155, 9), Color("#121929"), 10)
		draw_line(base, base + Vector2(155, 0), Color("#ad7c4f"), 6)
		draw_line(base - Vector2(0, 9), base + Vector2(128, -9), Color("#d6a06a"), 2)
		for offset in range(0, 125, 17):
			draw_line(base + Vector2(offset, -9), base + Vector2(offset + 9, 0), Color("#ba895e"), 1)
		_light(base + Vector2(110, 0), 72, Color("#ffc36d65"))
		draw_circle(base + Vector2(110, 0), 4, Color("#ffc36d"), true, -1, true)

func _cargo_ship(at: Vector2) -> void:
	var hull := PackedVector2Array([Vector2(-52, 208), Vector2(52, 208), Vector2(57, -115),
		Vector2(36, -193), Vector2(0, -242), Vector2(-36, -193), Vector2(-57, -115), Vector2(-52, 208)])
	draw_set_transform(at + Vector2(8, 12))
	draw_colored_polygon(hull, Color("#080f1f"))
	draw_set_transform(at)
	draw_colored_polygon(hull, Color("#293849"))
	draw_polyline(hull, Color("#5b758a"), 2, true)
	draw_rect(Rect2(-42, 146, 84, 47), Color("#778392"))
	for row in range(7):
		for col in range(3):
			var deck := Rect2(-40 + col * 28, -119 + row * 35, 24, 29)
			draw_rect(deck, CONTAINER_COLORS[(row + col) % CONTAINER_COLORS.size()])
			draw_rect(deck.grow(-2), Color("#b5c6d94a"), false, 1)
	draw_set_transform(Vector2.ZERO)

func _ridge() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#141d2c"))
	for contour in range(18):
		var points := PackedVector2Array()
		for x in range(-24, 1980, 30):
			var y := 680.0 + contour * 19.0 + sin(float(x) * 0.0032 + float(contour) * 0.15) * 109.0 - x * 0.18
			points.append(Vector2(x, y))
		draw_polyline(points, Color("#4d536065"), 5.0 if contour % 4 == 0 else 2.0, true)
	for index in range(560):
		var at := Vector2(rng.randf_range(2, 1918), rng.randf_range(0, 1080))
		if route.curve.get_closest_point(at).distance_to(at) < 79.0:
			continue
		var size := rng.randf_range(4, 18)
		draw_circle(at + Vector2(5, 8), size * 1.05, Color("#0c1420"))
		var crown := PackedVector2Array()
		for leaf in range(10):
			var radius := size * (0.68 if leaf % 2 else 1.0)
			crown.append(at + Vector2.from_angle(TAU * leaf / 10.0) * radius)
		draw_colored_polygon(crown, Color("#253b45").lightened(rng.randf_range(0.0, 0.15)))
		draw_arc(at, size * 0.7, 3.2, 5.2, 8, Color("#7aa99b65"), 1.4, true)
		if index % 8 == 0:
			draw_circle(at, 2.2, Color("#bd7c85"))

func _clear_of_road(region: Rect2) -> bool:
	for point in [region.position, region.end, region.get_center(),
			Vector2(region.position.x, region.end.y), Vector2(region.end.x, region.position.y)]:
		if route.curve.get_closest_point(point).distance_to(point) < 75.0:
			return false
	return true

func _light(at: Vector2, diameter: float, color: Color) -> void:
	var strength := float(GameSettings.live.glow) / 75.0 * float([0.0, 0.45, 1.0, 1.35][GameSettings.live.quality])
	color.a = minf(1.0, color.a * strength)
	var extent := Vector2.ONE * diameter
	draw_texture_rect(glow, Rect2(at - extent * 0.5, extent), false, color)

func _road() -> void:
	var baked: PackedVector2Array = route.curve.get_baked_points()
	var accent: Color = track.accent
	draw_polyline(baked, Color(accent, 0.10), ROAD_WIDTH + 30.0, true)
	draw_polyline(baked, Color("#090c18"), ROAD_WIDTH + 18.0, true)
	draw_polyline(baked, Color("#5e6171"), ROAD_WIDTH + 10.0, true)
	draw_polyline(baked, Color("#222934"), ROAD_WIDTH, true)
	draw_polyline(baked, Color("#303b4b"), ROAD_WIDTH - 21.0, true)
	draw_polyline(baked, Color("#293340"), ROAD_WIDTH - 31.0, true)
	var length: float = route.curve.get_baked_length()
	for distance in range(5, int(length) - 15, 36):
		var sample: Transform2D = route.curve.sample_baked_with_rotation(float(distance))
		var a := sample.origin - sample.x * 9
		var b := sample.origin + sample.x * 9
		draw_line(a, b, Color("#98a9b682"), 2, true)
		for side in [-1, 1]:
			var kerb: Vector2 = sample.y * (ROAD_WIDTH * 0.48 * side)
			draw_line(a + kerb, b + kerb, Color(accent, 0.85) if distance % 72 == 5 else Color("#e3e3e96a"), 3, true)
		if distance % 108 == 5:
			for side in [-1, 1]:
				var lamp: Vector2 = sample.origin + sample.y * (ROAD_WIDTH * 0.67 * side)
				_light(lamp, 100, Color(accent, 0.38))
				draw_circle(lamp, 3.6, Color(accent, 0.90), true, -1, true)
		if distance % 72 == 5:
			var reflection: Vector2 = sample.origin + sample.y * (-29.0 if distance % 144 == 5 else 29.0)
			draw_line(reflection - sample.x * 21, reflection + sample.x * 26, Color(accent, 0.12), 2.0, true)
	_grid_line(0.0, "START" if not route.closed else "START / FINISH")
	if not route.closed:
		_grid_line(length, "FINISH")

func _grid_line(distance: float, title: String) -> void:
	var sample: Transform2D = route.curve.sample_baked_with_rotation(distance)
	draw_set_transform(sample.origin, sample.get_rotation())
	for row in range(2):
		for col in range(12):
			draw_rect(Rect2(-10 + row * 10, -54 + col * 9, 10, 9),
				Color("#e9eef6") if (col + row) % 2 else Color("#101623"))
	draw_set_transform(Vector2.ZERO)
	draw_string(GameSettings.localized_font(FONT), sample.origin + Vector2(19, 55), tr(title), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ddedff"))

