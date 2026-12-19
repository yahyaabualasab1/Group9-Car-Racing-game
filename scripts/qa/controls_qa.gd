extends "res://scripts/qa/neon_chaos_qa.gd"

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/.godot/qa/"):
		get_tree().quit(1)
		return
	var args := OS.get_cmdline_user_args()
	UIState.selected_vehicle_id = args[0] if args else "vortex_gt"
	router = MAIN.instantiate()
	add_child(router)
	await get_tree().process_frame
	router._menu._navigation.buttons[&"race_configuration"].pressed.emit()
	router._difficulty.get_node("Cards").get_child(3).pressed.emit()
	router._difficulty.get_node("Review/StartRace").pressed.emit()
	await get_tree().physics_frame
	var race = router._preview
	var car = race.sprites[race.provider.state.local_id]
	race.provider.advance(3.1)
	race.set_process(false)
	car.driving_enabled = true
	check(car.vehicle_id == UIState.selected_vehicle_id, car.vehicle_id)
	key(KEY_UP, true)
	for i in 120:
		await get_tree().physics_frame
		if car.get_slide_collision_count() > 0:
			break
	check(car.get_slide_collision_count() > 0, "track contact")
	var cleared := false
	key(KEY_LEFT, true)
	for i in 90:
		await get_tree().physics_frame
		if car.get_slide_collision_count() == 0 and car.get_real_velocity().dot(Vector2.UP.rotated(car.rotation)) > 0:
			cleared = true
			break
	check(cleared and car.current_speed > 0, "steer out of collision")
	key(KEY_LEFT, false)
	for stage in [1,4,5]:
		race.world.advance(stage, 0.0, race.hud)
		car.road_grip = race.world.grip(race.world.get_node("Surfaces/Ice1").position)
		check((car.road_grip < 1) == (stage > 1), "grip " + str(car.road_grip))
		for heading in [0.0, PI/2, PI, -PI/2]:
			for turn in [KEY_LEFT, KEY_RIGHT]:
				# Measure free motion away from walls using the track's actual grip.
				car.position = Vector2(-4000, -4000)
				car.rotation = heading
				car.current_speed = 0
				car.nitro_amount = 1
				# Keep Up held as the steering key goes down at speed.
				for i in 45:
					await get_tree().physics_frame
				key(turn, true)
				var valid := true
				for i in 18:
					var before: float = car.current_speed
					await get_tree().physics_frame
					var nose := Vector2.UP.rotated(car.rotation)
					valid = valid and car.current_speed > before and car.get_real_velocity().dot(nose) > 0 and not Input.is_action_pressed("brake")
				var angle := angle_difference(heading, car.rotation)
				var direction := -1 if turn == KEY_LEFT else 1
				check(valid and angle * direction > 0 and car.velocity.dot(Vector2.UP.rotated(heading)) > 0,
					"Up + %s from %.2f turned %.2f speed %.1f" % [
						OS.get_keycode_string(turn), heading, angle, car.current_speed])
				key(KEY_SPACE,true)
				await get_tree().physics_frame
				check(car.nitro_active and car.get_real_velocity().dot(Vector2.UP.rotated(car.rotation)) > 0, "nitro steering")
				key(KEY_SPACE,false)
				key(turn,false)
		car.current_speed = 0
		for i in 120:
			await get_tree().physics_frame
		check(absf(car.current_speed - car.MAX_SPEED) < car.ACCELERATION / 60 and car.get_real_velocity().dot(Vector2.UP.rotated(car.rotation)) > 0, "sustained Up")
		key(KEY_UP,false)
		key(KEY_DOWN,true)
		var speed: float = car.current_speed
		await get_tree().physics_frame
		check(car.current_speed < speed and car.current_speed > 0, "braking")
		for i in 250:
			await get_tree().physics_frame
		check(car.current_speed < 0 and car.get_real_velocity().dot(Vector2.UP.rotated(car.rotation)) < 0, "reverse")
		key(KEY_DOWN,false)
		key(KEY_UP,true)
	key(KEY_UP,false)
	await GameAudio.stop_and_flush()
	get_tree().quit(1 if failures else 0)

