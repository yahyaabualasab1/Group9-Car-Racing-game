@tool
extends Node
## Styling only. All labels, tweens, bindings and draw methods stay live.
const CONDENSED := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const PANELS := ["RacePosition","LapCounter","RaceProgress","RaceTimer","TrackMap",
	"SpeedAndNitro","Notifications","Countdown"]
@export var preview_color := Color("#18e9ff"):
	set(value):
		preview_color = value
		if is_node_ready() and Engine.is_editor_hint():
			dress(get_parent(), value)

func _ready() -> void:
	if Engine.is_editor_hint():
		dress(get_parent(), preview_color)

func _panel(accent: Color, edge: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#060f20f4").lerp(Color(accent,0.96),0.035)
	style.border_color = accent
	style.set_border_width(SIDE_LEFT if edge==0 else SIDE_TOP,3)
	style.set_corner_radius_all(5)
	style.corner_radius_bottom_right = 17
	style.shadow_size = 7
	style.shadow_color = Color("#02071488")
	style.shadow_offset = Vector2(0,3)
	return style

func _type(label: Control, pixels: int, color: Color, narrow := false) -> void:
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",color)
	if narrow:
		var face: Font = CONDENSED if Engine.is_editor_hint() else GameSettings.localized_font(CONDENSED)
		label.add_theme_font_override("font",face)

func dress(hud: CanvasLayer, accent: Color, template: Control = null) -> void:
	var root: Control = hud.get_node("Surface")
	if template:
		for key in PANELS + ["TimePolicy","Context","Pause"]:
			var source: Control = template.get_node(key)
			var target: Control = root.get_node(key)
			for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
				target.set_anchor(side,source.get_anchor(side),false,true)
			for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
				target.set_offset(side,source.get_offset(side))
	for key in PANELS:
		var item: Panel = root.get_node(key)
		item.add_theme_stylebox_override("panel",_panel(accent,0 if key in ["RacePosition","LapCounter","RaceProgress"] else 1))
		if item.has_node("Value"):
			var title: Label = item.get_node("Caption")
			var value: Label = item.get_node("Value")
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_type(title,21,accent.lightened(0.34),true)
			_type(value,32 if key=="RaceTimer" else 33,Color("#f4faff"))
			title.offset_top = 3
			value.offset_top = 26
	var context: Label = root.get_node("Context")
	context.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_type(context,20,Color("#def0fa"),true)
	_type(root.get_node("TimePolicy"),21,accent.lightened(0.35),true)
	for label in [context,root.get_node("TimePolicy")]:
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color("#060f20db")
		strip.content_margin_left = 7
		strip.content_margin_right = 7
		strip.set_corner_radius_all(5)
		label.add_theme_stylebox_override("normal",strip)
	_type(root.get_node("TrackMap/Caption"),19,accent,true)
	_type(root.get_node("TrackMap/TrackName"),18,Color("#eaf8ff"))
	_type(root.get_node("Notifications/Headline"),29,Color("#f2fc69"))
	_type(root.get_node("Notifications/Detail"),20,accent.lightened(0.3),true)
	_type(root.get_node("Countdown/Detail"),20,accent,true)
	root.get_node("Countdown/Headline").add_theme_font_size_override("font_size",76)
	root.get_node("Countdown/Detail").offset_top = -48
	if Engine.is_editor_hint():
		root.get_node("RacePosition/Value").add_theme_font_size_override("font_size",24)
	var pause: Button = root.get_node("Pause")
	pause.add_theme_stylebox_override("normal",_panel(accent,0))
	_type(pause,18,Color.WHITE)
	var meter := root.get_node("SpeedAndNitro/Speedometer")
	meter.position = Vector2(9,11)
	_type(meter.get_node("SpeedValue"),53,Color.WHITE)
	meter.get_node("SpeedValue").position.y = 30
	meter.get_node("SpeedUnit").position.y = 111
	var nitro := root.get_node("SpeedAndNitro/NitroBar")
	nitro.position = Vector2(16,173)
	nitro.get_node("Status").position.y = -7
	nitro.get_node("Percentage").position.y = -8
	_type(nitro.get_node("Status"),18,Color("#f5f500"),true)
	_type(nitro.get_node("Percentage"),17,Color.WHITE)
	var map := root.get_node("TrackMap/Minimap")
	map.local_color = Color("#f4ff4e")
	map.opponent_color = Color("#35e9ff")
	var grid := StyleBoxFlat.new()
	grid.bg_color = Color(accent,0.05)
	grid.border_color = Color(accent,0.22)
	grid.set_border_width_all(1)
	grid.set_corner_radius_all(4)
	if not map.draw.is_connected(_draw_map_border):
		map.draw.connect(_draw_map_border.bind(map,grid))
	map.queue_redraw()
	if template:
		for id in hud.markers:
			var marker = hud.markers[id]
			var tag := _panel(map.local_color if id == hud.current.local_id else map.opponent_color,0)
			tag.set_corner_radius_all(4)
			tag.content_margin_left = 10
			tag.content_margin_right = 9
			tag.content_margin_top = 2
			tag.content_margin_bottom = 2
			marker.add_theme_stylebox_override("panel",tag)
			_type(marker.caption,19,Color.WHITE,true)

static func _draw_map_border(map: Control, grid: StyleBoxFlat) -> void:
	map.draw_style_box(grid,Rect2(Vector2.ZERO,map.size))
