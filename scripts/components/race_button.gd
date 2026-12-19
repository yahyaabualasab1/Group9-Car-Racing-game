extends Button
class_name RaceButton

const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Orbitron-SemiBold.ttf")

@export_enum("primary", "secondary") var variant := "secondary"
@export var motion_enabled := true
@export var default_minimum_size := Vector2(360, 58)
@export var use_authored_styles := false

var _motion: Tween

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	focus_mode = Control.FOCUS_ALL

	if not use_authored_styles:
		custom_minimum_size = default_minimum_size

	pivot_offset = size * 0.5 if use_authored_styles else custom_minimum_size * 0.5

	add_theme_font_override("font", FONT)

	if not has_theme_font_size_override("font_size"):
		add_theme_font_size_override("font_size", 20)

	var primary := variant == "primary"

	add_theme_color_override("font_color", DESIGN.BACKGROUND if primary else DESIGN.TEXT)
	add_theme_color_override("font_focus_color", DESIGN.BACKGROUND if primary else DESIGN.TEXT)
	add_theme_color_override("font_hover_color", DESIGN.BACKGROUND if primary else Color.WHITE)
	add_theme_color_override("font_pressed_color", DESIGN.BACKGROUND if primary else DESIGN.TEXT)

	for state in [&"normal", &"hover", &"pressed"]:
		if not use_authored_styles or not has_theme_stylebox_override(state):
			add_theme_stylebox_override(state, DESIGN.button_style(StringName(variant), state))

	var disabled_style := StyleBoxFlat.new()
	disabled_style.bg_color = Color("#20222A")
	disabled_style.border_color = Color("#555866")
	disabled_style.set_border_width_all(1)
	disabled_style.set_corner_radius_all(8)

	if not use_authored_styles or not has_theme_stylebox_override("disabled"):
		add_theme_stylebox_override("disabled", disabled_style)

	add_theme_color_override("font_disabled_color", Color("#757886"))

	if not use_authored_styles or not has_theme_stylebox_override("focus"):
		add_theme_stylebox_override("focus", DESIGN.focus_style())

	mouse_entered.connect(func():
		if not disabled:
			GameAudio.cue("hover")
		_animate(true))

	pressed.connect(func(): GameAudio.cue("press"))
	mouse_exited.connect(func(): _animate(false))
	button_down.connect(func(): _animate_press())
	button_up.connect(func(): _animate(is_hovered()))


func _draw() -> void:
	if disabled:
		return

	var accent: Color = DESIGN.PRIMARY if variant == "primary" else DESIGN.CYAN

	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 9),
		Vector2(5, 0),
		Vector2(5, size.y),
		Vector2(0, size.y - 9)
	]), accent)

	if size.x >= 250:
		for i in range(3):
			var x := size.x - 25 - i * 7
			draw_line(Vector2(x, 15), Vector2(x - 6, 22), accent, 2.0)

	if get_meta("is_selected", false):
		draw_line(Vector2(12, size.y - 5), Vector2(size.x - 12, size.y - 5), accent, 2.0)


func _animate(hovered: bool) -> void:
	_start_tween(Vector2.ONE * (1.025 if hovered else 1.0), 0.14)


func _animate_press() -> void:
	_start_tween(Vector2.ONE * 0.975, 0.06)


func _start_tween(target: Vector2, duration: float) -> void:
	if not motion_enabled or not is_inside_tree():
		return

	if not GameSettings.live.motion:
		scale = Vector2.ONE
		return

	if _motion and _motion.is_running():
		_motion.kill()

	_motion = create_tween()
	_motion.tween_property(self, "scale", target, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
