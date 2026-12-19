extends Node
## Per-driver telemetry is replicated atomically at 30 Hz.
var frame: Dictionary = {}

func _init():
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Telemetry"
	var config := SceneReplicationConfig.new()
	config.add_property(NodePath(".:frame"))
	sync.replication_config = config
	sync.replication_interval = 1.0 / 30.0
	add_child(sync)
