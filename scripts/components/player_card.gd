extends PanelContainer
class_name RFPlayerCard

const STATUS_INDICATOR := preload("res://scripts/components/player_status_indicator.gd")
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
@export var player_name := "NIGHTDRIVER"
@export var player_level := 12
@export var is_host := false
@export var status := PlayerStatusIndicator.Status.CONNECTED

func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#141923")
	style.border_color = Color(0, 0.89, 1, 0.2)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var avatar_disc := PanelContainer.new()
	avatar_disc.custom_minimum_size = Vector2(42, 42)
	var avatar_style := StyleBoxFlat.new()
	avatar_style.bg_color = Color("#F5F500")
	avatar_style.set_corner_radius_all(21)
	avatar_disc.add_theme_stylebox_override("panel", avatar_style)
	row.add_child(avatar_disc)
	var avatar := Label.new()
	avatar.text = player_name.substr(0, 1).to_upper()
	avatar.custom_minimum_size = Vector2(42, 42)
	avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar.add_theme_font_override("font", FONT)
	avatar.add_theme_font_size_override("font_size", 22)
	avatar.add_theme_color_override("font_color", Color("#090B12"))
	avatar_disc.add_child(avatar)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	var name_label := Label.new()
	name_label.text = player_name + ("  •  HOST" if is_host else "")
	name_label.add_theme_font_override("font", FONT)
	name_label.add_theme_font_size_override("font_size", 18)
	details.add_child(name_label)
	var level_label := Label.new()
	level_label.text = "LEVEL %02d" % player_level
	level_label.add_theme_font_override("font", FONT)
	level_label.add_theme_font_size_override("font_size", 13)
	level_label.add_theme_color_override("font_color", Color("#9299A8"))
	details.add_child(level_label)
	var indicator: PlayerStatusIndicator = STATUS_INDICATOR.new()
	indicator.status = status
	details.add_child(indicator)
