extends Node2D

const VEHICLES := preload("res://scripts/data/vehicle_catalog.gd")
const PAINT_SHADER := preload("res://scripts/race/preview_sprite.gdshader")

var sprite: Sprite2D
var accent: Color
var boost := false
var age := 0.0

func setup(racer: Dictionary, local: bool) -> void:
	var vehicle := VEHICLES.by_id(racer.vehicle_id)
	var paint := VEHICLES.paint_by_id(racer.paint_id)
	accent = Color("#f5f500") if local else Color("#00e5ff")
	var art: Texture2D = load("res://assets/race_cars/%s.png" % vehicle.id)
	sprite = Sprite2D.new()
	sprite.texture = art
	var material := ShaderMaterial.new()
	material.shader = PAINT_SHADER
	material.set_shader_parameter("paint", paint.swatch)
	material.set_shader_parameter("source_hue", vehicle.source_hue)
	sprite.material = material
	var crop := art.get_image().get_used_rect()
	if crop.size.y > 0:
		sprite.region_enabled = true
		sprite.region_rect = Rect2(crop)
		sprite.scale = Vector2.ONE * (93.0 / float(crop.size.y))
	else:
		sprite.scale = Vector2.ONE * (86.0 / art.get_height())
	add_child(sprite)

func _process(delta: float) -> void:
	if visible:
		age += delta
		queue_redraw()

func _draw() -> void:
	draw_circle(Vector2(4, 5), 33, Color("#09101a75"), true, -1, true)
	draw_circle(Vector2.ZERO, 32, Color(accent, 0.16), true, -1, true)
	draw_arc(Vector2.ZERO, 33, 0.25, 2.89, 30, Color(accent, 0.77), 2, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-15,-36), Vector2(15,-36), Vector2(43,-100), Vector2(-43,-100)]), Color("#a0e5ff14"))
	if boost:
		var tail := 78.0 + 9.0 * sin(age * 33.0)
		for x in [-12, 12]:
			draw_line(Vector2(x, 36), Vector2(x, tail), Color("#00d5ff46"), 9, true)
			draw_line(Vector2(x, 36), Vector2(x, tail - 8), Color("#a1edff"), 2, true)

