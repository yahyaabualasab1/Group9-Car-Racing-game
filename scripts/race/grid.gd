extends RefCounted

var cells: Dictionary = {}

func setup_hard_obstacles() -> void:
	cells.clear()

	add_obstacle(Vector2i(9, 4))
	add_obstacle(Vector2i(17, 8))
	add_obstacle(Vector2i(3, 6))
	add_obstacle(Vector2i(17, 10))
	add_obstacle(Vector2i(23, 8))
	add_obstacle(Vector2i(6, 9))
	add_obstacle(Vector2i(17, 2))
	add_obstacle(Vector2i(21, 5))
	add_obstacle(Vector2i(9, 8))

func add_obstacle(cell: Vector2i) -> void:
	cells[cell] = true

func remove_obstacle(cell: Vector2i) -> void:
	cells.erase(cell)

func is_blocked(cell: Vector2i) -> bool:
	return cells.has(cell)

func get_obstacles() -> Array:
	return cells.keys()

func render(tilemap: TileMapLayer) -> void:
	tilemap.clear()

	for cell in cells:
		tilemap.set_cell(cell, 0, Vector2i.ZERO, 1)
