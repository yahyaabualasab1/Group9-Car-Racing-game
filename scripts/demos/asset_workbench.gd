extends Control
## Runtime proof of the same native assets shipped to the Godot editor.

const RESOURCES := ["racing_road", "neon_district", "port_after_dark", "midnight_ridge"]
var tile_set: TileSet
@onready var art: TextureRect = $Atlas
@onready var selection: Panel = $Atlas/Selection
@onready var details: VBoxContainer = $Details
@onready var terrain_view: Label = $Terrain

func _ready() -> void:
	$Chrome/Title.text = "ASSET WORKBENCH"
	$Chrome/Subtitle.text = "TILESET RESOURCES AND REUSABLE UI"
	$Chrome/Back.pressed.connect(GameAudio.quit_game)
	$Asphalt.pressed.connect(_inspect.bind(Vector2i(2, 1)))
	$Boundary.pressed.connect(_inspect.bind(Vector2i(4, 4)))
	$StatusSample.set_status(PlayerStatusIndicator.Status.READY)
	_show_atlas(0)

func _show_atlas(index: int) -> void:
	tile_set = load("res://resources/tilesets/%s_tileset.tres" % RESOURCES[index])
	var source := tile_set.get_source(0) as TileSetAtlasSource
	art.texture = source.texture
	var names := PackedStringArray()
	for terrain in range(tile_set.get_terrains_count(0)):
		names.append(tile_set.get_terrain_name(0,terrain))
	terrain_view.text = "64 × 64 PX  /  512 × 384 ATLAS  /  %d TILES\n%s" % [source.get_tiles_count(), "  ·  ".join(names)]
	_inspect(Vector2i.ZERO)

func _pick(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_inspect(Vector2i(event.position / 96.0))

func _inspect(cell: Vector2i) -> void:
	var source := tile_set.get_source(0) as TileSetAtlasSource
	if not source.has_tile(cell):
		return
	selection.position = Vector2(cell) * 96.0
	var data := source.get_tile_data(cell, 0)
	$Details/Cell.text = "ATLAS CELL %s" % cell
	for index in range(tile_set.get_custom_data_layers_count()):
		var key := tile_set.get_custom_data_layer_name(index)
		var label := details.get_node_or_null(NodePath(key)) as Label
		if label:
			label.text = "%s   /   %s" % [key, data.get_custom_data(key)]
