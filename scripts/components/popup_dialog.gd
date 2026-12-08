extends PanelContainer
class_name RFPopupDialog

signal confirmed
signal cancelled
const FONT := preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
var arabic := false
var _motion: Tween
@onready var confirm_button: Button = $Content/Actions/Confirm
@onready var cancel_button: Button = $Content/Actions/Cancel

func _ready() -> void:
	hide()

func present(title_text: String, body_text: String, confirm_text := "CONFIRM", cancel_text := "BACK") -> void:
	if _motion:
		_motion.kill()
	var use_arabic: bool = arabic or GameSettings.saved.language == "ar"
	$Content/Title.text = title_text
	$Content/Body.text = body_text
	confirm_button.text = confirm_text
	cancel_button.text = cancel_text
	for control: Control in [$Content/Title, $Content/Body, confirm_button, cancel_button]:
		control.add_theme_font_override("font", GameSettings.arabic_font if use_arabic else FONT)
		control.text_direction = TEXT_DIRECTION_RTL if use_arabic else TEXT_DIRECTION_AUTO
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

func _confirm() -> void:
	confirmed.emit()
	dismiss()

func _cancel() -> void:
	cancelled.emit()
	dismiss()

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
