@tool
extends Control

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN
const TRACKS := preload("res://scripts/data/track_catalog.gd")
@export var local_color := Color("#f5f500")
@export var opponent_color := Color("#00e5ff")
var layout := PackedVector2Array()
var markers: Dictionary = {}
var own_id := ""

func _ready() -> void:
	resized.connect(queue_redraw)
	if Engine.is_editor_hint():
		set_layout(PackedVector2Array(TRACKS.by_id("neon_district").route))

func set_layout(points: PackedVector2Array) -> void:
	layout = points.duplicate()
	queue_redraw()

func set_markers(positions: Dictionary, local_id: String) -> void:
	markers = positions
	own_id = local_id
	queue_redraw()

func _draw() -> void:
	var bounds := Rect2(Vector2(12, 5), size - Vector2(24, 10))
	for x in range(0, int(size.x), 20):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color("#688cba27"), 1)
	for y in range(0, int(size.y), 20):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color("#688cba27"), 1)
	if layout.size() < 2:
		return
	var points := PackedVector2Array()
	for point in layout:
		points.append(bounds.position + bounds.size * point)
	draw_polyline(points, Color("#7188a677"), 7, true)
	draw_polyline(points, Color("#b8cedd"), 2, true)
	draw_rect(Rect2(points[0] - Vector2(4,4), Vector2(8,8)), Color.WHITE, false, 2)
	if not layout[0].is_equal_approx(layout[-1]):
		draw_rect(Rect2(points[-1] - Vector2(4,4), Vector2(8,8)), Color("#ff8bb8"), true)
	for id in markers:
		var at: Vector2 = bounds.position + bounds.size * markers[id]
		draw_circle(at, 7.0, Color("#061220"), true, -1, true)
		if id == own_id:
			draw_circle(at, 4.8, local_color, true, -1, true)
		else:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0,-6), at + Vector2(6,0),
				at + Vector2(0,6), at + Vector2(-6,0)]), opponent_color)

