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
const GRID := preload("res://scripts/race/grid.gd")
const AI_BRIDGE := preload("res://scripts/ai/ai_race_bridge.gd")

var obstacle_grid := GRID.new()

@export_enum("Easy", "Medium", "Hard", "Extreme") var editor_difficulty := 0:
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
var checkpoints_passed: Dictionary = {}
var completed_laps: Dictionary = {}
var lap_start_times: Dictionary = {}
var best_lap_times: Dictionary = {}
var race_ended := false
var best_lap_numbers: Dictionary = {}
@onready var world: Node2D = $World/NeonDistrict
@onready var atmosphere: Node2D = $Atmosphere
@onready var hud: CanvasLayer = $GameplayHUD


var networked := false
var guest_peak := 0.0

func setup(settings: Dictionary, roster: Array[Dictionary], local_id: String, code := "") -> void:
	var race_roster: Array[Dictionary] = roster.duplicate(true)

	if race_roster.size() == 1 and code.is_empty():
		race_roster.append({
			"id": "computer_ai",
			"username": "PLAYER2",
			"vehicle_id": "phantom_rx",
			"paint_id": "white" if settings.track_id == "neon_chaos" else race_roster[0].get("paint_id"),
			"avatar_id": "helmet",
			"connected": true
		})
	provider = PROVIDER.new(settings, race_roster, local_id, code)
	networked = RaceNet.running and provider.state.is_multiplayer()
	if networked:
		provider.state.session_id = str(RaceNet.session)
		if not RaceNet.multiplayer.is_server():
			RaceNet.results.connect(_receive_result)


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
		else:
			candidate.process_mode = Node.PROCESS_MODE_DISABLED

			for body in candidate.find_children("*", "CollisionObject2D", true, false):
				body.collision_layer = 0
				body.collision_mask = 0

			for shape in candidate.find_children("*", "CollisionShape2D", true, false):
				shape.set_deferred("disabled", true)

			for polygon in candidate.find_children("*", "CollisionPolygon2D", true, false):
				polygon.set_deferred("disabled", true)

			for tilemap in candidate.find_children("*", "TileMapLayer", true, false):
				tilemap.enabled = false

	world.setup(provider.state.configuration, provider.route)

	if track.id == "midnight_ridge":
		var rock_map: TileMapLayer = world.get_node("GameplayLayout/Default/RockTileMap")
		obstacle_grid.setup_hard_obstacles()
		obstacle_grid.render(rock_map)

	atmosphere.style = track.id
	atmosphere.color = track.accent.lightened(0.35)

	$Vehicles.show()
	world.get_node("PreviewVehicles").hide()

	var player: CharacterBody2D = $Vehicles/PlayerCar
	var opponent: CharacterBody2D = $Vehicles/OpponentCar
	opponent.set_collision_mask_value(1, true)

	player.hide()
	opponent.hide()

	for racer in provider.state.players:
		var local := str(racer.id) == provider.state.local_id
		var car: Node2D = player if local else opponent
		_apply_demo_model(car, racer.vehicle_id)
		if networked and not local:
			car.remote_input = true
			car.collision_mask = player.collision_mask
		car.setup(racer, local)
		if (local or networked) and track.id == "neon_chaos":
			car.neon_chaos_controls = true
			car.MAX_SPEED = 510 + (car.MAX_SPEED - 350) * 0.6
			car.NITRO_MAX_SPEED *= 1.26
			car.ACCELERATION *= 2.1
			car.NITRO_ACCELERATION *= 1.6
			# Keep the extra steering needed at race speed below a quarter turn
			# for a 0.3 s key press, preserving each vehicle's handling difference.
			car.TURN_SPEED += 1.5
			if local:
				provider.state.max_speed = car.NITRO_MAX_SPEED
		_resize_race_car(car)
		sprites[racer.id] = car

	hud.setup(provider.state, provider.route.normalized, not networked)
	hud.pause_requested.connect(_pause_world)
	hud.return_requested.connect(return_requested.emit)

	provider.telemetry_updated.connect(_present_frame)
	provider.countdown_updated.connect(hud.countdown_updated)
	provider.race_notification_requested.connect(hud.notify)
	provider.race_finished.connect(_finish)

	if not networked and "--developer-mode" in OS.get_cmdline_user_args():
		_bind_dev_controls()

	for gate in world.get_node("Gates").get_children():
		for area in gate.find_children("*", "Area2D", true, false):
			area.collision_mask |= player.collision_layer | opponent.collision_layer
		if gate is Area2D:
			gate.collision_mask |= player.collision_layer | opponent.collision_layer
		gate.vehicle_crossed.connect(_on_vehicle_crossed)

	# Role 4: live AI commentary and the post-race AI debrief.
	add_child(AI_BRIDGE.new(self))

	provider.begin()


