extends "res://scripts/components/player_card.gd"
## Full-size presentation of the shared player card for the versus layout.

const DESIGN := preload("res://themes/race_fusion_design.gd")
const AVATAR := preload("res://scripts/components/racing_avatar.gd")
const VEHICLES := preload("res://scripts/data/vehicle_catalog.gd")
const SHADER := preload("res://scripts/components/vehicle_paint.gdshader")
const BOLD := preload("res://assets/fonts/Rajdhani-Bold.ttf")

var identity: Label
var details: Label
var art: TextureRect
var light_stage: TextureRect
var vehicle_name: Label
var indicator: PlayerStatusIndicator
var avatar: Control
var slot_mark: Label
var slot_invite: Button
var waiting := false
var previous_id := ""
var previous_status := -1
var entrance: Tween
var pulse: Tween

func _ready() -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	add_child(stack)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	stack.add_child(header)
	avatar = AVATAR.new()
	header.add_child(avatar)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(copy)
	identity = _caption(34, DESIGN.TEXT)
	copy.add_child(identity)
	details = _caption(17, Color("#b4c0d5"))
	copy.add_child(details)
	art = TextureRect.new()
	art.custom_minimum_size.y = 245
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = MOUSE_FILTER_IGNORE
	var preview := Control.new()
	preview.custom_minimum_size.y = 245
	stack.add_child(preview)
	light_stage = vehicle_stage()
	preview.add_child(light_stage)
	light_stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	preview.add_child(art)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	slot_mark = _caption(104, Color("#8095bc48"))
	preview.add_child(slot_mark)
	slot_mark.text = "01 ╱ 02"
	slot_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot_mark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	slot_invite = preload("res://scripts/components/secondary_button.gd").new()
	slot_invite.text = "INVITE FRIEND"
	preview.add_child(slot_invite)
	slot_invite.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	slot_invite.offset_left = -180
	slot_invite.offset_right = 180
	slot_invite.offset_top = -55
	slot_invite.offset_bottom = 3
	vehicle_name = _caption(22, DESIGN.TEXT)
	stack.add_child(vehicle_name)
	indicator = STATUS_INDICATOR.new()
	stack.add_child(indicator)

func render(player: Dictionary, local_id: String, host_id: String) -> void:
	var connected: bool = player.get("connected", false)
	var local: bool = player.get("id", "") == local_id
	var disconnected := not player.is_empty() and not connected
	var accent := DESIGN.PRIMARY if local else DESIGN.CYAN
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#111522ed")
	surface.border_color = Color(accent, 0.48 if connected else 0.22)
	surface.set_border_width_all(1)
	surface.border_width_top = 4
	surface.set_content_margin_all(20)
	surface.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", surface)
	avatar.accent = accent if connected else Color("#78849e")
	avatar.queue_redraw()
	slot_mark.visible = not connected
	light_stage.visible = connected
	slot_invite.visible = not connected and not host_id.is_empty()
	identity.text = player.username if connected else "WAITING FOR OPPONENT"
	details.text = (tr("LEVEL %02d  /  %s   ·   %s%s") % [player.level, tr(player.rank),
		tr("HOST" if player.id == host_id else "GUEST"), tr("  ·  YOU") if local else ""]) if connected else (
		"CONNECTION LOST" if disconnected else "OPEN SLOT  /  SHARE YOUR ROOM CODE")
	if connected:
		if art.get_meta("loadout", "") != player.vehicle_id + "/" + player.paint_id:
			show_vehicle(art, player.vehicle_id, player.paint_id)
			art.set_meta("loadout", player.vehicle_id + "/" + player.paint_id)
		var vehicle: Dictionary = VEHICLES.by_id(player.vehicle_id)
		vehicle_name.text = tr("%s   /   CLASS %s") % [vehicle.name, vehicle.get("class").substr(0, 1)]
	else:
		art.texture = null
		art.set_meta("loadout", "")
		vehicle_name.text = "OPPONENT DISCONNECTED" if disconnected else "AVAILABLE GRID SLOT"
	indicator.visible = connected or disconnected
	var next_status := PlayerStatusIndicator.Status.DISCONNECTED
	if connected:
		next_status = PlayerStatusIndicator.Status.READY if player.ready else PlayerStatusIndicator.Status.NOT_READY
	indicator.set_status(next_status)
	if next_status != previous_status:
		if pulse:
			pulse.kill()
		indicator.modulate.a = 0.4
		pulse = create_tween()
		pulse.tween_property(indicator, "modulate:a", 1.0, 0.28)
	previous_status = next_status
	waiting = not connected
	var current_id: String = player.get("id", "") if connected else ""
	if current_id != previous_id and connected:
		if entrance:
			entrance.kill()
		modulate.a = 0.35
		entrance = create_tween()
		entrance.tween_property(self, "modulate:a", 1.0, 0.36)
	previous_id = current_id

func _process(_delta: float) -> void:
	if avatar:
		var pulse_alpha := 0.72 + sin(Time.get_ticks_msec() * 0.003) * 0.22 if waiting else 1.0
		avatar.modulate.a = pulse_alpha
		slot_mark.modulate.a = pulse_alpha

func _caption(point_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", BOLD)
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", color)
	return label

static func show_vehicle(target: TextureRect, vehicle_id: String, paint_id: String) -> void:
	var vehicle: Dictionary = VEHICLES.by_id(vehicle_id)
	var paint: Dictionary = VEHICLES.paint_by_id(paint_id)
	target.texture = load(vehicle.art)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("source_hue", vehicle.source_hue)
	material.set_shader_parameter("hue_tolerance", 0.28 if vehicle_id == "phantom_rx" else 0.21)
	material.set_shader_parameter("target_hue", paint.hue)
	material.set_shader_parameter("target_saturation", paint.saturation)
	material.set_shader_parameter("target_value", paint.value)
	target.material = material

static func vehicle_stage(bright := false) -> TextureRect:
	var light := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("#8da7c0") if bright else Color("#657a95"), Color("#496480") if bright else Color("#354660"), Color("#11152200")])
	gradient.offsets = PackedFloat32Array([0.0, 0.54, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.56)
	texture.fill_to = Vector2(0.98, 0.56)
	light.texture = texture
	light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	light.mouse_filter = MOUSE_FILTER_IGNORE
	return light

