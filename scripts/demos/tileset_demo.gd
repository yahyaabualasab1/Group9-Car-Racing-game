extends Node2D

@onready var road: TileMapLayer = $Road
@onready var ground: TileMapLayer = $Ground
@onready var probe: Label = $Probe

func _process(_delta: float) -> void:
	var cell := road.local_to_map(road.get_local_mouse_position())
	var data := road.get_cell_tile_data(cell)
	if data == null:
		data = ground.get_cell_tile_data(cell)
	probe.text = "Cell %s  /  %s  /  traction %.2f" % [cell, data.get_custom_data("surface_type"), data.get_custom_data("traction_multiplier")] if data else ""

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var cell := road.local_to_map(road.get_local_mouse_position())
		if Rect2i(0,0,27,12).has_point(cell):
			if event.button_index == MOUSE_BUTTON_LEFT:
				road.set_cells_terrain_connect([cell],0,0,false)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				road.set_cells_terrain_connect([cell],0,-1,false)

