extends Control
signal back_requested

const UI := preload("res://scripts/components/phase8_ui.gd")
const WIDGETS := preload("res://scripts/components/settings_widgets.gd")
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

var content: Control
var root: Control
var modal: ColorRect
var draft: Dictionary
var category := "AUDIO"
var status: Label
var apply_button: Button
var cancel_button: Button
var listening := ""
var display_snapshot: Dictionary = {}
var display_epoch := 0
var display_timeout_seconds := 12
var display_counter: Label
var rtl := false
var race_mode := ""
var player := AudioStreamPlayer.new()
var binding_buttons: Dictionary = {}

func _ready() -> void:
	draft = GameSettings.saved.duplicate(true)
	add_child(player)
	_build()

func _build() -> void:
	if is_instance_valid(root):
		remove_child(root)
		root.queue_free()
	rtl = GameSettings.saved.language == "ar"
	layout_direction = LAYOUT_DIRECTION_LTR
	root = Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	UI.chrome(root, _t("SETTINGS"), _t("RACE CONTINUES IN MULTIPLAYER" if race_mode == "multiplayer" else ("RACE PAUSED" if race_mode == "solo" else "PLAYER PREFERENCES")), _back, rtl)
	var side := UI.panel(root, Rect2(76, 211, 386, 686))
	for index in range(CATEGORIES.size()):
		var name: String = CATEGORIES[index]
		var button := UI.button(side, _t(name), Rect2(23, 24 + index * 79, 340, 61), _select.bind(name), name == category, rtl)
		if name == category:
			button.grab_focus()
	var tip: Array = HELP[category]
	UI.caption(side, _t(tip[0]), 22, Rect2(24, 465, 338, 40), UI.DESIGN.CYAN, rtl)
	UI.caption(side, _t(tip[1]), 20, Rect2(24, 513, 338, 123), Color("#bacde3"), rtl, true)
	content = UI.panel(root, Rect2(487, 211, 1357, 686))
	_populate()
	status = UI.caption(root, "", 20, Rect2(76, 927, 420, 49), UI.DESIGN.CYAN, rtl)
	UI.button(root, _t("RESET TO DEFAULTS"), Rect2(524, 934, 340, 56), _reset_prompt, false, rtl)
	cancel_button = UI.button(root, _t("CANCEL CHANGES"), Rect2(881, 934, 340, 56), _discard, false, rtl)
	apply_button = UI.button(root, _t("APPLY SETTINGS"), Rect2(1440, 925, 404, 65), apply, true, rtl)
	modal = preload("res://scripts/components/race_modal.gd").new()
	modal.localize = true
	add_child(modal)
	display_counter = UI.caption(modal, "", 24, Rect2(760, 690, 400, 45), UI.DESIGN.PRIMARY, rtl)
	display_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modal.dialog.cancelled.connect(_revert_display)
	_dirty()

func _select(name: String) -> void:
	if category != name:
		category = name
		listening = ""
		_retire_modal()
		_build()

func _retire_modal() -> void:
	if is_instance_valid(modal):
		remove_child(modal)
		modal.queue_free()