# Keep the physics body unscaled; resize its visual children and collision geometry.
func _resize_race_car(car: Node2D) -> void:
	var factor := 0.57 if world.track_id == "neon_chaos" else 0.8
	car.scale = Vector2.ONE
	for child in car.get_children():
		if child is CollisionShape2D:
			var collider := child as CollisionShape2D
			collider.position *= factor
			if collider.shape != null:
				collider.shape = collider.shape.duplicate() as Shape2D
				if collider.shape is RectangleShape2D:
					(collider.shape as RectangleShape2D).size *= factor
				elif collider.shape is CapsuleShape2D:
					var capsule := collider.shape as CapsuleShape2D
					capsule.radius *= factor
					capsule.height *= factor
				elif collider.shape is CircleShape2D:
					(collider.shape as CircleShape2D).radius *= factor
		elif child is CollisionPolygon2D:
			var polygon := child as CollisionPolygon2D
			var points := polygon.polygon
			for i in range(points.size()):
				points[i] *= factor
			polygon.polygon = points
			polygon.position *= factor
		elif child is Node2D:
			child.scale *= factor
			child.position *= factor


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
	if provider == null:
		return

	if networked:
		if not RaceNet.running:
			return
		if not multiplayer.is_server():
			_client_frame()
			return
		if not RaceNet.loaded:
			return

	if sprites.has(provider.state.local_id):
		var player_car = sprites[provider.state.local_id]

		provider.actual_speed = player_car.get_real_velocity().length()
		provider.actual_nitro = player_car.nitro_amount
		provider.actual_nitro_active = player_car.nitro_active

	provider.advance(delta)

	if provider.state.status == MODEL.Status.RUNNING:
		if world.track_id == "neon_chaos" and not race_ended:
			# Lobby opponents have generated IDs. Both cars share one stage clock.
			var leader := provider.state.lap
			for laps in completed_laps.values():
				leader = maxi(leader, int(laps) + 1)
			world.advance(mini(5,leader), provider.state.elapsed, hud)
			for id in sprites:
				var driver = sprites[id]
				driver.road_grip = world.grip(driver.position)
				if driver.visible and world.blasted(driver.position):
					if networked:
						race_ended = true
						for other in sprites:
							if other != id:
								provider.finish("finished", true, other)
						return
					if id == provider.state.local_id:
						race_ended = true
						provider.finish("blast_hit")
						return
					driver.set_meta("eliminated", true)
					driver.hide()
					driver.collision_layer = 0
					driver.collision_mask = 0
		_update_real_position()
	if networked and RaceNet.running:
		_send_frame()


