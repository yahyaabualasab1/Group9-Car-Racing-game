@tool
extends Node2D
## Static, deterministic track illustration. The path is only for the demo.

const TRACKS := preload("res://scripts/data/track_catalog.gd")
const ROUTE := preload("res://scripts/race/preview_route.gd")
@export_range(48.0, 260.0, 1.0) var road_width := 114.0:
	set(value):
		road_width = value
		if is_node_ready():
			_redraw_track()
@export var scenery_seed := 41821:
	set(value):
		scenery_seed = value
		if is_node_ready():
			scenery.queue_redraw()
const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const CONTAINER_COLORS := [Color("#295465"), Color("#58362e"), Color("#384856"), Color("#514053")]
var track: Dictionary
var route: RefCounted
var rng := RandomNumberGenerator.new()
var glow: GradientTexture2D
var active_layout: Node2D
@export var track_id := "neon_district"
@export var show_editor_vehicles := true:
	set(value):
		show_editor_vehicles = value
		if is_node_ready() and Engine.is_editor_hint():
			$PreviewVehicles.visible = value
@export_enum("circuit", "sprint") var editor_mode := "circuit":
	set(value):
		editor_mode = value
		if Engine.is_editor_hint() and is_node_ready():
			_refresh_editor_preview()
@onready var scenery: Node2D = $Scenery
@onready var road: Node2D = $Road
@onready var markings: Node2D = $Road/Markings
@onready var lights: Node2D = $Road/Lights
@onready var start_line: Node2D = $Road/StartLine
@onready var finish_line: Node2D = $Road/FinishLine

func _ready() -> void:
	$PreviewVehicles.visible = Engine.is_editor_hint() and show_editor_vehicles
	if Engine.is_editor_hint():
		$Route.curve.changed.connect(_refresh_editor_preview)
		var sprint_path := get_node_or_null("SprintRoute") as Path2D
		if sprint_path:
			sprint_path.curve.changed.connect(_refresh_editor_preview)
		_refresh_editor_preview()
	else:
		GameSettings.changed.connect(_redraw_track)

func _refresh_editor_preview() -> void:
	var path := $Route as Path2D
	if editor_mode == "sprint" and has_node("SprintRoute"):
		path = $SprintRoute
	var configuration := {"track_id": track_id, "mode_id": editor_mode}
	setup(configuration, ROUTE.new(configuration, path.curve))

func setup(settings: Dictionary, preview_route: ROUTE) -> void:
	track = TRACKS.by_id(settings.track_id)
	route = preview_route
	var sprint: bool = settings.mode_id == "sprint" and track.id == "port_after_dark"
	if has_node("GameplayLayout/Sprint"):
		$GameplayLayout/Circuit.visible = not sprint
		$GameplayLayout/Sprint.visible = sprint
		$Gates/CircuitFinish.visible = not sprint
		$Gates/SprintFinish.visible = sprint
		active_layout = $GameplayLayout/Sprint if sprint else $GameplayLayout/Circuit
	else:
		active_layout = $GameplayLayout/Default

	if not Engine.is_editor_hint():
		for layout in $GameplayLayout.get_children():
			var boundaries = layout.get_node_or_null("TrackBoundaries")

			if boundaries:
				boundaries.collision_layer = 2 if layout == active_layout else 0
				boundaries.collision_mask = 1 if layout == active_layout else 0

			for shape in layout.find_children("*", "CollisionShape2D", true, false):
				shape.set_deferred("disabled", layout != active_layout)

	finish_line.visible = not route.closed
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
	_redraw_track()

func _redraw_track() -> void:
	scenery.queue_redraw()
	road.queue_redraw()
	markings.queue_redraw()
	lights.queue_redraw()
	start_line.queue_redraw()
	finish_line.queue_redraw()
	if has_node("Scenery/CargoShip"):
		$Scenery/CargoShip.queue_redraw()
		$Scenery/Cranes.queue_redraw()

