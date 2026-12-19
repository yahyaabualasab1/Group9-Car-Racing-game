@tool
extends RefCounted
## Shares the conceptual path between the illustration and the demo telemetry.

const ROUTES := {
	"neon_chaos": preload("res://scenes/race/tracks/neon_chaos_route.tres"),
	"neon_district": preload("res://scenes/race/tracks/neon_district_route.tres"),
	"port_after_dark": preload("res://scenes/race/tracks/port_after_dark_route.tres"),
	"midnight_ridge": preload("res://scenes/race/tracks/midnight_ridge_route.tres"),
}
const HARBOR_SPRINT := preload("res://scenes/race/tracks/port_after_dark_sprint_route.tres")
const EXTENT := Vector2(1640, 800)
const ORIGIN := Vector2(140, 137)
var normalized := PackedVector2Array()
var curve: Curve2D
var closed := false

func _init(configuration: Dictionary, authoring_curve: Curve2D = null) -> void:
	if authoring_curve:
		curve = authoring_curve
	elif configuration.track_id == "port_after_dark" and configuration.mode_id == "sprint":
		curve = HARBOR_SPRINT
	else:
		curve = ROUTES[configuration.track_id]
	if curve.point_count < 2:
		return
	closed = curve.get_point_position(0).is_equal_approx(curve.get_point_position(curve.point_count - 1))
	for point in curve.get_baked_points():
		normalized.append((point - ORIGIN) / EXTENT)

func to_world(point: Vector2) -> Vector2:
	return ORIGIN + point * EXTENT

func map_position(progress: float, lane: float) -> Vector2:
	var sample := curve.sample_baked_with_rotation(clampf(progress, 0.0, 1.0) * curve.get_baked_length())
	return (sample.origin + sample.y * lane - ORIGIN) / EXTENT

func to_map(point: Vector2) -> Vector2:
	return (point - ORIGIN) / EXTENT
