extends PanelContainer
## Live AI commentary strip on the gameplay HUD. Listens to AIClient.commentary_received.

const HUD_THEME := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := preload("res://themes/race_fusion_design.gd")

var seconds_per_line := 3.2
var max_queue := 3
var _queue: Array = []
var _busy := false
var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", HUD_THEME.surface(Color("#0a1021d0"), DESIGN.PRIMARY))
	_label = HUD_THEME.label("", 30)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_label)
	var style: StyleBoxFlat = get_theme_stylebox("panel")
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	modulate.a = 0.0
	AIClient.commentary_received.connect(push_line)


func push_line(line: String, excitement: int = 1) -> void:
	if excitement >= 3:
		_queue.push_front([line, excitement])  # big moments jump the queue
	else:
		_queue.append([line, excitement])
	while _queue.size() > max_queue:
		_queue.pop_back()  # drop small, older lines instead of lagging behind the race
	if not _busy:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty() or not is_inside_tree():
		_busy = false
		return
	_busy = true
	var item: Array = _queue.pop_front()
	_label.text = str(item[0])
	_label.add_theme_color_override("font_color", DESIGN.PRIMARY if item[1] >= 3 else DESIGN.TEXT)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.18)
	tween.tween_interval(seconds_per_line)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.finished.connect(_show_next)
