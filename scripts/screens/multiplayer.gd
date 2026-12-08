extends Control

signal back_to_menu
signal create_room_requested(loadout: Dictionary)
signal join_room_requested(code: String, loadout: Dictionary)
signal ready_state_changed(ready: bool)
signal invite_requested(code: String)
signal leave_room_requested
signal race_configuration_requested(settings: Dictionary)
signal start_race_requested(room: Dictionary)
signal room_snapshot_changed(room: Dictionary)

const RULES := preload("res://scripts/lobby/lobby_rules.gd")
const RACE := preload("res://scripts/data/race_configuration.gd")
const MOCK := preload("res://scripts/lobby/mock_lobby_service.gd")
const CARD := preload("res://scripts/components/lobby_player_card.gd")
const DESIGN := preload("res://themes/race_fusion_design.gd")
const BOLD := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const PRIMARY := preload("res://scripts/components/primary_button.gd")
const SECONDARY := preload("res://scripts/components/secondary_button.gd")
const GARAGE_BG := preload("res://assets/backgrounds/neon_garage.png")

var service: RefCounted
var room: Dictionary = {}
var entry: Control
var grid: Control
var code_input: LineEdit
var entry_notice: Label
var room_notice: Label
var room_heading: Label
var room_status: Label
var summary: Label
var start: Button
var ready_button: Button
var configure_button: Button
var invite_button: Button
var demo: HBoxContainer
var matchup: HBoxContainer
var cards: Array[Control] = []
var versus: Label
var scrim: ColorRect
var popup: RFPopupDialog
var backdrop: TextureRect
var prompt_action: Callable
var connecting := false
var was_ready := false
var pending_request := 0
var create_button: Button
var join_button: Button

func _ready() -> void:
	layout_direction = LAYOUT_DIRECTION_LTR
	if service == null:
		service = MOCK.new()
	create_room_requested.connect(service.create_room)
	join_room_requested.connect(service.join_room)
	ready_state_changed.connect(service.set_ready)
	leave_room_requested.connect(service.leave_room)
	service.lobby_state_updated.connect(_render_room)
	service.connection_error.connect(_error)
	_build_chrome()
	_build_entry()
	_build_grid()
	_build_popup()
	grid.hide()
	_fade(entry)

func _build_chrome() -> void:
	backdrop = TextureRect.new()
	backdrop.texture = GARAGE_BG
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	place(self, backdrop, Rect2(-18, -12, 1956, 1104))
	var tint := ColorRect.new()
	tint.color = Color("#070914b4")
	tint.mouse_filter = MOUSE_FILTER_IGNORE
	place(self, tint, Rect2(0, 0, 1920, 1080))
	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 14)
	place(self, brand, Rect2(78, 35, 420, 70))
	brand.add_child(label("RACE", 43))
	brand.add_child(label("FUSION", 43, DESIGN.PRIMARY))
	brand.add_child(label("///", 32, DESIGN.CYAN))
	place(self, PlayerProfileCard.new(), Rect2(1460, 31, 382, 96))
	place(self, button("‹  BACK", _back), Rect2(78, 117, 184, 46))

