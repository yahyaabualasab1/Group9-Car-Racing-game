extends RefCounted
## Vehicle presentation data lives here, separate from the screens that render it.

const VEHICLES := [
	{
		"id": "vortex_gt", "name": "VORTEX GT", "class": "A  /  STREET SPEC  •  AWD / TWIN TURBO",
		"description": "A twin-turbo street build designed to hold speed on long straights.", "tag": "HIGH SPEED", "art": "res://assets/cars/final/vortex_gt.png", "source_hue": 0.50, "default_color": "cyan",
		"stats": {"SPEED": 92, "ACCELERATION": 86, "HANDLING": 79, "NITRO": 88}
	},
	{
		"id": "phantom_rx", "name": "PHANTOM RX", "class": "A  /  DRIFT SPEC  •  RWD / WIDE BODY",
		"description": "A wide-body drift build that stays precise through tight corners.", "tag": "DRIFT SPECIALIST", "art": "res://assets/cars/final/phantom_rx.png", "source_hue": 0.78, "default_color": "purple",
		"stats": {"SPEED": 84, "ACCELERATION": 88, "HANDLING": 96, "NITRO": 80}
	},
	{
		"id": "inferno_rs", "name": "INFERNO RS", "class": "S  /  TRACK SPEC  •  AWD / LAUNCH CONTROL",
		"description": "A launch-focused track build with strong acceleration out of corners.", "tag": "RAPID ACCELERATION", "art": "res://assets/cars/final/inferno_rs.png", "source_hue": 0.02, "default_color": "red",
		"stats": {"SPEED": 89, "ACCELERATION": 97, "HANDLING": 76, "NITRO": 93}
	}
]

const PAINTS := [
	{"id": "cyan", "name": "ELECTRIC CYAN", "hue": 0.51, "saturation": 0.91, "value": 0.96, "swatch": Color("#00E5FF")},
	{"id": "yellow", "name": "NEON YELLOW", "hue": 0.16, "saturation": 0.94, "value": 1.0, "swatch": Color("#F5F500")},
	{"id": "red", "name": "CRIMSON RED", "hue": 0.99, "saturation": 0.86, "value": 0.94, "swatch": Color("#F52C50")},
	{"id": "purple", "name": "MIDNIGHT PURPLE", "hue": 0.76, "saturation": 0.72, "value": 0.66, "swatch": Color("#713AE9")},
	{"id": "white", "name": "ARCTIC WHITE", "hue": 0.0, "saturation": 0.04, "value": 0.94, "swatch": Color("#EEF3FA")},
	{"id": "black", "name": "MATTE BLACK", "hue": 0.0, "saturation": 0.08, "value": 0.28, "swatch": Color("#242733")}
]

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
