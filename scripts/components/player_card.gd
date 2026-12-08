extends PanelContainer
class_name RFPlayerCard

@export var player_name := "NIGHTDRIVER"
@export var player_level := 12
@export var is_host := false
@export var status := PlayerStatusIndicator.Status.CONNECTED

func _ready() -> void:
	$Row/Avatar/Initial.text = player_name.substr(0, 1).to_upper()
	$Row/Details/Name.text = player_name + ("  •  HOST" if is_host else "")
	$Row/Details/Level.text = "LEVEL %02d" % player_level
	$Row/Details/Status.set_status(status)
