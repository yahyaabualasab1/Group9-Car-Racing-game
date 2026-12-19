extends Control
class_name NavigationBar

signal item_selected(screen_id: StringName)

const PRIMARY := preload("res://scripts/components/primary_button.gd")
const SECONDARY := preload("res://scripts/components/secondary_button.gd")
@export var items: Array[Dictionary] = []
@export var selected_id: StringName = &""
var buttons: Dictionary = {}
const MAIN_MENU_BUTTONS := {
	&"race_configuration": &"StartRacing", &"car_selection": &"Garage",
	&"multiplayer_lobby": &"Multiplayer", &"settings": &"Settings", &"quit": &"QuitGame",
}

func _ready() -> void:
	var use_default_items := items.is_empty()
	if use_default_items:
		items = [
			{"id": &"race_configuration", "label": "START RACING", "icon": "▸", "primary": true},
			{"id": &"car_selection", "label": "GARAGE", "icon": "◈"},
			{"id": &"multiplayer_lobby", "label": "MULTIPLAYER", "icon": "◎"},
			{"id": &"settings", "label": "SETTINGS", "icon": "⚙"},
			{"id": &"quit", "label": "QUIT GAME", "icon": "×"}
		]
	else:
		for existing: Node in get_children():
			remove_child(existing)
			existing.queue_free()
	for index in range(items.size()):
		var item := items[index]
		var button := get_node_or_null(NodePath(str(item.id))) as Button if use_default_items else null
		if not button and use_default_items:
			button = get_node_or_null(NodePath(MAIN_MENU_BUTTONS[item.id])) as Button
			if button:
				button.set_meta("authored_text", button.text)
		if not button:
			button = PRIMARY.new() if item.get("primary", false) else SECONDARY.new()
			button.custom_minimum_size = Vector2(360, 58)
			add_child(button)
		buttons[item.id] = button
		button.set_meta("navigation_font", button.get_theme_font("font"))
		var on_pressed := _on_button_pressed.bind(item.id)
		if not button.pressed.is_connected(on_pressed):
			button.pressed.connect(on_pressed)
	GameSettings.changed.connect(refresh_labels)
	refresh_labels()

func refresh_labels() -> void:
	for index in range(items.size()):
		var item := items[index]
		var button: Button = buttons[item.id]
		var label := TranslationServer.translate(item.get("label", "ACTION"))
		var arabic: bool = GameSettings.saved.language == "ar"

		button.alignment = HORIZONTAL_ALIGNMENT_LEFT

		if arabic:
			button.text = str(label)
		else:
			button.text = "    %02d    %s    %s" % [
				index + 1,
				item.get("icon", "›"),
				label
			]

		button.add_theme_font_override("font", GameSettings.arabic_font if arabic else button.get_meta("navigation_font"))

func _on_button_pressed(item_id: StringName) -> void:
	item_selected.emit(item_id)

func set_selected(item_id: StringName) -> void:
	selected_id = item_id
	for key in buttons:
		buttons[key].set_meta("is_selected", key == selected_id)
		buttons[key].queue_redraw()