func _build_entry() -> void:
	entry = Control.new()
	place(self, entry, Rect2(0, 0, 1920, 1080))
	entry.mouse_filter = MOUSE_FILTER_IGNORE
	place(entry, label("MULTIPLAYER", 84 if GameSettings.saved.language == "en" else 76), Rect2(73, 235, 820, 111))
	place(entry, label("1V1 STREET RACING", 32, DESIGN.PRIMARY), Rect2(81, 366, 600, 45))
	var control_stack := VBoxContainer.new()
	control_stack.add_theme_constant_override("separation", 14)
	place(entry, control_stack, Rect2(80, 432, 490, 460))
	create_button = button("CREATE ROOM", func(): _connect_room(false), true)
	control_stack.add_child(create_button)
	control_stack.add_child(label("JOIN WITH A ROOM CODE", 23))
	code_input = RFInputField.new()
	code_input.placeholder_text = "Enter six letters or digits"
	code_input.max_length = 24
	code_input.text_submitted.connect(func(_code: String): _connect_room(true))
	control_stack.add_child(code_input)
	join_button = button("JOIN ROOM", func(): _connect_room(true))
	control_stack.add_child(join_button)
	entry_notice = label("", 22, DESIGN.CYAN)
	entry_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	control_stack.add_child(entry_notice)
	control_stack.add_child(label("DEMO ACCESS   NEON01 · OPEN     FULL02 · FULL", 17, Color("#aebbd2")))
	var preview := TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = MOUSE_FILTER_IGNORE
	CARD.show_vehicle(preview, UIState.selected_vehicle_id, UIState.selected_color_id)
	place(entry, preview, Rect2(655, 295, 1170, 560))
	var car: Dictionary = preload("res://scripts/data/vehicle_catalog.gd").by_id(UIState.selected_vehicle_id)
	place(entry, label("YOUR GARAGE LOADOUT", 20, DESIGN.CYAN), Rect2(1075, 219, 700, 32))
	place(entry, label(car.name, 44), Rect2(1075, 247, 700, 55))
	place(entry, label("LOCAL MULTIPLAYER PREVIEW", 18, Color("#aebbd2")), Rect2(80, 997, 680, 28))

func _build_grid() -> void:
	grid = Control.new()
	grid.mouse_filter = MOUSE_FILTER_IGNORE
	place(self, grid, Rect2(0, 0, 1920, 1080))
	room_heading = label("", 42 if GameSettings.saved.language == "ar" else 52)
	place(grid, room_heading, Rect2(79, 175, 850, 60))
	room_status = label("", 23, DESIGN.CYAN)
	place(grid, room_status, Rect2(82, 233, 750, 38))
	var room_actions := HBoxContainer.new()
	room_actions.add_theme_constant_override("separation", 12)
	room_actions.alignment = BoxContainer.ALIGNMENT_END
	place(grid, room_actions, Rect2(1114, 188, 727, 54))
	room_actions.add_child(button("COPY ROOM CODE", _copy))
	invite_button = button("INVITE FRIEND", _invite)
	room_actions.add_child(invite_button)
	room_actions.add_child(button("LEAVE ROOM", _ask_leave))
	matchup = HBoxContainer.new()
	matchup.add_theme_constant_override("separation", 26)
	place(grid, matchup, Rect2(80, 286, 1760, 438))
	for index in range(RULES.MAX_PLAYERS):
		if index == 1 and RULES.MAX_PLAYERS == 2:
			var divider := CenterContainer.new()
			divider.custom_minimum_size.x = 240
			matchup.add_child(divider)
			versus = label("VS", 134, DESIGN.PRIMARY)
			divider.add_child(versus)
		var card := CARD.new()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		matchup.add_child(card)
		card.slot_invite.pressed.connect(_invite)
		cards.append(card)
	var tray := Panel.new()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#101522f2")
	panel_style.border_color = Color("#298198")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	tray.add_theme_stylebox_override("panel", panel_style)
	place(grid, tray, Rect2(80, 813, 1760, 157))
	place(tray, label("RACE SETTINGS", 23, DESIGN.CYAN), Rect2(23, 13, 740, 35))
	summary = label("", 23)
	place(tray, summary, Rect2(23, 53, 940, 40))
	configure_button = button("CONFIGURE RACE", _configure)
	place(tray, configure_button, Rect2(23, 91, 258, 48))
	ready_button = button("READY UP", _toggle_ready)
	place(tray, ready_button, Rect2(1205, 30, 241, 60))
	start = button("START RACE", _start_race, true)
	place(tray, start, Rect2(1460, 30, 277, 60))
	room_notice = label("", 21, DESIGN.TEXT)
	room_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	place(tray, room_notice, Rect2(754, 91, 981, 59))
	var demo_toggle := button("DEV MODE · SIMULATION", func(): demo.visible = not demo.visible)
	place(grid, demo_toggle, Rect2(80, 994, 247, 48))
	demo = HBoxContainer.new()
	demo.add_theme_constant_override("separation", 10)
	place(grid, demo, Rect2(345, 994, 1495, 48))
	demo.add_child(button("SIMULATE JOIN", func(): service.simulate_join()))
	demo.add_child(button("REMOTE READY", func(): service.simulate_remote_ready()))
	demo.add_child(button("SIMULATE LEAVE", func(): service.simulate_departure(false)))
	demo.add_child(button("DISCONNECT REMOTE", func(): service.simulate_departure(true)))
	demo.hide()
	demo_toggle.visible = "--developer-mode" in OS.get_cmdline_user_args() and service.has_method("simulate_join")

