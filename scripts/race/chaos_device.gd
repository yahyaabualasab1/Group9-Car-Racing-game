@tool
extends Node2D

enum Kind { TIRE, SLIDER, PULSE, ICE }
enum State { OFF, SAFE, WARNING, ACTIVE, COOLING }
const FONT := preload("res://assets/fonts/Orbitron-Bold.ttf")
const CYAN := Color("#55f6ff")
const RED := Color("#ff214d")
const DARK := Color("#100d21")
@export var kind: Kind:
	set(value):
		kind = value
		queue_redraw()
@export var phase := 0.0
@export var radius := 34.0
var state := State.OFF
var clock := 0.0
var remaining := 0.0
var anchor: Vector2
var frame: Transform2D
var offset: float
var side: float
var amplitude := 0.0

func configure(path: Curve2D) -> void:
	anchor = position
	offset = path.get_closest_offset(anchor)
	frame = path.sample_baked_with_rotation(offset)
	side = signf((anchor - frame.origin).dot(frame.y))
	update_stage(1, 0.0)

func update_stage(stage: int, seconds: float) -> void:
	clock = seconds
	var previous := state
	state = State.OFF
	match kind:
		Kind.TIRE:
			state = State.SAFE
		Kind.SLIDER:
			visible = stage >= 2
			set("collision_layer", 2 if visible else 0)
			if visible:
				state = State.ACTIVE
				amplitude = 14 + 3 * (stage - 2)
				position = frame.origin + frame.y * side * (32 + amplitude * sin(seconds * (1.8 + stage * 0.48) + phase))
		Kind.PULSE:
			if stage >= 3:
				var period := 4.6 - (stage - 3) * 0.55
				# Start each stage with enough time to see the complete warning.
				var time := fposmod(seconds + 1.0 + phase * 0.35, period)
				remaining = period - time
				if time < 0.36 + (stage - 3) * 0.11:
					state = State.ACTIVE
				elif time < 1.0:
					state = State.COOLING
				elif remaining <= 1.65:
					state = State.WARNING
				else:
					state = State.SAFE
				if state == State.ACTIVE and previous != state:
					GameAudio.cue("error")
		Kind.ICE:
			visible = stage >= 4
			if visible:
				state = State.ACTIVE
	queue_redraw()

func contains(point: Vector2) -> bool:
	if state != State.ACTIVE:
		return false
	if kind == Kind.ICE:
		return Rect2(-92,-59,184,118).has_point(frame.affine_inverse() * point)
	return kind == Kind.PULSE and position.distance_to(point) <= radius

func _draw() -> void:
	match kind:
		Kind.TIRE:
			draw_circle(Vector2.ZERO, 18, DARK)
			for i in 14:
				draw_arc(Vector2.ZERO, 15, i * TAU/14, (i+0.79)*TAU/14, 4, Color("#ff5276"), 5, true)
			draw_circle(Vector2.ZERO, 9, Color("#9989ac"), false, 3, true)
			draw_circle(Vector2.ZERO, 5, Color.BLACK)
		Kind.SLIDER:
			var axis := frame.y if frame.y != Vector2.ZERO else Vector2.DOWN
			var center := frame.origin + axis * side * 32 - position
			if not Engine.is_editor_hint():
				draw_line(center-axis*amplitude, center+axis*amplitude, CYAN, 5)
			draw_set_transform(Vector2.ZERO,axis.angle())
			draw_circle(Vector2.ZERO, 20, Color(CYAN,0.28))
			draw_circle(Vector2.ZERO, 17, DARK)
			draw_arc(Vector2.ZERO, 16, 0, TAU, 32, CYAN, 3, true)
			for s in [-1,1]:
				draw_polyline(PackedVector2Array([Vector2(4*s,-7),Vector2(11*s,0),Vector2(4*s,7)]), Color.WHITE, 3)
		Kind.PULSE:
			var color := Color("#786789")
			if state == State.WARNING:
				color = RED if sin(clock*20) > 0 else Color("#ffb845")
			elif state == State.ACTIVE:
				color = RED
			elif state == State.COOLING:
				color = CYAN
			draw_circle(Vector2.ZERO, radius, Color(color,0.26))
			for i in 6:
				draw_arc(Vector2.ZERO,radius,i*PI/3+0.06,(i+1)*PI/3-0.06,12,color,4,true)
			if state == State.ACTIVE:
				draw_circle(Vector2.ZERO, radius*0.65, Color("#ff954b"))
				for i in 12:
					var ray := Vector2.RIGHT.rotated(i*TAU/12+clock)
					draw_line(ray*7,ray*(32+8*sin(clock*41+i)),Color.WHITE,4)
			else:
				draw_circle(Vector2.ZERO, radius*0.78, DARK)
				var label := "%.1f" % (ceilf(remaining*10)/10) if state == State.WARNING else "×"
				draw_string(FONT,Vector2(-30,8),label,HORIZONTAL_ALIGNMENT_CENTER,60,21,Color.WHITE if state == State.WARNING else color)
		Kind.ICE:
			draw_set_transform(Vector2.ZERO,frame.get_rotation())
			draw_rect(Rect2(-92,-59,184,118),Color(CYAN,0.23))
			for i in range(-84,80,24):
				draw_line(Vector2(i,-52),Vector2(i+16,52),Color(CYAN,0.6),3)
			for s in [-1,1]:
				draw_line(Vector2(-92,s*55),Vector2(92,s*55),CYAN,4)
