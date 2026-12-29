class_name RacerVisual
extends Node3D

## Cached procedural animation rig shared by every mech architecture. Race and
## garage code only feed normalized motion state; this node turns it into a
## technology-specific, articulated response without AnimationPlayer assets.

const IDLE_SPEED_THRESHOLD := 0.16
const MAX_FRAME_DELTA := 0.05
const IMPACT_SPRING := 34.0
const IMPACT_DAMPING := 8.5
const DriveCondition := preload("res://scripts/race/drive_condition.gd")
var cooling := preload("res://scripts/mecha/cooling_vanes.gd").new()
var footing := preload("res://scripts/mecha/footing.gd").new()
const ExhaustStream := preload("res://scripts/mecha/exhaust_stream.gd")
var exhaust: ExhaustStream
const PodDynamics := preload("res://scripts/mecha/pod_dynamics.gd")
var pod_dynamics := PodDynamics.new()
const ModuleDynamics := preload("res://scripts/mecha/module_dynamics.gd")
var module_dynamics := ModuleDynamics.new()
const ImpactRig := preload("res://scripts/mecha/impact_rig.gd")
var impact_rig := ImpactRig.new()
const HydraulicPack := preload("res://scripts/mecha/hydraulic_pack.gd")
var accumulators: Array[HydraulicPack] = []
var _throttle := -1.0
var _heat := 0.0
var _drift := false
var _shield := 0.0
var _emp := 0.0
var _module_focus := ""
var _output := Vector2.ONE
var _wear := Vector2.ZERO
var _thermal := Vector2.ZERO
var _condition_ready := false
var _wear_step := Vector2.ZERO
var _repair_latched := false
var _repair_pending := Vector2.ZERO
var _road: Node3D
var _distance := 0.0
var _speed_mps := 0.0
var _support := Vector4.ZERO
var _tuck := 0.0

var speed_ratio := 0.0
var steering := 0.0
var boosting := false
var damage_ratio := 0.0
var reduced_motion := false
const XenoSeat := preload("res://scripts/visual/xeno_seat.gd")
var onboard_face: ShaderMaterial
var onboard_form: XenoSeat
var first_person := false

# Independent per vehicle. All its burners share a single colour update.
var tail_lights := MaterialLibrary.light_array(Color("fa3225"))
var engine_lights := MaterialLibrary.light_array(Color("56cadf"))
var burner_tint := Color("57a8ca")
var style: Dictionary = {}
var _braking := 0.0
var _brake_input := -1.0
var _previous_thrust := -1.0
var _previous_warning := -1.0
var _previous_brake := -1.0

var _time := 0.0
var _gait_time := 0.0
var _smoothed_speed := 0.0
var _smoothed_steering := 0.0
var _steering_velocity := 0.0
var _longitudinal_load := 0.0
var _pending_speed_delta := 0.0
var _boost_blend := 0.0
var _impact_offset := 0.0
var _impact_velocity := 0.0
var _impact_roll := 0.0
var _contact_pending := false
var _last_received_speed := 0.0
var _last_received_steering := 0.0
var _last_damage_ratio := 0.0
var _motion_received := false
var _cache_ready := false
var _drive_id := "mecha_legs"

# Static bindings are read once when the machine is assembled. Each limb
# owns four actual pivots shared by the connecting rams and their covers.
const HIP := 0
const KNEE := 1
const ANKLE := 2
const FOOT := 3
const PIVOT := {"hip":HIP, "knee":KNEE, "ankle":ANKLE, "foot":FOOT}
var _leg_phase := PackedFloat32Array()
var _rest := PackedVector3Array()
var _offsets := PackedVector3Array()
var _ram_ends := PackedInt32Array()
var _ram_size := PackedVector3Array()
var _pivots := PackedInt32Array()
var _foot_bases: Array[Transform3D] = []
var _body_nodes: Array[Node3D] = []
var _body_bases: Array[Transform3D] = []
var _cockpits := PackedByteArray()
var _spring_base: Array[Transform3D] = []
var _spring_specs := PackedVector4Array()
var _link_specs := PackedVector2Array()
var _link_scale := PackedVector3Array()
var _rail_bases: Array[Transform3D] = []
var _rail_params := PackedVector2Array()
var _rotor_side := PackedFloat32Array()
var _rotor_specs := PackedVector4Array()
var _rotor_type := PackedStringArray()
var _glow_size := PackedVector3Array()
var _glow_phase := PackedFloat32Array()
var _burners := PackedByteArray()
var _segments: Array[Node3D] = []
var _contacts: Array[Node3D] = []
var _joints: Array[Node3D] = []
var _rotors: Array[Node3D] = []
var _suspension_nodes: Array[Node3D] = []
var _track_links: Array[Node3D] = []
var _rail_segments: Array[Node3D] = []
var _propulsion_pods: Array[Node3D] = []
var _glow_nodes: Array[Node3D] = []


func set_road_motion(track: Node3D, distance: float, metres_per_second: float, reverse := false) -> void:
	_reverse=reverse
	_road = track
	_distance = distance
	_speed_mps = metres_per_second


