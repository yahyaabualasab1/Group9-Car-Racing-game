extends Control

signal back_requested
signal message_submitted(message: String)
signal retry_requested(message: String)
signal conversation_cleared
signal context_updated(context: Dictionary)

const UI := preload("res://scripts/components/phase8_ui.gd")
const CONTEXT := preload("res://scripts/assistant/racing_context.gd")
const MAX_LENGTH := 480
const QUESTIONS := ["Which car has the highest top speed?", "Which car is best for drifting?", "What is the best car for Neon District?",
	"Which track is the most difficult?", "Explain my selected car statistics.", "How does Nitro work?", "How do I join a 1v1 race?", "Compare Circuit, Sprint and Time Trial.",
	"How does the Ready system work?", "How can I improve my race times?"]

var provider: Node
var history: Array[Dictionary] = []
var context: Dictionary
var scroll: ScrollContainer
var messages: VBoxContainer
var editor: TextEdit
var send: Button
var retry: Button
var status: Label
var notice: Label
var modal: ColorRect
var pending := 0
var last_prompt := ""
var tick := 0.0

func _ready() -> void:
	layout_direction = LAYOUT_DIRECTION_LTR
	context = CONTEXT.build()
	if provider == null:
		provider = preload("res://scripts/assistant/mock_coach.gd").new()
	add_child(provider)
	provider.response_received.connect(_reply)
	provider.request_failed.connect(_failed)
	provider.request_timed_out.connect(func(id: int): _failed(id,"Demo request timed out. Try again."))
	provider.request_cancelled.connect(func(id: int):
		if id == pending:
			_idle())
	_build()
	_welcome()
	context_updated.emit(context.duplicate(true))

func _build() -> void:
	UI.chrome(self,"FUSION AI","YOUR PERSONAL RACING COACH",_back)
	var side := UI.panel(self,Rect2(76,206,485,797))
	var avatar := preload("res://scripts/components/coach_avatar.gd").new()
	UI.UI.place(side,avatar,Rect2(106,5,273,230))
	var heading := UI.caption(side,"LOCAL COACH  /  DEMO",27,Rect2(23,235,439,38),UI.DESIGN.CYAN)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.caption(side,"SUGGESTED QUESTIONS",20,Rect2(22,277,439,35),UI.DESIGN.TEXT)
	for index in range(QUESTIONS.size()):
		var question: String = QUESTIONS[index]
		var suggestion := UI.button(side,question,Rect2(21,320+index*46,441,41),submit.bind(question))
		suggestion.add_theme_font_size_override("font_size", 18 if GameSettings.saved.language == "ar" else 21)
		for state in [&"normal", &"hover", &"pressed"]:
			var style: StyleBox = suggestion.get_theme_stylebox(state).duplicate()
			style.content_margin_top = 3.0
			style.content_margin_bottom = 3.0
			suggestion.add_theme_stylebox_override(state, style)
	var deck := UI.panel(self,Rect2(585,206,1259,797))
	status = UI.caption(deck,"●  DEMO READY",21,Rect2(25,14,765,44),UI.DESIGN.CYAN)
	UI.button(deck,"CLEAR CONVERSATION",Rect2(932,13,295,45),_clear_prompt)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.UI.place(deck,scroll,Rect2(24,78,1212,520))
	messages = VBoxContainer.new()
	messages.size_flags_horizontal = SIZE_EXPAND_FILL
	messages.add_theme_constant_override("separation",12)
	scroll.add_child(messages)
	notice = UI.caption(deck,"",20,Rect2(27,607,958,43),Color("#ffc48b"))
	retry = UI.button(deck,"RETRY",Rect2(1036,605,190,44),_retry)
	retry.hide()
	editor = preload("res://scripts/components/coach_input.gd").new()
	editor.placeholder_text = "Ask about a car, track, or race mode…"
	editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	editor.add_theme_font_override("font", GameSettings.localized_font(UI.UI.FONT))
	editor.add_theme_font_size_override("font_size",23)
	UI.UI.place(deck,editor,Rect2(24,662,972,90))
	editor.submitted.connect(_send_editor)
	send = UI.button(deck,"SEND",Rect2(1014,674,212,59),_send_editor,true)
	UI.caption(deck,"ENTER TO SEND   /   SHIFT + ENTER FOR A NEW LINE   /   480 CHARACTERS",16,Rect2(26,758,1190,27),Color("#adc2da"))
	modal = preload("res://scripts/components/race_modal.gd").new()
	add_child(modal)

