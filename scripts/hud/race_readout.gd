extends Panel
## Configurable caption/value control used by position, timer, lap and race progress.

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN
@export var caption := "RACE TIMER"
@export var value := "00:00.00"
@export var centered := false
@export var accent := Color("#00e5ff")

var caption_label: Label
var value_label: Label
var flash: Tween

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UI.surface())
	caption_label = UI.label(caption, 17, accent)
	value_label = UI.label(value, 40)
	for label in [caption_label, value_label]:
		add_child(label)
		label.anchor_right = 1.0
		label.offset_left = 12
		label.offset_right = -12
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	caption_label.offset_top = 7
	value_label.offset_top = 24

func present(title: String, digits: String, animate_change := false) -> void:
	if animate_change and GameSettings.live.motion and digits != value_label.text:
		if flash:
			flash.kill()
		value_label.modulate = DESIGN.PRIMARY
		flash = create_tween()
		flash.tween_property(value_label, "modulate", Color.WHITE, 0.32)
	caption_label.text = title
	value_label.text_direction = TEXT_DIRECTION_LTR if not digits.is_empty() and digits[0].is_valid_int() else TEXT_DIRECTION_AUTO
	value_label.text = digits

