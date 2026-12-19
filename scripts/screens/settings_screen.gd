extends Control
signal back_requested

const UI := preload("res://scripts/components/phase8_ui.gd")
const CATEGORIES := ["AUDIO","GRAPHICS","DISPLAY","CONTROLS","LANGUAGE"]
const NOTES := {
	"AUDIO": "Preview level changes with two local test sounds.",
	"GRAPHICS": "Adjust lighting, motion and effects in the UI and race preview.",
	"DISPLAY": "Fullscreen uses desktop resolution. The size selection applies to windowed mode.",
	"CONTROLS": "The race demo uses the Pause binding. Other bindings are available for gameplay integration.",
	"LANGUAGE": "Arabic and English cover the menus, race HUD and local assistant.",
}
const HELP := {
	"AUDIO": ["AUDIO SIGNALS", "Music and game effects have independent volume controls. Master affects both."],
	"GRAPHICS": ["MOTION & FRAME PACING", "Quality and neon settings adjust visual effects. UI Motion reduces button and overlay animations."],
	"DISPLAY": ["DISPLAY SAFETY", "You have 12 seconds to keep a new display mode before the previous mode returns."],
	"CONTROLS": ["KEYBOARD", "Choose an action and press a key. Duplicate bindings are rejected."],
	"LANGUAGE": ["LANGUAGE COVERAGE", "Fictional vehicle and track names remain the same in both languages."],
}
const ACTION_NAMES := ["ACCELERATE","BRAKE / REVERSE","STEER LEFT","STEER RIGHT","NITRO","DRIFT / HANDBRAKE","PAUSE"]

var draft: Dictionary
var draft_player_name := ""
var category := "AUDIO"
var listening := ""
var display_snapshot: Dictionary = {}
var display_epoch := 0
var display_timeout_seconds := 12
var rtl := false
var race_mode := ""
var binding_buttons: Dictionary = {}
var fields: Dictionary = {}
var option_titles: Dictionary = {}
var original_fonts: Dictionary = {}

@onready var name_input: LineEdit = $Content/Preferences/Language/PlayerName/Field/LineEdit
@onready var root: Control = $Content
@onready var content: Control = $Content/Preferences
@onready var modal: ColorRect = $Confirmation
@onready var status: Label = $Content/SaveStatus
@onready var apply_button: Button = $Content/Apply
@onready var cancel_button: Button = $Content/Cancel
@onready var display_counter: Label = $DisplayCountdown
@onready var player: AudioStreamPlayer = $TestAudio

func _ready() -> void:
	draft = GameSettings.saved.duplicate(true)
	draft_player_name = UIState.PLAYER_NAME
	name_input.max_length = 20
	name_input.text_changed.connect(_on_player_name_changed)
	$Content/Chrome/Back.pressed.connect(_back)
	$Content/Preferences/Audio/TestMusic.pressed.connect(_sample.bind("Music"))
	$Content/Preferences/Audio/TestSfx.pressed.connect(_sample.bind("SFX"))
	modal.dialog.cancelled.connect(_revert_display)
	for name: String in CATEGORIES:
		$Content/Categories.get_node(name.capitalize()).pressed.connect(_select.bind(name))
		var page := content.get_node(name.capitalize())
		for row: Control in page.get_children():
			if row.has_meta("setting_key"):
				_bind_row(row, name == "CONTROLS")
	for layer: Control in [$Content/Chrome/Back, $Content/Chrome/Title, $Content/Chrome/Subtitle,
			$Content/Categories, content, status, $Content/Reset, cancel_button, apply_button, display_counter]:
		_record_fonts(layer)
	_refresh()
	if GameSettings.saved.motion:
		root.modulate.a = 0.0
		create_tween().tween_property(root, "modulate:a", 1.0, 0.32)

func _bind_row(row: Control, is_binding: bool) -> void:
	var key := str(row.get_meta("setting_key"))
	var field := row.get_node("Field")
	if is_binding:
		var action: String = GameSettings.KEYS.keys()[int(key)]
		var button: Button = field.get_node("Binding")
		binding_buttons[action] = button
		button.pressed.connect(_listen.bind(action))
		return
	var control: Control = field.get_child(0)
	fields[key] = control
	if control is HSlider:
		control.value_changed.connect(_on_slider_changed.bind(key, field.get_node("Value")))
	elif control is CheckButton:
		control.toggled.connect(_on_toggle_changed.bind(key, control))
	elif control is OptionButton:
		var titles: Array[String] = []
		for i in range(control.item_count):
			titles.append(control.get_item_text(i))
		option_titles[key] = titles
		control.item_selected.connect(_on_option_changed.bind(key))

func _record_fonts(node: Control) -> void:
	if node is Label or node is Button:
		original_fonts[node] = node.get_theme_font("font")
	for child in node.get_children():
		if child is Control:
			_record_fonts(child)

func _select(name: String) -> void:
	if category != name:
		category = name
		_select_rebuild()

