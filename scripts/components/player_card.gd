extends PanelContainer
class_name RFPlayerCard

@export var player_name := "NIGHTDRIVER"
@export var player_level := 12
@export var is_host := false
@export var status := PlayerStatusIndicator.Status.CONNECTED

var uses_local_profile := false

func _ready() -> void:
	uses_local_profile = player_name == "NIGHTDRIVER"

	if uses_local_profile:
		UIState.profile_changed.connect(_update_profile)

	_update_profile()

	$Row/Details/Level.text = "LEVEL %02d" % player_level
	$Row/Details/Status.set_status(status)


func _update_profile() -> void:
	if uses_local_profile:
		player_name = UIState.PLAYER_NAME

	$Row/Avatar/Initial.text = player_name.substr(0, 1).to_upper()
	$Row/Details/Name.text = player_name + ("  •  HOST" if is_host else "")