## Fixed-step roll, strut compression, yaw and clearance. The controller
## moves the complete vehicle through the jump, the rig retracts its feet.
func set_support(loads: Vector4, lift: float) -> void:
	_support = loads
	_tuck = smoothstep(0.0, 0.65, maxf(loads.w, lift))


func style_index(slot: String, count := 4) -> int:
	var value := int(style.get(slot, 0))
	return value if value >= 0 and value < count else 0


func set_module_inputs(throttle: float, heat: float, drift: bool, shield: float = 0.0, emp: float = 0.0) -> void:
	_throttle = clampf(throttle, 0.0, 1.0)
	_heat = clampf(heat, 0.0, 1.0)
	_drift = drift
	_shield = clampf(shield * 4.0, 0.0, 1.0)
	_emp = clampf(emp * 5.0, 0.0, 1.0)


## Condition is persistent. Physical contact separately supplies the impulse
## and takes precedence over sparks inferred from a step in wear on the bench.
func set_drive_condition(wear: Vector2, thermal: Vector2, repaired: bool = false) -> void:
	var next := wear.clamp(Vector2.ZERO, Vector2.ONE)
	if repaired and not _repair_latched and _condition_ready:
		_repair_pending = _wear.max((_thermal - Vector2.ONE * 0.80) * 5.0)
	_repair_latched = repaired
	_wear_step = next - _wear if _condition_ready else Vector2.ZERO
	if not _contact_pending and exhaust != null and not reduced_motion and not first_person:
		var peak := maxf(_wear_step.x, _wear_step.y)
		if peak > 0.025:
			exhaust.strike(0.25 + 3.0 * peak, _impact_side())
	_wear = next
	_thermal = thermal.clamp(Vector2.ZERO, Vector2.ONE)
	_output = DriveCondition.output(_wear, _thermal)
	_condition_ready = true


func set_module_focus(slot: String) -> void:
	_module_focus = slot


func module_telemetry() -> Dictionary:
	if not _cache_ready:
		_rebuild_animation_cache()
	return module_dynamics.telemetry()


func set_motion(next_speed_ratio: float, next_steering: float, is_boosting: bool, next_damage_ratio: float, brake_input: float = -1.0) -> void:
	_brake_input = clampf(brake_input, -1.0, 1.0)
	var clamped_speed := clampf(next_speed_ratio, 0.0, 1.6)
	var clamped_steering := clampf(next_steering, -1.0, 1.0)
	var clamped_damage := clampf(next_damage_ratio, 0.0, 1.0)
	if _motion_received:
		var speed_step := clamped_speed - _last_received_speed
		var damage_step := clamped_damage - _last_damage_ratio
		_pending_speed_delta = clampf(speed_step, -0.5, 0.5)
		if speed_step < -0.16 and not _contact_pending:
			_apply_impulse(clampf(-speed_step * 1.65, 0.12, 0.8), signf(clamped_steering))
		if damage_step > 0.025 and not _contact_pending:
			_apply_impulse(clampf(0.18 + damage_step * 2.4, 0.18, 1.0), _impact_side())
			module_dynamics.strike(0.25 + damage_step * 3.0, _impact_side())
			if exhaust != null and not reduced_motion and not first_person:
				exhaust.strike(0.25 + damage_step * 3.0, _impact_side())
		if is_boosting and not boosting:
			_pending_speed_delta = minf(0.5, _pending_speed_delta + 0.14)
	# Consume the signed contact once. The same simulation step reports the
	# resulting armour loss here, which must not replace the real strike side.
	_contact_pending = false
	_wear_step = Vector2.ZERO
	_last_received_speed = clamped_speed
	_last_received_steering = clamped_steering
	_last_damage_ratio = clamped_damage
	_motion_received = true
	speed_ratio = clamped_speed
	steering = clamped_steering
	boosting = is_boosting
	damage_ratio = clamped_damage


func set_accessibility(use_reduced_motion: bool) -> void:
	reduced_motion = use_reduced_motion
	if onboard_face:
		onboard_face.set_shader_parameter("active", not reduced_motion)
	if onboard_form and reduced_motion:
		onboard_form.lean(0.0,0.0,0.0)
	set_meta("animation_reduced_motion", reduced_motion)
	if reduced_motion:
		_cooling_pose(0.0)
		impact_rig.sync_camera(first_person, true)
		for pack in accumulators:
			pack.sync_camera(first_person, true)
		if exhaust != null:
			exhaust.suspend()
		_impact_offset = 0.0
		_impact_velocity = 0.0
		_impact_roll = 0.0


func notify_impact(strength: float, side: float = 0.0) -> void:
	_apply_impulse(strength, side)
	if strength <= 0.0 or is_zero_approx(side):
		return
	# RaceController reports the push along the lane's +X axis. A push to
	# the right comes from contact on the left side of this chassis.
	_contact_pending = true
	if not _cache_ready:
		_rebuild_animation_cache()
	pod_dynamics.impact(strength, -signf(side))
	module_dynamics.strike(strength, -signf(side))
	if not reduced_motion and not first_person and exhaust != null:
		exhaust.strike(strength, -signf(side))


