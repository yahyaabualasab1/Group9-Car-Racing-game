extends PanelContainer
class_name PlayerProfileCard

const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
@export var username := UIState.PLAYER_NAME
@export_range(1, 99) var player_level := UIState.PLAYER_LEVEL
@export_range(0.0, 1.0) var experience := 0.64
@export var rank_name := UIState.PLAYER_RANK
var experience_bar: ProgressBar

func _ready() -> void:
	custom_minimum_size = Vector2(354, 96)
	add_theme_stylebox_override("panel", _panel_style())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	var avatar := preload("res://scripts/components/racing_avatar.gd").new()
	row.add_child(avatar)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 1)
	row.add_child(stack)
	var name_label := _label(username, 20, DESIGN.TEXT)
	stack.add_child(name_label)
	var details := _label(tr("LEVEL %02d     •     %s") % [player_level, tr(rank_name)], 14, DESIGN.MUTED)
	details.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	stack.add_child(details)
	GameSettings.changed.connect(func(): details.text = tr("LEVEL %02d     •     %s") % [player_level, tr(rank_name)])
	var xp_row := HBoxContainer.new()
	stack.add_child(xp_row)
	var xp_caption := _label("XP", 12, DESIGN.CYAN)
	xp_row.add_child(xp_caption)
	experience_bar = ProgressBar.new()
	experience_bar.custom_minimum_size = Vector2(130, 7)
	experience_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	experience_bar.min_value = 0
	experience_bar.max_value = 1
	experience_bar.value = 0
	experience_bar.show_percentage = false
	experience_bar.add_theme_stylebox_override("background", _flat(Color("#292B38")))
	experience_bar.add_theme_stylebox_override("fill", _flat(DESIGN.CYAN))
	xp_row.add_child(experience_bar)
	if GameSettings.live.motion:
		create_tween().tween_property(experience_bar, "value", experience, 0.85).set_delay(0.65)
	else:
		experience_bar.value = experience

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _panel_style() -> StyleBoxFlat:
	var style := _flat(Color(0.065, 0.065, 0.105, 0.86))
	style.border_color = Color(0, 0.89, 1, 0.45)
	style.set_border_width_all(1)
	style.set_content_margin_all(14)
	return style

func _flat(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	return style
