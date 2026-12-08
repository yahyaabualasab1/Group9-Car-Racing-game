extends Panel
## A single animated announcement surface. Configure font sizes per instance.

const UI := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := UI.DESIGN
@export var headline_size := 37
@export var detail_size := 16
var title: Label
var subtitle: Label
var motion: Tween

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UI.surface(Color("#090e20e6"), Color("#527089")))
	title = UI.label("", headline_size, DESIGN.PRIMARY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	title.anchor_right = 1.0
	title.offset_top = 2
	subtitle = UI.label("", detail_size, DESIGN.CYAN)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(subtitle)
	subtitle.anchor_top = 1.0
	subtitle.anchor_bottom = 1.0
	subtitle.anchor_right = 1.0
	subtitle.offset_top = -34
	subtitle.offset_bottom = -6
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

