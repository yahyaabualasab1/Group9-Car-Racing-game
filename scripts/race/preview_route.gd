extends RefCounted
## Shares the conceptual path between the illustration and the demo telemetry.

const TRACKS := preload("res://scripts/data/track_catalog.gd")
const EXTENT := Vector2(1640, 800)
const ORIGIN := Vector2(140, 137)
var normalized := PackedVector2Array()
var curve := Curve2D.new()
var closed := false

func _init(configuration: Dictionary) -> void:
	var track := TRACKS.by_id(configuration.track_id)
	var points: Array = track.get("sprint_route", track.route) if configuration.mode_id == "sprint" else track.route
	closed = points[0] == points[-1]
	var count := points.size() - int(closed)
	for index in range(count + int(closed)):
		var current: Vector2 = points[index % count]
		var previous: Vector2 = points[posmod(index - 1, count)] if closed or index > 0 else current
		var next: Vector2 = points[(index + 1) % count] if closed or index + 1 < count else current
		var tangent := (next - previous) * EXTENT * 0.135
		curve.add_point(to_world(current), -tangent, tangent)
	curve.bake_interval = 5.0
	for point in curve.get_baked_points():
		normalized.append((point - ORIGIN) / EXTENT)

func to_world(point: Vector2) -> Vector2:
	return ORIGIN + point * EXTENT

func map_position(progress: float, lane: float) -> Vector2:
	var sample := curve.sample_baked_with_rotation(clampf(progress, 0.0, 1.0) * curve.get_baked_length())
	return (sample.origin + sample.y * lane - ORIGIN) / EXTENT