func _present_frame(state: MODEL) -> void:
	var screen_points := {}
	var curve = provider.route.curve
	var track_length: float = curve.get_baked_length()
	var is_hard: bool = state.configuration.track_id == "midnight_ridge"

	for id in sprites:
		var car: CharacterBody2D = sprites[id]

		car.visible = state.map_positions.has(id) and not car.has_meta("eliminated")
		car.boost = state.nitro_active and id == state.local_id

		if not car.visible:
			continue

		if networked and car.has_meta("positioned"):
			car.driving_enabled = multiplayer.is_server() and state.status == MODEL.Status.RUNNING
			car.boost = car.nitro_active
			screen_points[id] = car.get_global_transform_with_canvas().origin
			continue

		if id == state.local_id and car.has_meta("positioned"):
			car.driving_enabled = state.status == MODEL.Status.RUNNING
			screen_points[id] = car.get_global_transform_with_canvas().origin
			continue

		var next := provider.route.to_world(state.map_positions[id])

		if not car.has_meta("positioned"):
			var distance: float = curve.get_closest_offset(next)

			if track_length > 0.0 and state.map_positions.has(state.local_id):
				# Both racers share the same longitudinal starting position.
				var local_start: Vector2 = provider.route.to_world(state.map_positions[state.local_id])
				distance = curve.get_closest_offset(local_start)
				var spawn_guide: Transform2D = curve.sample_baked_with_rotation(distance)
				var spawn_lane: float = 25.0 if id == state.local_id else -19.0
				if networked:
					var inside: bool = (id == "1") == (RaceNet.session % 2 == 0)
					spawn_lane = 25.0 if inside else -19.0
				next = spawn_guide.origin + spawn_guide.y * spawn_lane

			var guide: Transform2D = curve.sample_baked_with_rotation(distance)

			car.rotation = guide.get_rotation() + PI * 0.5

			if is_hard:
				car.rotation += PI

			car.position = next
			car.set_meta("positioned", true)
			car.set_meta("ai_distance", distance)

		elif state.status == MODEL.Status.RUNNING and not race_ended:

			if (id == "computer_ai" or (state.is_multiplayer() and id != state.local_id)) and track_length > 0.0:
				var lap_seconds: float = 25.0

				match state.configuration.track_id:
					"port_after_dark":
						lap_seconds = 18.0
					"midnight_ridge":
						lap_seconds = 19.0

				if id == "computer_ai" and not state.is_multiplayer():
					if state.configuration.track_id == "neon_district":
						lap_seconds = 18.0

				if provider.fixed_ai_seconds > 0:
					lap_seconds = provider.fixed_ai_seconds
				var ai_speed: float = track_length / lap_seconds
				if provider.fixed_ai_seconds > 0:
					# Accelerate off the grid alongside the player.
					ai_speed *= minf(1.0, state.elapsed / 2.0)
				var distance: float = car.get_meta("ai_distance", 0.0)
				if world.track_id == "neon_chaos":
					var exit := curve.sample_baked_with_rotation(fposmod(distance + 65,track_length))
					var bend := absf(exit.x.angle_to(curve.sample_baked_with_rotation(distance).x))
					ai_speed *= (1.13 - minf(0.19, bend * 0.24)) * lerpf(0.85,1,car.road_grip)
				var step: float = ai_speed * get_process_delta_time()

				if is_hard:
					step = -step

				# The mock remote driver uses the same collision-safe steering as the solo AI.
				_move_computer(car, curve, distance, step, track_length, is_hard)

			else:
				var movement: Vector2 = next - car.position

				if movement.length() > 0.08:
					var motion := movement.limit_length(8.0)

					car.rotation = lerp_angle(
						car.rotation,
						motion.angle() + PI * 0.5,
						0.20
					)

					car.move_and_collide(motion)

		screen_points[id] = car.get_global_transform_with_canvas().origin

	hud.apply_state(state)
	hud.apply_player_positions(screen_points)