func _apply_impulse(strength: float, side: float) -> void:
	if reduced_motion:
		return
	var impulse := clampf(strength, 0.0, 1.0)
	_impact_velocity -= impulse * 2.1
	_impact_roll += clampf(side, -1.0, 1.0) * impulse * 0.055


func notify_landing(vertical_speed: float) -> void:
	_apply_impulse(clampf(absf(vertical_speed) / 12.0, 0.0, 1.0), 0.0)


func animation_snapshot() -> Dictionary:
	## Small deterministic surface used by headless QA and debug overlays.
	return {
		"drive_id": _drive_id,
		"speed": _smoothed_speed,
		"steering": _smoothed_steering,
		"longitudinal_load": _longitudinal_load,
		"impact_offset": _impact_offset,
		"boost_blend": _boost_blend,
		"brake": _braking,
		"reduced_motion": reduced_motion,
		"motion_scale": _motion_scale(),
		"support": _support * _motion_scale(),
		"tuck": _tuck * _motion_scale(),
		"cached_nodes": _cached_node_count(),
	}


func camera_anchor(mode: String = "tps") -> Marker3D:
	var anchor_name := "CameraFPS" if mode.to_lower() == "fps" else "CameraTPS"
	return get_node_or_null(anchor_name) as Marker3D


func set_camera_mode(mode: String) -> void:
	first_person = mode.to_lower() == "fps"
	if first_person and exhaust != null:
		exhaust.suspend()
	_apply_camera_visibility(self)
	impact_rig.sync_camera(first_person, reduced_motion)
	for pack in accumulators:
		pack.sync_camera(first_person, reduced_motion)
	_enforce_native_locomotion_hidden()


var adaptive_pose := false
var _pose_elapsed := 0.0
var _far := false


func pose_interval(metres_squared: float) -> float:
	if metres_squared > 120.0 * 120.0:
		return 1.0 / 20.0
	if metres_squared > 65.0 * 65.0:
		return 1.0 / 30.0
	return 0.0


func _process(delta: float) -> void:
	# The vehicle transform and contact state still arrive every simulation tick.
	# Only the articulation of distant rivals can skip work. Camera cuts,
	# impacts, repairs and offline replay seeks must respond immediately.
	_far = false
	if adaptive_pose and _cache_ready and delta > 0 and is_inside_tree() and is_processing():
		var camera := get_viewport().get_camera_3d()
		if camera and not _contact_pending and _repair_pending == Vector2.ZERO:
			var range_squared := global_position.distance_squared_to(camera.global_position)
			_pose_elapsed += delta
			if _pose_elapsed < pose_interval(range_squared):
				return
			_far = range_squared > 65.0 * 65.0
			delta = _pose_elapsed
	_pose_elapsed = 0.0
	if not _cache_ready:
		_rebuild_animation_cache()
	if delta == 0.0 and not is_processing(): _cooling_pose(0.0)
	if delta <= 0.0 or not visible:
		return
	var frame_delta := minf(delta, MAX_FRAME_DELTA)
	_time += frame_delta
	_update_motion_response(frame_delta)
	_cooling_pose(frame_delta if is_processing() else 0.0)
	if onboard_face and not first_person and not reduced_motion:
		onboard_face.set_shader_parameter("steering", _smoothed_steering)
	if onboard_form and onboard_form.visible and not first_person and not reduced_motion and not _far:
		onboard_form.lean(_smoothed_steering,_boost_blend,_braking)
	_animate_body_response()
	_animate_articulated_locomotion()
	_animate_suspension()
	_animate_track_links(frame_delta)
	_animate_rail_segments()
	var throttle := _throttle if _throttle >= 0.0 else minf(1.0, _smoothed_speed)
	impact_rig.advance(self, _propulsion_pods, frame_delta, _wear, _thermal, _repair_pending, reduced_motion)
	_repair_pending = Vector2.ZERO
	if _drive_id == "hover_skids" and not _propulsion_pods.is_empty():
		pod_dynamics.skid_ground = Vector2.ZERO
		if footing.begin(transform,_propulsion_pods[0].get_parent(),_propulsion_pods.size(),_far or first_person or reduced_motion or _tuck>0.0):
			for i in _propulsion_pods.size():
				var rest: Transform3D = _propulsion_pods[i].get_meta("animation_base_transform")
				pod_dynamics.skid_ground[i] = footing.skid(i,rest.origin,_smoothed_speed,_support.y)
	pod_dynamics.advance(frame_delta, _smoothed_speed, _smoothed_steering, throttle, _braking, _boost_blend,
		_heat, reduced_motion, _emp, _output, _thermal, impact_rig.dent)
	var drive := pod_dynamics.thrust if not _propulsion_pods.is_empty() else Vector2(-1, -1)
	module_dynamics.advance(frame_delta, _smoothed_speed, _smoothed_steering, throttle, _braking, _boost_blend,
		_heat, _drift, _shield, _emp, drive, reduced_motion, _module_focus, _output, impact_rig.dent)
	_animate_rotors(frame_delta)
	_animate_glow()
	impact_rig.advance_panels(self, frame_delta, _road, _distance, _speed_mps, first_person, reduced_motion, exhaust)
	for pack in accumulators:
		var i := pack.index
		var load := _braking * 0.6 - _boost_blend * 0.34 - _longitudinal_load * 0.35
		load += _smoothed_steering * pack.flank * 0.44 - _impact_offset * 4.0
		load += sin(_gait_time * 2.0 + pack.flank) * _smoothed_speed * 0.14
		pack.advance(self, frame_delta, load, impact_rig.dent[i], _thermal[i], impact_rig.sides[i].remaining)
	if exhaust != null and not first_person and not reduced_motion:
		exhaust.advance(frame_delta, _smoothed_speed, _boost_blend, _smoothed_steering, _braking,
			module_dynamics.drive_pair(), Vector4(_wear.x, _wear.y, _thermal.x, _thermal.y))


