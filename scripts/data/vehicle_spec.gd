@tool
extends Resource
## Shared showroom art and performance values for a vehicle model.

@export var id: String
@export var display_name: String
@export var class_description: String
@export_multiline var description: String
@export var tag: String
@export var showroom_art: Texture2D
@export_range(0.0, 1.0, 0.01) var source_hue := 0.0
@export var default_paint: String
@export_range(0, 100) var speed := 0
@export_range(0, 100) var acceleration := 0
@export_range(0, 100) var handling := 0
@export_range(0, 100) var nitro := 0

func to_catalog_entry() -> Dictionary:
	return {
		"id": id, "name": display_name, "class": class_description, "description": description,
		"tag": tag, "art": showroom_art.resource_path, "source_hue": source_hue, "default_color": default_paint,
		"stats": {"SPEED": speed, "ACCELERATION": acceleration, "HANDLING": handling, "NITRO": nitro},
	}
