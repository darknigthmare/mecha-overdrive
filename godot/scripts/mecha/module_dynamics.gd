extends RefCounted

## Each machine owns its moving parts, springs and materials. The fixed-step
## model is read-only here: the hangar can exercise the exact same actuators.
class Joint:
	var node: Node3D
	var rest: Transform3D
	var role: String
	var side: float
	var phase: float
	var last_state := Vector3.ONE * -1.0


class Rack:
	var node: Node3D
	var id: String
	var slot: String
	var material: StandardMaterial3D
	var joints: Array[Joint] = []
	var fittings: Array[Joint] = []
	var load := 0.0
	var lift := 0.0
	var previous_tint := Color.TRANSPARENT


var _racks: Array[Rack] = []
var _clock := 0.0
var _steer := 0.0
var _heat := 0.0
var _shield := 0.0
var _boost := 0.0
var _brake := 0.0
var _drift := 0.0
var _jam := 0.0
var _hit := Vector2.ZERO
var _drive := Vector2.ZERO
var _spool := Vector2.ZERO
var _rpm := 0.0
var _aim := 0.0


func bind(root: Node3D) -> void:
	_racks.clear()
	for child in root.get_children():
		if not child.has_meta("module_slot") or not child.has_meta("module_surface"):
			continue
		var rack := Rack.new()
		rack.node = child as Node3D
		rack.id = String(child.get_meta("module_id"))
		rack.slot = String(child.get_meta("module_slot"))
		rack.material = child.get_meta("module_surface") as StandardMaterial3D
		rack.material.emission_enabled = true
		rack.material.emission_texture = null
		rack.material.emission_energy_multiplier = 0.78
		rack.material.uv1_scale = Vector3(1.2, 1.2, 1.0)
		for fitting in child.get_node("ManufacturingDetail").get_children():
			if not fitting.is_in_group("mecha_works_part"):
				continue
			var mount := Joint.new()
			mount.node = fitting as Node3D
			mount.rest = mount.node.transform
			mount.side = signf(mount.node.position.x)
			mount.role = String((mount.node as MeshInstance3D).mesh.resource_name)
			rack.fittings.append(mount)
		for member in child.get_children():
			if not member.is_in_group("mecha_module_joint"):
				continue
			var joint := Joint.new()
			joint.node = member as Node3D
			joint.rest = joint.node.transform
			joint.side = signf(joint.rest.origin.x)
			joint.role = String(member.get_meta("role"))
			joint.phase = rack.joints.size() * 1.57
			rack.joints.append(joint)
		_racks.append(rack)


func strike(strength: float, side: float) -> void:
	var pulse := clampf(strength, 0.0, 1.0)
	if side <= 0.0:
		_hit.x = maxf(_hit.x, pulse)
	if side >= 0.0:
		_hit.y = maxf(_hit.y, pulse)


func drive_pair() -> Vector2:
	return _drive


func telemetry() -> Dictionary:
	var state := {"left": _drive.x, "right": _drive.y, "hit_left": _hit.x, "hit_right": _hit.y}
	for rack in _racks:
		state[rack.slot] = rack.load
		state[rack.slot + "_id"] = rack.id
	return state


