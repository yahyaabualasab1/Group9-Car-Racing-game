@tool
extends Node2D
## Local, editable scenery. All geometry is painted below the course.
@export_enum("Tower","Helipad","Tank","Peak","Gantry","Sign") var kind := 0:
	set(value):
		kind = value
		queue_redraw()
@export var extent := Vector2(136,96):
	set(value):
		extent = value
		queue_redraw()
@export var tint := Color("#3ac6ec"):
	set(value):
		tint = value
		queue_redraw()
@export var lettering := "":
	set(value):
		lettering = value
		queue_redraw()
const TYPE := preload("res://assets/fonts/Orbitron-Bold.ttf")

func _draw() -> void:
	var r := Rect2(-extent*0.5,extent)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x*73+position.y)
	match kind:
		0,1:
			var height := rng.randi_range(14,35)
			var face := Rect2(r.position+Vector2(-6,height),extent)
			draw_rect(face.grow(7),Color("#060b16"))
			draw_rect(Rect2(face.position+Vector2(-9,10),extent),Color("#03071882"))
			for y in range(1,height,5):
				var shift := Vector2(-y*0.16,y)
				for x in range(3,int(extent.x)-4,7):
					var c := tint if rng.randf() > 0.22 else Color("#ffcb64")
					draw_rect(Rect2(Vector2(r.position.x+x,r.end.y)+shift,Vector2(4,2)),Color(c,rng.randf_range(0.09,0.68)))
				draw_line(r.position+shift,Vector2(r.position.x,r.end.y)+shift,Color(tint,0.25),1)
			draw_rect(r.grow(4),Color("#11182b"))
			draw_rect(r,Color("#2c3d58"))
			draw_rect(r.grow(-3),Color("#17233b"))
			draw_rect(r.grow(-8),Color("#263553"),false,2)
			for x in range(12,int(extent.x)-10,16):
				draw_line(r.position+Vector2(x,9),Vector2(r.position.x+x,r.end.y-9),Color("#45597944"),1)
			var edge := r.position+Vector2(extent.x*0.78,0)
			draw_line(r.position,edge,Color(tint,0.13),8)
			draw_line(r.position,edge,Color(tint,0.8),2)
			draw_line(r.position,r.position+Vector2(0,extent.y*0.46),tint,2)
			if kind == 1:
				var radius := minf(extent.x,extent.y)*0.36
				draw_circle(Vector2.ZERO,radius,Color("#0b192e"))
				draw_arc(Vector2.ZERO,radius,0,TAU,64,tint,2,true)
				draw_string(TYPE,Vector2(-radius,11),"H",HORIZONTAL_ALIGNMENT_CENTER,radius*2,30,Color("#bedbee"))
				for i in 8:
					draw_circle(Vector2.from_angle(i*PI/4)*(radius+5),2,Color("#ffe782"))
			elif rng.randi_range(0,2) == 1:
				for j in 3:
					var bay := Rect2(r.position+Vector2(13+j*(extent.x-24)/3,15),Vector2((extent.x-36)/3,extent.y-30))
					draw_rect(bay,Color("#08172d"))
					draw_rect(bay.grow(-2),Color(tint,0.2))
					for stripe in range(5,int(bay.size.y)-4,7):
						draw_rect(Rect2(bay.position+Vector2(3,stripe),Vector2(bay.size.x-6,2)),Color("#0b1a32"))
				draw_circle(r.position+Vector2(7,7),2.5,Color("#ff886a"))
			elif rng.randi_range(0,2) == 1:
				draw_rect(r.grow(-12),Color("#0e162a"))
				draw_rect(r.grow(-16),Color("#253852"),false,2)
				for j in 3:
					var at := Vector2(-28+j*28,0)
					draw_circle(at,12,Color("#0a1222"))
					draw_arc(at,10,0,TAU,24,Color("#526587"),2,true)
					draw_arc(at,6,0,PI*1.5,18,Color(tint,0.68),2,true)
			else:
				for j in range(1 if extent.x < 110 else 2):
					var p := r.position+Vector2(26+j*34,29)
					draw_rect(Rect2(p-Vector2(14,14),Vector2(32,34)),Color("#0a1324"))
					draw_rect(Rect2(p-Vector2(14,14),Vector2(28,28)),Color("#3a4862"),false,2)
					draw_circle(p,10,Color("#1e2d46"))
					for k in 6:
						var v := Vector2.from_angle(k*PI/3)
						draw_line(p+v*2,p+v*8,Color("#51617a"),2,true)
				for j in range(4):
					draw_rect(Rect2(r.end-Vector2(41,16+j*5),Vector2(27,2)),Color("#52617c"))
		2:
			var radius := extent.x*0.5
			draw_circle(Vector2(9,14),radius+5,Color("#070d17b9"))
			draw_circle(Vector2.ZERO,radius+3,Color("#101b2b"))
			draw_circle(Vector2.ZERO,radius,Color("#495469"))
			draw_circle(Vector2(0,-4),radius-3,Color("#273041"))
			for i in range(8,int(radius),8):
				draw_arc(Vector2(0,-4),i,0,TAU,50,Color("#445066"),1,true)
			draw_arc(Vector2(0,-4),radius-4,PI,TAU*0.9,50,tint,2,true)
			draw_rect(Rect2(-4,-radius,8,radius+3),Color("#111926"))
			draw_circle(Vector2.ZERO,8,Color("#657389"))
			draw_circle(Vector2.ZERO,5,Color("#172133"))
		3:
			var peak := extent*Vector2(rng.randf_range(-0.18,0.18),rng.randf_range(-0.2,0.05))
			var ring := PackedVector2Array()
			for i in 15:
				ring.append(Vector2.from_angle(i*TAU/15)*extent*rng.randf_range(0.32,0.56))
			for i in 15:
				var a := ring[i-1]
				var b := ring[i]
				var shade := clampf(0.28-(a.x/extent.x+a.y/extent.y)*0.42,0.03,0.64)
				var c := Color("#0c0d22").lerp(tint,shade*rng.randf_range(0.5,1))
				draw_colored_polygon([peak,a,b],c)
				var ridge := peak.lerp(a,rng.randf_range(0.19,0.73))
				var crag := ridge.lerp(b,rng.randf_range(0.15,0.64))
				draw_colored_polygon([a,ridge,crag],c.lightened(0.045))
				draw_colored_polygon([b,crag,a],Color("#060a2070"))
				draw_line(ridge,crag,Color(tint,0.32),1,true)
				if i % 4 == 0:
					draw_colored_polygon([peak,ridge,crag.lerp(peak,0.4)],c.lightened(0.12))
					draw_line(peak,ridge,Color(tint,0.54),1,true)
		4:
			for side in [-1,1]:
				draw_line(Vector2(-70,side*8),Vector2(83,side*8),Color("#9c6229"),4)
			for x in range(-68,78,16):
				draw_polyline([Vector2(x,-8),Vector2(x+8,8),Vector2(x+16,-8)],Color("#d48e39"),2,true)
			draw_rect(Rect2(-74,-16,33,32),Color("#26354b"))
			draw_rect(Rect2(-70,-12,25,24),tint,false,2)
			draw_rect(Rect2(78,-4,6,8),Color("#ffe8a0"))
		5:
			draw_rect(r.grow(6),Color("#060d20ce"))
			draw_rect(r,Color("#0a1426"))
			draw_rect(r,Color(tint,0.55),false,1.5,true)
			for side in [-1,1]:
				for j in 3:
					var x: float = side*(extent.x*0.5-15-j*9)
					draw_line(Vector2(x-4,9),Vector2(x+4,-9),Color(tint,1.0-j*0.22),4,true)
			var font_size := int(extent.y*0.57)
			draw_string(TYPE,Vector2(-extent.x/2,font_size*0.37),lettering,HORIZONTAL_ALIGNMENT_CENTER,extent.x,font_size,tint)
