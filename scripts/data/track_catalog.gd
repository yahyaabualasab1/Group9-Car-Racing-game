extends RefCounted

const TRACKS := [
	{
		"id": "neon_district", "name": "NEON DISTRICT", "environment": "CITY STREETS",
		"difficulty": "EASY", "accent": Color("#52efff"), "art": "res://assets/tracks/neon_district.png",
		"description": "Long straights and sweeping corners thread through the city's neon avenues.",
		"modes": ["circuit", "time_trial"],
		"route": [Vector2(.12,.73), Vector2(.18,.31), Vector2(.41,.18), Vector2(.80,.23), Vector2(.88,.41),
			Vector2(.69,.59), Vector2(.48,.59), Vector2(.34,.82), Vector2(.12,.73)]
	},
	{
		"id": "port_after_dark", "name": "PORT AFTER DARK", "environment": "INDUSTRIAL HARBOR",
		"difficulty": "MEDIUM", "accent": Color("#ffb463"), "art": "res://assets/tracks/port_after_dark.png",
		"description": "Technical turns between shipping stacks reward clean exits and late braking.",
		"modes": ["circuit", "sprint", "time_trial"],
		"route": [Vector2(.12,.76), Vector2(.13,.27), Vector2(.38,.27), Vector2(.41,.49), Vector2(.61,.49),
			Vector2(.61,.17), Vector2(.88,.19), Vector2(.88,.69), Vector2(.69,.81), Vector2(.12,.76)],
		"sprint_route": [Vector2(.12,.76), Vector2(.13,.27), Vector2(.38,.27), Vector2(.41,.49), Vector2(.61,.49),
			Vector2(.61,.17), Vector2(.88,.19), Vector2(.88,.69)]
	},
	{
		"id": "midnight_ridge", "name": "MIDNIGHT RIDGE", "environment": "MOUNTAIN HIGHWAY",
		"difficulty": "HARD", "accent": Color("#fd91bc"), "art": "res://assets/tracks/midnight_ridge.png",
		"description": "Sharp switchbacks cut across the ridge. The downhill run leaves little room for mistakes.",
		"modes": ["sprint", "time_trial"],
		"route": [Vector2(.08,.75), Vector2(.26,.61), Vector2(.58,.63), Vector2(.78,.54), Vector2(.72,.39),
			Vector2(.42,.46), Vector2(.28,.32), Vector2(.41,.17), Vector2(.65,.22), Vector2(.91,.11)]
	}
]

# Fixed Extreme preset shared by solo and lobby circuits.
const CHAOS := {
	"id": "neon_chaos", "name": "NEON CHAOS", "environment": "NIGHT GRID",
	"difficulty": "EXTREME", "accent": Color("#c477ff"),
	"art": "res://assets/tracks/neon_chaos.svg",
	"description": "Take the roundabout and dodge moving gates, timed blasts and ice.",
	"modes": []
}

static func by_id(track_id: String) -> Dictionary:
	if track_id == CHAOS.id:
		return CHAOS
	for track in TRACKS:
		if track.id == track_id:
			return track
	return {}

