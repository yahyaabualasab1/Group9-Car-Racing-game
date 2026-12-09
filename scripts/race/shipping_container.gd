@tool
extends StaticBody2D

@export var paint := Color("#295465"):
	set(value):
		paint = value
		if is_node_ready():
			$Artwork.queue_redraw()

func _ready() -> void:
	$Artwork.draw.connect(_draw_artwork)

func _draw_artwork() -> void:
	var artwork: Node2D = $Artwork
	var face := Rect2(0, 0, 32, 93)
	artwork.draw_rect(Rect2(Vector2(7, 8), face.size), Color("#141820"))
	artwork.draw_rect(face, paint)
	artwork.draw_rect(face.grow(-2), paint.lightened(0.35), false, 1.0)
	for line in range(6, 91, 7):
		artwork.draw_line(Vector2(4, line), Vector2(27, line), paint.darkened(0.40), 2)
