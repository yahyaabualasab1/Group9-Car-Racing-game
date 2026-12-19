extends "res://scripts/qa/controls_qa.gd"

var driver

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func place(point: Vector2, heading: float) -> void:
	driver.position = point
	driver.rotation = heading
	driver.current_speed = 0.0

func escape_barrier(label: String, target: Node = null, approach_frames := 90) -> void:
	key(KEY_UP, true)
	await frames(approach_frames)
	var hit := false
	for i in driver.get_slide_collision_count():
		if target == null or driver.get_slide_collision(i).get_collider() == target:
			hit = true
	check(hit, label + " contact")
	var start: Vector2 = driver.position
	var nose := Vector2.UP.rotated(driver.rotation)
	print(label, " speed ", driver.current_speed, " actual ", driver.get_real_velocity())
	key(KEY_UP, false)
	key(KEY_DOWN, true)
	await frames(18)
	var travel := (start - driver.position as Vector2).dot(nose)
	check(travel > 5 and driver.get_slide_collision_count() == 0,
		"%s reverse displacement in 0.3 s = %.2f" % [label, travel])
	key(KEY_DOWN, false)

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
	await frames(1)
	var race = router._preview
	driver = race.sprites[race.provider.state.local_id]
	race.provider.advance(3.1)
	await frames(2)
	check(driver.vehicle_id == UIState.selected_vehicle_id, driver.vehicle_id)
	place(Vector2(902, 834), PI)
	await escape_barrier("wall")
	place(Vector2(902, 834), PI + 0.4)
	driver.current_speed = 350.0
	await escape_barrier("angled wall", null, 15)
	var tire = race.world.get_node("Obstacles").get_child(0)
	var origin: Vector2 = race.provider.route.curve.get_closest_point(tire.position)
	origin -= tire.frame.y * tire.side * 29
	place(origin, (tire.position - origin).angle() + PI / 2)
	await escape_barrier("tire", tire)

	# Isolate free travel from track geometry after live collision tests.
	race.set_process(false)
	var start := Vector2(-4000, -4000)
	place(start, 0)
	key(KEY_UP, true)
	await frames(12)
	var approach: float = driver.current_speed
	key(KEY_DOWN, true)
	await frames(4)
	check(driver.current_speed < approach, "Down brakes during key overlap")
	key(KEY_DOWN, false)
	key(KEY_UP, false)
	place(start, 0)
	key(KEY_UP, true)
	await frames(30)
	key(KEY_UP, false)
	key(KEY_DOWN, true)
	var braking: Vector2 = driver.position
	var speed: float = driver.current_speed
	await frames(12)
	check(driver.position.y < braking.y and driver.current_speed < speed, "brake while moving forward")
	await frames(45)
	var stopped: Vector2 = driver.position
	await frames(90)
	check(driver.position.y - stopped.y > 140, "held Down travels backward after braking")
	key(KEY_DOWN, false)
	var released: Vector2 = driver.position
	await frames(75)
	check(driver.position.y > released.y and is_zero_approx(driver.current_speed), "release coasts to stop")
	for turn in [KEY_LEFT, KEY_RIGHT]:
		place(start, 0)
		key(KEY_DOWN, true)
		key(turn, true)
		await frames(18)
		var side := -1 if turn == KEY_LEFT else 1
		var travel: Vector2 = driver.position - start
		check(travel.y > 5 and travel.x * side > 1 and driver.rotation * side < 0,
			"Down + %s displacement %s" % [OS.get_keycode_string(turn), travel])
		key(turn, false)
		key(KEY_DOWN, false)
	place(start, 0)
	key(KEY_DOWN, true)
	await frames(40)
	var reverse_end: Vector2 = driver.position
	key(KEY_DOWN, false)
	key(KEY_UP, true)
	await frames(60)
	check(reverse_end.y > start.y and driver.position.y < start.y, "reverse to forward")
	key(KEY_UP, false)
	await GameAudio.stop_and_flush()
	get_tree().quit(1 if failures else 0)
