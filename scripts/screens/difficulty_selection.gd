@tool
extends Control

signal back_requested
signal level_confirmed(level: Dictionary)

const LEVELS := preload("res://scripts/data/difficulty_presets.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")

@export_enum("Easy", "Medium", "Hard", "Extreme") var editor_difficulty := 0:
	set(value):
		editor_difficulty = value
		if Engine.is_editor_hint() and is_node_ready():
			select_difficulty(value)

var selected := 0


func _ready() -> void:
	_resize_fonts(self)
	$Cards.resized.connect(_layout_cards)
	_layout_cards()
	select_difficulty(editor_difficulty if Engine.is_editor_hint() else selected)

	if not Engine.is_editor_hint():
		$Cards.get_child(selected).grab_focus.call_deferred()

		if GameSettings.live.motion:
			modulate.a = 0.0
			create_tween().tween_property(self, "modulate:a", 1.0, 0.32)


func _layout_cards() -> void:
	var gap := 16.0
	var count := $Cards.get_child_count()
	var width := clampf(($Cards.size.x - gap * (count - 1)) / count, 1.0, 586.0)
	var margin: float = ($Cards.size.x - count * width - (count - 1) * gap) / 2
	for card in $Cards.get_children():
		card.scale = Vector2.ONE * width / 586.0
		card.position = Vector2(margin + card.get_index() * (width + gap), (465 - 458 * card.scale.y) / 2)


func select_difficulty(index: int) -> void:
	selected = clampi(index, 0, LEVELS.LEVELS.size() - 1)

	if not is_node_ready():
		return

	var level: Dictionary = LEVELS.LEVELS[selected]
	var track := TRACKS.by_id(level.track_id)

	for child in $Cards.get_children():
		var active := child.get_index() == selected
		var card_level: Dictionary = LEVELS.LEVELS[child.get_index()]

		child.get_node("Selected").visible = active
		child.get_node("SelectLabel").text = "SELECTED LEVEL" if active else "SELECT LEVEL"

		child.get_node("LapCount").text = card_level.lap_label
		child.get_node("TimeLimit").text = card_level.limit_label

	$Review/TrackName.text = track.name
	$Review/Level.text = level.title
	$Review/Title.text = "PERSONAL RECORDS"

	# Load saved race records
	var record: Dictionary = {}

	if not Engine.is_editor_hint():
		record = RaceSave.get_record(level.track_id)

	$Review/LapCount.text = tr("BEST TIME: %s") % format_time(record.get("best_time", INF))
	$Review/TimeLimit.text = tr("BEST LAP: %s") % format_time(record.get("best_lap", INF))
	var speed := "--" if record.is_empty() else tr("%d KM/H") % roundi(record.get("top_speed", 0.0))
	$Review/DemoNotice.text = tr("TOP SPEED: %s     |     WINS: %d     |     LOSSES: %d") % [
		speed, record.get("wins", 0), record.get("losses", 0)]

	# Update track preview
	$Review/RoutePreview.show_authored_track(level.track_id)

	if not Engine.is_editor_hint():
		GameAudio.cue("navigation")


func _start() -> void:
	level_confirmed.emit(LEVELS.LEVELS[selected].duplicate())


func _back() -> void:
	back_requested.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not Engine.is_editor_hint() and event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()


func format_time(seconds: float) -> String:
	if is_inf(seconds):
		return "--"

	var minutes := int(seconds / 60.0)
	var remaining := fmod(seconds, 60.0)

	return "%02d:%05.2f" % [minutes, remaining]

func _resize_fonts(node: Node) -> void:
	if node is Label or node is Button:
		var original_size = node.get_theme_font_size("font_size")
		node.add_theme_font_size_override("font_size", roundi(original_size * 0.8))

	for child in node.get_children():
		_resize_fonts(child)
