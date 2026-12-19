@tool
extends Node2D
## Draw signals belong only to the three first tracks. The original track still
## selects the course, maintains the layout and schedules every redraw.
const HUD := preload("res://scenes/race/art/race_instruments.tscn")
@export var rail := Color("#09eafa"):
	set(value):
		rail = value
		if is_node_ready(): get_parent()._redraw_track()
@export var reflector := Color("#edff48"):
	set(value):
		reflector = value
		if is_node_ready(): get_parent()._redraw_track()
@export var asphalt := Color("#243047"):
	set(value):
		asphalt = value
		if is_node_ready(): get_parent()._redraw_track()
@onready var course = get_parent()

func _ready() -> void:
	if Engine.is_editor_hint(): return
	var race = get_node_or_null("../../..")
	if race and race.has_node("GameplayHUD"):
		race.ready.connect(_dress_active_race.bind(race), CONNECT_ONE_SHOT)

func _dress_active_race(race: Node) -> void:
	if race.world != course: return
	# Read the authored Control offsets off-tree. Never replace a live HUD node.
	var layout := HUD.instantiate()
	layout.get_node("InstrumentStyle").dress(race.hud, rail, layout.get_node("Surface"))
	layout.free()
	if DisplayServer.get_name() != "headless":
		_cache_decor.call_deferred()

# Render the static decoration once at design resolution. Road, lights, cars,
# collision objects, markers and HUD remain on their original canvases.
var decor: SubViewport

func _cache_decor() -> void:
	var layer := Sprite2D.new()
	layer.centered = false
	decor = SubViewport.new()
	decor.world_2d = World2D.new()
	decor.disable_3d = true
	decor.transparent_bg = true
	decor.size = Vector2i(1920,1080)
	decor.render_target_update_mode = SubViewport.UPDATE_ONCE
	decor.gui_disable_input = true
	var brush := Node2D.new()
	brush.draw.connect(_paint_decor.bind(brush))
	layer.add_child(decor)
	decor.add_child(brush)
	add_child(layer)
	move_child(layer,0)
	layer.texture = decor.get_texture()
	for prop in get_children():
		if prop.get_script() == preload("res://scenes/race/art/landmark.gd"):
			prop.reparent(brush,false)
	queue_redraw()

func _draw_scenery() -> void:
	if not course or not course.route: return
	if decor:
		decor.get_child(0).queue_redraw()
		decor.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_paint_decor(self)

func _paint_decor(brush: Node2D) -> void:
	match course.track_id:
		"neon_district":
			for x in range(0,1950,184):
				brush.draw_rect(Rect2(x,0,29,1080), Color("#080f1d"))
				brush.draw_dashed_line(Vector2(x+14,0),Vector2(x+14,1080),Color("#324860"),1.2,13)
			for y in range(0,1100,144):
				brush.draw_rect(Rect2(0,y,1920,23),Color("#0b1122"))
				brush.draw_dashed_line(Vector2(0,y+11),Vector2(1920,y+11),Color("#34425a"),1.3,11)
				for x in range(0,1950,184):
					for i in 5:
						brush.draw_rect(Rect2(x+34,y+3+i*3.6,7,1.8),Color("#54637c"))
		"port_after_dark":
			for x in range(30,1630,181):
				brush.draw_line(Vector2(x,0), Vector2(x,1080),Color("#4d5357"),1)
				brush.draw_dashed_line(Vector2(x+6,0),Vector2(x+6,1080),Color("#be8a414d"),2,15)
			for y in range(0,1080,126):
				brush.draw_rect(Rect2(0,y,1668,11),Color("#080e18"))
				brush.draw_line(Vector2(0,y+4), Vector2(1668,y+4),Color("#475461"),1)
			brush.draw_rect(Rect2(1654,0,22,1080),Color("#414653"))
			for y in range(-8,1100,22):
				brush.draw_line(Vector2(1655,y),Vector2(1674,y+14), Color("#db8e37"),7,true)
			for y in range(0,1100,170):
				brush.draw_rect(Rect2(1651,y-8,47,16),Color("#151e29"))
				course._light(Vector2(1681,y),110,Color(rail,0.6),brush)
				brush.draw_rect(Rect2(1678,y-4,7,8), Color("#fff3b0"))
		"midnight_ridge":
			var rng := RandomNumberGenerator.new()
			rng.seed = course.scenery_seed
			for i in 840:
				var p := Vector2(rng.randf_range(0,1920),rng.randf_range(0,1080))
				var r := rng.randf_range(3,14)
				var v := Vector2.from_angle(rng.randf()*TAU)
				var n := v.orthogonal()
				brush.draw_colored_polygon([p-v*r,p+n*r*0.6,p+v*r*1.4,p-n*r],Color("#0a0b20a0"))
				brush.draw_colored_polygon([p-v*r,p-n*r,p+v*r*0.6],Color("#4c427961"))
				if i%9 == 0:
					brush.draw_circle(p,1.6,Color("#86e3ffb1"))

