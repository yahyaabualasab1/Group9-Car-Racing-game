extends Node
## Owns the two music decks and a bounded SFX pool. GameSettings owns bus gain.

const MUSIC := {
	"menu": preload("res://assets/audio/music/night_grid.wav"),
	"race": preload("res://assets/audio/music/redline.wav"),
	"results": preload("res://assets/audio/music/afterglow.wav"),
}
const CUES := ["hover", "press", "navigation", "confirm", "open", "close", "error", "success",
	"vehicle", "paint", "copy", "join", "ready", "countdown", "notification", "finish", "victory", "defeat", "message"]

var decks: Array[AudioStreamPlayer] = []
var voices: Array[AudioStreamPlayer] = []
var current := ""
var active := 1
var fade: Tween
var next_voice := 0
var streams: Dictionary = {}
var last_cue: Dictionary = {}
var previous_track := ""
var shutting_down := false

func _ready() -> void:
	for index in range(2):
		decks.append(_player(&"Music"))
	for index in range(6):
		voices.append(_player(&"SFX"))
	for cue in CUES:
		streams[cue] = load("res://assets/audio/sfx/%s.wav" % cue)

func _player(output: StringName) -> AudioStreamPlayer:
	var channel := AudioStreamPlayer.new()
	channel.bus = output
	add_child(channel)
	return channel

func score(section: String) -> void:
	if shutting_down or section == current or section not in MUSIC:
		return
	previous_track = current
	current = section
	if fade:
		fade.kill()
	var outgoing := decks[active]
	active = 1 - active
	var incoming := decks[active]
	incoming.stop()
	var loop: AudioStreamWAV = MUSIC[section].duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(round(loop.get_length() * loop.mix_rate))
	incoming.stream = loop
	incoming.volume_db = -48.0
	if DisplayServer.get_name() == "headless":
		return
	incoming.play()
	fade = create_tween().set_parallel()
	fade.tween_property(incoming, "volume_db", -10.0, 0.65).set_trans(Tween.TRANS_SINE)
	fade.tween_property(outgoing, "volume_db", -48.0, 0.65).set_trans(Tween.TRANS_SINE)
	fade.chain().tween_callback(outgoing.stop)

func cue(key: String) -> void:
	if shutting_down or not streams.has(key):
		return
	var now := Time.get_ticks_msec()
	if now - int(last_cue.get(key, -1000)) < (125 if key == "hover" else 65):
		return
	last_cue[key] = now
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stop()
	voice.stream = streams[key]
	voice.volume_db = -22.0 if key == "hover" else -11.0
	if DisplayServer.get_name() != "headless":
		voice.play()

func stop_and_flush() -> void:
	shutting_down = true
	if fade:
		fade.kill()
	for channel in decks + voices:
		channel.stop()
	await get_tree().create_timer(0.15, true).timeout

func quit_game() -> void:
	if not shutting_down:
		await stop_and_flush()
		get_tree().quit()