# Replay camera cuts can jump directly to a sample without advancing time.
func _cooling_pose(dt: float) -> void:
	if not reduced_motion and (first_person or _far): return
	var gas := _throttle if _throttle>=0.0 else minf(speed_ratio,1.0)
	var brake := maxf(0.0,_brake_input) if dt==0.0 else _braking
	var boost := float(boosting) if dt==0.0 else _boost_blend
	var compact := is_inside_tree() and int(get_viewport().get_meta(&"weather_quality",1))==0
	cooling.present(dt,gas,brake,boost,_heat,_thermal,reduced_motion or compact)


func _update_motion_response(delta: float) -> void:
	var speed_response := 1.0 - exp(-delta * (7.5 if speed_ratio > _smoothed_speed else 10.0))
	_smoothed_speed = lerpf(_smoothed_speed, speed_ratio, speed_response)
	var previous_steering := _smoothed_steering
	_smoothed_steering = lerpf(_smoothed_steering, steering, 1.0 - exp(-delta * 9.0))
	var raw_steering_velocity := (_smoothed_steering - previous_steering) / maxf(delta, 0.001)
	_steering_velocity = lerpf(_steering_velocity, clampf(raw_steering_velocity, -5.0, 5.0), 1.0 - exp(-delta * 12.0))
	_boost_blend = lerpf(_boost_blend, 1.0 if boosting else 0.0, 1.0 - exp(-delta * (8.0 if boosting else 4.5)))
	var acceleration_target := clampf((_pending_speed_delta / maxf(delta, 0.001)) * 0.08, -1.0, 1.0)
	if boosting:
		acceleration_target = maxf(acceleration_target, 0.28)
	var load_response := 4.0 if acceleration_target > _longitudinal_load else 7.0
	_longitudinal_load = lerpf(_longitudinal_load, acceleration_target, 1.0 - exp(-delta * load_response))
	var deceleration := _brake_input if _brake_input >= 0.0 else clampf(-acceleration_target * 7.0, 0.0, 1.0)
	_braking = lerpf(_braking, deceleration, 1.0 - exp(-delta * (25.0 if deceleration > _braking else 6.0)))
	_pending_speed_delta = move_toward(_pending_speed_delta, 0.0, delta * 1.25)

	if not reduced_motion:
		_impact_velocity += (-_impact_offset * IMPACT_SPRING - _impact_velocity * IMPACT_DAMPING) * delta
		_impact_offset = clampf(_impact_offset + _impact_velocity * delta, -0.18, 0.08)
		_impact_roll = lerpf(_impact_roll, 0.0, 1.0 - exp(-delta * 7.0))
	else:
		_impact_offset = 0.0
		_impact_velocity = 0.0
		_impact_roll = 0.0

	var locomotion_speed := _locomotion_speed()
	_gait_time += delta * _gait_rate(locomotion_speed)


func _animate_body_response() -> void:
	var motion_scale := _motion_scale()
	var locomotion_speed := _locomotion_speed()
	var idle_servo := sin(_time * 1.45 + float(get_instance_id() % 13) * 0.17) * 0.012
	var technology_bob := _technology_bob(locomotion_speed)
	var anticipated_steering := clampf(_smoothed_steering + _steering_velocity * 0.055, -1.0, 1.0)
	var roll := (-anticipated_steering * _roll_response() + _impact_roll + _support.x) * motion_scale
	var yaw := (-anticipated_steering * 0.032 + _support.z) * motion_scale
	var pitch := (-_longitudinal_load * _pitch_response() - _boost_blend * 0.018 - _braking * 0.075) * motion_scale
	var vertical := (idle_servo + technology_bob + _impact_offset - _support.y) * motion_scale
	var lateral := -anticipated_steering * locomotion_speed * 0.028 * motion_scale
	var origin := Vector3(lateral, vertical, 0)
	var hull := Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll),EULER_ORDER_ZYX),origin)
	var cabin := Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)*1.12,EULER_ORDER_ZYX),origin)
	for i in _body_nodes.size():
		var node := _body_nodes[i]
		if is_instance_valid(node):
			node.transform = (cabin if _cockpits[i] else hull)*_body_bases[i]


## In the static street view the full animation loop is disabled.
func settle_feet() -> void:
	_cooling_pose(0.0)
	if not _cache_ready: _rebuild_animation_cache()
	_animate_articulated_locomotion()


