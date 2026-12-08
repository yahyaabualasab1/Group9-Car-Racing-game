extends Control
var angle := 0.0:
	set(value):
		angle = value
		queue_redraw()
var animation := AnimationPlayer.new()

func _ready() -> void:
	add_child(animation)
	animation.add_animation_library(&"", preload("res://resources/animations/coach_scan.tres"))
	visibility_changed.connect(_sync_animation)
	GameSettings.changed.connect(_sync_animation)
	_sync_animation()

func _sync_animation() -> void:
	if is_visible_in_tree() and GameSettings.live.motion:
		if not animation.is_playing():
			animation.play(&"scan")
	else:
		animation.pause()

func _draw() -> void:
	var c := size * 0.5
	var cyan := Color("#59eeff")
	draw_circle(c,111,Color("#071726"))
	draw_arc(c,109,0,TAU,80,Color("#275676"),2,true)
	draw_arc(c,99,angle,angle+1.7,38,cyan,4,true)
	draw_arc(c,99,angle+PI,angle+PI+1.7,38,cyan,4,true)
	var helmet := PackedVector2Array()
	for point: Vector2 in [Vector2(-53,-25),Vector2(-30,-61),Vector2(25,-61),Vector2(54,-28),Vector2(51,37),Vector2(18,59),Vector2(-22,59),Vector2(-51,35)]:
		helmet.append(c+point)
	draw_colored_polygon(helmet,Color("#224659"))
	helmet.append(helmet[0])
	draw_polyline(helmet,cyan,3,true)
	draw_colored_polygon(PackedVector2Array([c+Vector2(-51,-20),c+Vector2(52,-20),c+Vector2(38,13),c+Vector2(-39,13)]),Color("#050e1a"))
	for x in [-31,13]:
		draw_line(c+Vector2(x,-4),c+Vector2(x+18,-4),cyan,5,true)
	draw_line(c+Vector2(-12,34),c+Vector2(12,34),Color("#f5f500"),4,true)

