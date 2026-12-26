extends Node3D
## Structural parts, lamps and a single identifying stencil.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const SLATE := Color("283542")
const DEEP := Color("172335")
const DARK := Color("090e17")
const STEEL := Color("687a84")
const AMBER := Color("bd7224")
const ICE := Color("8eeeff")
var _plates := Batch.new()
var _lights := Batch.new()

func _ready() -> void:
	_turntable()
	for side: float in [-1.0, 1.0]:
		_service_rail(side)
		if side < 0.0:
			_bulkhead(Vector3(side * 5.79, 0, -0.5), -side * PI / 2.0)
	_bulkhead(Vector3(0, 0, -5.15), 0.0)
	_plates.mount(self, "ServiceDeck", Batch.coating())
	_lights.mount(self, "NavigationStrips", Batch.coating(true))
	_plates = null
	_lights = null

func _turntable() -> void:
	# Leave the top plane clear for the actual tyre and foot contact patches.
	for i in 48:
		var angle := TAU * float(i) / 48.0
		var axis := Vector3(sin(angle), 0.0, cos(angle))
		var yaw := Vector3(0, angle, 0)
		_plates.box(axis * 3.35 + Vector3.UP * 0.113, Vector3(0.413, 0.187, 0.23), SLATE if i % 4 else STEEL, yaw)
		_plates.box(axis * 3.18 + Vector3.UP * 0.24, Vector3(0.396, 0.022, 0.29), DEEP if i % 2 else SLATE, yaw)
		_lights.box(axis * 3.48 + Vector3.UP * 0.13, Vector3(0.40, 0.042, 0.045), AMBER if i % 12 < 3 else ICE, yaw)
		_lights.box(axis * 2.99 + Vector3.UP * 0.247, Vector3(0.341, 0.01, 0.027), ICE if i % 6 else AMBER, yaw)
		_plates.box(axis * 2.85 + Vector3.UP * 0.247, Vector3(0.028, 0.01, 0.19 if i % 3 == 0 else 0.093), STEEL, yaw)
		if i % 3 == 0:
			_plates.box(axis * 3.17 + Vector3.UP * 0.255, Vector3(0.30, 0.01, 0.14), AMBER, yaw)
		else:
			_plates.piston(axis * 3.17 + Vector3.UP * 0.255, 0.041, 0.016, DARK)
		if i % 4 == 0:
			_plates.box(axis * 1.94 + Vector3.UP * 0.242, Vector3(0.023, 0.006, 1.48), DARK, yaw)
		_plates.box(axis * 1.18 + Vector3.UP * 0.242, Vector3(0.146, 0.006, 0.035), SLATE, yaw)

func _service_rail(side: float) -> void:
	for i in 12:
		var z := float(i) * 0.88 - 5.0
		_plates.box(Vector3(side * 4.12, 0.014, z), Vector3(0.39, 0.03, 0.84), SLATE)
		_plates.box(Vector3(side * 4.12, 0.032, z), Vector3(0.29, 0.02, 0.76), DARK)
		for j in 5:
			_plates.box(Vector3(side * 4.12, 0.048, z - 0.28 + j * 0.14), Vector3(0.31, 0.025, 0.063), STEEL)
		_plates.box(Vector3(side * 4.53, 0.021, z), Vector3(0.18, 0.01, 0.54), AMBER, Vector3(0, side * 0.42, 0))
		_plates.box(Vector3(side * 3.8, 0.03, z), Vector3(0.11, 0.016, 0.19), DARK)

func _bulkhead(origin: Vector3, yaw: float) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var turn := Vector3(0, yaw, 0)
	for i in 5:
		var x := float(i - 2) * 2.14
		var centre := origin + basis * Vector3(x, 0, 0)
		_plates.box(centre + basis * Vector3(0, 0.46, 0.06), Vector3(2.07, 0.88, 0.16), SLATE, turn)
		_plates.box(centre + basis * Vector3(0, 0.52, 0.16), Vector3(1.86, 0.42, 0.044), DEEP, turn)
		_lights.box(centre + basis * Vector3(0, 0.17, 0.16), Vector3(1.65, 0.042, 0.04), ICE, turn)
		_plates.box(centre + basis * Vector3(0, 1.03, 0.025), Vector3(2.09, 0.1, 0.13), STEEL, turn)
		_plates.box(centre + basis * Vector3(1.03, 2.96, 0), Vector3(0.13, 5.9, 0.32), SLATE, turn)
		_plates.box(centre + basis * Vector3(0, 4.2, 0.08), Vector3(2.08, 0.43, 0.33), DEEP, turn)
		_lights.box(centre + basis * Vector3(0, 4.21, 0.26), Vector3(1.64, 0.09, 0.04), Color("95bcd0"), turn)
		for row in 3:
			_plates.box(centre + basis * Vector3(1.03, 1.25 + 0.19 * row, 0.177), Vector3(0.15, 0.092, 0.045), AMBER, turn)
		if i != 3 or yaw == 0.0:
			_plates.box(centre + basis * Vector3(0, 3.02, 0.07), Vector3(1.73, 1.42, 0.15), DEEP, turn)
			for row in 6:
				_plates.box(centre + basis * Vector3(0, 2.56 + float(row) * 0.18, 0.19), Vector3(1.5, 0.092, 0.115), SLATE, turn)
		else:
			_plates.box(centre + basis * Vector3(0, 2.8, 0.12), Vector3(1.78, 1.8, 0.21), SLATE, turn)
			_plates.box(centre + basis * Vector3(0, 3.52, 0.24), Vector3(1.76, 0.17, 0.06), AMBER, turn)
			var stencil := Label3D.new()
			stencil.text = "07"
			stencil.outline_size = 0
			stencil.font_size = 148
			stencil.pixel_size = 0.0065
			stencil.modulate = Color("7d96a6")
			stencil.position = centre + basis * Vector3(0, 2.66, 0.246)
			stencil.rotation = turn
			add_child(stencil)
