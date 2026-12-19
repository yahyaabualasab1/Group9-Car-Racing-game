extends Node
## Run with --fixed-fps 60 and a scratch APPDATA directory.
const MAIN := preload("res://scenes/main/main.tscn")
var router
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/.godot/qa/"):
		push_error("Run with APPDATA set to the project .godot/qa folder")
		get_tree().quit(1)
		return
	for model in ["phantom_rx", "inferno_rs", "vortex_gt"]:
		if model in OS.get_cmdline_user_args():
			UIState.selected_vehicle_id = model
	TranslationServer.set_locale("en")
	var previous_record := RaceSave.get_record("neon_chaos").duplicate(true)
	router = MAIN.instantiate()
	add_child(router)
	await get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await _visual_review()
		await GameAudio.stop_and_flush()
		get_tree().quit(1 if failures else 0)
		return
	for i in 4:
		router._menu._navigation.buttons[&"race_configuration"].pressed.emit()
		var screen = router._difficulty
		var card = screen.get_node("Cards").get_child(i)
		if i == 3:
			for width in [1280, 1920]:
				screen.offset_right = width - router.size.x
				var previous := 0.0
				var fits: bool = is_equal_approx(screen.size.x, width)
				for item in screen.get_node("Cards").get_children():
					var bounds: Rect2 = item.get_global_rect()
					fits = fits and bounds.position.x >= previous and bounds.end.x <= width
					previous = bounds.end.x
				check(fits, "card layout " + str(width))
		card.pressed.emit()
		var reviewed: Array = screen.get_node("Review/RoutePreview").route
		var thumbnail: Array = card.get_node("RoutePreview").route
		screen.get_node("Review/StartRace").pressed.emit()
		await get_tree().physics_frame
		var race = router._preview
		check(reviewed == Array(race.provider.route.normalized) and thumbnail == reviewed,
			"authored map " + race.world.track_id)
		check(race.world.track_id == ["neon_district","port_after_dark","midnight_ridge","neon_chaos"][i]
			and race.provider.state.total_laps == [1,3,3,5][i]
			and race.provider.state.remaining == [-1,60,60,55][i]
			and race.sprites.size() == 2, "launch " + race.world.track_id)
		if i < 3:
			var driver = race.sprites[race.provider.state.local_id]
			var start: Vector2 = driver.position
			race.provider.advance(3.1)
			Input.action_press("accelerate")
			for frame in 30:
				await get_tree().physics_frame
			Input.action_release("accelerate")
			check(driver.position.distance_to(start) > 1 and race.provider.state.speed > 0,
				"drive " + race.world.track_id)
			race.hud.toggle_pause()
			race.hud.leave_action.pressed.emit()
			race.hud.modal.dialog.confirmed.emit()
			check(router._difficulty.selected == i, "return to original difficulty " + str(i + 1))
			router._difficulty.get_node("Back").pressed.emit()
			await get_tree().process_frame
	print("QA vehicle ", UIState.selected_vehicle_id)
	var demo = router._preview
	var obstacles = demo.world.get_node("Obstacles")
	var hits := 0
	demo.world.advance(2,0.0,demo.hud)
	for slider in obstacles.get_children().slice(4,7):
		var travel := 0.0
		var initial: Vector2 = slider.position
		for i in 48:
			slider.update_stage(2,i*0.05)
			travel = maxf(travel,slider.position.distance_to(initial))
		check(travel > 13,"slider motion "+slider.name)
	demo.world.advance(2,0.4,demo.hud)
	var blocked := 0
	var local = demo.sprites[demo.provider.state.local_id]
	await get_tree().physics_frame
	for obstacle in obstacles.get_children():
		if not obstacle is PhysicsBody2D:
			continue
		var curve: Curve2D = demo.provider.route.curve
		var origin := curve.get_closest_point(obstacle.position)
		origin -= obstacle.frame.y * obstacle.side * 29
		var motion: Vector2 = obstacle.position - origin
		var collision := KinematicCollision2D.new()
		var pose := Transform2D(motion.angle() + PI / 2, origin)
		if local.test_move(pose, motion, collision) and collision.get_collider() == obstacle:
			blocked += 1
		else:
			print("Missed probe ",obstacle.name)
		var query := PhysicsPointQueryParameters2D.new()
		query.position = obstacle.global_position
		query.collision_mask = 2
		for hit in obstacle.get_world_2d().direct_space_state.intersect_point(query):
			if hit.collider == obstacle:
				hits += 1
	check(obstacles.get_child_count() == 10 and hits == 7, "10 devices including seven bodies")
	check(blocked == 7, "four tires and three sliders block player")
	check(local.test_move(Transform2D(0, Vector2(902,834)), Vector2(0,125)), "outer boundary")
	check(local.test_move(Transform2D(0, Vector2(902,834)), Vector2(0,-125)), "inner boundary")
	check(demo.provider.route.closed and demo.provider.route.normalized == demo.hud.minimap.layout, "closed circuit")
	check(local.test_move(Transform2D(PI/2,Vector2(810,350)),Vector2(300,0)),"roundabout chord blocked")
	var pulse = obstacles.get_node("Pulse3")
	for pair in [[3.75,3],[4.3,4],[0.2,1],[2.5,2]]:
		pulse.update_stage(3,pair[0])
		check(pulse.state == pair[1] and demo.world.blasted(pulse.position) == (pair[1]==3),"pulse state "+str(pair[1]))
	check(absf(demo.world.passing_lane(pulse.offset-100)) > 30,"AI avoids warning")
	demo.world.advance(4,0.0,demo.hud)
	var ice = demo.world.get_node("Surfaces/Ice1")
	check(demo.world.grip(ice.position)<1 and demo.world.grip(ice.position+Vector2(200,0))==1,"ice entry and exit")
	demo.provider.advance(3.1)
	Input.action_press("brake")
	for frame in 16:
		await get_tree().physics_frame
	Input.action_release("brake")
	demo.checkpoints_passed[demo.provider.state.local_id] = 3
	demo._on_vehicle_crossed(&"StartFinish", 0, local)
	check(local.get_real_velocity().dot(demo.world.get_node("Gates/StartFinish").transform.x) < 0
		and demo.provider.actual_completed_laps == 0, "reverse crossing rejected")
	demo.checkpoints_passed[demo.provider.state.local_id] = 0
	Input.action_press("accelerate")
	for frame in 35:
		await get_tree().physics_frame
	Input.action_release("accelerate")
	demo._on_vehicle_crossed(&"Checkpoint3", 1, local)
	demo._on_vehicle_crossed(&"StartFinish", 0, local)
	check(demo.completed_laps.get(demo.provider.state.local_id, 0) == 0, "no shortcut lap")
	demo.provider.actual_completed_laps = 4
	for frame in 12:
		await get_tree().physics_frame
	demo.hud.toggle_pause()
	var elapsed: float = demo.provider.state.elapsed
	var frozen: float = pulse.clock
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(frozen > 0 and frozen == pulse.clock,"paused device clock")
	demo.provider.advance(1.0)
	check(demo.provider.state.elapsed == elapsed, "pause freezes timer")
	demo.hud.restart_action.pressed.emit()
	demo.hud.modal.dialog.confirmed.emit()
	await get_tree().physics_frame
	check(router._preview.world.get_node("Obstacles/Pulse3").clock == 0 and not router._preview.world.get_node("Obstacles/Slider1").visible and router._preview.world.stage == 0 and router._preview != demo and router._preview.provider.state.remaining == 55, "pause restart")
	demo = router._preview
	demo.provider.advance(3.1)
	# Isolated defeat fixture. The timed driving runs below start from a fresh grid.
	demo.provider.actual_completed_laps = 2
	demo.sprites[demo.provider.state.local_id].position = demo.world.get_node("Obstacles/Pulse3").position
	for frame in 230:
		await get_tree().physics_frame
	check(router.last_race_result.get("status") == "blast_hit" and router._results.heading.text == "GAME OVER","active zone game over")
	router._results.get_node("Actions/Solo/RaceAgain").pressed.emit()
	await get_tree().physics_frame
	demo = router._preview
	demo.provider.advance(3.1)
	demo.provider.advance(55.0)
	check(router.last_race_result.status == "time_expired" and router.last_race_result.elapsed == 55, "timeout")
	check(router._results.heading.text == "TIME EXPIRED" and router.last_race_result.winner_id == "",
		"timeout results")
	router._results.get_node("Actions/Solo/RaceAgain").pressed.emit()
	await get_tree().physics_frame
	demo = router._preview
	check(demo.completed_laps.is_empty() and demo.provider.state.remaining == 55 and demo.provider.state.elapsed == 0 and demo.provider.state.countdown == 3, "restart")
	var ai = demo.sprites.computer_ai
	for tick in 3600:
		await get_tree().physics_frame
		if router._results != null:
			break
	print("QA AI ", ai.position, " travel ", ai.get_meta("ai_travel",0), " length ",demo.provider.route.curve.get_baked_length())
	check(router.last_race_result.get("winner_id") == "computer_ai", "computer win at " + str(router.last_race_result.get("elapsed")))
	check(router._results.heading.text == "YOU LOSE" and demo.completed_laps.get("computer_ai",0) == 5,
		"defeat after five computer laps")
	router._results.get_node("Actions/Solo/RaceAgain").pressed.emit()
	await get_tree().physics_frame
	demo = router._preview
	var car = demo.sprites[demo.provider.state.local_id]
	var curve: Curve2D = demo.provider.route.curve
	var stages := {}
	var island_passes := {}
	var ice_seen := false
	var grip_restored := false
	var seen_laps: Array[int] = []
	for tick in 3600:
		await get_tree().physics_frame
		if router._results != null:
			break
		if not car.driving_enabled:
			continue
		stages[demo.world.stage] = true
		if car.position.distance_to(Vector2(960,198)) < 67:
			island_passes[demo.provider.state.lap] = true
		if car.road_grip < 1:
			ice_seen = true
		elif ice_seen:
			grip_restored = true
		if not demo.provider.state.lap in seen_laps:
			seen_laps.append(demo.provider.state.lap)
		var distance := curve.get_closest_offset(car.position)
		var next := curve.sample_baked_with_rotation(fposmod(distance + 53, curve.get_baked_length()))
		var lane := maxf(0,25-distance*0.14) if tick<250 else 0.0
		for device in demo.world.get_node("Obstacles").get_children():
			if device.state == 0:
				continue
			var ahead: float = device.offset - distance
			if ahead >= -22 and ahead < 133:
				lane = -device.side * (25 if device.kind != 2 else 30)
				break
		var target := next.origin + next.y * lane
		if tick % 240 == 0:
			print("drive ",tick," ",distance," ",car.position," lap ",demo.provider.state.lap," stage ",demo.world.stage)
		var angle := Vector2.UP.rotated(car.rotation).angle_to(target - car.position)
		Input.action_press("accelerate")
		if distance < 240 or distance > curve.get_baked_length() - 240:
			Input.action_press("nitro")
		else:
			Input.action_release("nitro")
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		Input.action_press("steer_right" if angle > 0 else "steer_left", minf(absf(angle)*2.8,1.0))
		if tick == 420:
			check(demo.hud.speedometer.speed_target > 0 and demo.hud.race_position.visible
				and demo.hud.timer.caption_label.text == "TIME REMAINING"
				and demo.hud.lap_counter.value_label.text == "1 / 5", "live HUD")
	for action in ["accelerate","nitro","steer_left","steer_right"]:
		Input.action_release(action)
	check(router.last_race_result.get("winner_id") == demo.provider.state.local_id and router.last_race_result.completed_laps == 5, "player 5 laps at " + str(router.last_race_result.get("elapsed")))
	check(island_passes.size()==5,"roundabout on every lap")
	check(grip_restored,"live grip changed and restored")
	check(stages.keys() == [1,2,3,4,5],"five hazard stages")
	check(router._results.heading.text == "YOU WIN" and seen_laps == [1, 2, 3, 4, 5], "win and all five lap readings")
	RaceSave.load_records()
	var record := RaceSave.get_record("neon_chaos")
	check(record.get("best_time", INF) < 55 and record.get("best_lap", INF) < 11
		and record.wins == previous_record.get("wins", 0) + 1
		and record.losses == previous_record.get("losses", 0) + 3, "personal records reloaded")
	router._results.get_node("Actions/Solo/ChangeRaceSettings").pressed.emit()
	check(router._difficulty.selected == 3, "return to Extreme")
	TranslationServer.set_locale("ar")
	check(tr("GAME OVER") != "GAME OVER" and tr("EXTREME") != "EXTREME" and tr("55 SECONDS") != "55 SECONDS", "Arabic")
	print("QA failures ", failures)
	get_tree().quit(1 if failures else 0)

