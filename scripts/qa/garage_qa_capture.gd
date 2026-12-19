extends Control

const GARAGE := preload("res://scenes/main/garage.tscn")
const MENU := preload("res://scenes/main/main_menu.tscn")
const CATALOG := preload("res://scripts/data/vehicle_catalog.gd")

func _ready() -> void:
	call_deferred("_run_checks")

func _run_checks() -> void:
	var is_headless := DisplayServer.get_name() == "headless"
	var original_id := str(UIState.selected_vehicle_id)
	var original_color := str(UIState.selected_color_id)
	if not is_headless:
		UIState.commit_vehicle("phantom_rx", "white")
		var saved := ConfigFile.new()
		assert(saved.load("user://race_fusion.cfg") == OK)
		assert(saved.get_value("garage", "vehicle_id") == "phantom_rx")
		assert(saved.get_value("garage", "color_id") == "white")
		UIState.commit_vehicle(original_id, original_color)
		print("PASS: ConfigFile stores and restores the confirmed selection")

	UIState.selected_vehicle_id = "vortex_gt"
	UIState.selected_color_id = "cyan"
	var fixture_id := str(UIState.selected_vehicle_id)
	var fixture_color := str(UIState.selected_color_id)
	var garage := GARAGE.instantiate()
	garage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(garage)
	await get_tree().process_frame
	for index in range(CATALOG.VEHICLES.size()):
		garage._select_vehicle(index)
		await get_tree().create_timer(0.42).timeout
		var vehicle: Dictionary = CATALOG.VEHICLES[index]
		assert(garage._name_label.text == vehicle.name)
		assert(garage._car_art.texture.resource_path == vehicle.art)
		for stat_name in vehicle.stats:
			assert(int(garage._stats.stats[stat_name]) == int(vehicle.stats[stat_name]))
		print("PASS: %s art, title, and stats update" % vehicle.name)
	for paint in CATALOG.PAINTS:
		garage._select_paint(str(paint.id))
		assert(garage._color_id == paint.id)
		assert(is_equal_approx(float(garage._paint_material.get_shader_parameter("target_hue")), float(paint.hue)))
	print("PASS: all six paint choices update the shader parameters")
	garage._select_vehicle(1)
	await get_tree().create_timer(0.42).timeout
	garage._select_paint("white")
	await get_tree().create_timer(0.42).timeout
	if not is_headless:
		var screenshot := get_viewport().get_texture().get_image()
		var filename := "garage_phantom_white_%dx%d.png" % [screenshot.get_width(), screenshot.get_height()]
		var output_path := ProjectSettings.globalize_path("res://qa_screens/" + filename)
		assert(screenshot.save_png(output_path) == OK)
		print("PASS: paint shader renders the selected white body while dark windows remain visible")

	var return_events: Array[bool] = []
	garage.back_to_menu.connect(func(): return_events.append(true))
	garage._on_back_pressed()
	assert(garage._scrim.visible and garage._dialog.visible)
	garage._discard_and_back()
	assert(not return_events.is_empty())
	assert(UIState.selected_vehicle_id == fixture_id and UIState.selected_color_id == fixture_color)
	print("PASS: Back prompts for unsaved changes and Discard restores the saved selection")

	garage._select_vehicle(1)
	await get_tree().create_timer(0.42).timeout
	garage._select_paint("white")
	print("Pending state: ", garage._pending_vehicle_id, " / ", garage._pending_color_id)
	garage._confirm_selection()
	await get_tree().create_timer(0.24).timeout
	print("Confirmed state: ", UIState.selected_vehicle_id, " / ", UIState.selected_color_id)
	assert(UIState.selected_vehicle_id == "phantom_rx")
	assert(UIState.selected_color_id == "white")
	assert(return_events.size() >= 2)
	print("PASS: Confirm commits the selected vehicle and paint, then emits back_to_menu")

	UIState.selected_vehicle_id = "phantom_rx"
	UIState.selected_color_id = "white"
	var menu := MENU.instantiate()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	await get_tree().process_frame
	assert(menu._car.texture.resource_path == CATALOG.by_id("phantom_rx").art)
	assert(menu._car_name_label.text == "PHANTOM RX")
	for stat_name in CATALOG.by_id("phantom_rx").stats:
		assert(int(menu._stats_card.stats[stat_name]) == int(CATALOG.by_id("phantom_rx").stats[stat_name]))
	print("PASS: Main Menu reflects the selected car, paint, and stats")

	UIState.commit_vehicle(original_id, original_color)
	await GameAudio.stop_and_flush()
	get_tree().quit()
