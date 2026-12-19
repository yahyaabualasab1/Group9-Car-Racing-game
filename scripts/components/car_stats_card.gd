@tool
extends PanelContainer
class_name CarStatsCard

const DESIGN := preload("res://themes/race_fusion_design.gd")
@export var stats: Dictionary = {"SPEED": 92, "ACCELERATION": 86, "HANDLING": 79, "NITRO": 88}
@export var show_title := true
var stat_bars: Dictionary = {}
var stat_values: Dictionary = {}
var tweens: Dictionary = {}

func _ready() -> void:
	$Content/Title.visible = show_title
	for cell: VBoxContainer in $Content/Stats.get_children():
		var stat_name: String = cell.get_meta("stat_name")
		stat_values[stat_name] = cell.get_node("Readout/Value")
		stat_bars[stat_name] = cell.get_node("Bar")
		var points := float(stats.get(stat_name, 70))
		stat_values[stat_name].text = "%02d" % int(points)
		if not Engine.is_editor_hint() and GameSettings.live.motion:
			stat_bars[stat_name].value = 0
		_set_bar(stat_name, points, 0.75)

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
	if not Engine.is_editor_hint() and GameSettings.live.motion:
		tweens[stat_name] = create_tween()
		tweens[stat_name].tween_property(bar, "value", value, duration)
	else:
		bar.value = value

func set_stats(next_stats: Dictionary) -> void:
	stats = next_stats.duplicate(true)
	for stat_name in stats:
		set_stat(str(stat_name), float(stats[stat_name]))