func _animate_articulated_locomotion() -> void:
	if _leg_phase.is_empty(): return
	var grounded := footing.begin(transform,_contacts[0].get_parent(),_contacts.size(),_far or first_person or _tuck>0.0)
	var motion := _motion_scale()
	var pace := _locomotion_speed()
	var step := _stride_length()*pace*motion if speed_ratio>IDLE_SPEED_THRESHOLD else 0.0
	var lift := _step_height()*sqrt(pace)*motion
	var steer := _smoothed_steering*0.035*pace*motion
	var shock := (_impact_offset - _support.y)*motion
	# Compute pitch and stride only once per leg. The translated foot pad
	# retains its own physical contact offset relative to the end of the ram.
	for leg in _leg_phase.size():
		var phase := _leg_phase[leg]
		var swing := sin(_gait_time+phase)
		var rise := lift if speed_ratio>IDLE_SPEED_THRESHOLD else (0.012+sin(_time*1.7+phase)*0.006)*motion
		rise *= maxf(0.0,cos(_gait_time+phase))
		rise = lerpf(rise, 0.30 * motion, _tuck)
		var forward := -swing*step*(1.0-_tuck)
		var first := leg*4
		_offsets[first+HIP] = Vector3(steer*absf(_rest[first+HIP].x)*0.08,rise*0.12+shock*0.92,forward*0.08)
		_offsets[first+KNEE] = Vector3(steer*absf(_rest[first+KNEE].x)*0.34,rise*0.42+shock*0.66,forward*0.34)
		_offsets[first+ANKLE] = Vector3(steer*absf(_rest[first+ANKLE].x)*0.74,rise*0.82+shock*0.26,forward*0.74)
		_offsets[first+FOOT] = Vector3(steer*absf(_rest[first+FOOT].x),rise,forward)
		var pitch := lerpf(-swing*0.10*pace,0.22,_tuck)*motion
		var pad := _foot_bases[leg]
		if grounded:
			_offsets[first+HIP].y += clampf(_support.x*_rest[first+HIP].x,-0.16,0.16)*motion
			pad.basis = footing.plant(leg,_rest,_offsets,pad,pitch)*pad.basis
		else:
			if _tuck>0.0 and not reduced_motion:
				var extension := footing.retract(leg,pad.origin.y,_tuck)
				_offsets[first+FOOT].y += extension
				_offsets[first+ANKLE].y += extension
			pad.basis = pad.basis.rotated(Vector3.RIGHT,pitch)
		pad.origin += _offsets[first+FOOT]
		_contacts[leg].transform = pad
	for i in _segments.size():
		var index := _ram_ends[2*i]
		var terminal := _ram_ends[2*i+1]
		var start := _rest[index]+_offsets[index]
		var end := _rest[terminal]+_offsets[terminal]
		var side := end-start
		var length := side.length()
		if length<0.0001: continue
		var size := _ram_size[i]
		size.y *= length
		var rotation := Basis(Quaternion(Vector3.UP,side/length))
		_segments[i].transform = Transform3D(rotation.scaled_local(size),(start+end)*0.5)
	for i in _joints.size():
		var joint := _pivots[i]
		# The two-link rig tags its pad as the terminal joint too.
		if joint%4!=FOOT:
			_joints[i].position = _rest[joint]+_offsets[joint]


func _bind_legs() -> void:
	var count := _contacts.size()
	_leg_phase.resize(count)
	footing.bind(_contacts)
	_rest.resize(count*4)
	_offsets.resize(count*4)
	_foot_bases.resize(count)
	_ram_ends.resize(2*_segments.size())
	_ram_size.resize(_segments.size())
	_pivots.resize(_joints.size())
	for i in count:
		var pad := _contacts[i]
		_foot_bases[i] = pad.get_meta("animation_base_transform")
		_leg_phase[i] = float(pad.get_meta("gait_phase"))
	for i in _segments.size():
		var ram := _segments[i]
		var leg := int(ram.get_meta("support_index"))*4
		var a := leg+int(PIVOT[ram.get_meta("start_role")])
		var b := leg+int(PIVOT[ram.get_meta("end_role")])
		_ram_ends[2*i] = a
		_ram_ends[2*i+1] = b
		_rest[a] = ram.get_meta("base_start")
		_rest[b] = ram.get_meta("base_end")
		var base: Vector3 = ram.get_meta("animation_base_scale")
		base.y /= maxf(0.001,float(ram.get_meta("segment_length")))
		_ram_size[i] = base
	for i in _joints.size():
		var piece := _joints[i]
		_pivots[i] = int(piece.get_meta("support_index"))*4+int(PIVOT[piece.get_meta("joint_role")])


func _animate_suspension() -> void:
	var motion := _motion_scale()
	var pace := _locomotion_speed()
	for i in _suspension_nodes.size():
		var base := _spring_base[i]
		var mount := _spring_specs[i]
		var flutter := sin(_gait_time*1.7+mount.x)*0.025*pace
		var load := -_impact_offset*0.72-_longitudinal_load*mount.z*0.045
		load += absf(_smoothed_steering)*mount.y*0.018
		# Front wheels face into the turn. Use a smaller steering angle
		# on the outside wheel, which follows the wider arc.
		var turn := _smoothed_steering*mount.w*0.32*motion
		base.basis = base.basis.rotated(Vector3.UP,-turn/(1.0-mount.y*turn*0.48))
		base.origin.y += (flutter+load)*motion
		_suspension_nodes[i].transform = base