# Route-relative steering with persistent passing and collision-checked recovery.
func _move_computer(car: CharacterBody2D, curve: Curve2D, distance: float, signed_step: float, track_length: float, is_hard: bool) -> void:
	var step_size: float = absf(signed_step)
	if step_size < 0.001:
		return
	var direction: float = -1.0 if is_hard else 1.0
	var base: Transform2D = curve.sample_baked_with_rotation(distance)
	var current_lane: float = (car.position - base.origin).dot(base.y)
	var lane: float = car.get_meta("ai_lane", -19.0)
	var remaining: float = car.get_meta("overtake_remaining", 0.0)
	var blocked_time: float = car.get_meta("ai_blocked_time", 0.0)
	var recovery: float = car.get_meta("ai_recovery", 0.0)
	var next_distance: float = _ai_route_offset(distance + signed_step, track_length)
	var guide: Transform2D = curve.sample_baked_with_rotation(next_distance)
	var preferred: float = lane if remaining > 0.0 else -19.0
	if provider.fixed_ai_seconds > 0 and remaining <= 0.0:
		preferred = -19.0 if provider.state.elapsed < 1.8 else -6.0
	if world.track_id == "neon_chaos" and provider.state.elapsed > 0.95:
		preferred = world.passing_lane(distance)
		var rival: Vector2 = sprites[provider.state.local_id].position - base.origin
		if is_zero_approx(preferred) and rival.dot(base.x) > 0 and rival.dot(base.x) < 138 and rival.length() < 145:
			preferred = -32.0 if rival.dot(base.y) > 0 else 32.0
	var candidates: Array[float] = [preferred, current_lane, 0.0, 19.0, -19.0, 35.0, -35.0, 45.0, -45.0]

	# Test candidate forward motions before committing to a lane.
	if recovery <= 0.0:
		for candidate in candidates:
			var next_lane: float = move_toward(current_lane, candidate, step_size * 0.85 * car.road_grip)
			var target: Vector2 = guide.origin + guide.y * next_lane
			var motion: Vector2 = target - car.position
			if motion.length() > step_size * 2.5 + 2.0:
				continue
			var angle: float = guide.get_rotation() + PI * 0.5 + (PI if is_hard else 0.0)
			if not _ai_try_motion(car, motion, angle):
				continue
			car.set_meta("ai_distance", next_distance)
			_record_ai_travel(car, absf(next_distance - distance) if not provider.route.closed else step_size, track_length)
			car.set_meta("ai_lane", candidate)
			car.set_meta("overtake_remaining", 120.0 if absf(candidate - preferred) > 3.0 else maxf(0.0, remaining - step_size))
			car.set_meta("ai_blocked_time", 0.0)
			return

		# Commit to a side even when forward motion is temporarily blocked.
		var sides: Array[float] = [preferred, 35.0, -35.0, 45.0, -45.0, 0.0, -19.0]
		for candidate in sides:
			var shift: float = move_toward(current_lane, candidate, step_size) - current_lane
			if absf(shift) < 0.05:
				continue
			if _ai_try_motion(car, base.y * shift, car.rotation):
				car.set_meta("ai_lane", candidate)
				car.set_meta("overtake_remaining", 120.0)
				break
		blocked_time += get_process_delta_time()
		car.set_meta("ai_blocked_time", blocked_time)
		if blocked_time < 0.65:
			return
		recovery = 65.0
		car.set_meta("ai_recovery", recovery)

	# Reverse a short distance to make room for a new passing attempt.
	var reverse_step: float = minf(step_size * 0.7, recovery)
	var back_distance: float = _ai_route_offset(distance - direction * reverse_step, track_length)
	var back: Transform2D = curve.sample_baked_with_rotation(back_distance)
	var reverse_lanes: Array[float] = [current_lane, 0.0, -19.0, 19.0]
	for candidate in reverse_lanes:
		var back_lane: float = move_toward(current_lane, candidate, reverse_step)
		var motion: Vector2 = back.origin + back.y * back_lane - car.position
		if motion.length() > step_size * 2.5 + 2.0:
			continue
		if _ai_try_motion(car, motion, car.rotation):
			car.set_meta("ai_distance", back_distance)
			car.set_meta("ai_travel", float(car.get_meta("ai_travel", 0.0)) - (reverse_step if provider.route.closed else absf(back_distance - distance)))
			car.set_meta("ai_recovery", maxf(0.0, recovery - reverse_step))
			car.set_meta("ai_blocked_time", 0.0)
			car.set_meta("ai_lane", -35.0 if lane > 0.0 else 35.0)
			car.set_meta("overtake_remaining", 120.0)
			return
	# No safe reverse path: stop and retry rather than push another vehicle.
	car.set_meta("ai_recovery", 0.0)
	car.set_meta("ai_blocked_time", 0.0)


# Count only actual successful forward route movement, subtracting recovery travel.
# The simulated driver cannot skip a lap by missing a narrow gate trigger.
func _record_ai_travel(car: CharacterBody2D, moved: float, track_length: float) -> void:
	if race_ended or provider.state.status != MODEL.Status.RUNNING:
		return
	var id: String = str(sprites.find_key(car))
	if not sprites.has(id) or id == provider.state.local_id:
		return
	var travel: float = float(car.get_meta("ai_travel", 0.0)) + moved
	car.set_meta("ai_travel", travel)
	var laps: int = int(completed_laps.get(id, 0))
	var next_lap: int = laps + 1
	if travel + 0.001 < float(next_lap) * track_length:
		return
	completed_laps[id] = next_lap
	var lap_time: float = provider.state.elapsed - float(lap_start_times.get(id, 0.0))
	lap_start_times[id] = provider.state.elapsed
	if lap_time < float(best_lap_times.get(id, INF)):
		best_lap_times[id] = lap_time
		best_lap_numbers[id] = next_lap
	provider.actual_best_laps[id] = best_lap_times[id]
	provider.actual_best_lap_numbers[id] = best_lap_numbers[id]
	if next_lap >= provider.state.total_laps:
		race_ended = true
		provider.finish.call_deferred("finished", true, id)


