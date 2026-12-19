@tool
extends Resource
## A shared paint finish for the showroom shader and race sprite.

@export var id: String
@export var display_name: String:
	set(value):
		display_name = value
		emit_changed()
@export_range(0.0, 1.0, 0.01) var hue := 0.0
@export_range(0.0, 1.0, 0.01) var saturation := 0.0
@export_range(0.0, 1.0, 0.01) var brightness := 1.0
@export var swatch := Color.WHITE:
	set(value):
		swatch = value
		emit_changed()

func to_catalog_entry() -> Dictionary:
	return {"id": id, "name": display_name, "hue": hue, "saturation": saturation,
		"value": brightness, "swatch": swatch}