# Follow two straight runs joined by two semicircles. Angles are tangent
# through both return wheels, including the wrap from the last link to zero.
const BELT_RADIUS := 0.44
const HALF_TURN := PI*BELT_RADIUS
var _belt_travel := Vector2.ZERO
var _belt_speed := Vector2.ZERO
var _belt_span := 1.0
var _reverse := false


func _animate_track_links(dt:float) -> void:
	if _track_links.is_empty(): return
	var run := 2.0*_belt_span
	var loop := 2.0*(run+HALF_TURN)
	var speed := _locomotion_speed()*loop*(0.75+0.12*_boost_blend)
	var differential := 0.45*_smoothed_steering
	_belt_speed = Vector2(1.0+differential,1.0-differential)*_output*speed
	if _reverse: _belt_speed = -_belt_speed
	if reduced_motion: _belt_speed=Vector2.ZERO
	_belt_travel = (_belt_travel+_belt_speed*dt).posmod(loop)
	for i in _track_links.size():
		var u := fposmod(_link_specs[i].x*loop+_belt_travel[int(_link_specs[i].y)],loop)
		var y := 0.02
		var z := 0.0
		var angle := 0.0
		if u<run:
			z = _belt_span-u
			y += BELT_RADIUS
		elif u<run+HALF_TURN:
			angle = -(u-run)/BELT_RADIUS
			z = -_belt_span+sin(angle)*BELT_RADIUS
			y += cos(angle)*BELT_RADIUS
		elif u<run*2.0+HALF_TURN:
			z = -_belt_span+(u-run-HALF_TURN)
			y -= BELT_RADIUS
			angle = -PI
		else:
			angle = -PI-(u-run*2.0-HALF_TURN)/BELT_RADIUS
			z = _belt_span+sin(angle)*BELT_RADIUS
			y += cos(angle)*BELT_RADIUS
		var rotation := Basis(Vector3.RIGHT,angle)
		_track_links[i].transform = Transform3D(rotation.scaled_local(_link_scale[i]),Vector3(0,y,z))


func _animate_rail_segments() -> void:
	var pace := _locomotion_speed()*_motion_scale()
	var tilt := _smoothed_steering*0.015*_motion_scale()
	for i in _rail_segments.size():
		var base:=_rail_bases[i]
		var spec:=_rail_params[i]
		var wave:=sin(_gait_time*0.72-spec.x*0.62)*pace*0.055
		base.basis = base.basis.rotated(Vector3.RIGHT,wave)
		base.origin += Vector3(spec.y*tilt,wave,0.0)
		_rail_segments[i].transform=base


func _animate_rotors(delta: float) -> void:
	var scale_motion := 0.32 if reduced_motion else 1.0
	var rolling := -_smoothed_speed if _reverse else _smoothed_speed
	for i in _rotors.size():
		var spec := _rotor_specs[i]
		var rate := spec.w
		var side := _rotor_side[i]
		match _rotor_type[i]:
			"fan": rate *= 0.22+_smoothed_speed*0.92+_boost_blend*0.34
			"gyro": rate *= 0.08+_smoothed_speed*1.08
			"track_roller":
				if _track_links.is_empty(): rate *= rolling*1.12
				else: rate = _belt_speed[int(side>0.0)]/0.38
			"wheel","sphere":
				rate *= rolling*(1.0+_boost_blend*0.12)*(1.0-side*_smoothed_steering*0.23)
			_: rate *= _smoothed_speed*(1.0+_boost_blend*0.12)
		_rotors[i].rotate_object_local(Vector3(spec.x,spec.y,spec.z),delta*rate*scale_motion)


func _bind_running_gear() -> void:
	_spring_base.resize(_suspension_nodes.size())
	_spring_specs.resize(_suspension_nodes.size())
	for i in _suspension_nodes.size():
		var holder := _suspension_nodes[i]
		_spring_base[i] = holder.get_meta("animation_base_transform")
		_spring_specs[i] = Vector4(holder.get_meta("suspension_phase",0.0),holder.get_meta("side",0.0),holder.get_meta("longitudinal",0.0),holder.get_meta("steering_factor",0.0))
	_link_specs.resize(_track_links.size())
	_link_scale.resize(_track_links.size())
	for i in _track_links.size():
		var pad := _track_links[i]
		_belt_span = float(pad.get_meta("track_z_extent"))
		_link_specs[i] = Vector2(pad.get_meta("track_phase"),int(float(pad.get_parent().get_meta("side"))>0.0))
		_link_scale[i] = pad.get_meta("animation_base_scale")
	_rail_bases.resize(_rail_segments.size())
	_rail_params.resize(_rail_segments.size())
	for i in _rail_segments.size():
		var plate := _rail_segments[i]
		_rail_bases[i] = plate.get_meta("animation_base_transform")
		_rail_params[i] = Vector2(plate.get_meta("rail_index"),plate.get_meta("side"))
	_rotor_side.resize(_rotors.size())
	_rotor_specs.resize(_rotors.size())
	_rotor_type.resize(_rotors.size())
	for i in _rotors.size():
		var wheel := _rotors[i]
		var axis: Vector3 = wheel.get_meta("rotation_axis",Vector3.RIGHT)
		axis=axis.normalized()
		_rotor_specs[i] = Vector4(axis.x,axis.y,axis.z,wheel.get_meta("rotation_rate",6.0))
		_rotor_type[i] = String(wheel.get_meta("rotor_role","contact"))
		_rotor_side[i] = float(wheel.get_parent().get_meta("side",0.0))