func _draw_scenery() -> void:
	if track.is_empty() or route.curve.point_count < 2:
		return
	rng.seed = scenery_seed
	match track.id:
		"neon_district": _city()
		"port_after_dark": _port()
		"midnight_ridge": _ridge()

func _city() -> void:
	for x in range(-28, 1960, 184):
		scenery.draw_rect(Rect2(x, 0, 35, 1080), Color("#101524"))
	for y in range(0, 1160, 146):
		scenery.draw_rect(Rect2(0, y, 1920, 32), Color("#101524"))
		for x in range(0, 1930, 36):
			scenery.draw_line(Vector2(x, y + 16), Vector2(x + 12, y + 16), Color("#40516988"), 1)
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
			scenery.draw_rect(Rect2(at, Vector2(4, 2)), Color(color, 0.72))

func _rooftop(block: Rect2, kind: int) -> void:
	scenery.draw_rect(Rect2(block.position + Vector2(14 + kind * 3, 19 + kind * 2), block.size), Color("#0a0c18"))
	scenery.draw_rect(block.grow(5), Color("#121624"))
	scenery.draw_rect(block, Color("#252b44").lightened(kind * 0.035))
	scenery.draw_rect(block.grow(-6), Color("#191e32"))
	scenery.draw_rect(block.grow(-10), Color("#424b67"), false, 1.5)
	var neon := Color("#57d0ed") if kind % 2 == 0 else Color("#c665f6")
	scenery.draw_line(block.position, block.position + Vector2(block.size.x, 0), Color(neon, 0.20), 9)
	scenery.draw_line(block.position, block.position + Vector2(block.size.x, 0), Color(neon, 0.79), 2)
	for row in range(1 + kind % 2):
		var at := block.position + Vector2(17 + kind * 6, 17 + 29 * row)
		scenery.draw_rect(Rect2(at + Vector2(3, 4), Vector2(31, 18)), Color("#0f1424"))
		scenery.draw_rect(Rect2(at, Vector2(31, 18)), Color("#48546b"), false, 2)
		scenery.draw_line(at + Vector2(6, 6), at + Vector2(24, 6), Color("#7788a6"), 1)
		scenery.draw_line(at + Vector2(6, 11), at + Vector2(24, 11), Color("#7788a6"), 1)
	_light(block.position + Vector2(0, block.size.y * 0.48), 48, Color(neon, 0.34))

func _city_plaza(block: Rect2) -> void:
	scenery.draw_rect(block, Color("#253049"))
	for index in range(4):
		var spot := Rect2(block.position + Vector2(8 + 17 * index, 15), Vector2(13, 27))
		scenery.draw_rect(spot, Color("#70949c80"), false, 1.0)
		if index % 2:
			scenery.draw_rect(spot.grow(-2), Color("#437288"))
	for index in range(3):
		var at := block.position + Vector2(16 + 24 * index, block.size.y - 14)
		scenery.draw_circle(at, 9, Color("#2f5656"), true, -1, true)
		_light(at, 24, Color("#16dcff20"))

func _port() -> void:
	scenery.draw_rect(Rect2(1680, 0, 240, 1080), Color("#101e32"))
	for index in range(100):
		var at := Vector2(rng.randf_range(1680, 1918), rng.randf_range(0, 1080))
		scenery.draw_line(at, at + Vector2(rng.randf_range(10, 36), 0), Color("#35678059"), 2)
	scenery.draw_rect(Rect2(1662, 0, 18, 1080), Color("#5a5961"))
	scenery.draw_rect(Rect2(1674, 0, 6, 1080), Color("#e4a454"))
	for y in range(74, 1060, 165):
		scenery.draw_rect(Rect2(1672, y, 34, 10), Color("#212739"))

