extends Node

const PATH := "user://settings.cfg"
const SIZES := [Vector2i(1280,720), Vector2i(1440,810), Vector2i(1920,1080)]
const LIMITS := [0, 30, 60, 120, 144]
const KEYS := {"race_accelerate": KEY_W, "race_brake": KEY_S, "race_steer_left": KEY_A,
	"race_steer_right": KEY_D, "race_nitro": KEY_SHIFT, "race_handbrake": KEY_SPACE, "race_pause": KEY_ESCAPE}
const DEFAULTS := {"master": 100, "music": 75, "sfx": 85, "mute": false, "quality": 2, "particles": 2,
	"glow": 75, "animate": true, "motion": true, "vsync": true, "fps": 0, "fullscreen": false,
	"resolution": Vector2i(1440,810), "language": "en", "keys": KEYS}
signal changed
var saved: Dictionary
var live: Dictionary
var arabic_font: Font = preload("res://assets/fonts/NotoSansArabic.ttf")
var font_cache: Dictionary = {}

func _ready() -> void:
	get_tree().node_added.connect(_schedule_font)
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	saved = read_settings()
	apply_runtime(saved)
	if FileAccess.file_exists(PATH):
		apply_display.call_deferred(saved)

func read_settings() -> Dictionary:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return DEFAULTS.duplicate(true)
	return validate(file.get_value("preferences", "settings", {}))

func validate(input: Variant) -> Dictionary:
	var data := DEFAULTS.duplicate(true)
	if not input is Dictionary:
		return data
	for key in data:
		if input.has(key) and typeof(input[key]) == typeof(data[key]) and key != "keys":
			data[key] = input[key]
	for key in ["master", "music", "sfx", "glow"]:
		data[key] = clampi(data[key], 0, 100)
	data.quality = clampi(data.quality, 0, 3)
	data.particles = clampi(data.particles, 0, 3)
	for pair in [["resolution",SIZES], ["fps",LIMITS], ["language",["en","ar"]]]:
		if data[pair[0]] not in pair[1]:
			data[pair[0]] = DEFAULTS[pair[0]]
	var bindings: Variant = input.get("keys", {})
	if bindings is Dictionary:
		var checked := {}
		for action in KEYS:
			var code: Variant = bindings.get(action, KEYS[action])
			if typeof(code) != TYPE_INT or code <= 0 or OS.get_keycode_string(code).is_empty() or (code == KEY_ESCAPE and action != "race_pause") or code in checked.values():
				return data
			checked[action] = code
		data.keys = checked
	return data

func commit(data: Dictionary) -> Error:
	var clean := validate(data)
	var file := ConfigFile.new()
	file.set_value("preferences", "settings", clean)
	var outcome := file.save(PATH)
	if outcome == OK:
		saved = clean
		apply_runtime(saved)
	return outcome

func apply_runtime(data: Dictionary) -> void:
	live = data.duplicate(true)
	preview_audio(data)
	Engine.max_fps = data.fps
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED)
	for action in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var key := InputEventKey.new()
		key.physical_keycode = data.keys[action]
		InputMap.action_add_event(action, key)
	TranslationServer.set_locale(data.language)
	changed.emit()

func preview_audio(data: Dictionary) -> void:
	for pair in [["Master","master"],["Music","music"],["SFX","sfx"]]:
		var index := AudioServer.get_bus_index(pair[0])
		var volume := float(data[pair[1]]) / 100.0
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, volume)))
		AudioServer.set_bus_mute(index, volume == 0 or (pair[0] == "Master" and data.mute))

func window_snapshot() -> Dictionary:
	var window := get_tree().root
	return {"mode":window.mode,"size":window.size,"position":window.position}

func apply_display(data: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var window := get_tree().root
	window.mode = Window.MODE_FULLSCREEN if data.fullscreen else Window.MODE_WINDOWED
	if not data.fullscreen:
		window.size = windowed_size(data.resolution)
		var area := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.position = area.position + (area.size - window.size) / 2

func windowed_size(requested: Vector2i) -> Vector2i:
	var usable := DisplayServer.screen_get_usable_rect(get_tree().root.current_screen).size - Vector2i(20,65)
	var factor := minf(1.0, minf(float(usable.x) / requested.x, float(usable.y) / requested.y))
	return Vector2i(Vector2(requested) * maxf(0.25, factor))

func restore_display(snapshot: Dictionary) -> void:
	if DisplayServer.get_name() == "headless" or snapshot.is_empty():
		return
	var window := get_tree().root
	window.mode = snapshot.mode
	if snapshot.mode == Window.MODE_WINDOWED:
		window.size = snapshot.size
		window.position = snapshot.position


func _schedule_font(node: Node) -> void:
	if node is Label or node is Button or node is LineEdit or node is TextEdit:
		_apply_font.call_deferred(node.get_instance_id())

func _apply_font(id: int) -> void:
	var node := instance_from_id(id) as Control
	if node == null or not node.is_inside_tree():
		return
	node.add_theme_font_override("font", localized_font(node.get_theme_font("font")))

func localized_font(original: Font) -> Font:
	if original == arabic_font or font_cache.values().has(original):
		return original
	if not font_cache.has(original):
		var font := FontVariation.new()
		font.base_font = original
		font.fallbacks = [arabic_font]
		font_cache[original] = font
	return font_cache[original]
