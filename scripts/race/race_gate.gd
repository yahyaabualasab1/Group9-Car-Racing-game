extends Area2D
## A track marker which can report crossings to a future race controller.

signal vehicle_crossed(gate_id: StringName, gate_role: int, vehicle: Node2D)

enum Role { START_OR_LAP, CHECKPOINT, FINISH }
@export var gate_id: StringName
@export var gate_role: Role = Role.CHECKPOINT

func _on_body_entered(vehicle: Node2D) -> void:
	vehicle_crossed.emit(gate_id, gate_role, vehicle)
