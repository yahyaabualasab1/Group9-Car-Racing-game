extends "res://scripts/qa/controls_qa.gd"

var lobby

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\", "/").contains("/.godot/qa/"):
		get_tree().quit(1)
		return
	router = MAIN.instantiate()
	add_child(router)
	await get_tree().process_frame
	router._menu._navigation.buttons[&"multiplayer_lobby"].pressed.emit()
	lobby = router._multiplayer
	lobby.create_button.pressed.emit()
	await get_tree().create_timer(0.4).timeout
	var toggle = lobby.grid.get_node("DevToggle")
	check(lobby.grid.is_visible_in_tree() and lobby.start.disabled, "host alone cannot start")
	check(not lobby.demo.is_visible_in_tree(), "simulation starts collapsed")
	if "--developer-mode" in OS.get_cmdline_user_args():
		await _simulate(toggle)
	else:
		check(not toggle.is_visible_in_tree(), "normal launch hides simulation")
	print("Multiplayer QA failures ", failures)
	await GameAudio.stop_and_flush()
	get_tree().quit(1 if failures else 0)

func _simulate(toggle: Button) -> void:
	check(toggle.is_visible_in_tree(), "developer toggle visible")
	toggle.pressed.emit()
	check(lobby.demo.is_visible_in_tree(), "simulation bar opens")
	lobby.demo.get_node("SimulateJoin").pressed.emit()
	var remote = lobby.demo.get_node("RemoteReady")
	check(lobby.room.players.size() == 2 and lobby.start.disabled, "second racer joins unready")
	remote.pressed.emit()
	check(lobby.start.disabled, "remote alone cannot start")
	lobby.start.pressed.emit()
	check(router._preview == null, "direct start signal also guarded")
	lobby.ready_button.pressed.emit()
	check(not lobby.start.disabled, "both ready unlock start")
	remote.pressed.emit()
	check(lobby.start.disabled, "host alone ready cannot start")
	remote.pressed.emit()
	lobby.configure_button.pressed.emit()
	var screen = router._race
	await get_tree().process_frame
	check(screen.track_cards.size() == 4, "four lobby tracks")
	for card in screen.track_cards.values():
		var title = card.get_node("Caption/TrackName")
		var tier = card.get_node("Caption/Difficulty")
		var bounds: Rect2 = card.get_global_rect()
		check(bounds.encloses(title.get_global_rect()) and bounds.encloses(tier.get_global_rect())
			and not title.get_global_rect().intersects(tier.get_global_rect()), "caption fits " + card.track_id)
	screen.track_cards.neon_chaos.pressed.emit()
	check(screen.route_view.route.size() > 100 and screen.route_view.route.front() == screen.route_view.route.back(), "authored loop preview")
	check(screen.draft.laps == 5 and screen.draft.time_limit_seconds == 55 and not screen.confirm.disabled, "fixed Extreme rules")
	var overrides := {"laps": 3, "time_limit_seconds": 60, "mode_id": "sprint", "difficulty_id": "hard"}
	for field in overrides:
		var invalid = screen.draft.duplicate()
		invalid[field] = overrides[field]
		check(not lobby.service.configure(invalid), "reject invalid " + field)
	screen.confirm.pressed.emit()
	check(lobby.room.settings.track_id == "neon_chaos" and lobby.start.disabled and
		not lobby.room.players[0].ready and not lobby.room.players[1].ready, "track change resets readiness")
	var opponent: String = lobby.room.players[1].id
	var race = await _launch()
	var state = race.provider.state
	check(state.is_multiplayer() and state.room_code == lobby.room.code and race.sprites.has(opponent)
		and race.sprites.size() == 2, "room roster survives launch")
	check(state.total_laps == 5 and state.remaining == 55 and race.provider.duration == 55, "race timer and laps")
	check(race.world.track_id == "neon_chaos" and race.world.get_node("Obstacles").get_child_count() == 10
		and race.world.get_node("Surfaces").get_child_count() == 2, "complete Neon Chaos world")
	check(race.hud.context_label.text == "SIMULATED 1V1", "simulation label")
	var stages := []
	var synchronized := true
	for tick in 3600:
		await get_tree().physics_frame
		if router._results != null:
			break
		if race.world.stage > 0:
			if not race.world.stage in stages:
				stages.append(race.world.stage)
			for device in race.world.get_node("Obstacles").get_children() + race.world.get_node("Surfaces").get_children():
				synchronized = synchronized and is_equal_approx(device.clock, state.elapsed - race.world.stage_start)
	check(stages == [1,2,3,4,5] and state.lap == 1, "generated opponent ID drives all five stages")
	check(synchronized, "shared stage clock across twelve devices")
	check(router.last_race_result.get("winner_id") == opponent and race.completed_laps.get(opponent) == 5,
		"remote five-lap win at " + str(state.elapsed))
	check(router._results.room_mode and router._results.get_node("Leaderboard").visible, "room results")
	router._results.rematch_action.pressed.emit()
	check(not router._results.launch_action.visible, "rematch waits for acceptance")
	router._results.get_node("Actions/Room/DevAccept").pressed.emit()
	check(router._results.launch_action.visible, "simulated acceptance unlocks rematch")
	router._results.launch_action.pressed.emit()
	await get_tree().physics_frame
	race = router._preview
	check(race.provider.state.session_id != state.session_id and race.sprites.has(opponent)
		and race.world.stage == 0 and race.provider.state.remaining == 55, "fresh Extreme rematch")
	# Isolate a blast defeat after the uninterrupted five-lap trial.
	race.provider.advance(3.1)
	race.provider.actual_completed_laps = 2
	race.sprites[state.local_id].position = race.world.get_node("Obstacles/Pulse3").position
	for tick in 230:
		await get_tree().physics_frame
		if router._results != null:
			break
	check(router.last_race_result.get("status") == "blast_hit" and router._results.room_mode, "room blast defeat")
	router._results.return_to_lobby_requested.emit()
	check(lobby.visible and lobby.start.disabled and lobby.room.settings.track_id == "neon_chaos", "return resets readiness and keeps track")
	race = await _launch()
	race.provider.advance(3.1)
	var car = race.sprites[race.provider.state.local_id]
	var origin: Vector2 = car.position
	var heading: float = car.rotation
	var forward := Vector2.UP.rotated(heading)
	key(KEY_DOWN, true)
	key(KEY_LEFT, true)
	for i in 18:
		await get_tree().physics_frame
	key(KEY_LEFT, false)
	key(KEY_DOWN, false)
	check((origin - car.position as Vector2).dot(forward) > 5 and angle_difference(heading, car.rotation) > 0, "reverse steering displacement")
	race.provider.advance(55.0)
	check(router.last_race_result.get("status") == "time_expired" and router.last_race_result.elapsed == 55, "room timeout")
	router._results.return_to_lobby_requested.emit()
	for id in ["neon_district", "port_after_dark", "midnight_ridge"]:
		lobby.configure_button.pressed.emit()
		router._race.track_cards[id].pressed.emit()
		router._race.confirm.pressed.emit()
		race = await _launch()
		state = race.provider.state
		var easy: bool = id == "neon_district"
		check(race.world.track_id == id and state.total_laps == (1 if easy else 3)
			and state.remaining == (-1 if easy else 60), "original lobby rules " + id)
		race.provider.advance(3.1)
		car = race.sprites[state.local_id]
		origin = car.position
		key(KEY_UP, true)
		for i in 14:
			await get_tree().physics_frame
		key(KEY_UP, false)
		check(origin.distance_to(car.position) > 1, "drive " + id)
		race.hud.leave_race_requested.emit()
	lobby.demo.get_node("SimulateLeave").pressed.emit()
	check(lobby.start.disabled and lobby.room.players.size() == 1, "departure locks start")

func _launch():
	lobby.ready_button.pressed.emit()
	lobby.demo.get_node("RemoteReady").pressed.emit()
	lobby.start.pressed.emit()
	await get_tree().physics_frame
	return router._preview