func _build_popup() -> void:
	scrim = ColorRect.new()
	scrim.color = Color("#050711d9")
	place(self, scrim, Rect2(0, 0, 1920, 1080))
	var center := CenterContainer.new()
	scrim.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	popup = RFPopupDialog.new()
	popup.custom_minimum_size = Vector2(840, 268)
	center.add_child(popup)
	popup.confirmed.connect(_confirm_popup)
	popup.cancelled.connect(_close_popup)
	scrim.hide()

func _connect_room(joining: bool) -> void:
	if connecting or not room.is_empty():
		return
	connecting = true
	pending_request += 1
	var request := pending_request
	create_button.disabled = true
	join_button.disabled = true
	entry_notice.text = "CONNECTING TO DEMO ROOM…"
	entry_notice.modulate = Color.WHITE
	await get_tree().create_timer(0.28).timeout
	if request != pending_request or not is_visible_in_tree():
		return
	var loadout := UIState.local_loadout()
	if joining:
		join_room_requested.emit(code_input.text, loadout)
	else:
		create_room_requested.emit(loadout)

func _render_room(next_room: Dictionary) -> void:
	connecting = false
	create_button.disabled = false
	join_button.disabled = false
	var opening := room.is_empty()
	var last_count := RULES.connected_count(room.get("players", []))
	room = next_room
	entry.visible = room.is_empty()
	grid.visible = not entry.visible
	if room.is_empty():
		entry_notice.text = "You left the room."
		entry_notice.modulate = Color.WHITE
		demo.hide()
		was_ready = false
		_fade(entry)
		room_snapshot_changed.emit(room)
		return
	if opening:
		_fade(grid)
	var count := RULES.connected_count(room.players)
	if count > last_count:
		GameAudio.cue("join")
	room_heading.text = "%s   /   %s" % [tr(room.name), "\u2066%s\u2069" % room.code if GameSettings.saved.language == "ar" else room.code]
	var status := "ROOM FULL" if count == room.capacity else "WAITING FOR OPPONENT"
	if room.host_id.is_empty():
		status = "HOST DISCONNECTED"
	room_status.text = tr("%d/%d RACERS    ·    %s") % [count, room.capacity, tr(status)]
	for index in range(cards.size()):
		var player: Dictionary = room.players[index] if index < room.players.size() else {}
		cards[index].render(player, room.local_id, room.host_id)
	var hosting: bool = room.host_id == room.local_id
	var reason := RULES.start_reason(room)
	var local_ready := _local_ready()
	start.disabled = not reason.is_empty()
	ready_button.disabled = room.host_id.is_empty()
	ready_button.text = "CANCEL READY" if local_ready else "READY UP"
	configure_button.text = "CONFIGURE RACE" if hosting else "VIEW RACE SETTINGS"
	invite_button.disabled = room.host_id.is_empty()
	var settings: Dictionary = room.settings
	summary.text = (RACE.summary(settings) if RACE.is_valid(settings, RACE.MULTIPLAYER) else tr("RACE SETTINGS UNAVAILABLE")) + (
		tr("   /   1V1 · %d MAX") % room.capacity)
	var all_ready: bool = count == room.capacity and room.players.all(
		func(player: Dictionary): return player.connected and player.ready)
	room_notice.text = tr("Both racers are ready." if reason.is_empty() else reason)
	if not room.notice.is_empty() and room.notice != room_notice.text:
		room_notice.text = tr(room.notice) + "\n" + room_notice.text if not room.host_id.is_empty() else tr(room.notice)
	room_notice.modulate = Color.WHITE
	if all_ready and not was_ready and versus:
		var flash := create_tween()
		versus.modulate = DESIGN.CYAN
		flash.tween_property(versus, "modulate", Color.WHITE, 0.7)
	was_ready = all_ready
	room_snapshot_changed.emit(room.duplicate(true))