func _draw_cranes() -> void:
	if track.is_empty():
		return
	var cranes: Node2D = $Scenery/Cranes
	for y in [204.0, 557.0, 874.0]:
		var base := Vector2(1654, y)
		cranes.draw_rect(Rect2(base - Vector2(13, 13), Vector2(26, 26)), Color("#d39758"), false, 4)
		cranes.draw_line(base + Vector2(3, 9), base + Vector2(155, 9), Color("#121929"), 10)
		cranes.draw_line(base, base + Vector2(155, 0), Color("#ad7c4f"), 6)
		cranes.draw_line(base - Vector2(0, 9), base + Vector2(128, -9), Color("#d6a06a"), 2)
		for offset in range(0, 125, 17):
			cranes.draw_line(base + Vector2(offset, -9), base + Vector2(offset + 9, 0), Color("#ba895e"), 1)
		_light(base + Vector2(110, 0), 72, Color("#ffc36d65"), cranes)
		cranes.draw_circle(base + Vector2(110, 0), 4, Color("#ffc36d"), true, -1, true)

func _draw_cargo_ship() -> void:
	if track.is_empty():
		return
	var ship: Node2D = $Scenery/CargoShip
	var hull := PackedVector2Array([Vector2(-52, 208), Vector2(52, 208), Vector2(57, -115),
		Vector2(36, -193), Vector2(0, -242), Vector2(-36, -193), Vector2(-57, -115), Vector2(-52, 208)])
	ship.draw_set_transform(Vector2(8, 12))
	ship.draw_colored_polygon(hull, Color("#080f1f"))
	ship.draw_set_transform(Vector2.ZERO)
	ship.draw_colored_polygon(hull, Color("#293849"))
	ship.draw_polyline(hull, Color("#5b758a"), 2, true)
	ship.draw_rect(Rect2(-42, 146, 84, 47), Color("#778392"))
	for row in range(7):
		for col in range(3):
			var deck := Rect2(-40 + col * 28, -119 + row * 35, 24, 29)
			ship.draw_rect(deck, CONTAINER_COLORS[(row + col) % CONTAINER_COLORS.size()])
			ship.draw_rect(deck.grow(-2), Color("#b5c6d94a"), false, 1)
	ship.draw_set_transform(Vector2.ZERO)

func _ridge() -> void:
	for contour in range(18):
		var points := PackedVector2Array()
		for x in range(-24, 1980, 30):
			var y := 680.0 + contour * 19.0 + sin(float(x) * 0.0032 + float(contour) * 0.15) * 109.0 - x * 0.18
			points.append(Vector2(x, y))
		scenery.draw_polyline(points, Color("#4d536065"), 5.0 if contour % 4 == 0 else 2.0, true)
	for index in range(560):
		var at := Vector2(rng.randf_range(2, 1918), rng.randf_range(0, 1080))
		if route.curve.get_closest_point(at).distance_to(at) < 79.0:
			continue
		var size := rng.randf_range(4, 18)
		scenery.draw_circle(at + Vector2(5, 8), size * 1.05, Color("#0c1420"))
		var crown := PackedVector2Array()
		for leaf in range(10):
			var radius := size * (0.68 if leaf % 2 else 1.0)
			crown.append(at + Vector2.from_angle(TAU * leaf / 10.0) * radius)
		scenery.draw_colored_polygon(crown, Color("#253b45").lightened(rng.randf_range(0.0, 0.15)))
		scenery.draw_arc(at, size * 0.7, 3.2, 5.2, 8, Color("#7aa99b65"), 1.4, true)
		if index % 8 == 0:
			scenery.draw_circle(at, 2.2, Color("#bd7c85"))

func _clear_of_road(region: Rect2) -> bool:
	for point in [region.position, region.end, region.get_center(),
			Vector2(region.position.x, region.end.y), Vector2(region.end.x, region.position.y)]:
		if route.curve.get_closest_point(point).distance_to(point) < 75.0:
			return false
	return true

