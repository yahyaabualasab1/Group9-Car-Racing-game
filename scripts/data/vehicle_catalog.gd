@tool
extends RefCounted
## The runtime catalog reads the same resources available in the Inspector.

const VEHICLE_RESOURCES := [
	preload("res://resources/vehicles/vortex_gt.tres"),
	preload("res://resources/vehicles/phantom_rx.tres"),
	preload("res://resources/vehicles/inferno_rs.tres"),
]
const PAINT_RESOURCES := [
	preload("res://resources/paints/cyan.tres"),
	preload("res://resources/paints/yellow.tres"),
	preload("res://resources/paints/red.tres"),
	preload("res://resources/paints/purple.tres"),
	preload("res://resources/paints/white.tres"),
	preload("res://resources/paints/black.tres"),
]

static var VEHICLES: Array[Dictionary] = _entries(VEHICLE_RESOURCES)
static var PAINTS: Array[Dictionary] = _entries(PAINT_RESOURCES)

static func _entries(resources: Array) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for resource in resources:
		entries.append(resource.to_catalog_entry())
	return entries

static func by_id(vehicle_id: String) -> Dictionary:
	for vehicle in VEHICLES:
		if vehicle.id == vehicle_id:
			return vehicle
	return VEHICLES[0]

static func paint_by_id(paint_id: String) -> Dictionary:
	for paint in PAINTS:
		if paint.id == paint_id:
			return paint
	return PAINTS[0]