func _populate() -> void:
	UI.caption(content, _t(category), 39, Rect2(36, 24, 1280, 59), UI.DESIGN.TEXT, rtl)
	UI.caption(content, _t(category + "_NOTE") if rtl else NOTES[category], 21, Rect2(36, 91, 1280, 40), Color("#bacde3"), rtl)
	match category:
		"AUDIO":
			_slider("MASTER VOLUME","master",158)
			_slider("MUSIC VOLUME","music",237)
			_slider("SOUND EFFECTS","sfx",316)
			_toggle("MUTE ALL AUDIO","mute",395)
			UI.button(content,_t("TEST MUSIC"),Rect2(37,525,310,54),_sample.bind("Music"),false,rtl)
			UI.button(content,_t("TEST SFX"),Rect2(365,525,310,54),_sample.bind("SFX"),false,rtl)
		"GRAPHICS":
			_option("EFFECTS QUALITY","quality",["Low","Medium","High","Ultra"],[0,1,2,3],151)
			_option("PARTICLE DENSITY","particles",["Off","Low","Medium","High"],[0,1,2,3],221)
			_slider("NEON INTENSITY","glow",291)
			_toggle("BACKGROUND MOTION","animate",361)
			_toggle("UI MOTION","motion",431)
			_toggle("VSYNC","vsync",501)
			_option("FRAME LIMIT","fps",["Unlimited","30","60","120","144"],GameSettings.LIMITS,571)
		"DISPLAY":
			_option("DISPLAY MODE","fullscreen",["WINDOWED","FULLSCREEN"],[false,true],158)
			_option("WINDOW RESOLUTION","resolution",["1280 × 720","1440 × 810","1920 × 1080"],GameSettings.SIZES,238)
		"CONTROLS":
			binding_buttons.clear()
			var index := 0
			for action: String in GameSettings.KEYS:
				var y := 141 + index * 66
				_row(ACTION_NAMES[index], y)
				binding_buttons[action] = UI.button(content,OS.get_keycode_string(draft.keys[action]),_field(y),_listen.bind(action),false,rtl)
				index += 1
			UI.button(content,_t("DEFAULT CONTROLS"),Rect2(38,612,345,48),_reset_keys,false,rtl)
		"LANGUAGE":
			_option("INTERFACE LANGUAGE","language",["ENGLISH","ARABIC"],["en","ar"],158)

func _row(title: String, y: int) -> void:
	UI.panel(content, Rect2(35, y, 1285, 58), Color("#192337d0"))
	var audio_row := category == "AUDIO"
	var x := (665 if audio_row else 700) if rtl else (90 if audio_row else 53)
	UI.caption(content,_t(title),25,Rect2(x,y+9,590,40),UI.DESIGN.TEXT,rtl)
	if audio_row:
		WIDGETS.audio_icon(content, Vector2(1270 if rtl else 52, y + 16), title == "MUTE ALL AUDIO")

func _field(y: int) -> Rect2:
	return Rect2(835 if not rtl else 60,y+5,449,47)

func _slider(title: String, key: String, y: int) -> void:
	_row(title,y)
	WIDGETS.slider(content, _field(y), draft[key], func(value: int): _change(key,value))

func _toggle(title: String, key: String, y: int) -> void:
	_row(title,y)
	WIDGETS.toggle(content, _field(y), draft[key], func(value: bool): _change(key,value), rtl)

func _option(title: String, key: String, labels: Array, values: Array, y: int) -> void:
	_row(title,y)
	WIDGETS.dropdown(content, _field(y), labels, values.find(draft[key]),
		func(index: int): _change(key,values[index]), rtl)

func _change(key: String, value: Variant) -> void:
	draft[key] = value
	GameSettings.preview_audio(draft)
	_dirty()

func _dirty() -> void:
	if not is_instance_valid(status):
		return
	var dirty: bool = draft != GameSettings.saved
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
	draft = GameSettings.saved.duplicate(true)
	GameSettings.preview_audio(draft)
	_select_rebuild()

func _select_rebuild() -> void:
	listening = ""
	_retire_modal()
	_build()

func _reset_prompt() -> void:
	modal.ask("RESET TO DEFAULTS?", "Defaults will be staged. Apply to save them.", "RESET", func():
		draft = GameSettings.DEFAULTS.duplicate(true)
		GameSettings.preview_audio(draft)
		_select_rebuild(), root)

func _back() -> void:
	if draft == GameSettings.saved:
		back_requested.emit()
	else:
		modal.ask("DISCARD UNSAVED CHANGES?", "Your last applied settings will be restored.", "DISCARD", back_requested.emit, root)

func apply() -> void:
	if modal.visible or not listening.is_empty():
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

