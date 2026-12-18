extends Node
## Reads the AI commentary aloud with the operating system's text-to-speech
## (Windows SAPI, macOS, Linux speech-dispatcher). Free, offline, no extra API.
## AIClient adds it as a child. Turn it off with  -- --ai-voice=off
## Needs Project Settings > Audio > General > Text To Speech (enabled in project.godot).

var enabled := true
var volume := 90          # 0-100
var _voice_en := ""
var _voice_ar := ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--ai-voice=off":
			enabled = false
	if not _available():
		enabled = false
		return
	_voice_en = _pick_voice("en")
	_voice_ar = _pick_voice("ar")
	var parent := get_parent()
	parent.commentary_received.connect(_on_commentary)
	parent.race_summary_received.connect(func(result: Dictionary): say(str(result.get("headline", "")), 3))


func _available() -> bool:
	return DisplayServer.get_name() != "headless" \
		and bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)) \
		and not DisplayServer.tts_get_voices().is_empty()


func _pick_voice(lang: String) -> String:
	var fallback := ""
	for v in DisplayServer.tts_get_voices():
		var code := str(v.get("language", "")).replace("-", "_").to_lower()
		if not code.begins_with(lang):
			continue
		if lang != "en" or code.begins_with("en_us") or code.begins_with("en_gb"):
			return str(v.get("id", ""))
		if fallback.is_empty():
			fallback = str(v.get("id", ""))
	return fallback


func _on_commentary(line: String, excitement: int) -> void:
	say(line, excitement)


## Big moments (excitement 3) cut in; smaller lines are skipped while the voice is
## still talking, so it never falls behind the race.
func say(text: String, excitement: int = 1) -> void:
	if not enabled or text.strip_edges().is_empty() or AudioServer.is_bus_mute(0):
		return
	var arabic := AIClient.language() == "ar"
	if arabic and _voice_ar.is_empty():
		return  # no Arabic voice installed: an English voice would mangle Arabic text
	var voice := _voice_ar if arabic else _voice_en
	if voice.is_empty():
		voice = str(DisplayServer.tts_get_voices()[0].get("id", ""))
	var speaking := DisplayServer.tts_is_speaking()
	if speaking and excitement < 3:
		return
	var rate := 1.15 if excitement >= 3 else 1.05
	var pitch := 1.1 if excitement >= 3 else 1.0
	DisplayServer.tts_speak(text, voice, volume, pitch, rate, 0, speaking)
