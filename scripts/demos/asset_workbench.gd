extends Control
## Runtime proof of the same native assets shipped to the Godot editor.

const UI := preload("res://scripts/components/phase8_ui.gd")
const RESOURCES := ["racing_road", "neon_district", "port_after_dark", "midnight_ridge"]
var tile_set: TileSet
var art: TextureRect
var selection: Panel
var details: VBoxContainer
var terrain_view: Label

func _ready() -> void:
	UI.chrome(self, "ASSET WORKBENCH", "TILESET RESOURCES AND REUSABLE UI", func(): GameAudio.quit_game())
	UI.panel(self, Rect2(76, 207, 919, 758))
	UI.panel(self, Rect2(1015, 207, 830, 758))
	var choice := OptionButton.new()
	for id: String in RESOURCES:
		choice.add_item(id.replace("_", " ").to_upper())
	UI.UI.place(self, choice, Rect2(111, 232, 848, 52))
	choice.item_selected.connect(_show_atlas)
	art = TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	UI.UI.place(self, art, Rect2(150, 307, 768, 576))
	art.gui_input.connect(_pick)
	selection = Panel.new()
	selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := UI.UI.surface(Color(0.9,0.95,0.1,0.10), UI.DESIGN.PRIMARY)
	edge.set_border_width_all(3)
	selection.add_theme_stylebox_override("panel", edge)
	UI.UI.place(art, selection, Rect2(0, 0, 96, 96))
	UI.caption(self, "SELECT AN ATLAS CELL TO INSPECT ITS TILE DATA", 20, Rect2(150, 897, 768, 41), UI.DESIGN.CYAN)
	UI.caption(self, "TERRAIN SETS  /  MATCH SIDES", 28, Rect2(1052, 237, 740, 40))
	terrain_view = UI.caption(self, "", 23, Rect2(1052, 286, 740, 63), UI.DESIGN.CYAN)
	UI.caption(self, "CUSTOM DATA LAYERS", 28, Rect2(1052, 379, 740, 40))
	details = VBoxContainer.new()
	details.add_theme_constant_override("separation", 1)
	UI.UI.place(self, details, Rect2(1052, 433, 740, 290))
	UI.button(self, "ASPHALT SAMPLE", Rect2(1052, 753, 347, 52), func(): _inspect(Vector2i(2,1)), true)
	UI.button(self, "BOUNDARY SAMPLE", Rect2(1420, 753, 372, 52), func(): _inspect(Vector2i(4,4)))
	var profile := PlayerProfileCard.new()
	UI.UI.place(self, profile, Rect2(1052, 832, 365, 94))
	var indicator := PlayerStatusIndicator.new()
	UI.UI.place(self, indicator, Rect2(1437, 848, 355, 62))
	indicator.set_status(PlayerStatusIndicator.Status.READY)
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
	for row in details.get_children():
		details.remove_child(row)
		row.queue_free()
	var data := source.get_tile_data(cell,0)
	details.add_child(UI.UI.label("ATLAS CELL %s" % cell, 20, UI.DESIGN.CYAN))
	for index in range(tile_set.get_custom_data_layers_count()):
		var key := tile_set.get_custom_data_layer_name(index)
		details.add_child(UI.UI.label("%s   /   %s" % [key, data.get_custom_data(key)], 19))