func _refresh() -> void:
	name_input.text = draft_player_name
	$Content/Preferences/Language/PlayerName/Caption.text = "اسم اللاعب" if GameSettings.saved.language == "ar" else "PLAYER NAME"
	rtl = GameSettings.saved.language == "ar"
	var title: Label = $Content/Chrome/Title
	title.add_theme_font_size_override("font_size", 55 if rtl else 69)
	$Content/Chrome/Subtitle.text = _t("RACE CONTINUES IN MULTIPLAYER" if race_mode == "multiplayer"
		else ("RACE PAUSED" if race_mode == "solo" else "PLAYER PREFERENCES"))
	$Content/Chrome/Back.text = _t("BACK") if rtl else "‹  BACK"
	$Content/Categories/TipTitle.text = _t(HELP[category][0])
	$Content/Categories/Tip.text = _t(HELP[category][1])
	$Content/Preferences/CategoryTitle.text = ("عام" if rtl else "GENERAL") if category == "LANGUAGE" else _t(category)
	$Content/Preferences/CategoryNote.text = _t(category + "_NOTE") if rtl else NOTES[category]
	for control: Control in original_fonts:
		control.add_theme_font_override("font", GameSettings.arabic_font if rtl else original_fonts[control])
		control.text_direction = TEXT_DIRECTION_RTL if rtl else TEXT_DIRECTION_AUTO
		if control is Label and control != display_counter:
			control.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	for name: String in CATEGORIES:
		var node_name := name.capitalize()
		var tab: Button = $Content/Categories.get_node(node_name)
		if name == "LANGUAGE":
			tab.text = "عام" if rtl else "GENERAL"
		var active := name == category
		_style_tab(tab, active)
		var page: Control = content.get_node(node_name)
		page.visible = active
		if active and is_visible_in_tree():
			tab.grab_focus.call_deferred()
		for row: Control in page.get_children():
			if row.has_meta("setting_key"):
				row.get_node("Caption").position.x = (630 if rtl else 55) if name == "AUDIO" else (665 if rtl else 18)
				row.get_node("Field").position.x = 25 if rtl else 800
				if row.has_node("Icon"):
					row.get_node("Icon").position.x = 1235 if rtl else 17
	for key: String in fields:
		var control: Control = fields[key]
		if control is HSlider:
			control.set_value_no_signal(draft[key])
			control.get_node("../Value").text = "%d%%" % control.value
		elif control is CheckButton:
			control.set_pressed_no_signal(draft[key])
			control.text = _t("ON" if draft[key] else "OFF")
		elif control is OptionButton:
			for i in range(control.item_count):
				control.set_item_text(i, _t(option_titles[key][i]))
			control.select(_option_values(key).find(draft[key]))
			control.get_popup().add_theme_font_override("font", GameSettings.arabic_font if rtl else original_fonts[control])
	for action: String in binding_buttons:
		_update_binding(action)
	display_counter.hide()
	_dirty()

func _style_tab(tab: Button, active: bool) -> void:
	var variant: StringName = &"primary" if active else &"secondary"
	tab.variant = variant
	var color := UI.DESIGN.BACKGROUND if active else UI.DESIGN.TEXT
	for state in [&"normal", &"hover", &"pressed"]:
		tab.add_theme_stylebox_override(state, UI.DESIGN.button_style(variant, state))
	for setting in [&"font_color", &"font_focus_color", &"font_hover_color", &"font_pressed_color"]:
		tab.add_theme_color_override(setting, color)
	tab.queue_redraw()

func _option_values(key: String) -> Array:
	match key:
		"quality", "particles": return [0, 1, 2, 3]
		"fps": return GameSettings.LIMITS
		"fullscreen": return [false, true]
		"resolution": return GameSettings.SIZES
		"language": return ["en", "ar"]
	return []

func _on_slider_changed(value: float, key: String, value_label: Label) -> void:
	value_label.text = "%d%%" % value
	_change(key, int(value))

func _on_toggle_changed(value: bool, key: String, control: CheckButton) -> void:
	control.text = _t("ON" if value else "OFF")
	_change(key, value)

func _on_option_changed(index: int, key: String) -> void:
	_change(key, _option_values(key)[index])

func _change(key: String, value: Variant) -> void:
	draft[key] = value
	GameSettings.preview_audio(draft)
	_dirty()

func _on_player_name_changed(value: String) -> void:
	draft_player_name = value
	_dirty()

func _dirty() -> void:
	if not is_instance_valid(status):
		return
	var dirty: bool = draft != GameSettings.saved or draft_player_name.strip_edges() != UIState.PLAYER_NAME
	status.text = _t("UNSAVED CHANGES" if dirty else "ALL CHANGES SAVED")
	apply_button.disabled = not dirty
	cancel_button.disabled = not dirty

func _reset_keys() -> void:
	draft.keys = GameSettings.KEYS.duplicate()
	_select_rebuild()

func _listen(action: String) -> void:
	if not listening.is_empty():
		_update_binding(listening)
	listening = action
	binding_buttons[action].text = _t("PRESS A KEY · ESC CANCELS")

