extends RefCounted

const DESIGN := preload("res://themes/race_fusion_design.gd")
const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")

static func label(copy: String, points: int, color: Color = DESIGN.TEXT) -> Label:
	var node := Label.new()
	node.text = copy
	node.text_direction = Control.TEXT_DIRECTION_AUTO
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font", FONT)
	node.add_theme_font_size_override("font_size", points)
	node.add_theme_color_override("font_color", color)
	return node

static func surface(color := Color("#0a1021e8"), edge := Color("#55728c")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style

static func place(parent: Control, child: Control, box: Rect2) -> void:
	parent.add_child(child)
	child.position = box.position
	child.size = box.size

static func ordinal(value: int) -> String:
	if value % 100 in [11, 12, 13]:
		return "%dTH" % value
	return "%d%s" % [value, {1: "ST", 2: "ND", 3: "RD"}.get(value % 10, "TH")]

static func timecode(seconds: float) -> String:
	var centiseconds := int(maxf(seconds, 0.0) * 100.0)
	@warning_ignore("integer_division")
	return "%02d:%02d.%02d" % [centiseconds / 6000, (centiseconds / 100) % 60, centiseconds % 100]

