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

var service: Object
var room: Dictionary = {}
var cards: Array[Control] = []
var prompt_action: Callable
var connecting := false
var was_ready := false
var pending_request := 0

@onready var entry: Control = $Entry
@onready var grid: Control = $Lobby
@onready var code_input: LineEdit = $Entry/RoomAccess/Code
@onready var entry_notice: Label = $Entry/RoomAccess/Notice
@onready var room_notice: Label = $Lobby/RaceTray/Notice
@onready var room_heading: Label = $Lobby/RoomHeading
@onready var room_status: Label = $Lobby/RoomStatus
@onready var summary: Label = $Lobby/RaceTray/Summary
@onready var start: Button = $Lobby/RaceTray/Start
@onready var ready_button: Button = $Lobby/RaceTray/Ready
@onready var configure_button: Button = $Lobby/RaceTray/Configure
@onready var invite_button: Button = $Lobby/RoomActions/Invite
@onready var demo: HBoxContainer = $Lobby/DevControls
@onready var matchup: HBoxContainer = $Lobby/Matchup
@onready var versus: Label = $Lobby/Matchup/Divider/Versus
@onready var scrim: ColorRect = $DialogOverlay
@onready var popup: RFPopupDialog = $DialogOverlay/Center/Dialog
@onready var backdrop: TextureRect = $Background
@onready var create_button: Button = $Entry/RoomAccess/Create
@onready var join_button: Button = $Entry/RoomAccess/Join
@onready var backdrop_origin_x := backdrop.position.x

func _ready() -> void:
	layout_direction = LAYOUT_DIRECTION_LTR
	if service == null:
		service = MOCK.new() if "--mock-lobby" in OS.get_cmdline_user_args() else RaceNet
	if service == RaceNet:
		RaceNet.launched.connect(start_race_requested.emit)
	create_room_requested.connect(service.create_room)
	join_room_requested.connect(service.join_room)
	ready_state_changed.connect(service.set_ready)
	leave_room_requested.connect(service.leave_room)
	service.lobby_state_updated.connect(_render_room)
	service.connection_error.connect(_error)
	_bind_controls()
	_fade(entry)

func _bind_controls() -> void:
	$Entry/Title.add_theme_font_size_override("font_size", 84 if GameSettings.saved.language == "en" else 76)
	room_heading.add_theme_font_size_override("font_size", 42 if GameSettings.saved.language == "ar" else 52)
	var cars := preload("res://scripts/data/vehicle_catalog.gd")
	$Entry/VehicleName.text = cars.by_id(UIState.selected_vehicle_id).name
	CARD.show_vehicle($Entry/VehicleArtwork, UIState.selected_vehicle_id, UIState.selected_color_id)
	entry.create_requested.connect(_connect_room.bind(false))
	entry.join_requested.connect(_join_by_code)
	grid.copy_requested.connect(_copy)
	grid.invite_requested.connect(_invite)
	grid.leave_requested.connect(_ask_leave)
	grid.configure_requested.connect(_configure)
	grid.ready_requested.connect(_toggle_ready)
	grid.start_requested.connect(_start_race)
	for slot: Control in [$Lobby/Matchup/DriverOne, $Lobby/Matchup/DriverTwo]:
		slot.slot_invite.pressed.connect(_invite)
		cards.append(slot)
	var dev_toggle: Button = $Lobby/DevToggle
	dev_toggle.visible = "--developer-mode" in OS.get_cmdline_user_args() and service.has_method("simulate_join")
	demo.visible = false
	dev_toggle.pressed.connect(func(): demo.visible = not demo.visible)
	$Lobby/DevControls/SimulateJoin.pressed.connect(func(): service.simulate_join())
	$Lobby/DevControls/RemoteReady.pressed.connect(func(): service.simulate_remote_ready())
	$Lobby/DevControls/SimulateLeave.pressed.connect(func(): service.simulate_departure(false))
	$Lobby/DevControls/Disconnect.pressed.connect(func(): service.simulate_departure(true))

func _join_by_code(code: String) -> void:
	_connect_room(true, code)

func _connect_room(joining: bool, room_code := "") -> void:
	if connecting or not room.is_empty():
		return
	var requested_code: String = room_code if not room_code.is_empty() else code_input.text
	connecting = true
	pending_request += 1
	var request := pending_request
	create_button.disabled = true
	join_button.disabled = true
	entry_notice.text = "CONNECTING TO HOST…"
	$Entry/ConnectionProgress.show()
	entry_notice.modulate = Color.WHITE
	await get_tree().create_timer(0.28).timeout
	if request != pending_request or not is_visible_in_tree():
		return
	var loadout := UIState.local_loadout()
	if joining:
		join_room_requested.emit(requested_code, loadout)
	else:
		create_room_requested.emit(loadout)

func _render_room(next_room: Dictionary) -> void:
	$Entry/ConnectionProgress.hide()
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
	$Entry/ConnectionProgress.hide()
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
	room_notice.text = tr("Host IP %s copied.\n%s") % [room.code, tr("Both racers are ready." if not start.disabled else RULES.start_reason(room))]
	room_notice.modulate = Color.WHITE

func _invite() -> void:
	invite_requested.emit(room.code)
	_prompt("SHARE HOST IP", tr("Host IP %s • UDP 7777 • On this computer use 127.0.0.1.") % room.code,
		"COPY IP", _copy)

func _configure() -> void:
	race_configuration_requested.emit(room.settings.duplicate())

func _start_race() -> void:
	if not RULES.start_reason(room).is_empty():
		return
	if service == RaceNet:
		RaceNet.start()
	else:
		start_race_requested.emit(room.duplicate(true))

func _ask_leave() -> void:
	_prompt("LEAVE THIS ROOM?", "Return to Multiplayer and close your local room session.", "LEAVE ROOM",
		func(): leave_room_requested.emit())

func _back() -> void:
	if not room.is_empty():
		_ask_leave()
	else:
		pending_request += 1
		if connecting:
			service.leave_room()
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
		backdrop.position.x = backdrop_origin_x + sin(phase * 0.38) * 8.0
	if grid.visible and versus and GameSettings.live.motion:
		versus.self_modulate.a = 0.89 + sin(phase * 2.0) * 0.10

func _fade(target: Control) -> void:
	if not GameSettings.live.motion:
		return
	target.modulate.a = 0.0
	create_tween().tween_property(target, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC)
