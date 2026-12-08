extends Panel
## Configurable caption/value control used by position, timer, lap and race progress.

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN

@onready var caption_label: Label = $Caption
@onready var value_label: Label = $Value
var flash: Tween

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
