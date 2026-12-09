@tool
extends Control
## Draws the catalog's conceptual route, including start and finish markers.

const TRACKS := preload("res://scripts/data/track_catalog.gd")

const ROUTE := preload("res://scripts/race/preview_route.gd")

@export var use_authored_curve := false
@export var editor_track_id := "neon_district"
var route: Array = []
var accent := Color("#00e5ff")

func _ready() -> void:
	if use_authored_curve:
		show_authored_track(editor_track_id)
	elif Engine.is_editor_hint():
		var track := TRACKS.by_id("neon_district")
		set_route(track.route, track.accent)

func show_authored_track(id: String) -> void:
	var track := TRACKS.by_id(id)
	var course := ROUTE.new({"track_id": id, "mode_id": "circuit"})
	set_route(Array(course.normalized), track.accent)

func set_route(points: Array, color: Color) -> void:
	route = points
	accent = color
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

func _draw() -> void:
	for x in range(0, int(size.x), 18):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color("#54668434"))
	for y in range(0, int(size.y), 18):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("#54668434"))
	if route.size() < 2:
		return
	var points := PackedVector2Array()
	for point: Vector2 in route:
		points.append(point * size)
	draw_polyline(points, Color(accent, 0.31), 10.0, true)
	draw_polyline(points, accent.lightened(0.18), 4.0, true)
	draw_circle(points[0], 5.5, Color.WHITE, true, -1, true)
	if not points[0].is_equal_approx(points[-1]):
		draw_circle(points[-1], 5.5, Color("#f5f500"), true, -1, true)