func _light(at: Vector2, diameter: float, color: Color, target: Node2D = null) -> void:
	var strength := 1.0
	if not Engine.is_editor_hint():
		strength = float(GameSettings.live.glow) / 75.0 * float([0.0, 0.45, 1.0, 1.35][GameSettings.live.quality])
	color.a = minf(1.0, color.a * strength)
	var extent := Vector2.ONE * diameter
	var layer := target if target else scenery
	layer.draw_texture_rect(glow, Rect2(at - extent * 0.5, extent), false, color)

func _draw_road() -> void:
	if track.is_empty() or route.curve.point_count < 2:
		return
	var baked: PackedVector2Array = route.curve.get_baked_points()
	var accent: Color = track.accent
	road.draw_polyline(baked, Color(accent, 0.10), road_width + 30.0, true)
	road.draw_polyline(baked, Color("#090c18"), road_width + 18.0, true)
	road.draw_polyline(baked, Color("#5e6171"), road_width + 10.0, true)
	road.draw_polyline(baked, Color("#222934"), road_width, true)
	road.draw_polyline(baked, Color("#303b4b"), road_width - 21.0, true)
	road.draw_polyline(baked, Color("#293340"), road_width - 31.0, true)

func _draw_markings() -> void:
	if track.is_empty() or route.curve.point_count < 2:
		return
	var accent: Color = track.accent
	var length: float = route.curve.get_baked_length()
	for distance in range(5, int(length) - 15, 36):
		var sample: Transform2D = route.curve.sample_baked_with_rotation(float(distance))
		var a := sample.origin - sample.x * 9
		var b := sample.origin + sample.x * 9
		markings.draw_line(a, b, Color("#98a9b682"), 2, true)
		for side in [-1, 1]:
			var kerb: Vector2 = sample.y * (road_width * 0.48 * side)
			markings.draw_line(a + kerb, b + kerb, Color(accent, 0.85) if distance % 72 == 5 else Color("#e3e3e96a"), 3, true)
		if distance % 72 == 5:
			var reflection: Vector2 = sample.origin + sample.y * (-29.0 if distance % 144 == 5 else 29.0)
			markings.draw_line(reflection - sample.x * 21, reflection + sample.x * 26, Color(accent, 0.12), 2.0, true)

func _draw_lights() -> void:
	if track.is_empty() or route.curve.point_count < 2:
		return
	var accent: Color = track.accent
	var length: float = route.curve.get_baked_length()
	for distance in range(5, int(length) - 15, 36):
		var sample: Transform2D = route.curve.sample_baked_with_rotation(float(distance))
		if distance % 108 == 5:
			for side in [-1, 1]:
				var lamp: Vector2 = sample.origin + sample.y * (road_width * 0.67 * side)
				_light(lamp, 100, Color(accent, 0.38), lights)
				lights.draw_circle(lamp, 3.6, Color(accent, 0.90), true, -1, true)

func _draw_start_line() -> void:
	if not track.is_empty() and route.curve.point_count >= 2:
		_grid_line(start_line, 0, "START / FINISH" if route.closed else "START")

func _draw_finish_line() -> void:
	if not track.is_empty() and route.curve.point_count >= 2 and not route.closed:
		_grid_line(finish_line, route.curve.get_baked_length(), "FINISH")

func _grid_line(grid: Node2D, distance: float, title: String) -> void:
	var sample: Transform2D = route.curve.sample_baked_with_rotation(distance)
	grid.draw_set_transform(sample.origin, sample.get_rotation())
	for row in range(2):
		for col in range(12):
			grid.draw_rect(Rect2(-10 + row * 10, -54 + col * 9, 10, 9),
				Color("#e9eef6") if (col + row) % 2 else Color("#101623"))
	grid.draw_set_transform(Vector2.ZERO)
	var font: Font = FONT if Engine.is_editor_hint() else GameSettings.localized_font(FONT)
	grid.draw_string(font, sample.origin + Vector2(19, 55), tr(title), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ddedff"))
