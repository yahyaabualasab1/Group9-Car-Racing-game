extends ColorRect
## Shared presentation and focus handling for race confirmations and placeholders.

const UI := preload("res://scripts/hud/hud_theme.gd")
@export var localize := false
@onready var dialog: RFPopupDialog = $Center/Dialog
var action: Callable
var focus_before: Control
var background: Control

func _ready() -> void:
	hide()

func ask(title: String, body: String, accept: String, callback: Callable, controls: Control = null) -> void:
	if visible:
		return
	action = callback
	focus_before = get_viewport().gui_get_focus_owner()
	background = controls
	if background:
		background.process_mode = PROCESS_MODE_DISABLED
	show()
	if localize:
		dialog.arabic = GameSettings.saved.language == "ar"
		dialog.present(TranslationServer.translate(title), TranslationServer.translate(body),
			TranslationServer.translate(accept), TranslationServer.translate("BACK"))
	else:
		dialog.present(title, body, accept, "BACK")

func _confirm() -> void:
	var callback := action
	_close()
	if callback.is_valid():
		callback.call()

func _close() -> void:
	if visible:
		GameAudio.cue("close")
	action = Callable()
	hide()
	if is_instance_valid(background):
		background.process_mode = PROCESS_MODE_INHERIT
	if is_instance_valid(focus_before) and focus_before.is_inside_tree() and focus_before.is_visible_in_tree():
		focus_before.grab_focus()
