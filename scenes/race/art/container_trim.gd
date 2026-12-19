@tool
extends Node2D
## Painted over the existing 32 × 93 container, local to its Artwork node.
func _draw() -> void:
	draw_rect(Rect2(24,2,7,89),Color("#060d188c"))
	draw_rect(Rect2(2,3,2,85),Color("#e2e7f497"))
	draw_rect(Rect2(2,2,27,2),Color("#e2e7f497"))
	draw_rect(Rect2(6,86,19,3),Color("#ff9130e6"))
	draw_rect(Rect2(6,9,8,5),Color("#d4edffbd"))
