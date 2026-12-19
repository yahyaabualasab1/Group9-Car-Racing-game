extends Area2D

signal vehicle_crossed(gate_id: StringName, gate_role: int, vehicle: Node2D)

enum Role { START_OR_LAP, CHECKPOINT, FINISH }

@export var gate_id: StringName
@export var gate_role: Role = Role.CHECKPOINT

func _on_body_entered(vehicle: Node2D) -> void:
	print(vehicle.name, " crossed ", gate_id)
	vehicle_crossed.emit(gate_id, gate_role, vehicle)