func _ai_route_offset(distance: float, track_length: float) -> float:
	return fposmod(distance, track_length) if provider.route.closed else clampf(distance, 0.0, track_length)


func _ai_try_motion(car: CharacterBody2D, motion: Vector2, target_angle: float) -> bool:
	if motion.length_squared() < 0.000001:
		return false
	var old_rotation: float = car.rotation
	car.rotation = lerp_angle(old_rotation, target_angle, 0.25)
	if car.test_move(car.global_transform, motion, null, 0.08, true):
		car.rotation = old_rotation
		return false
	var collision := car.move_and_collide(motion, false, 0.08, true)
	if collision != null:
		return false
	return true


func _pause_world(open: bool) -> void:
	provider.set_paused(open)

	if not provider.state.is_multiplayer():
		atmosphere.set_process(not open)

		for car in sprites.values():
			car.set_process(not open)


func _finish(result: Dictionary) -> void:
	if dev_panel:
		dev_panel.hide()

	if networked and multiplayer.is_server():
		var remote := result.duplicate(true)
		remote.completed_laps = completed_laps.get(str(RaceNet.guest), 0)
		remote.peak_speed = guest_peak
		remote.progress = 1.0 if remote.winner_id == str(RaceNet.guest) else 0.0
		RaceNet.complete(remote)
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


func _on_vehicle_crossed(gate_id: StringName, _gate_role: int, vehicle: Node2D) -> void:
	if race_ended or (networked and not multiplayer.is_server()):
		return

	if provider.state.status != MODEL.Status.RUNNING:
		return

	var id: String = str(sprites.find_key(vehicle))

	if not sprites.has(id):
		return

	# Simulated drivers use their collision-checked route travel, not gate signals.
	if not networked and id != provider.state.local_id:
		return

	if not checkpoints_passed.has(id):
		checkpoints_passed[id] = 0
		completed_laps[id] = 0
		lap_start_times[id] = 0.0
		best_lap_times[id] = INF

	var is_hard: bool = provider.state.configuration.track_id == "midnight_ridge"

	var first_checkpoint := "Checkpoint3" if is_hard else "Checkpoint1"
	var last_checkpoint := "Checkpoint1" if is_hard else "Checkpoint3"

	var gate := str(gate_id)
	if provider.state.configuration.track_id == "neon_chaos":
		var crossing: Area2D = world.get_node("Gates/" + gate)
		if vehicle.get_real_velocity().dot(crossing.transform.x) <= 0.0:
			return

	if gate == first_checkpoint:
		if checkpoints_passed[id] == 0:
			checkpoints_passed[id] = 1

	elif gate == "Checkpoint2":
		if checkpoints_passed[id] == 1:
			checkpoints_passed[id] = 2

	elif gate == last_checkpoint:
		if checkpoints_passed[id] == 2:
			checkpoints_passed[id] = 3

	elif gate == "StartFinish" or gate == "CircuitFinish" or gate == "Finish":
		if checkpoints_passed[id] == 3:
			completed_laps[id] += 1

			# Calculate actual lap time
			var lap_time: float = provider.state.elapsed - lap_start_times[id]

			# Save best lap and its number
			if lap_time < best_lap_times[id]:
				best_lap_times[id] = lap_time
				best_lap_numbers[id] = completed_laps[id]

			provider.actual_best_laps[id] = best_lap_times[id]
			provider.actual_best_lap_numbers[id] = best_lap_numbers[id]

			# Start timing the next lap
			lap_start_times[id] = provider.state.elapsed

			if id == provider.state.local_id:
				provider.actual_completed_laps = completed_laps[id]

			checkpoints_passed[id] = 0

			if completed_laps[id] >= provider.state.total_laps:
				race_ended = true
				provider.finish.call_deferred("finished", true, id)


