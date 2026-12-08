extends SceneTree
## Exports editable scenes with TileMapLayer cells stored in the PackedScene.

const ROADS := "res://resources/tilesets/racing_road_tileset.tres"
const THEMES := ["neon_district", "port_after_dark", "midnight_ridge"]
const ACCENTS := [Color("#63ebf7"), Color("#ffba66"), Color("#fc96c9")]
const TITLES := ["NEON DISTRICT", "PORT AFTER DARK", "MIDNIGHT RIDGE"]
const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes/demos"))
	for index in range(THEMES.size()):
		_build(index)
	quit()

func _build(index: int) -> void:
	var theme_id: String = THEMES[index]
	var accent: Color = ACCENTS[index]
	var scene := Node2D.new()
	scene.name = "TileSetDemo"
	scene.set_script(load("res://scripts/demos/tileset_demo.gd"))
	var terrain: TileSet = load("res://resources/tilesets/%s_tileset.tres" % theme_id)
	var roads: TileSet = load(ROADS)
	var back := ColorRect.new()
	back.layout_direction = Control.LAYOUT_DIRECTION_LTR
	back.name = "Backdrop"
	back.color = Color("#0a0f1d")
	back.size = Vector2(1920, 1080)
	_add(scene, back)
	_label(scene, "RACE FUSION   /   ENVIRONMENT ASSETS", Vector2(95, 32), 24, accent)
	_label(scene, TITLES[index], Vector2(92, 66), 72, Color("#eef4ff"))
	_label(scene, "64 PX   /   TERRAIN & TILE WORKBENCH", Vector2(1332, 108), 23, accent)
	var ground := _layer(scene, "Ground", terrain)
	var road := _layer(scene, "Road", roads)
	var markings := _layer(scene, "Markings", roads)
	var decor := _layer(scene, "Environment", terrain)
	var lights := _layer(scene, "Lighting", terrain)
	var boundaries := _layer(scene, "Boundaries", roads)
	for y in range(12):
		for x in range(27):
			_put(ground, Vector2i(x,y), 41 if y >= 8 and x >= 20 else 40)
	var bank: Array[Vector2i] = []
	for y in range(6,12):
		for x in range(20,27):
			bank.append(Vector2i(x,y))
	ground.set_cells_terrain_connect(bank, 0, 1, false)
	var route: Array[Vector2i] = []
	_segment(route, Vector2i(2,2), Vector2i(23,2))
	_segment(route, Vector2i(23,2), Vector2i(23,8))
	_segment(route, Vector2i(5,8), Vector2i(23,8))
	_segment(route, Vector2i(5,6), Vector2i(5,8))
	_segment(route, Vector2i(2,6), Vector2i(5,6))
	_segment(route, Vector2i(2,2), Vector2i(2,6))
	_segment(route, Vector2i(12,2), Vector2i(12,8))
	road.set_cells_terrain_connect(route, 0, 0, false)
	for x in [4,7,8,9,10,14,15,16,17,18,19,20,21]:
		_put(markings, Vector2i(x,2), 32)
	for x in [7,8,10,14,15,16,17,18,19,20,21]:
		_put(markings, Vector2i(x,8), 32)
	for y in [3,4,5,6,7]:
		_put(markings, Vector2i(23,y), 33)
		_put(markings, Vector2i(12,y), 33)
	for y in [3,4,5]:
		_put(markings, Vector2i(2,y), 33)
	_put(markings, Vector2i(5,2), 34)
	_put(markings, Vector2i(9,8), 35)
	for x in range(5,22):
		if x % 5 != 1:
			_put(boundaries,Vector2i(x,1),37 if index == 2 else 36)
	for x in range(7,20):
		if x % 4 != 0:
			_put(boundaries,Vector2i(x,9),37 if index == 2 else 38)
	for y in [0,4,6,11]:
		for x in [0,3,4,6,7,9,10,15,16,18,19,21,25,26]:
			if (x + y * 2 + index) % 7 > 1:
				var tile: int = [32,33,36,37][(x * 3 + y * 7 + index) % 4]
				_put(decor,Vector2i(x,y),tile)
	for at: Vector2i in [Vector2i(3,1),Vector2i(8,3),Vector2i(15,3),Vector2i(20,3),Vector2i(25,3),
			Vector2i(9,7),Vector2i(14,7),Vector2i(20,7),Vector2i(25,9),Vector2i(5,10),Vector2i(0,8)]:
		_put(lights,at,35)
	for x in range(13,18):
		_put(decor,Vector2i(x,5),33 if index == 1 else 32)
	for i in range(4):
		_put(decor,Vector2i(24+i%2,5+i/2),37 if index == 2 else 36)
	_label(scene, "TERRAIN PAINT   ·   CONNECTED ROAD   ·   MARKINGS   ·   DECOR   ·   LIGHTS   ·   BOUNDARIES", Vector2(96, 955), 28, accent)
	_label(scene, "Hover a tile for metadata. Click to paint Asphalt. Right-click to erase.", Vector2(96, 997), 24, Color("#a6b9d2"))
	var probe := Label.new()
	probe.name = "Probe"
	probe.layout_direction = Control.LAYOUT_DIRECTION_LTR
	probe.position = Vector2(1000, 995)
	probe.add_theme_font_override("font", FONT)
	probe.add_theme_font_size_override("font_size", 24)
	probe.add_theme_color_override("font_color", Color("#e5ebf9"))
	_add(scene, probe)
	var packed := PackedScene.new()
	var path := "res://scenes/demos/%s_tileset_demo.tscn" % theme_id
	if packed.pack(scene) != OK or ResourceSaver.save(packed,path) != OK:
		push_error("Cannot export " + path)
	else:
		print("Exported ", path, "  road cells=", road.get_used_cells().size(), "  curve=", road.get_cell_atlas_coords(Vector2i(2,2)))
	scene.free()

func _segment(cells: Array[Vector2i], first: Vector2i, last: Vector2i) -> void:
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var cell := Vector2i(x,y)
			if cell not in cells:
				cells.append(cell)

func _layer(scene: Node2D, title: String, tiles: TileSet) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = title
	layer.tile_set = tiles
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.position = Vector2(96,168)
	_add(scene,layer)
	return layer

func _put(layer: TileMapLayer, cell: Vector2i, index: int) -> void:
	@warning_ignore("integer_division")
	layer.set_cell(cell,0,Vector2i(index % 8,index / 8))

func _label(scene: Node2D, copy: String, at: Vector2, points: int, color: Color) -> void:
	var label := Label.new()
	label.layout_direction = Control.LAYOUT_DIRECTION_LTR
	label.position = at
	label.text = copy
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",color)
	_add(scene,label)

func _add(scene: Node2D, item: Node) -> void:
	scene.add_child(item)
	item.owner = scene