func _update_binding(action: String) -> void:
	binding_buttons[action].text = OS.get_keycode_string(draft.keys[action])

func _input(event: InputEvent) -> void:
	if not listening.is_empty() and event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var code: int = event.physical_keycode if event.physical_keycode else event.keycode
		var action := listening
		listening = ""
		if code != KEY_ESCAPE and code != 0:
			var conflict := ""
			for other in draft.keys:
				if other != action and draft.keys[other] == code:
					conflict = ACTION_NAMES[GameSettings.KEYS.keys().find(other)]
					break
			if conflict.is_empty():
				draft.keys[action] = code
			else:
				_dirty()
				status.text = _t("%s is already assigned to %s.") % [OS.get_keycode_string(code), _t(conflict)]
				_update_binding(action)
				return
		_update_binding(action)
		_dirty()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not modal.visible:
		get_viewport().set_input_as_handled()
		_back()

func _discard() -> void:
	draft_player_name = UIState.PLAYER_NAME
	draft = GameSettings.saved.duplicate(true)
	GameSettings.preview_audio(draft)
	_select_rebuild()

func _select_rebuild() -> void:
	listening = ""
	_refresh()

func _reset_prompt() -> void:
	modal.ask("RESET TO DEFAULTS?", "Defaults will be staged. Apply to save them.", "RESET", func():
		draft = GameSettings.DEFAULTS.duplicate(true)
		draft_player_name = UIState.DEFAULT_PLAYER_NAME
		GameSettings.preview_audio(draft)
		_select_rebuild(), root)

func _back() -> void:
	if draft == GameSettings.saved and draft_player_name.strip_edges() == UIState.PLAYER_NAME:
		back_requested.emit()
	else:
		modal.ask("DISCARD UNSAVED CHANGES?", "Your last applied settings will be restored.", "DISCARD", back_requested.emit, root)

func apply() -> void:
	if modal.visible or not listening.is_empty():
		return
	if draft_player_name.strip_edges().is_empty():
		status.text = "PLAYER NAME CANNOT BE EMPTY"
		return
	if draft.fullscreen != GameSettings.saved.fullscreen or draft.resolution != GameSettings.saved.resolution:
		display_snapshot = GameSettings.window_snapshot()
		GameSettings.apply_display(draft)
		display_epoch += 1
		_confirm_display(display_epoch)
	else:
		_save()

func _confirm_display(epoch: int) -> void:
	modal.ask("KEEP DISPLAY SETTINGS?", "Confirm this display mode before the countdown expires.", "KEEP", _save, root)
	display_counter.show()
	for seconds in range(display_timeout_seconds, 0, -1):
		if epoch != display_epoch:
			return
		display_counter.text = _t("REVERTING IN %02d") % seconds
		await get_tree().create_timer(1.0).timeout
	if epoch == display_epoch:
		modal._close()
		_revert_display()

func _revert_display() -> void:
	if display_snapshot.is_empty():
		return
	GameSettings.restore_display(display_snapshot)
	display_snapshot.clear()
	display_epoch += 1
	draft.fullscreen = GameSettings.saved.fullscreen
	draft.resolution = GameSettings.saved.resolution
	_select_rebuild()

func _save() -> void:
	if GameSettings.commit(draft) == OK:
		display_snapshot.clear()
		display_epoch += 1
		draft = GameSettings.saved.duplicate(true)
		if draft_player_name.strip_edges() != UIState.PLAYER_NAME:
			if UIState.set_player_name(draft_player_name) != OK:
				_select_rebuild()
				status.text = "PLAYER NAME SAVE FAILED"
				return
		draft_player_name = UIState.PLAYER_NAME
		_select_rebuild()
	else:
		_revert_display()
		status.text = _t("SAVE FAILED")

func cleanup() -> void:
	if not display_snapshot.is_empty():
		GameSettings.restore_display(display_snapshot)
		display_snapshot.clear()
	display_epoch += 1
	GameSettings.preview_audio(GameSettings.saved)

func _exit_tree() -> void:
	if is_instance_valid(GameSettings) and GameSettings.is_inside_tree():
		cleanup()

func _sample(bus: String) -> void:
	var bytes := PackedByteArray()
	var rate := 22050
	var duration := 1.0 if bus == "Music" else 0.22
	var length := int(rate * duration)
	bytes.resize(length * 2)
	for i in range(length):
		var t := float(i) / rate
		var pitch := 220.0 if bus == "Music" else 630.0
		var fade := minf(t * 35.0, 1.0) * pow(1.0 - t / duration, 1.25)
		var value := (sin(TAU * pitch * t) + 0.34 * sin(TAU * pitch * 1.5 * t)) * fade
		bytes.encode_s16(i*2,int(value*10000))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = rate
	wave.data = bytes
	player.stop()
	player.bus = bus
	player.stream = wave
	if DisplayServer.get_name() != "headless":
		player.play()

func _t(copy: String) -> String:
	return TranslationServer.translate(copy)
