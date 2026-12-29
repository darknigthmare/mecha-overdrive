extends RefCounted

## In chassis-local space: X right, Y up, Z aft. Each nacelle carries its own
## spring, rotor, vector nozzle and articulated link to the moving body.
class Nacelle:
	var node: Node3D
	var rest: Transform3D
	var side: float
	var phase: float
	var offset := Vector3.ZERO
	var velocity := Vector3.ZERO
	var shock := 0.0
	var spool := 0.0
	var rotor: Node3D
	var rate := 0.0
	var nozzle: Node3D
	var port: MeshInstance3D
	var flap: Node3D
	var links: Array[Node3D] = []
	var last_tint := Vector2(-1, -1)

var thrust := Vector2.ZERO
var skid_ground := Vector2.ZERO
var _pods: Array[Nacelle] = []
var _body: Node3D
var _drive := ""
var _clock := 0.0


func bind(root: Node3D, pods: Array[Node3D]) -> void:
	_pods.clear()
	thrust = Vector2.ZERO
	_clock = 0.0
	_body = null
	if pods.is_empty():
		return
	# ChassisDetail has an identity rest pose and inherits all body loads.
	for child in root.get_children():
		if child.is_in_group("mecha_chassis_detail"):
			_body = child as Node3D
			break
	var holder := pods[0].get_parent()
	_drive = String(holder.get_meta("drive_id", ""))
	for node in pods:
		var pod := Nacelle.new()
		pod.node = node
		pod.rest = node.get_meta("animation_base_transform", node.transform)
		pod.side = float(node.get_meta("side"))
		pod.phase = float(node.get_meta("pod_phase"))
		pod.nozzle = node.get_node_or_null("VectorNozzle") as Node3D
		if pod.nozzle != null:
			pod.port = pod.nozzle.get_node("Outlet") as MeshInstance3D
		pod.flap = node.get_node_or_null("AirBrake") as Node3D
		for child in node.get_children():
			if child.is_in_group("mecha_locomotion_rotor"):
				pod.rotor = child as Node3D
				if not child.has_meta("nominal_rate"):
					child.set_meta("nominal_rate", child.get_meta("rotation_rate"))
				pod.rate = float(child.get_meta("nominal_rate"))
		for arm in holder.get_children():
			if arm.get_meta("link_target", &"") == node.name:
				pod.links.append(arm as Node3D)
		_pods.append(pod)


func impact(strength: float, hit_side: float) -> void:
	for pod in _pods:
		if not is_zero_approx(hit_side) and signf(hit_side) != pod.side:
			continue
		var amount := clampf(strength, 0.0, 1.0)
		pod.shock = maxf(pod.shock, amount)
		pod.velocity += Vector3(-pod.side * 3.2, -3.4, 6.4) * amount
		pod.velocity = pod.velocity.limit_length(9.0)


