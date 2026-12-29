extends Node3D
## Open-roof racers' tenders. Local +Z points down the boarding ramp.
## All static paint shares one surface. Unlit trim stays legible at night.

const TeamRoom := preload("res://scripts/world/dock_team_room.gd")
const Paint := preload("res://scripts/visual/dock_paint.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
const Aero := preload("res://scripts/visual/aero_mesh.gd")
const KEEL := Color("142335")
const STEEL := Color("51657d")
const TILE := Color("354960")
const WHITE := Color("c7d6de")
const GLASS := Color("193e5b")
const LAMP := Color("c8fbff")
const AMBER := Color("ffb64f")
const AXIS := Vector3(PI / 2, 0, 0)
const CONSOLE := Vector2(0, -5.8)
const RAMP := Vector2(0, 9.0)

static var _lofts: Dictionary = {}
var _hull := Batch.new()
var _trim := Batch.new()
var _phase := 0.0
var _head: Node3D
var _arm: Node3D
var _fingers: ShaderMaterial
var _hoist: MeshInstance3D
var _hoist_travel := 1.36
var _sweep: MeshInstance3D


static func build(parent: Node3D, index: int, tint: Color, title: String, reduced_motion := false) -> Array[Rect2]:
	var ship := new()
	ship.name = "Tender"
	parent.add_child(ship)
	ship._phase = float(index) * 1.7
	ship._deck(index, tint, title)
	ship._bridge(index, tint)
	ship._workshop(index, tint, reduced_motion)
	Paint.finish(ship._hull.mount(ship, "Hull", Batch.coating()),"ship",tint,true)
	ship._trim.mount(ship, "Lights", Batch.coating(true))
	ship._hull = null
	ship._trim = null
	ship.set_process(not reduced_motion)
	# Shared cabin bulkheads and work areas. Keep the centreline open.
	var walls: Array[Rect2] = [
		Rect2(-3.55, -9.67, 7.1, 2.86), Rect2(-3.45, -2.04, 1.88, 5.3),
		Rect2(1.43, -1.65, 1.98, 3.9),
	]
	for side: float in [-1, 1]:
		walls.append(Rect2(side * 3.8 - 0.68, -7.89, 1.36, 14.43))
		walls.append(Rect2(side * 2.63 - 0.64, 4.12, 1.28, 2.43))
		walls.append(Rect2(side * 2.43 - 0.7, -6.81, 1.4, 3.62))
		var wing: Rect2 = [
			Rect2(4.44, -3.1, 3.34, 7.7),
			Rect2(4.44, -5.3, 2.77, 11.6),
			Rect2(4.44, -1.95, 3.18, 8.25),
			Rect2(4.44, -4.65, 2.88, 9.6),
		][index]
		if side < 0:
			wing.position.x = -wing.end.x
		walls.append(wing)
	if index == 0:
		# Two work bays just inside the ramp. No route changes on hiring.
		for side: int in [-1,1]:
			walls.append(Rect2(2.39 * side - 0.79, 2.48, 1.58, 1.64))
	return walls


func install_team(save: Node) -> void:
	# Stop just before the aft edge of the port service bench.
	_hoist_travel = 1.06
	var room := TeamRoom.new()
	room.name = "Ecurie"
	add_child(room)
	room.setup(save,not is_processing())


func _panel(profile: String, at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO) -> void:
	if not _lofts.has(profile):
		_lofts[profile] = Aero.build(profile, false).surface_get_arrays(0)
	_hull._append(_lofts[profile], at, color, rot, size)


func _deck(index: int, paint: Color, title: String) -> void:
	_hull.box(Vector3(0, -0.035, -0.44), Vector3(6.7, 0.1, 14.35), KEEL)
	_hull.box(Vector3(0, 0.01, 7.28), Vector3(4.0, 0.045, 2.42), TILE)
	for i in 12:
		var z := -6.97 + i * 1.18
		_hull.box(Vector3(0, 0.027, z), Vector3(6.42, 0.027, 1.13), STEEL if i in [3, 8] else TILE)
	for i in 4:
		_hull.box(Vector3(0, 0.041, 6.78 + i * 0.42), Vector3(3.92, 0.02, 0.14), KEEL)
	for side: float in [-1, 1]:
		_trim.box(Vector3(1.94 * side, 0.066, 7.54), Vector3(0.055, 0.04, 1.91), paint)
		for i in 3:
			_trim.box(Vector3(0.26 * side, 0.062, 7.04 + i * 0.42), Vector3(0.59, 0.014, 0.085), LAMP, Vector3(0, -side * 0.42, 0))
		_hull.box(Vector3(side * 1.17, 0.047, -0.2), Vector3(0.29, 0.012, 13.5), KEEL)
		for i in 9:
			_trim.box(Vector3(side * 1.17, 0.058, -5.83 + i * 1.42), Vector3(0.06, 0.017, 1.19), paint)
		# Reinforced ribs stop short of the aisle to keep the pilot in view.
		_hull.box(Vector3(side * 3.68, 0.95, -0.55), Vector3(1.03, 1.85, 14.03), KEEL)
		_panel("fairing", Vector3(side * 3.65, 1.45, -1.07), Vector3(1.48, 2.26, 15.8), paint)
		for n in 5:
			var z := -6.14 + n * 2.72
			_hull.box(Vector3(side * 3.2, 1.06, z), Vector3(0.34, 2.14, 0.24), STEEL)
			_hull.box(Vector3(side * 3.2, 1.39, z), Vector3(0.39, 0.32, 0.26), WHITE)
			_trim.box(Vector3(side * 3.2, 1.4, z + 0.14), Vector3(0.29, 0.13, 0.03), paint)
		# Reinforcement bands and a recessed cooling grille on each engine rail.
		for z: float in [-3.6, 2.11, 2.65]:
			_hull.box(Vector3(side * 3.65, 2.45, z), Vector3(1.48, 0.53, 0.28), WHITE if z != 2.11 else KEEL)
		for vent in 6:
			_hull.box(Vector3(side * 3.65, 2.574, -1.32 + vent * 0.3), Vector3(0.84, 0.124, 0.16), KEEL, Vector3(-0.31, 0, 0))
		_hull.box(Vector3(side * 2.64, 0.93, 5.35), Vector3(1.24, 1.86, 2.13), KEEL)
		_panel("plate", Vector3(side * 2.71, 1.88, 5.25), Vector3(1.43, 0.23, 2.5), paint)
		for n in 4:
			_hull.box(Vector3(side * 2.68, 0.46 + n * 0.26, 6.45), Vector3(0.87, 0.11, 0.17), STEEL, Vector3(-0.41, 0, 0))
		_trim.box(Vector3(side * 2.09, 1.11, 6.43), Vector3(0.08, 1.32, 0.035), AMBER)
		for notch in 3:
			_trim.box(Vector3(side * 2.65, 2.01, 4.65 + notch * 0.51), Vector3(0.78, 0.024, 0.17), KEEL, Vector3(0, -side * 0.3, 0))
		for z: float in [-3.36, 3.92]:
			_hull.box(Vector3(side * 0.79, 0.052, z), Vector3(0.44, 0.013, 0.08), WHITE)
		_wing(index, paint, side)
	# Paint the berth number right on the deck at the threshold.
	for digit in 2:
		var mask: int = 0x77 if digit == 0 else [0x24, 0x5d, 0x6d, 0x2e][index]
		var x := -0.46 + digit * 0.92
		for bar in 7:
			if mask & (1 << bar):
				var horizontal := bar % 3 == 0
				var offset := 0.0 if horizontal else (-0.29 if bar % 3 == 1 else 0.29)
				var row := floorf(bar / 3.0) + (0.0 if horizontal else 0.5)
				_hull.box(Vector3(x + offset, 0.052, 4.38 + row * 0.65), Vector3(0.63, 0.014, 0.11) if horizontal else Vector3(0.104, 0.014, 0.66), WHITE)
	var sign := Label3D.new()
	sign.name = "Callsign"
	sign.text = title.to_upper()
	sign.font_size = 58
	sign.pixel_size = minf(0.009, 0.125 / maxf(1, title.length()))
	sign.position = Vector3(0, 2.79, -7.7)
	sign.modulate = paint.lightened(0.35)
	sign.outline_size = 10
	sign.rotation.x = -0.28
	add_child(sign)


func _wing(index: int, paint: Color, s: float) -> void:
	# Common docking fittings. No exhaust flame while the deck is occupied.
	_hull.box(Vector3(s * 4.68, 1.22, 0.44), Vector3(2.33, 0.68, 4.2), STEEL)
	for z: float in [-3.6, 3.65]:
		_hull.piston(Vector3(4.18 * s, 0.38, z), 0.17, 0.68, WHITE)
		_hull.box(Vector3(4.18 * s, 0.07, z), Vector3(0.66, 0.13, 1.01), KEEL)
	match index:
		0: # Utility tender, tilting fans in protective rings.
			var fan := Vector3(5.96 * s, 1.63, -0.34)
			_hull.piston(fan, 1.81, 0.86, paint)
			_hull.piston(fan + Vector3.UP * 0.38, 1.58, 0.27, KEEL)
			for i in 10:
				var a := PI * i / 5.0
				_hull.box(fan + Vector3(0.86 * cos(a), 0.52, 0.86 * sin(a)), Vector3(1.13, 0.05, 0.37), STEEL, Vector3(-0.48, -a, 0))
			_hull.piston(fan + Vector3.UP * 0.52, 0.37, 0.45, WHITE, Vector3.ZERO, 0.57)
			_thruster(Vector3(5.19 * s, 1.36, 4.49), 0.79, paint)
		1: # Foundry tug with an exposed fuel rail and low twin jets.
			_panel("plate", Vector3(5.37 * s, 1.41, 0.3), Vector3(3.22, 2.26, 10.77), STEEL)
			_hull.piston(Vector3(s * 5.49, 2.47, 0.28), 0.69, 8.0, paint, AXIS)
			for z: float in [-3.48, -2.9, 0, 3.46, 4.01]:
				_hull.piston(Vector3(5.49 * s, 2.47, z), 0.736, 0.21, KEEL, AXIS)
			for x: float in [4.96, 6.39]:
				_thruster(Vector3(x * s, 1.15, 6.18), 0.72, AMBER)
		2: # Survey craft with swept blades and an outboard sensor.
			for n in 2:
				var rot := Vector3(0, -s * 0.67, 0.23 * s)
				_panel("plate", Vector3(5.23 * s, 1.98, 0.64 + n * 1.81), Vector3(4.55, 0.46, 2.0), paint if n == 0 else WHITE, rot)
			_panel("fairing", Vector3(7.1 * s, 2.34, 3.1), Vector3(0.86, 0.83, 6.06), paint)
			_trim.box(Vector3(7.1 * s, 2.46, 6.15), Vector3(0.46, 0.12, 0.1), AMBER)
			_thruster(Vector3(4.91 * s, 1.47, 5.47), 0.81, WHITE)
		3: # Heavy escort, armoured leading edges and tall canted fins.
			_panel("fairing", Vector3(5.67 * s, 1.73, -0.27), Vector3(3.19, 2.5, 8.8), KEEL)
			_panel("deck", Vector3(5.78 * s, 2.62, -0.41), Vector3(2.17, 0.89, 7.84), paint)
			_panel("plate", Vector3(5.99 * s, 3.28, 2.53), Vector3(0.24, 3.54, 2.0), paint, Vector3(0.63, 0, -0.29 * s))
			_thruster(Vector3(5.57 * s, 1.32, 4.72), 1.17, paint)


func _thruster(at: Vector3, r: float, color: Color) -> void:
	_panel("turbine", at - Vector3.BACK * 1.91, Vector3(2.14 * r, 2.14 * r, 3.83), STEEL)
	_hull.piston(at, r, 0.2, color, AXIS, 0.98)
	_hull.piston(at + Vector3.BACK * 0.086, 0.83 * r, 0.12, KEEL, AXIS)
	_trim.piston(at + Vector3.BACK * 0.145, 0.32 * r, 0.05, color, AXIS)
	for i in 12:
		var a := TAU * i / 12.0
		_hull.box(at + Vector3(cos(a) * r * 0.63, sin(a) * r * 0.63, 0.15), Vector3(0.324, 0.144, 0.087) * r, STEEL, Vector3(0, 0, a + 0.38))


func _bridge(index: int, paint: Color) -> void:
	_panel("deck", Vector3(0, 0.96, -8.43), Vector3(7.08, 1.65, 2.69), paint)
	_panel("canopy", Vector3(0, 1.77, -8.65), Vector3(5.78, 1.57, 2.54), GLASS)
	_hull.box(Vector3(0, 1.28, -7.34), Vector3(5.74, 2.53, 0.5), KEEL)
	for s: float in [-1, 1]:
		# Parallel helm seats flank the player's interaction point.
		var x := 2.33 * s
		_hull.piston(Vector3(x, 0.39, -5.15), 0.29, 0.66, STEEL)
		_panel("plate", Vector3(x, 0.71, -5.15), Vector3(1.0, 0.34, 1.06), KEEL)
		_panel("plate", Vector3(x, 1.28, -4.7), Vector3(0.94, 1.26, 0.29), paint, Vector3(0.16, 0, 0))
		_hull.box(Vector3(x, 1.83, -4.58), Vector3(0.57, 0.38, 0.34), KEEL)
		_hull.box(Vector3(x, 0.92, -6.31), Vector3(1.47, 0.8, 0.9), STEEL)
		for j in 4:
			_trim.box(Vector3(x - 0.47 + j * 0.31, 1.327, -6.23), Vector3(0.14, 0.02, 0.29), AMBER if j == 1 else LAMP)
		_hull.box(Vector3(x, 1.23, -3.49), Vector3(1.37, 2.43, 0.28), STEEL)
		_trim.box(Vector3(s * 1.69, 1.29, -3.327), Vector3(0.074, 1.99, 0.07), paint)
	_hull.box(Vector3(0, 1.61, -7.04), Vector3(3.47, 1.57, 0.13), GLASS)
	for i in 16:
		var h: float = [
			0.31 + 0.74 * absf(sin(i * 0.317)),
			0.21 + 0.105 * (i % 8),
			0.62 + 0.42 * sin(i * 0.72),
			0.99 - 0.096 * absf(i - 7.5),
		][index]
		_trim.box(Vector3(i * 0.194 - 1.46, 1.02 + h * 0.5, -6.948), Vector3(0.107, h, 0.035), AMBER if h > 1.0 else paint)
	var scan := Batch.new()
	scan.box(Vector3(0, 1.65, -6.89), Vector3(0.035, 1.39, 0.025), LAMP)
	_sweep = scan.mount(self, "Telemetry", Batch.coating(true))


func _workshop(index: int, paint: Color, reduced: bool) -> void:
	# A carrier on the port rail feeds under a counterweight, clear of the aisle.
	_hull.box(Vector3(-2.66, 2.62, 0.62), Vector3(0.24, 0.23, 5.84), WHITE)
	for z: float in [-1.76, 3.02]:
		_hull.box(Vector3(-2.98, 1.32, z), Vector3(0.17, 2.62, 0.22), paint)
		_hull.box(Vector3(-2.79, 2.62, z), Vector3(0.69, 0.2, 0.28), paint)
	var cargo := Batch.new()
	cargo.box(Vector3(0, 2.49, 0), Vector3(0.63, 0.34, 0.62), AMBER)
	cargo.box(Vector3(0, 0.81, 0), Vector3(1.16, 0.13, 1.56), STEEL)
	match index:
		0:
			cargo.box(Vector3(0, 1.27, 0), Vector3(1.15, 1.06, 1.56), paint)
			cargo.box(Vector3(0, 1.28, 0.786), Vector3(0.78, 0.33, 0.06), WHITE)
		1:
			for i in 3:
				cargo.piston(Vector3(-0.36 + i * 0.36, 1.22, 0), 0.173, 1.54, AMBER, AXIS)
		2:
			for i in 3:
				cargo.box(Vector3(0, 0.93 + i * 0.28, 0), Vector3(1.1, 0.21, 1.53), WHITE if i == 1 else paint, Vector3(0, -0.14, 0))
		3:
			cargo.piston(Vector3(0, 1.29, 0), 0.49, 1.5, paint, AXIS)
			cargo.piston(Vector3(0, 1.29, 0.75), 0.36, 0.06, WHITE, AXIS)
			cargo.piston(Vector3(0, 1.29, 0.8), 0.21, 0.06, KEEL, AXIS)
	for side: float in [-1, 1]:
		cargo.box(Vector3(0, 1.98, 0.51 * side), Vector3(0.057, 1.23, 0.059), STEEL, Vector3(-0.53 * side, 0, 0))
		cargo.box(Vector3(0, 1.24, 0.48 * side), Vector3(1.2, 1.17, 0.14), KEEL)
	_hoist = cargo.mount(self, "PortCarrier", Batch.coating())
	_hoist.position = Vector3(-2.66, 0, 0.58)
	_hull.box(Vector3(2.84, 0.53, 0.19), Vector3(0.94, 0.98, 3.18), STEEL)
	_hull.piston(Vector3(2.76, 1.31, 0.19), 0.29, 1.43, paint, AXIS)
	for j in 5:
		_hull.piston(Vector3(2.76, 1.31, -0.44 + j * 0.31), 0.32, 0.083, KEEL, AXIS)
	var worker := Node3D.new()
	worker.name = "Engineer"
	worker.position = Vector3(1.87, 0.041, 0.33)
	worker.rotation.y = -PI / 2
	add_child(worker)
	_head = Node3D.new()
	_head.name = "Helmet"
	_head.position.y = 1.78
	worker.add_child(_head)
	for side: float in [-1, 1]:
		var arm := Batch.new()
		Wardrobe.sleeve(arm,side,STEEL,paint,0.41,1.10,true)
		if side > 0:
			var palm := Wardrobe.Grip.socket(side,0.41,1.10)
			arm.piston(palm,0.017,0.14,KEEL,Vector3(1.51-PI/2,0,0))
			arm.piston(palm+Vector3(0,0.057,-0.072),0.032,0.185,AMBER,AXIS)
		var pivot := arm.mount(worker, "ArticulatedSleeve", Batch.coating())
		pivot.position = Vector3(Wardrobe.SHOULDER.x * side, Wardrobe.SHOULDER.y, 0)
		var glove := Wardrobe.Grip.sleeve(pivot,side,0.41,1.10,0.92 if side>0.0 else 0.24)
		if side > 0:
			_arm = pivot
			_fingers = glove
	Wardrobe.dress(worker, index + 1, index, paint, false, true)
	Wardrobe.animate(worker, not reduced)


func _process(delta: float) -> void:
	_phase += delta
	_hoist.position.z = 0.58 + _hoist_travel * sin(_phase * 0.59)
	_sweep.position.x = 1.53 * sin(_phase * 0.85)
	var checking := smoothstep(0.33, 0.76, sin(_phase * 0.91))
	_head.rotation = Vector3(-0.32 + checking * 0.23, checking * 0.67, 0)
	var press := smoothstep(-0.45,0.62,sin(4.5*_phase))*(1.0-checking)
	Wardrobe.Grip.close_hand(_fingers,0.91,0.36*press-0.31)
	_arm.rotation.x = 0.12 + 0.19 * sin(4.5 * _phase) * (1.0 - checking)
