extends HBoxContainer

const FONT := preload("res://assets/fonts/Rajdhani-Bold.ttf")

func present(message: String) -> void:
	var body: Label = $Card/Content/Message
	body.text = message
	body.add_theme_font_override("font", GameSettings.localized_font(FONT))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if GameSettings.saved.language == "ar" else HORIZONTAL_ALIGNMENT_LEFT
	if GameSettings.saved.motion:
		$Card.modulate.a = 0.2
		create_tween().tween_property($Card, "modulate:a", 1.0, 0.24)
