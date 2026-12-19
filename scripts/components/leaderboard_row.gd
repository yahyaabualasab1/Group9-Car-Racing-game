extends Panel

const UI := preload("res://scripts/hud/hud_theme.gd")
const CARS := preload("res://scripts/data/vehicle_catalog.gd")

func present(racer: Dictionary, local_id: String, winner_id: String) -> void:
	var color := UI.DESIGN.PRIMARY if racer.player_id == winner_id else UI.DESIGN.CYAN
	$Avatar.accent = color
	$Avatar.queue_redraw()
	var rank: Variant = racer.get("rank")
	var marker := tr(" • YOU" if racer.player_id == local_id else " • OPPONENT")
	$Driver.text = ("%s  " % UI.ordinal(rank) if rank != null else "") + racer.username + marker
	$Driver.add_theme_color_override("font_color", color)
	$Vehicle.text = CARS.by_id(racer.vehicle_id).name
	var status := "DISCONNECTED · DNF" if racer.get("disconnected", false) else str(racer.get("finish_status", "DNF")).to_upper()
	$Status.text = status
	$Status.add_theme_color_override("font_color", UI.DESIGN.CYAN if status == "FINISHED" else Color("#ffba8b"))
	var time: Variant = racer.get("finish_time_seconds")
	var gap: Variant = racer.get("gap_seconds")
	var best: Variant = racer.get("best_lap_seconds")
	$Timing.text = (UI.timecode(time) if time != null else "—") + ("   /   +%.2fs" % gap if gap != null else "")
	if best != null:
		$Timing.text += tr("   /   BEST ") + UI.timecode(best)
