extends PanelContainer
## The same authored marker layout is used for each driver instance.

const UI := preload("res://scripts/hud/hud_theme.gd")
@onready var caption: Label = $Row/Name

func setup(racer: Dictionary, is_local: bool) -> void:
	$Row/Side.text = "YOU" if is_local else "OPP"
	caption.text = racer.username
