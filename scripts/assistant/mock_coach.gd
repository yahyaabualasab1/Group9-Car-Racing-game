extends Node

signal request_started(id: int)
signal response_received(id: int, response: String)
signal request_failed(id: int, reason: String)
signal request_timed_out(id: int)
signal request_cancelled(id: int)

var sequence := 0
var pending := 0
var next_fault := ""
var delay := 0.85

func request(message: String, context: Dictionary) -> int:
	sequence += 1
	var id := sequence
	pending = id
	var fault := next_fault
	next_fault = ""
	_run.call_deferred(id,message,context.duplicate(true),fault)
	return id

func _run(id: int, message: String, context: Dictionary, fault: String) -> void:
	if id != pending:
		return
	request_started.emit(id)
	await get_tree().create_timer(delay if fault != "timeout" else delay * 2.0).timeout
	if id != pending:
		return
	pending = 0
	match fault:
		"error": request_failed.emit(id,_copy(context, "The demo service is unavailable. Try again."))
		"timeout": request_timed_out.emit(id)
		_: response_received.emit(id,_answer(message,context))

func cancel() -> void:
	if pending:
		var id := pending
		pending = 0
		request_cancelled.emit(id)

func _copy(context: Dictionary, key: String) -> String:
	var language: String = context.get("language", "en")
	if language != "en":
		var translation := TranslationServer.get_translation_object(language)
		if translation:
			var translated := str(translation.get_message(key))
			if not translated.is_empty():
				return translated
	return key

func _any(query: String, words: Array) -> bool:
	return words.any(func(word: String): return word in query)

func _answer(raw: String, context: Dictionary) -> String:
	var query := raw.to_lower()
	var selected: Dictionary = context.stats
	if _any(query, ["my car", "selected", "loadout", "سيارتي", "إحصائيات"]):
		return _copy(context, "%s in %s has Speed %d, Acceleration %d, Handling %d and Nitro %d. These are Garage ratings.") % [
			context.vehicle_name, _copy(context, context.paint), selected.SPEED, selected.ACCELERATION, selected.HANDLING, selected.NITRO]
	var drift := _any(query, ["drift", "الانجراف", "درفت"])
	if drift or _any(query, ["top speed", "fastest", "سرعتها", "أسرع", "سرعة قصوى"]):
		var metric := "HANDLING" if drift else "SPEED"
		var choice: Dictionary = context.vehicles[0]
		for car in context.vehicles:
			if car.stats[metric] > choice.stats[metric]:
				choice = car
		return _copy(context, "%s leads the current Garage in %s at %d. %s These ratings are comparison data for the UI preview.") % [
			choice.name, _copy(context, metric.to_lower()), choice.stats[metric], _copy(context, choice.description)]
	if _any(query, ["garage", "paint", "الجراج", "الطلاء"]):
		return _copy(context, "Open Garage, choose a vehicle card and paint finish, then confirm. The saved loadout appears in the Main Menu, race setup and 1v1 lobby.")
	if _any(query, ["1v1", "ready", "lobby", "1 ضد 1", "غرفة", "جاهز"]):
		return _copy(context, "Open Multiplayer to host a demo room or join NEON01. A host needs two connected, ready racers and valid race settings. Use Developer Mode to simulate an opponent when hosting.")
	if _any(query, ["circuit", "sprint", "time trial", "سباق الحلبة", "سباق الزمن", "السباق القصير"]):
		return _copy(context, "Circuit uses a lap count. Sprint shows point-to-point progress. Time Trial uses a clock, with an optional cap in solo. Each track lists supported modes.")
	if _any(query, ["nitro", "نيترو"]):
		return _copy(context, "In the HUD preview, the yellow Nitro meter shows reserve and activation. The preview simulates drain and recharge automatically.")
	if _any(query, ["hard", "difficult", "الأصعب", "أصعب"]):
		for track in context.tracks:
			if track.difficulty == "HARD":
				return _copy(context, "%s is rated Hard. %s") % [track.name,_copy(context, track.description)]
	for track in context.tracks:
		if track.name.to_lower() in query:
			var key := "%s is rated %s. %s For Neon District's long straights, a strong Speed rating is a sensible starting point." if track.id == "neon_district" else "%s is rated %s. %s"
			return _copy(context, key) % [track.name, _copy(context, track.difficulty), _copy(context, track.description)]
	if _any(query, ["track", "حلبات", "حلبة"]):
		var lines := PackedStringArray()
		for track in context.tracks:
			lines.append("%s (%s)" % [track.name, _copy(context, track.difficulty)])
		return _copy(context, "The current concept previews are %s.") % ", ".join(lines)
	if _any(query, ["tip", "performance", "improve", "أحسّن", "نصائح"]):
		return _copy(context, "Compare Speed for straights, Acceleration for launch, and Handling for tight routes. Try those combinations in Race Configuration to see the track and loadout information together.")
	return _copy(context, "This local demonstration can answer questions about the Garage, tracks, race modes, Nitro display and 1v1 lobby. A full AI service will be integrated separately.")

