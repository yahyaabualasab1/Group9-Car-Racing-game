
@tool
extends CharacterBody2D

const VEHICLES := preload("res://scripts/data/vehicle_catalog.gd")
const PAINT_SHADER := preload("res://scripts/race/preview_sprite.gdshader")
const PAINT := preload("res://scripts/data/vehicle_paint.gd")
const SPEC := preload("res://scripts/data/vehicle_spec.gd")
const TUNING := preload("res://scripts/data/vehicle_driving_profile.gd")

@export var vehicle_id := "vortex_gt"
@export var showroom_spec: SPEC
@export var driving_profile: TUNING

@export var editor_paint: PAINT:
	set(value):
		if editor_paint and editor_paint.changed.is_connected(_refresh_editor_paint):
			editor_paint.changed.disconnect(_refresh_editor_paint)
		editor_paint = value
		if editor_paint:
			editor_paint.changed.connect(_refresh_editor_paint)
		if is_node_ready():
			_refresh_editor_paint()

var accent := Color("#f5f500")
var boost := false
var age := 0.0

@onready var sprite: Sprite2D = $Body

# Driving state
var driving_enabled := false
var remote_input := false

func _held(action: String, bit: int) -> bool:
	return (RaceNet.controls & bit) != 0 if remote_input else Input.is_action_pressed(action)

var road_grip := 1.0
var neon_chaos_controls := false
var current_speed := 0.0
var nitro_amount := 1.0
var nitro_active := false

# Vehicle performance
var MAX_SPEED := 350.0
var ACCELERATION := 200.0
var TURN_SPEED := 2.5
var NITRO_MAX_SPEED := 500.0
var NITRO_ACCELERATION := 400.0

const BRAKING := 300.0
const FRICTION := 100.0
const NITRO_DRAIN := 0.25
const NITRO_RECHARGE := 0.10


func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		_refresh_editor_paint()


func _refresh_editor_paint() -> void:
	if Engine.is_editor_hint() and sprite:
		if editor_paint:
			_apply_paint(
				editor_paint.swatch,
				showroom_spec.source_hue if showroom_spec else VEHICLES.by_id(vehicle_id).source_hue
			)
		else:
			sprite.material = null


func apply_model_art(model: Node2D) -> void:
	var art := model.get_node("Body") as Sprite2D
	vehicle_id = model.vehicle_id
	showroom_spec = model.showroom_spec
	sprite.texture = art.texture
	sprite.region_enabled = art.region_enabled
	sprite.region_rect = art.region_rect
	sprite.scale = art.scale


func setup(racer: Dictionary, local: bool) -> void:
	var vehicle := VEHICLES.by_id(racer.vehicle_id)

	accent = Color("#f5f500") if local else Color("#00e5ff")

	# Apply vehicle performance to the local player
	if local or remote_input:
		var stats: Dictionary = vehicle.stats

		MAX_SPEED = 350.0 * float(stats["SPEED"]) / 92.0
		ACCELERATION = 200.0 * float(stats["ACCELERATION"]) / 86.0
		TURN_SPEED = 2.5 * float(stats["HANDLING"]) / 79.0

		NITRO_MAX_SPEED = 500.0 * float(stats["NITRO"]) / 88.0
		NITRO_ACCELERATION = 400.0 * float(stats["NITRO"]) / 88.0

	# Computer exclusive color and stripes
	if racer.id == "computer_ai":
		_apply_paint(Color("#FFFFFF"), vehicle.source_hue)
		sprite.material.set_shader_parameter("racing_stripes", true)
		sprite.scale *= 0.9
	else:
		var paint := VEHICLES.paint_by_id(racer.paint_id)
		_apply_paint(paint.swatch, vehicle.source_hue)

	$Effects/Underglow.queue_redraw()
	$Effects/RearLighting.queue_redraw()


func _apply_paint(swatch: Color, source_hue: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = PAINT_SHADER
	material.set_shader_parameter("paint", swatch)
	material.set_shader_parameter("source_hue", source_hue)
	sprite.material = material


func _process(delta: float) -> void:
	if visible:
		age += delta
		$Effects/Nitro.queue_redraw()


func _draw_shadow() -> void:
	$Shadow.draw_circle(
		Vector2(4, 5), 33, Color("#09101a75"), true, -1, true
	)


func _draw_underglow() -> void:
	$Effects/Underglow.draw_circle(
		Vector2.ZERO, 32, Color(accent, 0.16), true, -1, true
	)


func _draw_front_lighting() -> void:
	$Effects/FrontLighting.draw_colored_polygon(
		PackedVector2Array([
			Vector2(-15, -36),
			Vector2(15, -36),
			Vector2(43, -100),
			Vector2(-43, -100)
		]),
		Color("#a0e5ff14")
	)


func _draw_rear_lighting() -> void:
	$Effects/RearLighting.draw_arc(
		Vector2.ZERO, 33, 0.25, 2.89, 30,
		Color(accent, 0.77), 2, true
	)


func _draw_nitro() -> void:
	if not boost:
		return

	var tail := 78.0 + 9.0 * sin(age * 33.0)
	var flames: Node2D = $Effects/Nitro

	for x in [-12, 12]:
		flames.draw_line(
			Vector2(x, 36),
			Vector2(x, tail),
			Color("#00d5ff46"),
			9,
			true
		)

		flames.draw_line(
			Vector2(x, 36),
			Vector2(x, tail - 8),
			Color("#a1edff"),
			2,
			true
		)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not driving_enabled:
		nitro_active = false
		return

	var braking := _held("brake", 2)
	# Let Down interrupt throttle and nitro during a key transition.
	var accelerating := _held("accelerate", 1) and not (neon_chaos_controls and braking)

	# Nitro activation
	nitro_active = (
		_held("nitro", 4)
		and accelerating
		and nitro_amount > 0.0
	)

	# Nitro consumption and recharge
	if nitro_active:
		nitro_amount = maxf(
			0.0,
			nitro_amount - NITRO_DRAIN * delta
		)

	elif not _held("nitro", 4):
		nitro_amount = minf(
			1.0,
			nitro_amount + NITRO_RECHARGE * delta
		)

	# Car movement
	if accelerating:
		if nitro_active:
			current_speed += NITRO_ACCELERATION * delta

		elif current_speed <= MAX_SPEED:
			current_speed += ACCELERATION * delta

	elif braking:
		current_speed -= BRAKING * road_grip * delta

	else:
		current_speed = move_toward(
			current_speed,
			0.0,
			FRICTION * delta
		)

	# Speed limit
	if nitro_active:
		current_speed = clampf(
			current_speed,
			-100.0,
			NITRO_MAX_SPEED
		)

	else:
		if current_speed > MAX_SPEED:
			current_speed = move_toward(
				current_speed,
				MAX_SPEED,
				300.0 * delta
			)
		else:
			current_speed = clampf(
				current_speed,
				-100.0,
				MAX_SPEED
			)

	# Steering
	var steering := Input.get_axis(
		"steer_left",
		"steer_right"
	)

	if remote_input:
		steering = float(_held("steer_right", 16)) - float(_held("steer_left", 8))

	if absf(current_speed) > 5.0:
		rotation += steering * road_grip * TURN_SPEED * delta * signf(current_speed)

	velocity = Vector2.UP.rotated(rotation) * current_speed

	move_and_slide()

	# A wall can stop the body while the throttle keeps adding speed.
	# Discard that speed only at a standstill, preserving glancing slides.
	if neon_chaos_controls and get_slide_collision_count() > 0 and get_real_velocity().length() < 5.0:
		current_speed = 0.0
