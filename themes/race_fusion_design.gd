extends RefCounted
## Shared RACE FUSION UI tokens and reusable control styling.

const BACKGROUND := Color("#090B12")
const SURFACE := Color("#141923")
const SURFACE_RAISED := Color("#1B2230")
const PRIMARY := Color("#F5F500")
const CYAN := Color("#00E5FF")
const TEXT := Color("#F4F6FA")
const MUTED := Color("#9299A8")
const OUTLINE := Color(0.78, 0.86, 1.0, 0.14)
const FONT_DISPLAY := 42
const FONT_TITLE := 58
const FONT_BODY := 16
const FONT_CAPTION := 12

const SPACE_UNIT := 8

static func button_style(variant: StringName, state: StringName) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10

	if variant == &"primary":
		match state:
			&"hover":
				style.bg_color = Color("#FFFF52")
				style.border_color = Color("#FFFFA3")
				style.shadow_color = Color(0.96, 0.96, 0.0, 0.22)
				style.shadow_size = 16
				style.shadow_offset = Vector2(0, 4)
			&"pressed":
				style.bg_color = Color("#D6D600")
				style.border_color = Color("#FFFFFF", 0.7)
				style.border_width_left = 1
				style.border_width_top = 1
				style.border_width_right = 1
				style.border_width_bottom = 1
			_:
				style.bg_color = PRIMARY
				style.border_color = Color("#FFFF75")
				style.shadow_color = Color(0.96, 0.96, 0.0, 0.12)
				style.shadow_size = 9
				style.shadow_offset = Vector2(0, 3)
		return style

	match state:
		&"hover":
			style.bg_color = Color("#1A2937")
			style.border_color = Color(0.0, 0.89, 1.0, 0.88)
			style.shadow_color = Color(0.0, 0.89, 1.0, 0.13)
			style.shadow_size = 12
			style.shadow_offset = Vector2(0, 3)
		&"pressed":
			style.bg_color = Color("#101722")
			style.border_color = CYAN
			style.border_width_left = 2
			style.border_width_top = 2
			style.border_width_right = 2
			style.border_width_bottom = 2
		_:
			style.bg_color = Color(0.075, 0.085, 0.115, 0.96)
			style.border_color = OUTLINE
			style.border_width_left = 1
			style.border_width_top = 1
			style.border_width_right = 1
			style.border_width_bottom = 1
	return style

static func focus_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = CYAN
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	return style