func advance(delta: float, speed: float, steer: float, throttle: float, brake: float, boost: float,
		heat: float, reduced: bool, emp: float = 0.0, output: Vector2 = Vector2.ONE, thermal: Vector2 = Vector2.ZERO,
		dent: Vector2 = Vector2.ZERO) -> void:
	if _pods.is_empty():
		return
	_clock += delta * (2.1 + speed * 1.6)
	var drive := clampf(throttle * 0.55 + speed * 0.16 + boost * 0.45, 0.0, 1.0) * (1.0 - brake) * (1.0 - 0.74 * emp)
	var hot := smoothstep(0.60, 0.98, heat)
	var body_pose := _body.transform if _body != null else Transform3D.IDENTITY
	for pod in _pods:
		var side := pod.side
		var index := 0 if side < 0 else 1
		var fault := dent[index]
		var turn := steer * side
		# The motor on the outside of a turn provides more thrust. A struck
		# turbine briefly spools down, then recovers independently of its mate.
		var target := clampf(drive * (1.0 - turn * 0.40) * (1.0 - hot * 0.08), 0.0, 1.0)
		var response := 24.0 if brake > 0.1 else (9.5 + side * 0.8)
		pod.spool = lerpf(pod.spool, target, 1.0 - exp(-response * delta))
		var power := pod.spool * (1.0 - 0.72 * pod.shock) * output[index]
		var local_heat := maxf(hot, smoothstep(0.68, 0.98, thermal[index]))
		if reduced:
			pod.offset = Vector3.ZERO
			pod.velocity = Vector3.ZERO
			pod.node.transform = pod.rest
		else:
			var bob := sin(_clock + pod.phase) * (0.035 + speed * 0.027)
			var travel := Vector3(
				side * (0.035 * power - 0.05 * brake),
				bob - 0.16 * turn + 0.09 * power,
				0.24 * brake - 0.21 * power - 0.20 * boost + 0.22 * turn)
			if _drive == "ducted_fans":
				travel.y += signf(pod.rest.origin.z) * (power - brake) * 0.07
			_spring(pod, travel, delta)
			# Limit damper travel under a sustained turn and successive hits.
			if _drive == "twin_antigrav":
				pod.offset.y = maxf(pod.offset.y, -0.22)
			var tilt := Vector3(0.085 * brake - 0.055 * power, -steer * 0.042 + side * pod.shock * 0.022, -steer * 0.16 + side * pod.shock * 0.14)
			if _drive == "ducted_fans":
				tilt.x *= 2.8
			var amplitude := 1.0 if _drive == "twin_antigrav" else (0.30 if _drive == "hover_skids" else 0.55)
			pod.node.transform = Transform3D(Basis.from_euler(tilt * amplitude) * pod.rest.basis, pod.rest.origin + pod.offset * amplitude)
			if _drive == "hover_skids":
				pod.node.position.y += skid_ground[index]
		if pod.rotor != null:
			pod.rotor.set_meta("rotation_rate", pod.rate * (0.76 + power * 0.67) * (1.0 - 0.65 * fault))
		if pod.nozzle != null:
			thrust[index] = power
			pod.nozzle.rotation = Vector3.ZERO if reduced else Vector3(0.06 * power - 0.14 * brake - 0.19 * fault, -steer * 0.12 - side * (0.028 * power + 0.15 * fault), 0)
			pod.port.set_meta("pod_power", power)
			_tint(pod, power, local_heat)
		if pod.flap != null:
			pod.flap.rotation.x = 0.0 if reduced else -minf(1.27, brake * 0.82 + local_heat * 0.32 + maxf(turn, 0.0) * 0.21 + 0.56 * fault)
		for link in pod.links:
			var anchor: Vector3 = link.get_meta("body_anchor")
			var socket: Vector3 = link.get_meta("pod_anchor")
			pose_link(link, body_pose * anchor, pod.node.transform * socket)
		pod.shock *= exp(-delta * 5.2)


## Closed-form damped spring, keeping the response stable across frame rates.
func _spring(pod: Nacelle, target: Vector3, delta: float) -> void:
	var frequency := 10.0 + pod.side * 0.75
	var damping := 8.0
	var decay := exp(-damping * delta)
	var cosine := cos(frequency * delta)
	var sine := sin(frequency * delta)
	var error := pod.offset - target
	var b := (pod.velocity + error * damping) / frequency
	pod.offset = target + decay * (error * cosine + b * sine)
	pod.velocity = decay * (pod.velocity * cosine - (error * frequency + b * damping) * sine)


func _tint(pod: Nacelle, power: float, hot: float) -> void:
	var tint := Vector2(snappedf(power, 0.04), snappedf(hot, 0.04))
	if tint == pod.last_tint:
		return
	pod.last_tint = tint
	# The ghost replaces every material with a single hologram shader.
	var lamp := pod.port.material_override as StandardMaterial3D
	if lamp != null:
		lamp.albedo_color = Color("4289b5").lerp(Color("faffff"), tint.x).lerp(Color("ff8340"), tint.y * 0.78)


static func pose_link(link: Node3D, start: Vector3, end: Vector3) -> void:
	var length := maxf((end - start).length(), 0.001)
	var axis := (end - start).normalized() if length > 0.001 else Vector3.UP
	var diameter := float(link.get_meta("diameter"))
	var shape := Basis(Quaternion(Vector3.UP, axis)).scaled_local(Vector3(diameter, length, diameter))
	link.transform = Transform3D(shape, (start + end) * 0.5)
