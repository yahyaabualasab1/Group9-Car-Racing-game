extends PanelContainer
class_name PlayerProfileCard

@export var username := UIState.PLAYER_NAME
@export_range(1, 99) var player_level := UIState.PLAYER_LEVEL
@export_range(0.0, 1.0) var experience := 0.64
@export var rank_name := UIState.PLAYER_RANK

@onready var experience_bar: ProgressBar = $Row/Details/Experience/Progress

func _ready() -> void:
	_update_username()
	_update_rank()

	UIState.profile_changed.connect(_update_username)
	GameSettings.changed.connect(_update_rank)

	if GameSettings.live.motion:
		experience_bar.value = 0
		create_tween().tween_property(experience_bar, "value", experience, 0.85).set_delay(0.65)
	else:
		experience_bar.value = experience


func _update_username() -> void:
	username = UIState.PLAYER_NAME
	$Row/Details/Username.text = username


func _update_rank() -> void:
	$Row/Details/LevelAndRank.text = tr("LEVEL %02d     •     %s") % [player_level, tr(rank_name)]
