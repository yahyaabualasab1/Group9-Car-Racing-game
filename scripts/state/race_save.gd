extends Node

const PATH := "user://race_records.cfg"

var records: Dictionary = {}


func _ready() -> void:
	load_records()
	print("LOADED RACE RECORDS: ", records)

func load_records() -> void:
	var file := ConfigFile.new()

	if file.load(PATH) == OK:
		records = file.get_value("races", "records", {})
	else:
		records = {}


func save_records() -> void:
	var file := ConfigFile.new()

	file.set_value("races", "records", records)

	var error := file.save(PATH)

	if error == OK:
		print("Race records saved successfully")
	else:
		push_error("Failed to save race records")


func get_record(track_id: String) -> Dictionary:
	return records.get(track_id, {})
	
	
func record_race(result: Dictionary) -> void:
	var track_id: String = result.get("track_id", "")

	if track_id.is_empty():
		return

	var record: Dictionary = records.get(track_id, {
		"wins": 0,
		"losses": 0,
		"best_time": INF,
		"best_lap": INF,
		"top_speed": 0.0
	})

	var won: bool = result.get("winner_id", "") == result.get("local_id", "")

	if won:
		record["wins"] += 1
		record["best_time"] = minf(
			record["best_time"],
			result.get("elapsed", INF)
		)
	else:
		record["losses"] += 1

	record["top_speed"] = maxf(
		record["top_speed"],
		result.get("peak_speed", 0.0)
	)

	for racer in result.get("rankings", []):
		if racer.get("player_id") == result.get("local_id"):
			var best_lap = racer.get("best_lap_seconds")

			if best_lap != null:
				record["best_lap"] = minf(
					record["best_lap"],
					float(best_lap)
				)

	records[track_id] = record
	save_records()

	print("Saved race record: ", track_id, " ", record)
