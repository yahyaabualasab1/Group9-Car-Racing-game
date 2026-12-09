@tool
extends Node2D
## Wires the demo world, telemetry provider and independent HUD together.

signal return_requested
signal race_finished(result: Dictionary)

const PROVIDER := preload("res://scripts/race/mock_race_provider.gd")
const MODEL := preload("res://scripts/race/race_hud_state.gd")
const CAR_SCENES := {
	"vortex_gt": preload("res://scenes/race/vehicles/vortex_gt.tscn"),
	"phantom_rx": preload("res://scenes/race/vehicles/phantom_rx.tscn"),
	"inferno_rs": preload("res://scenes/race/vehicles/inferno_rs.tscn"),
}
const LEVELS := preload("res://scripts/data/difficulty_presets.gd")
const ROUTE := preload("res://scripts/race/preview_route.gd")

@export_enum("Easy", "Medium", "Hard") var editor_difficulty := 0:
	set(value):
		editor_difficulty = value
		if Engine.is_editor_hint() and is_node_ready():
			_show_editor_difficulty()

@export var editor_show_track_vehicles := true:
	set(value):
		editor_show_track_vehicles = value
		if Engine.is_editor_hint() and is_node_ready():
			_show_editor_difficulty()

const TRACKS := preload("res://scripts/data/track_catalog.gd")

var provider: PROVIDER
var sprites: Dictionary = {}
var dev_panel: HBoxContainer
@onready var world: Node2D = $World/NeonDistrict
@onready var atmosphere: Node2D = $Atmosphere
@onready var hud: CanvasLayer = $GameplayHUD

func setup(settings: Dictionary, roster: Array[Dictionary], local_id: String, code := "") -> void:
	provider = PROVIDER.new(settings, roster, local_id, code)

func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		_show_editor_difficulty()
		return
	if provider == null:
		var driver := UIState.local_loadout()
		driver.merge({"id": UIState.LOCAL_PLAYER_ID, "connected": true})
		setup(UIState.solo_race(), [driver], driver.id)
		return_requested.connect(func(): get_tree().change_scene_to_file("res://scenes/main/main.tscn"))
	var track := TRACKS.by_id(provider.state.configuration.track_id)
	for candidate: Node2D in $World.get_children():
		candidate.visible = candidate.track_id == track.id
		if candidate.visible:
			world = candidate
	world.setup(provider.state.configuration, provider.route)
	atmosphere.style = track.id
	atmosphere.color = track.accent.lightened(0.35)
	var player: Node2D = $Vehicles/PlayerCar
	var opponent: Node2D = $Vehicles/OpponentCar
	player.hide()
	opponent.hide()
	for racer in provider.state.players:
		var local := str(racer.id) == provider.state.local_id
		var car: Node2D = player if local else opponent
		_apply_demo_model(car, racer.vehicle_id)
		car.setup(racer, local)
		sprites[racer.id] = car
	hud.setup(provider.state, provider.route.normalized, true)
	hud.pause_requested.connect(_pause_world)
	hud.return_requested.connect(return_requested.emit)
	provider.telemetry_updated.connect(_present_frame)
	provider.countdown_updated.connect(hud.countdown_updated)
	provider.race_notification_requested.connect(hud.notify)
	provider.race_finished.connect(_finish)
	if "--developer-mode" in OS.get_cmdline_user_args():
		_bind_dev_controls()
	provider.begin()

func _show_editor_difficulty() -> void:
	var level: Dictionary = LEVELS.LEVELS[editor_difficulty]
	for track: Node2D in $World.get_children():
		track.visible = track.track_id == level.track_id
		track.get_node("PreviewVehicles").visible = track.visible and editor_show_track_vehicles
	$Vehicles.visible = not editor_show_track_vehicles
	var surface := $GameplayHUD/Surface
	surface.get_node("RacePosition/Caption").text = "RACE UI PREVIEW"
	surface.get_node("RacePosition/Value").text = level.title
	surface.get_node("LapCounter/Value").text = "1 / %d" % level.laps
	surface.get_node("RaceTimer/Caption").text = "ELAPSED TIME"
	surface.get_node("RaceTimer/Value").text = "00:00.00"
	surface.get_node("TimePolicy").text = level.limit_label
	surface.get_node("TimePolicy").show()
	surface.get_node("TrackMap/TrackName").text = TRACKS.by_id(level.track_id).name
	var course := ROUTE.new({"track_id": level.track_id, "mode_id": "circuit"})
	surface.get_node("TrackMap/Minimap").set_layout(course.normalized)
	surface.get_node("PauseOverlay/PausePanel/Summary").text = "%s\n%s\n%s" % [level.title, level.lap_label, level.limit_label]

func _apply_demo_model(slot: Node2D, vehicle_id: String) -> void:
	if slot.vehicle_id == vehicle_id:
		return
	var model: PackedScene = CAR_SCENES.get(vehicle_id, CAR_SCENES["vortex_gt"])
	var template := model.instantiate()
	slot.apply_model_art(template)
	template.free()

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

func _bind_dev_controls() -> void:
	var controls: Control = hud.surface.get_node("DevControls")
	controls.show()
	dev_panel = controls.get_node("Commands")
	controls.get_node("Toggle").pressed.connect(func(): dev_panel.visible = not dev_panel.visible)
	dev_panel.get_node("Advance").pressed.connect(func(): provider.advance(5.0))
	dev_panel.get_node("FinalLap").pressed.connect(_skip_to_final_lap)
	dev_panel.get_node("Disconnect").pressed.connect(_disconnect_demo_opponent)
	dev_panel.get_node("Finish").pressed.connect(_finish_demo_race)
	dev_panel.get_node("Incomplete").pressed.connect(func(): provider.finish("incomplete"))
	dev_panel.get_node("Victory").pressed.connect(func(): provider.demo_finish_as(provider.state.local_id))
	dev_panel.get_node("Defeat").pressed.connect(_finish_demo_for_opponent)
	dev_panel.get_node("ExpireClock").pressed.connect(_finish_demo_race)
	var online := provider.state.is_multiplayer()
	dev_panel.get_node("FinalLap").disabled = provider.state.total_laps == 0
	dev_panel.get_node("Disconnect").disabled = not online
	dev_panel.get_node("Victory").visible = online
	dev_panel.get_node("Defeat").visible = online
	dev_panel.get_node("ExpireClock").visible = provider.state.remaining >= 0.0

func _skip_to_final_lap() -> void:
	if provider.state.total_laps > 0:
		provider.advance(maxf(0.0, float(provider.state.total_laps - 1) * provider.LAP_SECONDS -
			provider.state.elapsed + 3.0 - provider.countdown_elapsed))

func _disconnect_demo_opponent() -> void:
	for racer in provider.state.players:
		if racer.id != provider.state.local_id:
			provider.disconnect_opponent(racer.id)
			return

func _finish_demo_race() -> void:
	provider.advance(provider.duration + 4.0)

func _finish_demo_for_opponent() -> void:
	for racer in provider.state.players:
		if racer.id != provider.state.local_id and racer.connected:
			provider.demo_finish_as(racer.id)
			return