func _visual_review() -> void:
	for language in ["en", "ar"]:
		var settings := GameSettings.saved.duplicate(true)
		settings.language = language
		check(GameSettings.commit(settings) == OK, "language " + language)
		router._menu._navigation.buttons[&"race_configuration"].pressed.emit()
		router._difficulty.get_node("Cards/Extreme").pressed.emit()
		await _capture(language + "_selection")
		router._difficulty.get_node("Review/StartRace").pressed.emit()
		router._preview.provider.advance(5.0)
		await _capture(language + "_hud")
		router._preview.provider.actual_completed_laps = 4
		await _capture(language + "_chaos")
		await _capture(language + "_pulse")
		await _capture(language + "_active")
		router._preview.hud.toggle_pause()
		await _capture(language + "_pause")
		router._preview.hud.toggle_pause()
		router._preview.provider.advance(55.0)
		await _capture(language + "_results")
		router._results.get_node("Actions/Solo/RaceAgain").pressed.emit()
		await get_tree().physics_frame
		var race = router._preview
		race.provider.advance(3.1)
		race.provider.actual_completed_laps = 2
		race.sprites[race.provider.state.local_id].position = race.world.get_node("Obstacles/Pulse3").position
		for frame in 230:
			await get_tree().physics_frame
		check(router.last_race_result.get("status") == "blast_hit", language + " blast result")
		await _capture(language + "_gameover")
		router._results.return_to_main_menu_requested.emit()
		await get_tree().process_frame

func _capture(label: String) -> void:
	await get_tree().create_timer(0.75).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	check(image.save_png("res://.godot/" + label + ".png") == OK, label)
