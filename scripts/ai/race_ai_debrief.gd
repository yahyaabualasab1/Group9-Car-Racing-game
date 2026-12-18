extends Control
## AI DEBRIEF button + overlay on the Results screen.
## Shows the AI Commentator's race summary and the AI Race Engineer's tips from
## AIClient.last_debrief, updating live while the backend is still answering.
## race_results.gd adds it with:  add_child(AI_DEBRIEF.new(session_id))
## The button stays hidden until AIClient has a debrief for this race session.

const HUD_THEME := preload("res://scripts/hud/hud_theme.gd")
const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")

var session_id := ""
var _button: Button
var _overlay: ColorRect
var _body: RichTextLabel


func _init(p_session_id := "") -> void:
	session_id = p_session_id


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_button = Button.new()
	_button.text = tr("AI DEBRIEF")
	_button.focus_mode = Control.FOCUS_ALL
	_button.add_theme_font_override("font", GameSettings.localized_font(FONT))
	_button.add_theme_font_size_override("font_size", 26)
	_button.add_theme_color_override("font_color", DESIGN.PRIMARY)
	for state in [&"normal", &"hover", &"pressed", &"focus"]:
		var style := HUD_THEME.surface(Color("#0a1021e8") if state != &"hover" else Color("#16223ae8"), DESIGN.PRIMARY)
		style.content_margin_left = 22
		style.content_margin_right = 22
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		_button.add_theme_stylebox_override(state, style)
	_button.anchor_left = 1.0
	_button.anchor_right = 1.0
	_button.offset_left = -300
	_button.offset_right = -48
	_button.offset_top = 40
	_button.offset_bottom = 92
	_button.pressed.connect(toggle)
	add_child(_button)

	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.62)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			toggle())
	add_child(_overlay)

	var panel := PanelContainer.new()
	var style := HUD_THEME.surface(Color("#0a1021f5"), DESIGN.PRIMARY)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -560
	panel.offset_right = 560
	panel.offset_top = -380
	panel.offset_bottom = 380
	_overlay.add_child(panel)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.scroll_active = true
	_body.text_direction = Control.TEXT_DIRECTION_AUTO
	_body.add_theme_font_override("normal_font", GameSettings.localized_font(FONT))
	_body.add_theme_font_override("bold_font", GameSettings.localized_font(FONT))
	_body.add_theme_font_override("italics_font", GameSettings.localized_font(FONT))
	_body.add_theme_font_size_override("italics_font_size", 25)
	_body.add_theme_font_size_override("normal_font_size", 27)
	_body.add_theme_font_size_override("bold_font_size", 30)
	_body.add_theme_color_override("default_color", DESIGN.TEXT)
	panel.add_child(_body)

	_overlay.hide()
	AIClient.debrief_updated.connect(func(_d): _render())
	_render()


func toggle() -> void:
	_overlay.visible = not _overlay.visible
	if _overlay.visible:
		GameAudio.cue("open")
		_render()
	else:
		GameAudio.cue("close")
		_button.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if _overlay.visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()


func _render() -> void:
	var debrief: Dictionary = AIClient.last_debrief
	var ours := str(debrief.get("session_id", "")) == session_id
	_button.visible = ours
	if not ours:
		_overlay.hide()
		return
	var summary: Dictionary = debrief.get("summary", {})
	var tips: Dictionary = debrief.get("tips", {})
	var primary := DESIGN.PRIMARY.to_html(false)
	var text := "[center][b][color=#%s]%s[/color][/b][/center]\n" % [primary, tr("AI RACE DEBRIEF")]

	text += "\n[b][color=#%s]%s[/color][/b]\n" % [primary, tr("COMMENTATOR")]
	if summary.is_empty():
		text += "[i]%s[/i]\n" % tr("Analyzing your race…")
	else:
		text += "[b]%s[/b]\n" % _esc(summary.get("headline", ""))
		if str(summary.get("key_moment", "")) != "":
			text += "[i]%s[/i]\n" % _esc(summary.key_moment)
		for p in summary.get("players", []):
			text += "• %s\n" % _esc(p.get("summary", ""))

	text += "\n[b][color=#%s]%s[/color][/b]\n" % [primary, tr("RACE ENGINEER")]
	if tips.is_empty():
		text += "[i]%s[/i]\n" % tr("Analyzing your race…")
	else:
		text += "%s\n" % _esc(tips.get("summary", ""))
		for tip in tips.get("tips", []):
			text += "• %s\n" % _esc(tip.get("text", ""))
	_body.text = text
	_button.modulate = Color(1, 1, 1, 1.0 if not (summary.is_empty() and tips.is_empty()) else 0.7)


func _esc(value) -> String:
	return str(value).replace("[", "[lb]")