func _update_real_position() -> void:
	var race_progress := {}
	var track_length := provider.route.curve.get_baked_length()

	if track_length <= 0.0:
		return

	var is_hard: bool = provider.state.configuration.track_id == "midnight_ridge"

	for id in sprites:
		var car: Node2D = sprites[id]

		if car.has_meta("eliminated"):
			provider.state.map_positions.erase(id)
			race_progress[id] = -1.0
			continue
		if not car.visible:
			continue

		provider.state.map_positions[id] = provider.route.to_map(car.position)

		if not networked and id != provider.state.local_id:
			race_progress[id] = maxf(0.0, float(car.get_meta("ai_travel", 0.0))) / track_length
			continue

		var laps: int = completed_laps.get(id, 0)
		var checkpoints: int = checkpoints_passed.get(id, 0)

		var distance := provider.route.curve.get_closest_offset(car.position)

		var progress := distance / track_length

		if is_hard:
			progress = fposmod(1.0 - progress, 1.0)

		if checkpoints == 0 and progress > 0.75:
			progress = 0.0

		elif checkpoints == 3 and progress < 0.25:
			progress = 1.0

		race_progress[id] = float(laps) + progress

	var ranking := race_progress.keys()

	ranking.sort_custom(func(a, b):
		if race_progress[a] == race_progress[b]:
			return a == provider.state.local_id and b != provider.state.local_id

		return race_progress[a] > race_progress[b]
	)

	provider.order.assign(ranking)
	provider.state.position = maxi(1, ranking.find(provider.state.local_id) + 1)

	hud.apply_state(provider.state)


func _send_frame():
	var state := provider.state
	for id in sprites:
		var car = sprites[id]
		var speed: float = car.get_real_velocity().length()
		if id != state.local_id:
			guest_peak = maxf(guest_peak, speed)
		RaceNet.drivers.get_node(id).frame = {
			"session":RaceNet.session, "pose":car.transform, "speed":speed,
			"nitro":car.nitro_amount, "boost":car.nitro_active,
			"laps":completed_laps.get(id, 0), "rank":provider.order.find(id) + 1,
			"elapsed":state.elapsed, "remaining":state.remaining,
			"countdown":state.countdown, "status":state.status
		}


func _physics_process(_delta):
	if Engine.is_editor_hint() or not networked or not RaceNet.running or multiplayer.is_server():
		return
	var mask := 0
	var bit := 1
	for action in ["accelerate", "brake", "nitro", "steer_left", "steer_right"]:
		if Input.is_action_pressed(action):
			mask |= bit
		bit <<= 1
	RaceNet.drive.rpc_id(1, RaceNet.session, mask)


func _client_frame():
	var state := provider.state
	var points := {}
	var leader := 1
	for id in sprites:
		var driver := RaceNet.drivers.get_node_or_null(id)
		if not driver or driver.frame.get("session") != RaceNet.session:
			return
		var sample: Dictionary = driver.frame
		var car = sprites[id]
		car.transform = sample.pose
		car.boost = sample.boost
		car.current_speed = sample.speed
		state.map_positions[id] = provider.route.to_map(car.position)
		points[id] = car.get_global_transform_with_canvas().origin
		leader = maxi(leader, sample.laps + 1)
		if id == state.local_id:
			state.status = sample.status
			state.elapsed = sample.elapsed
			state.remaining = sample.remaining
			state.speed = sample.speed
			state.nitro = sample.nitro
			state.nitro_active = sample.boost
			state.position = maxi(1, sample.rank)
			state.lap = mini(state.total_laps, sample.laps + 1)
			if state.countdown != sample.countdown:
				state.countdown = sample.countdown
				if state.countdown >= 0:
					hud.countdown_updated(state.countdown)
	if world.track_id == "neon_chaos" and state.status == MODEL.Status.RUNNING:
		world.advance(mini(5, leader), state.elapsed, hud)
	hud.apply_state(state)
	hud.apply_player_positions(points)


func _receive_result(result: Dictionary):
	if result.session_id != provider.state.session_id:
		return
	provider.result = result
	provider.state.status = MODEL.Status.FINISHED
	_finish(result)
