extends RefCounted

const TRACKS := preload("res://scripts/data/track_catalog.gd")
const LOBBY := preload("res://scripts/lobby/lobby_limits.gd")
const DIFFICULTY := preload("res://scripts/data/difficulty_presets.gd")

const SOLO := "solo"
const MULTIPLAYER := "multiplayer"

const MODES := {
	"circuit": "Circuit Race",
	"sprint": "Sprint Race",
	"time_trial": "Time Trial"
}

const LAPS := [1, 2, 3, 5]
const LIMITS := [0, 180, 300, 600]

static func supported(track: Dictionary, mode: String, context: String) -> bool:
	if context == MULTIPLAYER:
		return not track.is_empty() and mode == "circuit"

	return mode in track.get("modes", [])


static func defaults(context: String) -> Dictionary:
	return build(TRACKS.TRACKS[0].id, "circuit", 3, 0, context)


static func build(track_id: String, mode_id: String, laps: int, limit: int, context: String) -> Dictionary:
	var online: bool = context == MULTIPLAYER

	if online:
		mode_id = "circuit"
		laps = 1 if track_id == "neon_district" else 3

	var settings := {
		"track_id": track_id,
		"mode_id": mode_id,
		"laps": laps if mode_id == "circuit" else null,
		"time_limit_seconds": limit if mode_id == "time_trial" else null,
		"entry_context": context,
		"min_players": LOBBY.MIN_PLAYERS if online else 1,
		"max_players": LOBBY.MAX_PLAYERS if online else 1
	}

	if online and track_id == TRACKS.CHAOS.id:
		var level := DIFFICULTY.by_id("extreme")
		settings.difficulty_id = level.id
		settings.laps = level.laps
		settings.time_limit_seconds = level.seconds
	settings.valid = is_valid(settings, context)
	return settings


static func fixed_preview(level: Dictionary) -> Dictionary:
	var settings := build(level.track_id, "circuit", level.laps, 0, SOLO)
	settings.difficulty_id = level.id
	settings.time_limit_seconds = level.get("seconds")
	settings.valid = is_valid(settings, SOLO)
	return settings


static func is_valid(settings: Dictionary, context: String) -> bool:
	if context not in [SOLO, MULTIPLAYER] or settings.get("entry_context") != context:
		return false

	var online: bool = context == MULTIPLAYER

	if settings.get("min_players") != (LOBBY.MIN_PLAYERS if online else 1) or settings.get("max_players") != (LOBBY.MAX_PLAYERS if online else 1):
		return false

	var track := TRACKS.by_id(str(settings.get("track_id", "")))
	var mode: String = str(settings.get("mode_id", ""))

	if online:
		if not supported(track, mode, context):
			return false
		if track.id == TRACKS.CHAOS.id:
			var extreme := DIFFICULTY.by_id("extreme")
			return (settings.get("difficulty_id") == extreme.id
				and settings.get("laps") == extreme.laps
				and settings.get("time_limit_seconds") == extreme.seconds)

		var expected_laps: int = 1 if settings.track_id == "neon_district" else 3

		return (
			not settings.has("difficulty_id")
			and settings.get("laps") == expected_laps
			and settings.has("time_limit_seconds")
			and settings.time_limit_seconds == null
		)

	if settings.has("difficulty_id"):
		var level := DIFFICULTY.by_id(str(settings.difficulty_id))

		return (
			context == SOLO
			and not level.is_empty()
			and mode == "circuit"
			and track.get("id") == level.track_id
			and settings.get("laps") == level.laps
			and settings.has("time_limit_seconds")
			and settings.time_limit_seconds == level.get("seconds")
		)

	if not supported(track, mode, context) or not settings.has("laps") or not settings.has("time_limit_seconds"):
		return false

	var laps: Variant = settings.laps
	var limit: Variant = settings.time_limit_seconds

	match mode:
		"circuit":
			return typeof(laps) == TYPE_INT and laps in LAPS and limit == null
		"sprint":
			return laps == null and limit == null
		"time_trial":
			return laps == null and typeof(limit) == TYPE_INT and limit in LIMITS

	return false


static func duration_label(seconds: int) -> String:
	return TranslationServer.translate("Unlimited") if seconds == 0 else TranslationServer.translate("%d min") % (seconds / 60.0)


static func mode_detail(settings: Dictionary) -> String:
	match settings.mode_id:
		"circuit":
			if TranslationServer.get_locale() == "ar":
				return "اللفات %d" % settings.laps

			return "%d LAP%s" % [
				settings.laps,
				"" if settings.laps == 1 else "S"
			]

		"sprint":
			return TranslationServer.translate("POINT TO POINT")

		"time_trial":
			return duration_label(settings.time_limit_seconds).to_upper()

	return ""


static func summary(settings: Dictionary) -> String:
	var track := TRACKS.by_id(settings.track_id)

	return "%s   /   %s   /   %s" % [
		track.name,
		TranslationServer.translate(MODES[settings.mode_id].to_upper()),
		mode_detail(settings)
	]
