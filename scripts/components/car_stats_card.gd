extends PanelContainer
class_name CarStatsCard

const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
@export var stats: Dictionary = {"SPEED": 92, "ACCELERATION": 86, "HANDLING": 79, "NITRO": 88}
@export var show_title := true
var stat_bars: Dictionary = {}
var stat_values: Dictionary = {}
var tweens: Dictionary = {}

func _ready() -> void:
	add_theme_stylebox_override("panel", _card_style())
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	add_child(stack)
	if show_title:
		var heading := _label("VEHICLE PERFORMANCE", 16, DESIGN.TEXT)
		stack.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 12)
	stack.add_child(grid)
	for stat_name in ["SPEED", "ACCELERATION", "HANDLING", "NITRO"]:
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(0, 44)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 2)
		grid.add_child(cell)
		var row := HBoxContainer.new()
		cell.add_child(row)
		var name_label := _label(stat_name, 16, Color("#bbc6d9"))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var value_label := _label("%02d" % int(stats.get(stat_name, 70)), 19, DESIGN.TEXT)
		value_label.custom_minimum_size.x = 30
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value_label)
		stat_values[stat_name] = value_label
		var bar := ProgressBar.new()
		bar.min_value = 0
		bar.max_value = 100
		bar.value = 0
		bar.custom_minimum_size.y = 6
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", _flat(Color("#252936")))
		var fill := _flat(DESIGN.PRIMARY if stat_name == "NITRO" else DESIGN.CYAN)
		bar.add_theme_stylebox_override("fill", fill)
		cell.add_child(bar)
		stat_bars[stat_name] = bar
		_set_bar(stat_name, stats.get(stat_name, 70), 0.75)

func set_stat(stat_name: String, next_value: float) -> void:
	stats[stat_name] = clampf(next_value, 0, 100)
	if stat_values.has(stat_name):
		stat_values[stat_name].text = "%02d" % int(stats[stat_name])
	if stat_bars.has(stat_name):
		_set_bar(stat_name, stats[stat_name], 0.3)

func _set_bar(stat_name: String, value: float, duration: float) -> void:
	if tweens.has(stat_name):
		tweens[stat_name].kill()
	var bar: ProgressBar = stat_bars[stat_name]
	if GameSettings.live.motion:
		tweens[stat_name] = create_tween()
		tweens[stat_name].tween_property(bar, "value", value, duration)
	else:
		bar.value = value

func set_stats(next_stats: Dictionary) -> void:
	stats = next_stats.duplicate(true)
	for stat_name in stats:
		set_stat(str(stat_name), float(stats[stat_name]))

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _card_style() -> StyleBoxFlat:
	var style := _flat(Color(0.035, 0.04, 0.07, 0.91))
	style.border_color = Color(0, 0.89, 1, 0.35)
	style.set_border_width_all(1)
	style.set_content_margin_all(18)
	return style

func _flat(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	return style

