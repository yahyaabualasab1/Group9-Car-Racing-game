@tool
extends Control

signal back_requested
signal level_confirmed(level: Dictionary)

const LEVELS := preload("res://scripts/data/difficulty_presets.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")

@export_enum("Easy", "Medium", "Hard") var editor_difficulty := 0:
	set(value):
		editor_difficulty = value
		if Engine.is_editor_hint() and is_node_ready():
			select_difficulty(value)

var selected := 0

func _ready() -> void:
	select_difficulty(editor_difficulty if Engine.is_editor_hint() else selected)
	if not Engine.is_editor_hint():
		$Cards.get_child(selected).grab_focus.call_deferred()
		if GameSettings.live.motion:
			modulate.a = 0.0
			create_tween().tween_property(self, "modulate:a", 1.0, 0.32)

func select_difficulty(index: int) -> void:
	selected = clampi(index, 0, LEVELS.LEVELS.size() - 1)
	if not is_node_ready():
		return
	var level: Dictionary = LEVELS.LEVELS[selected]
	var track := TRACKS.by_id(level.track_id)
	for child in $Cards.get_children():
		var active := child.get_index() == selected
		child.get_node("Selected").visible = active
		child.get_node("SelectLabel").text = "SELECTED LEVEL" if active else "SELECT LEVEL"
	$Review/TrackName.text = track.name
	$Review/Level.text = level.title
	$Review/LapCount.text = level.lap_label
	$Review/TimeLimit.text = level.limit_label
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