func _draw_road() -> void:
	if not course or not course.route: return
	var path: PackedVector2Array = course.route.curve.get_baked_points()
	if path.size() < 2: return
	var w: float = course.road_width
	var road: Node2D = course.road
	# Concentric strokes share the exact baked centerline. The luminous band
	# straddles the original boundary at ±road_width/2.
	for pair in [[38,Color("#02071970")],[26,Color("#050917")],[21,Color("#404d64")],
			[17,Color("#090f21")],[13,Color(rail,0.18)],[8,Color(rail,0.33)],
			[4,rail],[-2,rail.lightened(0.65)],[-5,asphalt.darkened(0.4)],
			[-13,asphalt.lightened(0.15)],[-16,asphalt],[-29,asphalt.darkened(0.13)],
			[-49,asphalt],[-65,asphalt.darkened(0.09)],[-79,asphalt]]:
		road.draw_polyline(path,pair[1],w+pair[0],true)

func _draw_markings() -> void:
	if not course or not course.route: return
	var curve: Curve2D = course.route.curve
	var ink: Node2D = course.markings
	var half: float = course.road_width * 0.5
	var centerline := PackedVector2Array()
	var white := PackedVector2Array()
	var color := PackedVector2Array()
	for d in range(26,int(curve.get_baked_length())-15,32):
		var f := curve.sample_baked_with_rotation(d)
		var index := (d-26)/32
		centerline.append_array([f.origin-f.x*8,f.origin+f.x*8])
		for side in [-1,1]:
			var p: Vector2 = f.origin+f.y*side*(half-5)
			if index%6 < 3:
				(color if index%6==1 else white).append_array([p-f.x*9,p+f.x*9])
			if index%10 == 5:
				var direction := -1.0 if course.track_id=="midnight_ridge" else 1.0
				var center: Vector2 = f.origin+f.y*side*23
				for step in 2:
					var tip := center + f.x * direction * (step*10-4)
					ink.draw_polyline([tip-f.x*direction*6-f.y*7,tip,tip-f.x*direction*6+f.y*7],Color("#c9dce76c"),2.4,true)

	ink.draw_multiline(centerline,Color("#c6d6e381"),2.1,true)
	ink.draw_multiline(white,Color("#e8f6ff"),4,true)
	ink.draw_multiline(color,reflector,4,true)

func _draw_lights() -> void:
	if not course or not course.route: return
	var curve: Curve2D = course.route.curve
	var lamps: Node2D = course.lights
	var housings := PackedVector2Array()
	var strips := PackedVector2Array()
	for d in range(45,int(curve.get_baked_length())-15,118):
		var f := curve.sample_baked_with_rotation(d)
		for side in [-1,1]:
			var p: Vector2 = f.origin+f.y*side*(course.road_width*0.5+9)
			course._light(p,118,Color(rail,0.44),lamps)
			housings.append_array([p-f.x*11,p+f.x*11])
			strips.append_array([p-f.x*9,p+f.x*9])
	lamps.draw_multiline(housings,Color("#070e20"),7,true)
	lamps.draw_multiline(strips,rail.lightened(0.55),2.8,true)