func activate() -> void:
	context = CONTEXT.build()
	context_updated.emit(context.duplicate(true))
	show()
	editor.grab_focus()

func _welcome() -> void:
	_add("assistant","Welcome to FUSION AI. Ask me about your Garage loadout, track selection or the 1v1 lobby. This coach runs locally with demonstration replies.")

func _send_editor() -> void:
	if submit(editor.text):
		editor.clear()

func submit(raw: String) -> bool:
	if pending or modal.visible:
		return false
	var message := raw.strip_edges()
	if message.is_empty() or message.length() > MAX_LENGTH:
		notice.text = "Type a question first." if message.is_empty() else "Your message must be 480 characters or fewer."
		editor.grab_focus()
		return false
	last_prompt = message
	_add("user",message)
	message_submitted.emit(message)
	_request(message)
	return true

func _request(message: String) -> void:
	retry.hide()
	notice.text = "Generating a local demonstration reply…"
	send.disabled = true
	tick = 0
	pending = provider.request(message,context)

func _reply(id: int, message: String) -> void:
	if id == pending:
		GameAudio.cue("message")
		_idle()
		_add("assistant",message)

func _failed(id: int, reason: String) -> void:
	if id == pending:
		GameAudio.cue("error")
		_idle()
		notice.text = reason
		retry.show()

func _idle() -> void:
	pending = 0
	notice.text = ""
	status.text = "●  DEMO READY"
	send.disabled = false

func _retry() -> void:
	if not pending and not last_prompt.is_empty():
		retry_requested.emit(last_prompt)
		_request(last_prompt)

func _add(speaker: String, message: String) -> void:
	history.append({"speaker":speaker,"message":message})
	var align := HBoxContainer.new()
	align.alignment = BoxContainer.ALIGNMENT_END if speaker == "user" else BoxContainer.ALIGNMENT_BEGIN
	messages.add_child(align)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 960
	var style := UI.UI.surface(Color("#192c43") if speaker == "user" else Color("#0e2432"),Color("#638bb0") if speaker == "user" else UI.DESIGN.CYAN)
	style.set_content_margin_all(15)
	card.add_theme_stylebox_override("panel",style)
	align.add_child(card)
	var stack := VBoxContainer.new()
	card.add_child(stack)
	stack.add_child(UI.UI.label("YOU" if speaker == "user" else "FUSION AI · DEMO",18,UI.DESIGN.CYAN))
	var text := UI.UI.label(message,23)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_override("font", GameSettings.localized_font(UI.UI.FONT))
	text.text_direction = TEXT_DIRECTION_AUTO
	if GameSettings.saved.language == "ar":
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stack.add_child(text)
	if GameSettings.saved.motion:
		card.modulate.a = 0.2
		card.create_tween().tween_property(card,"modulate:a",1.0,0.24)
	await get_tree().process_frame
	scroll.set_deferred("scroll_vertical",int(scroll.get_v_scroll_bar().max_value))

func _clear_prompt() -> void:
	modal.ask("CLEAR CONVERSATION?", "Remove the current session's messages?", "CLEAR", _clear, scroll.get_parent())

func _clear() -> void:
	provider.cancel()
	_idle()
	retry.hide()
	last_prompt = ""
	history.clear()
	for child in messages.get_children():
		messages.remove_child(child)
		child.queue_free()
	_welcome()
	conversation_cleared.emit()

func _back() -> void:
	if modal.visible:
		return
	var interrupted := pending != 0
	provider.cancel()
	if interrupted:
		notice.text = "Request cancelled when you left."
		retry.show()
	back_requested.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not modal.visible and event.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if pending:
		tick += delta
		status.text = tr("●  TYPING") + (".".repeat(1+int(tick*5.0)%3) if GameSettings.saved.motion else "…")

