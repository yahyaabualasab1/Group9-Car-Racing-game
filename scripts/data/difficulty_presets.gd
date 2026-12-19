@tool
extends RefCounted

const LEVELS := [
	{
		"id": "easy",
		"track_id": "neon_district",
		"title": "LEVEL 01  /  EASY",
		"laps": 1,
		"lap_label": "1 LAP",
		"limit_label": "NO TIME LIMIT"
	},
	{
		"id": "medium",
		"track_id": "port_after_dark",
		"title": "LEVEL 02  /  MEDIUM",
		"laps": 3,
		"lap_label": "3 LAPS",
		"limit_label": "60 SECONDS"
	},
	{
		"id": "hard",
		"track_id": "midnight_ridge",
		"title": "LEVEL 03  /  HARD",
		"laps": 3,
		"lap_label": "3 LAPS",
		"limit_label": "60 SECONDS"
	},
	{
		"id": "extreme",
		"track_id": "neon_chaos",
		"title": "LEVEL 04  /  EXTREME",
		"laps": 5,
		"lap_label": "5 LAPS",
		"limit_label": "55 SECONDS",
		"seconds": 55,
		"ai_lap_seconds": 10.25
	},
]


static func by_id(id: String) -> Dictionary:
	for level: Dictionary in LEVELS:
		if level.id == id:
			return level
	return {}
