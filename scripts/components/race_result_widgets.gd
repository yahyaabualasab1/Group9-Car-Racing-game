extends RefCounted
## Factories for independent result cards, rows, status, statistics and showcase.
const UI := preload("res://scripts/hud/hud_theme.gd")
const CARS := preload("res://scripts/data/vehicle_catalog.gd")
const PREVIEW := preload("res://scripts/components/lobby_player_card.gd")
const AVATAR := preload("res://scripts/components/racing_avatar.gd")
const CYAN := Color("#00e5ff")
const YELLOW := Color("#f5f500")

static func panel() -> Panel:
	var node := Panel.new()
	node.add_theme_stylebox_override("panel", UI.surface(Color("#101827f5"), Color("#4c6480")))
	return node

static func status(row: Dictionary) -> Label:
	var copy := "DISCONNECTED · DNF" if row.get("disconnected", false) else str(row.get("finish_status", "DNF")).to_upper()
	return UI.label(copy, 20, CYAN if copy == "FINISHED" else Color("#ffba8b"))

static func row(parent: Control, racer: Dictionary, y: float, local_id: String, winner_id: String) -> void:
	var card := panel()
	UI.place(parent, card, Rect2(0, y, 700, 144))
	var winning: bool = racer.player_id == winner_id
	var color := YELLOW if winning else CYAN
	var helmet := AVATAR.new()
	helmet.accent = color
	UI.place(card, helmet, Rect2(18, 21, 62, 62))
	var rank: Variant = racer.get("rank")
	var marker := TranslationServer.translate(" • YOU" if racer.player_id == local_id else " • OPPONENT")
	UI.place(card, UI.label(("%s  " % UI.ordinal(rank) if rank != null else "") + racer.username + marker, 30, color), Rect2(92, 12, 580, 39))
	UI.place(card, UI.label(CARS.by_id(racer.vehicle_id).name, 22), Rect2(93, 53, 550, 31))
	UI.place(card, status(racer), Rect2(24, 103, 245, 29))
	var time: Variant = racer.get("finish_time_seconds")
	var gap: Variant = racer.get("gap_seconds")
	var best: Variant = racer.get("best_lap_seconds")
	var figures := (UI.timecode(time) if time != null else "—") + ("   /   +%.2fs" % gap if gap != null else "")
	if best != null:
		figures += str(TranslationServer.translate("   /   BEST ")) + UI.timecode(best)
	var timing := UI.label(figures, 21)
	timing.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI.place(card, timing, Rect2(267, 103, 407, 29))

static func showcase(parent: Control, racer: Dictionary, winner: bool) -> void:
	var label := UI.label(str(TranslationServer.translate("WINNER  /  " if winner else "LOADOUT  /  ")) + racer.username, 34, YELLOW if winner else CYAN)
	UI.place(parent, label, Rect2(38, 22, 930, 44))
	var vehicle := CARS.by_id(racer.vehicle_id)
	UI.place(parent, UI.label("%s   /   %s" % [vehicle.name, TranslationServer.translate(CARS.paint_by_id(racer.paint_id).name)], 24), Rect2(40, 72, 920, 38))
	var light := PREVIEW.vehicle_stage(true)
	UI.place(parent, light, Rect2(25, 125, 990, 404))
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	PREVIEW.show_vehicle(art, racer.vehicle_id, racer.paint_id)
	UI.place(parent, art, Rect2(38, 115, 960, 434))
	if not GameSettings.live.motion:
		return
	art.modulate.a = 0
	art.create_tween().tween_property(art, "modulate:a", 1.0, 0.52)

static func stats(parent: Control, items: Array) -> void:
	var tall := parent.size.y > 350
	if tall:
		UI.place(parent, UI.label("RACE TELEMETRY", 32, CYAN), Rect2(28, 30, 630, 44))
	for index in range(items.size()):
		var item: Array = items[index]
		var x := 25 + (index % 2) * 343
		@warning_ignore("integer_division")
		var y := (102 if tall else 10) + (index / 2) * (135 if tall else 76)
		UI.place(parent, UI.label(item[0], 23 if tall else 21, Color("#a7c9e9")), Rect2(x, y, 310, 29))
		UI.place(parent, UI.label(item[1], 48 if tall else 32), Rect2(x, y + 29, 310, 55 if tall else 39))

