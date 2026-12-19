@tool
extends Button
## A keyboard-focusable track thumbnail with an independent selection style.

const DESIGN := preload("res://themes/race_fusion_design.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")

@export_enum("neon_district", "port_after_dark", "midnight_ridge", "neon_chaos") var track_id := "neon_district":
	set(value):
		track_id = value
		if is_node_ready():
			_apply_track()
@export var editor_selected := false:
	set(value):
		editor_selected = value
		if Engine.is_editor_hint() and is_node_ready():
			selected = value
			_update_border()

var selected := false
var feedback: Tween
@onready var crop: TextureRect = $Artwork
@onready var overlay: Panel = $Border

func _ready() -> void:
	_apply_track()
	if Engine.is_editor_hint():
		selected = editor_selected
		_update_border()
		return
	mouse_entered.connect(func(): _animate_photo(1.06); _update_border())
	mouse_exited.connect(func(): _animate_photo(1.0); _update_border())
	button_down.connect(func(): _animate_photo(1.0))
	focus_entered.connect(_update_border)
	focus_exited.connect(_update_border)
	resized.connect(func(): crop.pivot_offset = size * 0.5)
	_update_border()

func set_selected(value: bool) -> void:
	var changed := selected != value
	selected = value
	_update_border()
	if changed and selected:
		_animate_photo(1.06)

func _animate_photo(zoom: float) -> void:
	if disabled or not is_instance_valid(crop):
		return
	if feedback:
		feedback.kill()
	crop.pivot_offset = size * 0.5
	feedback = create_tween()
	feedback.tween_property(crop, "scale", Vector2.ONE * zoom, 0.20).set_trans(Tween.TRANS_CUBIC)

func _update_border() -> void:
	var active := selected or (not disabled and (has_focus() or is_hovered()))
	var border := StyleBoxFlat.new()
	border.draw_center = false
	border.border_color = DESIGN.PRIMARY if selected else (DESIGN.CYAN if active else Color("#47526a"))
	border.set_border_width_all(5 if has_focus() else (3 if active else 1))
	overlay.add_theme_stylebox_override("panel", border)

func _apply_track() -> void:
	var track := TRACKS.by_id(track_id)
	if track.is_empty():
		return
	crop.texture = load(track.art)
	$Caption/TrackName.text = track.name
	$Caption/TrackName.add_theme_color_override("font_color", DESIGN.TEXT)
	$Caption/Difficulty.text = track.difficulty
	$Caption/Difficulty.add_theme_color_override("font_color", track.accent)
	tooltip_text = track.description
