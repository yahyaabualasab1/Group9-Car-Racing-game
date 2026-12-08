extends PanelContainer
class_name RFPopupDialog

signal confirmed
signal cancelled
const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const PRIMARY_BUTTON := preload("res://scripts/components/primary_button.gd")
const SECONDARY_BUTTON := preload("res://scripts/components/secondary_button.gd")
var arabic := false
var _motion: Tween

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(500, 260)
	add_theme_stylebox_override("panel", _style())

func present(title_text: String, body_text: String, confirm_text := "CONFIRM", cancel_text := "BACK") -> void:
	if _motion:
		_motion.kill()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 18)
	add_child(content)
	var title := _label(title_text, 30, DESIGN.PRIMARY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var body := _label(body_text, 18, DESIGN.TEXT)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(body)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	var confirm_button := PRIMARY_BUTTON.new()
	confirm_button.text = confirm_text
	confirm_button.custom_minimum_size = Vector2(170, 52)
	actions.add_child(confirm_button)
	var cancel_button := SECONDARY_BUTTON.new()
	cancel_button.text = cancel_text
	cancel_button.custom_minimum_size = Vector2(150, 52)
	actions.add_child(cancel_button)
	if arabic or GameSettings.saved.language == "ar":
		for button in [confirm_button, cancel_button]:
			button.add_theme_font_override("font", GameSettings.arabic_font)
			button.text_direction = TEXT_DIRECTION_RTL
	confirm_button.pressed.connect(func(): confirmed.emit(); dismiss())
	cancel_button.pressed.connect(func(): cancelled.emit(); dismiss())
	visible = true
	GameAudio.cue("open")
	_focus_if_active.call_deferred(confirm_button.get_instance_id())
	if not GameSettings.live.motion:
		modulate.a = 1
		scale = Vector2.ONE
		return
	modulate.a = 0
	scale = Vector2(0.94, 0.94)
	_motion = create_tween().set_parallel(true)
	_motion.tween_property(self, "modulate:a", 1.0, 0.22)
	_motion.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _focus_if_active(id: int) -> void:
	var button := instance_from_id(id) as Button
	if button != null and button.is_inside_tree() and button.is_visible_in_tree():
		button.grab_focus()

func dismiss() -> void:
	if visible:
		GameAudio.cue("close")
	if not GameSettings.live.motion:
		hide()
		return
	if _motion:
		_motion.kill()
	_motion = create_tween().set_parallel(true)
	_motion.tween_property(self, "modulate:a", 0.0, 0.15)
	_motion.tween_property(self, "scale", Vector2(0.96, 0.96), 0.15)
	_motion.chain().tween_callback(hide)

func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		cancelled.emit()
		dismiss()
		get_viewport().set_input_as_handled()

func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_override("font", GameSettings.arabic_font if arabic or GameSettings.saved.language == "ar" else FONT)
	if arabic or GameSettings.saved.language == "ar":
		label.text_direction = TEXT_DIRECTION_RTL
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#11131D")
	style.border_color = DESIGN.CYAN
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	return style