func _animate_glow() -> void:
	# Quantise the two material updates to avoid resubmitting identical values
	# for a whole grid at cruise. No flashing or procedural shake is required.
	var thrust := snappedf(clampf(_smoothed_speed * 0.43 + _boost_blend * 0.57, 0, 1) * (1.0 - _braking), 0.025)
	# Critical damage leaves an amber thermal warning, never a strobing hull.
	var warning := smoothstep(0.65, 0.94, damage_ratio)
	if thrust != _previous_thrust or warning != _previous_warning:
		engine_lights.albedo_color = burner_tint.lerp(Color("faffff"), thrust).lerp(Color("ff8643"), warning)
		_previous_thrust = thrust
		_previous_warning = warning
	var brake := snappedf(_braking, 0.05)
	if brake != _previous_brake:
		tail_lights.albedo_color = Color("ff3825").lerp(Color(1.7, 0.78, 0.45), brake)
		_previous_brake = brake
	var pulse_amount := 0.0 if reduced_motion else 0.035
	var boost_scale := 0.0 if reduced_motion else _boost_blend * 0.22
	var burner := Vector3(1,1,1+thrust*_motion_scale())
	for i in _glow_nodes.size():
		var glow := _glow_nodes[i]
		if not is_instance_valid(glow): continue
		if _burners[i]:
			glow.scale = _glow_size[i]*burner
		else:
			var pulse := 1.0 + sin(_time*1.7+_glow_phase[i])*pulse_amount + boost_scale
			glow.scale = _glow_size[i]*pulse


func _rebuild_animation_cache() -> void:
	_body_nodes.clear()
	_body_bases.clear()
	_cockpits.clear()
	_glow_size.clear()
	_glow_phase.clear()
	_burners.clear()
	_segments.clear()
	_contacts.clear()
	_joints.clear()
	_rotors.clear()
	_suspension_nodes.clear()
	_track_links.clear()
	_rail_segments.clear()
	_propulsion_pods.clear()
	_glow_nodes.clear()
	_drive_id = ""
	var configuration_value: Variant = get_meta("locomotion_configuration", {})
	if configuration_value is Dictionary:
		var configuration: Dictionary = configuration_value
		_drive_id = String(configuration.get("drive_id", ""))
	if _drive_id.is_empty():
		_drive_id = _find_drive_id(self)
	for child: Node in get_children():
		if child is Node3D and not (child is Marker3D) and child != exhaust and not child.is_in_group("mecha_native_locomotion") and not child.is_in_group("mecha_locomotion_module"):
			var body_node := child as Node3D
			_remember_transform(body_node)
			_body_nodes.append(body_node)
			_body_bases.append(body_node.get_meta("animation_base_transform"))
			_cockpits.append(int(String(body_node.name).to_lower().contains("cockpit")))
	_scan_animation_nodes(self)
	_bind_legs()
	_bind_running_gear()
	pod_dynamics.bind(self, _propulsion_pods)
	module_dynamics.bind(self)
	set_meta("motion_animation_version", 2)
	set_meta("animation_detail_tier", "race_midpoly_cached")
	set_meta("animation_reduced_motion", reduced_motion)
	set_meta("motion_animation_drive", _drive_id)
	set_meta("motion_animation_cached_nodes", _cached_node_count())
	set_meta("motion_animation_budget", "cached_procedural_web")
	_cache_ready = true


