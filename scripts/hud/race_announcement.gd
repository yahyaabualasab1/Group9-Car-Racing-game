extends Panel
## A single animated announcement surface. Configure font sizes per instance.

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN
@onready var title: Label = $Headline
@onready var subtitle: Label = $Detail
var motion: Tween

func _ready() -> void:
	hide()

func announce(headline: String, detail: String, seconds: float, accent := DESIGN.PRIMARY) -> void:
	if motion:
		motion.kill()
	title.text = headline
	title.add_theme_color_override("font_color", accent)
	subtitle.text = detail
	pivot_offset = size * 0.5
	scale = Vector2.ONE * 0.89
	modulate.a = 0.0
	show()
	motion = create_tween().set_parallel()
	motion.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_property(self, "modulate:a", 1.0, 0.15)
	motion.chain().tween_interval(maxf(seconds - 0.38, 0.0))
	motion.chain().tween_property(self, "modulate:a", 0.0, 0.16)
	motion.chain().tween_callback(hide)

func dismiss() -> void:
	if motion:
		motion.kill()
	hide()