func advance(dt: float, speed: float, steer: float, throttle: float, brake: float, boost: float,
		heat: float, drift: bool, shield: float, emp: float, thrust: Vector2, reduced: bool, focus: String,
		output: Vector2 = Vector2.ONE, dent: Vector2 = Vector2.ZERO) -> void:
	_clock += dt
	_steer = steer
	_heat = lerpf(_heat, heat, 1.0 - exp(-dt * (6.0 if heat > _heat else 2.8)))
	_boost = boost
	_brake = brake
	_shield = lerpf(_shield, shield, 1.0 - exp(-dt * 16.0))
	_drift = lerpf(_drift, float(drift), 1.0 - exp(-dt * 10.0))
	_jam = lerpf(_jam, emp, 1.0 - exp(-dt * 19.0))
	_aim = lerpf(_aim, steer, 1.0 - exp(-dt * 5.2))
	_rpm = fposmod(_rpm + dt * (0.28 + speed * 5.5 + boost * 3.8) * (1.0 - _jam), TAU)
	if thrust.x >= 0.0:
		_drive = thrust
	else:
		var drive := (throttle * 0.55 + speed * 0.16 + boost * 0.45) * (1.0 - brake) * (1.0 - _jam * 0.74)
		var pair := Vector2(1.0 + steer * 0.35, 1.0 - steer * 0.35) * (Vector2.ONE - _hit * 0.72)
		_spool = _spool.lerp((pair * drive).clamp(Vector2.ZERO, Vector2.ONE), 1.0 - exp(-dt * 13.0))
		_drive = _spool * output

	var peak := maxf(_hit.x, _hit.y)
	for rack in _racks:
		var target := 0.0
		var response := 9.0
		match rack.slot:
			"core":
				target = throttle * 0.49 + boost * 0.46 + _heat * 0.15 + _shield * 0.20
				if rack.id == "core_bastion":
					target = maxf(target, maxf(peak, _shield))
				elif rack.id == "core_tactical_relay":
					target = maxf(target, absf(_aim))
				response = 6.0
			"mobility":
				target = speed * 0.28 + absf(steer) * 0.38 + _drift * 0.29 + brake * 0.46 + boost * 0.32 + peak * 0.25
				response = 13.0
			"utility":
				match rack.id:
					"utility_coolant", "utility_phase_sink":
						target = smoothstep(0.08, 0.91, _heat) + boost * 0.27
					"utility_aegis":
						target = _shield + peak + brake * 0.3 + absf(steer) * 0.15
					"utility_impact_ram":
						target = maxf(peak, speed * 0.28 + boost * 0.72)
					_:
						target = 0.12 + speed * 0.31 + absf(_aim) * 0.49 + _shield * 0.18
		target = clampf(target * (1.0 - 0.88 * _jam), 0.0, 1.0)
		rack.load = lerpf(rack.load, target, 1.0 - exp(-dt * response))
		var goal := float(focus == rack.slot)
		rack.lift = goal if reduced else move_toward(rack.lift, goal, dt * 3.3)
		# The body pass has already restored the rack's mounted transform.
		if rack.lift > 0.0:
			var offset := Vector3(0, 1.25, 0.6)
			if rack.slot == "mobility":
				offset = Vector3(0, 0.3, 1.8)
			elif rack.slot == "utility":
				offset = Vector3(0, 0.4, -1.3) if rack.id == "utility_impact_ram" else Vector3(0, 1.55, 0.6)
			rack.node.position += offset * smoothstep(0, 1, rack.lift)
		_tint(rack)
		for fitting in rack.fittings:
			_articulate(fitting, rack.load, dent, reduced)
		for joint in rack.joints:
			if reduced:
				joint.node.transform = joint.rest
			else:
				_pose(joint, rack, dent)
	_hit *= exp(-dt * 5.6)


func _articulate(mount: Joint, load_value: float, dent: Vector2, reduced: bool) -> void:
	var side := mount.side
	var wear := dent.x if side < 0 else dent.y
	var state := Vector3(load_value,_heat,wear).snapped(Vector3.ONE * 0.025)
	if mount.last_state != state:
		mount.last_state = state
		var mat := (mount.node as MeshInstance3D).material_override as ShaderMaterial
		mat.set_shader_parameter("state",state)
	if reduced:
		mount.node.transform = mount.rest
		return
	var effect := load_value * (1.0 - 0.6*wear)
	var angle := Vector3.ZERO
	var pose := mount.rest
	match mount.role:
		"core1": pose.origin.y += effect * 0.14
		"core2": angle.x = 0.48 * effect
		"core3": angle.x = -0.57 * _heat
		"mobility1": angle.z = side * (_brake * 0.54 + _drift * 0.29) - _steer * 0.25
		"mobility2":
			angle.y = -_steer * 0.31
			pose.origin.z += effect * 0.23
		"mobility3": angle.z = -_steer * 0.37 + side * _drift * 0.23
		"utility1": pose.origin.y += effect * 0.16
		"utility2": angle.z = -side * effect * 0.31 - _steer * 0.13
		"utility3": angle.z = -side * effect * 0.46
	angle.z -= side * wear * 0.18
	pose.basis = Basis.from_euler(angle) * pose.basis
	mount.node.transform = pose


