extends RefCounted
const VEHICLES := preload("res://scripts/data/vehicle_catalog.gd")
const TRACKS := preload("res://scripts/data/track_catalog.gd")

static func build() -> Dictionary:
	var vehicle := VEHICLES.by_id(UIState.selected_vehicle_id)
	var race := UIState.solo_race()
	var tracks: Array[Dictionary] = []
	for track in TRACKS.TRACKS:
		tracks.append({"id":track.id,"name":track.name,"description":track.description,"difficulty":track.difficulty,"modes":track.modes.duplicate()})
	var cars: Array[Dictionary] = []
	for item in VEHICLES.VEHICLES:
		cars.append({"id":item.id,"name":item.name,"stats":item.stats.duplicate(),"description":item.description})
	return {"game":"RACE FUSION","vehicle_id":vehicle.id,"vehicle_name":vehicle.name,"stats":vehicle.stats.duplicate(),
		"paint":VEHICLES.paint_by_id(UIState.selected_color_id).name,"track":race.track_id,
		"mode":race.mode_id,"vehicles":cars,"tracks":tracks,"screen":"ai_assistant","language":GameSettings.saved.language,
		"features":["Garage paint preview","Scripted race HUD","Local 1v1 lobby and rematch"]}

