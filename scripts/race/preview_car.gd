@tool
extends CharacterBody2D

const VEHICLES := preload("res://scripts/data/vehicle_catalog.gd")
const PAINT_SHADER := preload("res://scripts/race/preview_sprite.gdshader")
const PAINT := preload("res://scripts/data/vehicle_paint.gd")
const SPEC := preload("res://scripts/data/vehicle_spec.gd")
const TUNING := preload("res://scripts/data/vehicle_driving_profile.gd")

@export var vehicle_id := "vortex_gt"
## The approved card ratings and showroom artwork.
@export var showroom_spec: SPEC
## Reserved for the gameplay controller. The scripted demo does not read it.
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

func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		_refresh_editor_paint()

func _refresh_editor_paint() -> void:
	if Engine.is_editor_hint() and sprite:
		if editor_paint:
			_apply_paint(editor_paint.swatch, showroom_spec.source_hue if showroom_spec else VEHICLES.by_id(vehicle_id).source_hue)
		else:
			sprite.material = null

## Preserve the authored body instance, transform, script and shape when demo art changes.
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
	var paint := VEHICLES.paint_by_id(racer.paint_id)
	accent = Color("#f5f500") if local else Color("#00e5ff")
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
	$Shadow.draw_circle(Vector2(4, 5), 33, Color("#09101a75"), true, -1, true)

func _draw_underglow() -> void:
	$Effects/Underglow.draw_circle(Vector2.ZERO, 32, Color(accent, 0.16), true, -1, true)

func _draw_front_lighting() -> void:
	$Effects/FrontLighting.draw_colored_polygon(PackedVector2Array([Vector2(-15,-36), Vector2(15,-36),
		Vector2(43,-100), Vector2(-43,-100)]), Color("#a0e5ff14"))

func _draw_rear_lighting() -> void:
	$Effects/RearLighting.draw_arc(Vector2.ZERO, 33, 0.25, 2.89, 30, Color(accent, 0.77), 2, true)

func _draw_nitro() -> void:
	if not boost:
		return
	var tail := 78.0 + 9.0 * sin(age * 33.0)
	var flames: Node2D = $Effects/Nitro
	for x in [-12, 12]:
		flames.draw_line(Vector2(x, 36), Vector2(x, tail), Color("#00d5ff46"), 9, true)
		flames.draw_line(Vector2(x, 36), Vector2(x, tail - 8), Color("#a1edff"), 2, true)
