extends Button
## A keyboard-focusable track thumbnail with an independent selection style.

const DESIGN := preload("res://themes/race_fusion_design.gd")
const BOLD := preload("res://assets/fonts/Rajdhani-Bold.ttf")

var selected := false
var track: Dictionary
var crop: TextureRect
var feedback: Tween
var overlay: Panel

func _ready() -> void:
	focus_mode = FOCUS_ALL
	clip_contents = true
	crop = TextureRect.new()
	crop.texture = load(track.art)
	crop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	crop.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(crop)
	crop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var wash := ColorRect.new()
	wash.color = Color("#080d1a07")
	wash.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(wash)
	wash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var caption_bar := ColorRect.new()
	caption_bar.color = Color("#080c17e8")
	caption_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(caption_bar)
	caption_bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	caption_bar.offset_top = -53
	var title := _label(track.name, 24, DESIGN.TEXT)
	caption_bar.add_child(title)
	title.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	title.offset_left = 15
	title.offset_right = -120
	title.offset_top = 6
	title.offset_bottom = 43
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var difficulty := _label(track.difficulty, 16, track.accent)
	difficulty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption_bar.add_child(difficulty)
	difficulty.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	difficulty.offset_left = -119
	difficulty.offset_right = -15
	difficulty.offset_top = 11
	overlay = Panel.new()
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tooltip_text = track.description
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

func _label(copy: String, points: int, color: Color) -> Label:
	var result := Label.new()
	result.text = copy
	result.add_theme_font_override("font", BOLD)
	result.add_theme_font_size_override("font_size", points)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = MOUSE_FILTER_IGNORE
	return result