func _tint(rack: Rack) -> void:
	var cold := Color("218ddd") if rack.slot == "mobility" else Color("28d4cd")
	if rack.slot == "utility":
		cold = Color("7a99ff")
	var energy := snappedf(rack.load, 0.05)
	var tint := cold.lerp(Color("ff5016"), snappedf(smoothstep(0.6, 1.0, _heat), 0.05))
	tint = tint.lerp(Color("ffad3b"), snappedf(maxf(rack.lift, _jam), 0.05))
	tint *= 0.09 + energy * 0.27 + snappedf(rack.lift, 0.05) * 0.30
	tint.a = 1.0
	if tint != rack.previous_tint:
		rack.previous_tint = tint
		rack.material.emission = tint


func _pose(joint: Joint, rack: Rack, dent: Vector2) -> void:
	var origin := joint.rest.origin
	var turn := Vector3.ZERO
	var side := joint.side
	var strike_load := _hit.x if side < 0 else (_hit.y if side > 0 else maxf(_hit.x, _hit.y))
	var power := _drive.x if side < 0 else _drive.y
	var force := rack.load
	match joint.role:
		"Cell":
			var stroke := 0.25 if rack.id == "core_overdrive" else 0.14
			origin.z += stroke * (power + 0.4 * _boost - 0.7 * strike_load)
			turn.x = 0.12 * _brake - 0.08 * force
			turn.y = -0.10 * _steer - side * strike_load * 0.18
		"Bulwark":
			turn.z = side * (0.16 * force + 0.31 * _shield - 0.42 * strike_load)
			origin.y += 0.14 * force
		"Relay":
			turn.x = 0.25 * force
			turn.z = _aim * 0.56 + (_hit.y - _hit.x) * 0.27
		"Capacitor":
			origin.z += force * (0.14 + 0.10 * sin(_rpm * 2.0 + joint.phase)) - 0.10 * strike_load
		"PhaseRing":
			turn = Vector3(sin(_rpm + joint.phase), cos(_rpm + joint.phase), _steer) * (0.12 + force * 0.72)
		"Nozzle":
			turn.y = -_steer * 0.32 - side * (_drift * 0.13 + strike_load * 0.15)
			turn.x = _brake * 0.32 - power * 0.09
			origin.z += 0.16 * power
		"Injector":
			origin.z += power * 0.27 - 0.12 * strike_load
			turn.x = -_brake * 0.32
			turn.y = -0.17 * _steer
		"Damper":
			origin.y += 0.14 * _brake + 0.18 * strike_load - 0.12 * side * _steer
			turn.x = -0.22 * _brake + power * 0.10
			turn.z = side * (force * 0.16 - strike_load * 0.3)
		"Governor":
			turn.y = _steer * 0.34 + side * 0.32 * sin(_rpm) * force
			turn.z = side * (0.32 * _drift - 0.2 * strike_load)
		"Jack":
			var step := sin(_rpm * 2.0 + joint.phase)
			origin.y += maxf(0.0, step) * force * 0.20 + strike_load * 0.16
			turn.x = step * force * 0.24 - _brake * 0.19
		"Skate":
			turn.z = -_steer * 0.37 + side * _drift * 0.19
			turn.x = -0.16 * _brake + power * 0.06
			origin.y += 0.13 * strike_load
		"CoolingFin":
			turn.z = -origin.x * force * 0.87
			turn.x = -0.38 * force
		"Emitter":
			origin.x += side * 0.21 * force
			turn.y = side * (0.52 * force - 0.62 * strike_load)
			turn.z = -0.20 * _steer
		"Optic":
			turn.y = -1.1 * _aim + sin(_clock * 1.4) * 0.60 * (1.0 - absf(_aim)) * (1.0 - _jam)
			turn.x = -0.13 * force - _jam * 0.38
		"Antenna":
			turn.z = -side * (0.12 + 0.38 * force) - _steer * 0.19
			turn.x = _brake * -0.26 + _boost * 0.21
		"Dish":
			turn.z = -0.41 * _aim
			turn.x = 0.35 * force
		"Ram":
			origin.z += 0.36 * strike_load - 0.20 * force
			turn.y = (_hit.y - _hit.x) * 0.19
		"Iris":
			var radial := (origin - Vector3(0, 3.18, 0.48)).normalized()
			origin += radial * force * 0.16
			turn = Vector3(radial.z, 0.0, -radial.x) * force * 0.84
	if side != 0.0 and rack.slot != "utility":
		var fault := dent.x if side < 0 else dent.y
		turn += Vector3(0.13, -side * 0.18, side * 0.07) * fault
		origin.y -= 0.10 * fault
	joint.node.transform = Transform3D(Basis.from_euler(turn), origin)
