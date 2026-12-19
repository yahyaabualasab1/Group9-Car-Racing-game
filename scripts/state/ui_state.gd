
extends Node

signal profile_changed

const CATALOG := preload("res://scripts/data/vehicle_catalog.gd")
const SAVE_PATH := "user://race_fusion.cfg"
const RACE := preload("res://scripts/data/race_configuration.gd")

const DEFAULT_PLAYER_NAME := "NIGHTDRIVER"
const PLAYER_LEVEL := 12
const PLAYER_RANK := "STREET PRO"
const LOCAL_PLAYER_ID := "local"

var PLAYER_NAME := DEFAULT_PLAYER_NAME

var selected_vehicle_id := "vortex_gt"
var selected_color_id := "cyan"
var _solo_race: Dictionary
var _profile_config := ConfigFile.new()


func _ready() -> void:
	_solo_race = RACE.defaults(RACE.SOLO)

	if _profile_config.load(SAVE_PATH) == OK:

		# Load player name
		PLAYER_NAME = str(
			_profile_config.get_value(
				"profile",
				"player_name",
				DEFAULT_PLAYER_NAME
			)
		)

		if PLAYER_NAME.strip_edges().is_empty():
			PLAYER_NAME = DEFAULT_PLAYER_NAME

		selected_vehicle_id = str(
			_profile_config.get_value(
				"garage",
				"vehicle_id",
				selected_vehicle_id
			)
		)

		selected_color_id = str(
			_profile_config.get_value(
				"garage",
				"color_id",
				selected_color_id
			)
		)

		var stored: Variant = _profile_config.get_value(
			"solo_race", "settings", {}
		)

		if stored is Dictionary and RACE.is_valid(stored, RACE.SOLO):
			_solo_race = stored

	if CATALOG.by_id(selected_vehicle_id).id != selected_vehicle_id:
		selected_vehicle_id = "vortex_gt"

	if CATALOG.paint_by_id(selected_color_id).id != selected_color_id:
		selected_color_id = "cyan"


# Change and save player name
func set_player_name(new_name: String) -> Error:
	var clean_name := new_name.strip_edges()

	if clean_name.is_empty():
		return ERR_INVALID_PARAMETER

	if clean_name.length() > 20:
		return ERR_INVALID_PARAMETER

	var previous_name := PLAYER_NAME

	_profile_config.set_value(
		"profile",
		"player_name",
		clean_name
	)

	var result := _profile_config.save(SAVE_PATH)

	if result == OK:
		PLAYER_NAME = clean_name
		profile_changed.emit()
	else:
		_profile_config.set_value(
			"profile",
			"player_name",
			previous_name
		)

	return result


func commit_vehicle(vehicle_id: String, color_id: String) -> void:
	selected_vehicle_id = CATALOG.by_id(vehicle_id).id
	selected_color_id = CATALOG.paint_by_id(color_id).id

	_profile_config.set_value(
		"garage", "vehicle_id", selected_vehicle_id
	)

	_profile_config.set_value(
		"garage", "color_id", selected_color_id
	)

	_profile_config.save(SAVE_PATH)


func solo_race() -> Dictionary:
	return _solo_race.duplicate()


func local_loadout() -> Dictionary:
	return {
		"username": PLAYER_NAME,
		"rank": PLAYER_RANK,
		"level": PLAYER_LEVEL,
		"vehicle_id": selected_vehicle_id,
		"paint_id": selected_color_id
	}


func commit_solo_race(settings: Dictionary) -> Error:
	if not RACE.is_valid(settings, RACE.SOLO):
		return ERR_INVALID_PARAMETER

	var had_saved_race := _profile_config.has_section_key(
		"solo_race", "settings"
	)

	var previous: Variant = _profile_config.get_value(
		"solo_race", "settings", {}
	)

	_profile_config.set_value(
		"solo_race", "settings", settings.duplicate()
	)

	var result := _profile_config.save(SAVE_PATH)

	if result == OK:
		_solo_race = settings.duplicate()
	else:
		_profile_config.set_value(
			"solo_race",
			"settings",
			previous if had_saved_race else null
		)

	return result
