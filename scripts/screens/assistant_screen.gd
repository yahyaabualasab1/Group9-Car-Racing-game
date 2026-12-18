extends Control

signal back_requested
signal message_submitted(message: String)
signal retry_requested(message: String)
signal conversation_cleared
signal context_updated(context: Dictionary)

const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const REPLY := preload("res://scenes/ui/components/coach_reply.tscn")
const DRIVER_MESSAGE := preload("res://scenes/ui/components/driver_message.tscn")
const CONTEXT := preload("res://scripts/assistant/racing_context.gd")
const MAX_LENGTH := 480
const QUESTIONS := ["Which car has the highest top speed?", "Which car is best for drifting?", "What is the best car for Neon District?",
	"Which track is the most difficult?", "Explain my selected car statistics.", "How does Nitro work?", "How do I join a 1v1 race?", "Compare Circuit, Sprint and Time Trial.",
	"How does the Ready system work?", "How can I improve my race times?"]

var provider: Node
var history: Array[Dictionary] = []
var context: Dictionary
var pending := 0
var last_prompt := ""
var tick := 0.0

@onready var scroll: ScrollContainer = $Conversation/Scroll
@onready var messages: VBoxContainer = $Conversation/Scroll/Messages
@onready var editor: TextEdit = $Conversation/Editor
@onready var send: Button = $Conversation/Send
@onready var retry: Button = $Conversation/Retry
@onready var status: Label = $Conversation/Status
@onready var notice: Label = $Conversation/Notice
@onready var modal: ColorRect = $Confirmation
@onready var welcome: HBoxContainer = $Conversation/Scroll/Messages/Welcome
@onready var welcome_message: String = welcome.get_node("Card/Content/Message").text

const WELCOME := "Welcome to FUSION AI, your AI race engineer. Ask me about cars, tracks, the 1v1 lobby or your last race."

func _ready() -> void:
	layout_direction = LAYOUT_DIRECTION_LTR
	# Role 4: the coach is now backed by the AI service, not demo replies.
	welcome_message = WELCOME
	welcome.get_node("Card/Content/Message").text = WELCOME
	welcome.get_node("Card/Content/Speaker").text = "FUSION AI"
	context = CONTEXT.build()
	if provider == null:
		provider = preload("res://scripts/assistant/backend_coach.gd").new()
	add_child(provider)
	provider.response_received.connect(_reply)
	provider.request_failed.connect(_failed)
	provider.request_timed_out.connect(func(id: int): _failed(id,"Request timed out. Try again."))
	provider.request_cancelled.connect(func(id: int):
		if id == pending:
			_idle())
	_prepare_controls()
	_welcome()
	context_updated.emit(context.duplicate(true))

func _prepare_controls() -> void:
	$Chrome/Title.text = "FUSION AI"
	$Chrome/Subtitle.text = "YOUR PERSONAL RACING COACH"
	editor.add_theme_font_override("font", GameSettings.localized_font(FONT))
	for suggestion: Button in $Coach/Suggestions.get_children():
		suggestion.pressed.connect(submit.bind(suggestion.text))
		suggestion.add_theme_font_size_override("font_size", 18 if GameSettings.saved.language == "ar" else 21)
		for state in [&"normal", &"hover", &"pressed"]:
			var style: StyleBox = suggestion.get_theme_stylebox(state).duplicate()
			style.content_margin_top = 3.0
			style.content_margin_bottom = 3.0
			suggestion.add_theme_stylebox_override(state, style)
	if GameSettings.saved.motion:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.32)

func activate() -> void:
	context = CONTEXT.build()
	context_updated.emit(context.duplicate(true))
	show()
	editor.grab_focus()

func _welcome() -> void:
	_add("assistant", welcome_message)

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
	notice.text = "FUSION AI is thinking…"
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
	var source := str(provider.get("last_source")) if provider and "last_source" in provider else ""
	status.text = "●  AI ONLINE" if source == "llm" else ("●  LOCAL MODE" if not source.is_empty() else "●  AI READY")
	send.disabled = false

func _retry() -> void:
	if not pending and not last_prompt.is_empty():
		retry_requested.emit(last_prompt)
		_request(last_prompt)

func _add(speaker: String, message: String) -> void:
	var bubble: HBoxContainer = welcome
	if not history.is_empty() or speaker != "assistant":
		bubble = (DRIVER_MESSAGE if speaker == "user" else REPLY).instantiate()
		messages.add_child(bubble)
	history.append({"speaker": speaker, "message": message})
	if speaker == "assistant" and bubble != welcome:
		var source := str(provider.get("last_source")) if "last_source" in provider else ""
		bubble.get_node("Card/Content/Speaker").text = "FUSION AI" if source == "llm" else "FUSION AI · OFFLINE"
	bubble.present(message)
	await get_tree().process_frame
	scroll.set_deferred("scroll_vertical", int(scroll.get_v_scroll_bar().max_value))

func _clear_prompt() -> void:
	modal.ask("CLEAR CONVERSATION?", "Remove the current session's messages?", "CLEAR", _clear, scroll.get_parent())

func _clear() -> void:
	provider.cancel()
	if provider.has_method("clear_history"):
		provider.clear_history()
	_idle()
	retry.hide()
	last_prompt = ""
	history.clear()
	for child in messages.get_children():
		if child != welcome:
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