func _local_ready() -> bool:
	for player in room.players:
		if player.id == room.local_id:
			return player.ready
	return false

func _toggle_ready() -> void:
	GameAudio.cue("ready")
	ready_state_changed.emit(not _local_ready())

func _error(message: String) -> void:
	GameAudio.cue("error")
	connecting = false
	create_button.disabled = false
	join_button.disabled = false
	var notice := entry_notice if room.is_empty() else room_notice
	notice.text = message
	notice.modulate = Color("#ff8296")

func _copy() -> void:
	GameAudio.cue("copy")
	DisplayServer.clipboard_set(room.code)
	room_notice.text = tr("Room code %s copied.\n%s") % [room.code, tr("Both racers are ready." if not start.disabled else RULES.start_reason(room))]
	room_notice.modulate = Color.WHITE

func _invite() -> void:
	invite_requested.emit(room.code)
	_prompt("SHARE ROOM CODE", tr("Share %s with a friend. This room is a local demonstration.") % room.code,
		"COPY CODE", _copy)

func _configure() -> void:
	race_configuration_requested.emit(room.settings.duplicate())

func _start_race() -> void:
	if not RULES.start_reason(room).is_empty():
		return
	start_race_requested.emit(room.duplicate(true))

func _ask_leave() -> void:
	_prompt("LEAVE THIS ROOM?", "Return to Multiplayer and close your local room session.", "LEAVE ROOM",
		func(): leave_room_requested.emit())

func _back() -> void:
	if not room.is_empty():
		_ask_leave()
	else:
		pending_request += 1
		back_to_menu.emit()

func _prompt(title: String, body: String, action_label: String, action: Callable) -> void:
	if scrim.visible:
		return
	prompt_action = action
	scrim.show()
	popup.present(title, body, action_label, "BACK")

func _confirm_popup() -> void:
	var action := prompt_action
	_close_popup()
	action.call()

func _close_popup() -> void:
	prompt_action = Callable()
	get_tree().create_timer(0.17).timeout.connect(scrim.hide, CONNECT_ONE_SHOT)

func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel") and not scrim.visible:
		_back()
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var phase := Time.get_ticks_msec() * 0.001
	if GameSettings.live.animate:
		backdrop.position.x = -18.0 + sin(phase * 0.38) * 8.0
	if grid.visible and versus and GameSettings.live.motion:
		versus.self_modulate.a = 0.89 + sin(phase * 2.0) * 0.10

func _fade(target: Control) -> void:
	if not GameSettings.live.motion:
		return
	target.modulate.a = 0.0
	create_tween().tween_property(target, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC)

func button(title: String, action: Callable, primary := false) -> Button:
	var result: Button = PRIMARY.new() if primary else SECONDARY.new()
	result.text = title
	result.pressed.connect(action)
	result.ready.connect(func(): result.custom_minimum_size = Vector2(0, 46), CONNECT_ONE_SHOT)
	return result

func label(title: String, points: int, color := DESIGN.TEXT) -> Label:
	var result := Label.new()
	result.text = title
	result.add_theme_font_override("font", BOLD)
	result.add_theme_font_size_override("font_size", points)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = MOUSE_FILTER_IGNORE
	return result

func place(parent: Control, child: Control, rect: Rect2) -> void:
	parent.add_child(child)
	child.position = rect.position
	child.size = rect.size