func _scan_animation_nodes(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Node3D:
			var spatial := child as Node3D
			if child.is_in_group("mecha_native_locomotion"):
				continue
			if child.is_in_group("mecha_articulated_segment"):
				_remember_transform(spatial)
				_segments.append(spatial)
			if child.is_in_group("mecha_locomotion_contact"):
				_remember_transform(spatial)
				_contacts.append(spatial)
			if child.is_in_group("mecha_locomotion_joint"):
				_remember_transform(spatial)
				_joints.append(spatial)
			if child.is_in_group("mecha_locomotion_rotor"):
				_rotors.append(spatial)
			if child.is_in_group("mecha_suspension"):
				_remember_transform(spatial)
				_suspension_nodes.append(spatial)
			if child.is_in_group("mecha_track_link"):
				_remember_transform(spatial)
				_track_links.append(spatial)
			if child.is_in_group("mecha_rail_segment"):
				_remember_transform(spatial)
				_rail_segments.append(spatial)
			if child.is_in_group("mecha_propulsion_pod"):
				_remember_transform(spatial)
				_propulsion_pods.append(spatial)
			if child.is_in_group("mecha_glow"):
				spatial.set_meta("animation_glow_base_scale", spatial.scale)
				spatial.set_meta("animation_glow_phase", float(spatial.get_instance_id() % 23) * 0.31)
				_glow_nodes.append(spatial)
				_glow_size.append(spatial.scale)
				_glow_phase.append(float(spatial.get_meta("animation_glow_phase")))
				_burners.append(int(spatial.is_in_group("mecha_burner")))
		_scan_animation_nodes(child)


func _remember_transform(node: Node3D) -> void:
	if not node.has_meta("animation_base_transform"):
		node.set_meta("animation_base_transform", node.transform)
		node.set_meta("animation_base_position", node.position)
		node.set_meta("animation_base_rotation", node.rotation)
		node.set_meta("animation_base_scale", node.scale)


func _apply_camera_visibility(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Node3D:
			var spatial := child as Node3D
			if spatial.is_in_group("mecha_fps_occluder"):
				spatial.visible = false if _is_native_locomotion_node(spatial) else not first_person
			if spatial.is_in_group("mecha_cockpit_interior"):
				spatial.visible = first_person
		_apply_camera_visibility(child)


func _find_drive_id(node: Node) -> String:
	if node.is_in_group("mecha_locomotion_module"):
		return String(node.get_meta("drive_id", "mecha_legs"))
	for child: Node in node.get_children():
		var found := _find_drive_id(child)
		if not found.is_empty():
			return found
	return ""


func _is_native_locomotion_node(node: Node) -> bool:
	var cursor: Node = node
	while cursor != null and cursor != self:
		if cursor.is_in_group("mecha_native_locomotion"):
			return true
		cursor = cursor.get_parent()
	return false


func _enforce_native_locomotion_hidden() -> void:
	for child: Node in get_children():
		if child.is_in_group("mecha_native_locomotion"):
			_hide_native_branch(child)


func _hide_native_branch(node: Node) -> void:
	if node is Node3D:
		(node as Node3D).visible = false
	for child: Node in node.get_children():
		_hide_native_branch(child)


func _locomotion_speed() -> float:
	return clampf((_smoothed_speed - 0.08) / 0.92, 0.0, 1.35)


func _motion_scale() -> float:
	return 0.0 if reduced_motion else 1.0


func _gait_rate(locomotion_speed: float) -> float:
	match _drive_id:
		"multi_support": return lerpf(1.1, 12.5, clampf(locomotion_speed, 0.0, 1.0))
		"mecha_legs": return lerpf(0.9, 9.2, clampf(locomotion_speed, 0.0, 1.0))
		"treads", "articulated_rail": return lerpf(0.5, 10.5, clampf(locomotion_speed, 0.0, 1.0))
		"wheels", "sphere_drive", "mono_gyro": return lerpf(0.4, 11.0, clampf(locomotion_speed, 0.0, 1.0))
		"ducted_fans": return lerpf(1.6, 8.0, clampf(locomotion_speed, 0.0, 1.0))
		_: return lerpf(0.8, 6.5, clampf(locomotion_speed, 0.0, 1.0))


func _stride_length() -> float:
	return 0.44 if _drive_id == "mecha_legs" else 0.28


func _step_height() -> float:
	return 0.32 if _drive_id == "mecha_legs" else 0.19


func _roll_response() -> float:
	match _drive_id:
		"treads", "articulated_rail": return 0.045
		"multi_support": return 0.065
		"hover_skids", "twin_antigrav", "ducted_fans": return 0.13
		_: return 0.095


func _pitch_response() -> float:
	match _drive_id:
		"treads", "articulated_rail": return 0.042
		"hover_skids", "twin_antigrav": return 0.085
		_: return 0.065


func _technology_bob(locomotion_speed: float) -> float:
	if reduced_motion:
		return 0.0
	match _drive_id:
		"mecha_legs": return sin(_gait_time * 2.0) * 0.036 * locomotion_speed
		"multi_support": return sin(_gait_time * 2.0) * 0.018 * locomotion_speed
		"wheels", "sphere_drive", "mono_gyro": return sin(_gait_time * 1.65) * 0.012 * locomotion_speed
		"treads", "articulated_rail": return sin(_gait_time * 1.35) * 0.007 * locomotion_speed
		"hover_skids", "twin_antigrav", "ducted_fans": return sin(_time * 2.3) * (0.045 + locomotion_speed * 0.018)
		_: return sin(_time * 1.8) * 0.02


func _impact_side() -> float:
	# A simultaneous armour update must preserve a known fault side.
	if maxf(_wear_step.x, _wear_step.y) > 0.025:
		return signf(_wear_step.y - _wear_step.x)
	return -1.0 if get_instance_id() % 2 == 0 else 1.0


func _cached_node_count() -> int:
	return _body_nodes.size() + _segments.size() + _contacts.size() + _joints.size() + _rotors.size() + _suspension_nodes.size() + _track_links.size() + _rail_segments.size() + _propulsion_pods.size() + _glow_nodes.size()
