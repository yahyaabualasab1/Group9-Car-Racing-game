extends Node2D
## Wires the demo world, telemetry provider and independent HUD together.

signal return_requested
signal race_finished(result: Dictionary)

const PROVIDER := preload("res://scripts/race/mock_race_provider.gd")
const MODEL := preload("res://scripts/race/race_hud_state.gd")
const CAR := preload("res://scripts/race/preview_car.gd")
const UI := preload("res://scripts/hud/hud_theme.gd")
const SECONDARY := preload("res://scripts/components/secondary_button.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")

var provider: PROVIDER
var sprites: Dictionary = {}
var dev_panel: HBoxContainer
@onready var world: Node2D = $World
@onready var atmosphere: Node2D = $Atmosphere
@onready var cars: Node2D = $Vehicles
@onready var hud: CanvasLayer = $GameplayHUD

func setup(settings: Dictionary, roster: Array[Dictionary], local_id: String, code := "") -> void:
	provider = PROVIDER.new(settings, roster, local_id, code)

func _ready() -> void:
	if provider == null:
		var driver := UIState.local_loadout()
		driver.merge({"id": UIState.LOCAL_PLAYER_ID, "connected": true})
		setup(UIState.solo_race(), [driver], driver.id)
		return_requested.connect(func(): get_tree().change_scene_to_file("res://scenes/main/main.tscn"))
	world.setup(provider.state.configuration, provider.route)
	var track := TRACKS.by_id(provider.state.configuration.track_id)
	atmosphere.style = track.id
	atmosphere.color = track.accent.lightened(0.35)
	for racer in provider.state.players:
		var car := CAR.new()
		car.setup(racer, racer.id == provider.state.local_id)
		cars.add_child(car)
		sprites[racer.id] = car
	hud.setup(provider.state, provider.route.normalized, true)
	hud.pause_requested.connect(_pause_world)
	hud.return_requested.connect(return_requested.emit)
	provider.telemetry_updated.connect(_present_frame)
	provider.countdown_updated.connect(hud.countdown_updated)
	provider.race_notification_requested.connect(hud.notify)
	provider.race_finished.connect(_finish)
	if "--developer-mode" in OS.get_cmdline_user_args():
		_build_dev_controls()
	provider.begin()

func _process(delta: float) -> void:
	provider.advance(delta)

func _present_frame(state: MODEL) -> void:
	var screen_points := {}
	for id in sprites:
		var car: Node2D = sprites[id]
		car.visible = state.map_positions.has(id)
		car.boost = state.nitro_active and id == state.local_id
		if not car.visible:
			continue
		var next := provider.route.to_world(state.map_positions[id])
		var movement: Vector2 = next - car.position
		if not car.has_meta("positioned") or movement.length() > 100.0:
			var distance := provider.route.curve.get_closest_offset(next)
			var guide := provider.route.curve.sample_baked_with_rotation(distance)
			car.rotation = guide.get_rotation() + PI * 0.5
			car.set_meta("positioned", true)
		elif movement.length() > 0.08:
			car.rotation = lerp_angle(car.rotation, movement.angle() + PI * 0.5, 0.20)
		car.position = next
		screen_points[id] = car.get_global_transform_with_canvas().origin
	hud.apply_state(state)
	hud.apply_player_positions(screen_points)

func _pause_world(open: bool) -> void:
	provider.set_paused(open)
	if not provider.state.is_multiplayer():
		atmosphere.set_process(not open)
		for car in sprites.values():
			car.set_process(not open)

func _finish(result: Dictionary) -> void:
	if dev_panel:
		dev_panel.hide()
	hud.show_finish(result)
	race_finished.emit(result)

func sync_room(room: Dictionary) -> void:
	if provider.state.is_multiplayer() and str(room.get("host_id", "")).is_empty():
		provider.finish("host_disconnected")
		return
	for racer in provider.state.players:
		if racer.id == provider.state.local_id:
			continue
		var connected := false
		for remote: Dictionary in room.get("players", []):
			if remote.id == racer.id and remote.connected:
				connected = true
				break
		if not connected:
			provider.disconnect_opponent(racer.id)

func _build_dev_controls() -> void:
	var toggle := _dev_button("DEV MODE · HUD", func(): dev_panel.visible = not dev_panel.visible)
	hud._pin(hud.surface, toggle, Vector2(0.5, 1.0), Rect2(-122, -85, 244, 46))
	hud.surface.move_child(toggle, hud.scrim.get_index())
	dev_panel = HBoxContainer.new()
	dev_panel.add_theme_constant_override("separation", 8)
	dev_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	hud._pin(hud.surface, dev_panel, Vector2(0.5, 1.0), Rect2(-780, -151, 1560, 48))
	hud.surface.move_child(dev_panel, hud.scrim.get_index())
	dev_panel.add_child(_dev_button("ADVANCE 5S", func(): provider.advance(5.0)))
	dev_panel.add_child(_dev_button("FINAL LAP", func():
		if provider.state.total_laps > 0:
			provider.advance(maxf(0.0, float(provider.state.total_laps - 1) * provider.LAP_SECONDS - provider.state.elapsed + 3.0 - provider.countdown_elapsed))
	))
	dev_panel.add_child(_dev_button("DISCONNECT OPPONENT", func():
		for racer in provider.state.players:
			if racer.id != provider.state.local_id:
				provider.disconnect_opponent(racer.id)
				return
	))
	dev_panel.add_child(_dev_button("FINISH", func(): provider.advance(provider.duration + 4.0)))
	dev_panel.add_child(_dev_button("INCOMPLETE", func(): provider.finish("incomplete")))
	dev_panel.add_child(_dev_button("VICTORY", func(): provider.demo_finish_as(provider.state.local_id)))
	dev_panel.add_child(_dev_button("DEFEAT", func():
		for racer in provider.state.players:
			if racer.id != provider.state.local_id and racer.connected:
				provider.demo_finish_as(racer.id)
				return))
	dev_panel.add_child(_dev_button("EXPIRE CLOCK", func(): provider.advance(provider.duration + 4.0)))
	dev_panel.get_child(1).disabled = provider.state.total_laps == 0
	dev_panel.get_child(2).disabled = not provider.state.is_multiplayer()
	dev_panel.get_child(5).visible = provider.state.is_multiplayer()
	dev_panel.get_child(6).visible = provider.state.is_multiplayer()
	dev_panel.get_child(7).visible = provider.state.remaining >= 0.0
	dev_panel.hide()

func _dev_button(title: String, action: Callable) -> Button:
	var button := SECONDARY.new()
	button.text = title
	button.ready.connect(func(): button.custom_minimum_size = Vector2(0, 44), CONNECT_ONE_SHOT)
	button.pressed.connect(action)
	return button

