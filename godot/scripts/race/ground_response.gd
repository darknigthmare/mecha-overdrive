extends RefCounted

## Forces shared by the two driving models. Relief = uphill grade, right
## bank, change of grade. Pose = roll (rad), compression (m), yaw (rad),
## and low obstacle clearance (m). One instance per pilot, no global clock.
var pose := Vector4.ZERO
var traction := 1.0
var response := 1.0
var slide := 1.0
var corner_loss := 1.0
var slope_force := 0.0
var bank_pull := 0.0
var soft_drag := 1.0
var debris := 1.0
var anchor := 0.0
var load := 0.0
var landing := 0.0
var _vertical := 0.0
var _rearm := 0.0
var _boost_held := false


func _stride(racer: RacerState, dt: float, boost: bool, pace: float) -> void:
	_rearm = maxf(0.0, _rearm - dt)
	if boost and not _boost_held and _rearm <= 0.0 and pace >= 0.43 and racer.boost_energy >= 0.08 and racer._emp_time <= 0.0:
		_vertical = 5.9
		_rearm = 1.25
		racer.boost_energy -= 0.045
	if pose.w <= 0.0 and _vertical <= 0.0:
		return
	# Same vertical field as the magnetic ramps, with a much shorter hop.
	pose.w = maxf(0.0, pose.w + dt * (_vertical - 12.0 * dt))
	_vertical -= 24.0 * dt
	if pose.w <= 0.0:
		_vertical = 0.0
		landing = 1.0


func advance(racer: RacerState, dt: float, context: Dictionary, steer: float, throttle: float, boost: bool, button := false) -> void:
	var pace := clampf(racer.speed / racer.top_speed, 0.0, 1.23)
	var brake := racer.brake_input
	var drift := racer.drift_active
	var grade: Vector3 = context.get("relief", Vector3.ZERO)
	var loose := 0.0
	var airborne := false
	if racer.frontier:
		grade = racer.frontier.relief()
		loose = racer.frontier.rough
		airborne = racer.frontier.flight >= 0
		if racer.frontier.landing > 0.0:
			landing = clampf(racer.frontier.landing / 16.0, 0.0, 1.0)
	elif context.get("hazard","") in ["sand","mud","debris"]:
		loose = context.get("hazard_intensity",1.0)
	landing = maxf(0.0, landing - dt * 3.8)
	var bank := clampf(grade.y, -0.3, 0.3)
	var crest := smoothstep(0.02,0.17,-grade.z) * minf(1.0,pace)
	var press := smoothstep(0.02,0.17,grade.z) * minf(1.0,pace)
	var input_load := steer * minf(pace, 1.0)
	load = lerpf(load, input_load, 1.0 - exp(-dt * 8.0 / racer.mass))
	var roll := 0.0
	var yaw := 0.0
	var wing := 1.0
	var compression := press * 0.046 - crest * 0.026
	traction = 1.0
	response = 1.0
	slide = 1.0
	soft_drag = 1.0
	debris = 1.0
	corner_loss = 1.0
	match racer.chassis_id:
		"biped":
			if not racer.frontier and racer.drive_id == "mecha_legs":
				_stride(racer, dt, boost, pace)
				# Thermal cut-off and recharge plates must not retrigger a held key.
				_boost_held = button
			var leap := smoothstep(0.0, 0.34, pose.w)
			traction -= leap * 0.48
			response -= leap * 0.38
			debris = 1.0 - leap
			compression += brake * pace * 0.055
			roll = -load * 0.045
		"tripod":
			# The third foot sets progressively when the pilot settles the wheel.
			var plant := 0.0 if drift else 1.0 - smoothstep(0.15,0.76,absf(steer))
			anchor = move_toward(anchor, plant, dt * (2.4 if plant > anchor else 5.0))
			slide -= 0.32 * anchor
			response -= 0.12 * anchor
			roll = load * 0.036 * anchor
			compression += anchor * pace * 0.025
		"quadruped":
			var bite := minf(1.0,brake + absf(bank)*2.5 + press*0.52)
			traction += bite * 0.18
			slide -= 0.26 * bite
			corner_loss -= bite * 0.22
			debris = 0.48
			roll = -load * bite * 0.065
			compression += bite * 0.035
		"hexapod":
			# Alternating tripods support a planted turn over broken ground.
			traction += loose * 0.15
			response += loose * 0.19
			soft_drag = 0.62
			debris = 0.58
			roll = bank * 0.24
		"octopod":
			slide = 0.79
			response = 0.84 + brake * 0.24
			corner_loss = 0.86
			debris = 0.36
			roll = load * 0.035
			compression += absf(load) * 0.046
		"hover":
			# Braking aligns the cushion with the direction of travel.
			var glide := minf(1.0,pace) * (1.0 - brake)
			response -= glide * (0.32 if drift else 0.18)
			slide += glide * (0.42 if drift else 0.16)
			yaw = -load * glide * 0.14
			wing = 0.44
			compression -= loose * 0.04
		"tracked":
			# Historical ID for the twin pod. Lifting the throttle frees
			# yaw authority, a boost pulls both pods into line.
			var tension := minf(1.0,pace) * (1.0 if boost else throttle * 0.72)
			response += (1.0 - tension) * 0.20
			corner_loss += absf(load) * tension * 0.22
			yaw = -load * (1.0 - tension) * 0.085
			wing = 0.65
		"monowheel":
			var aligned := maxf(0.0, load * steer)
			traction += aligned * 0.12
			corner_loss -= aligned * 0.30
			response -= maxf(0.0, -load * steer) * 0.24
			roll = -load * 0.26
		"orb":
			var coast := (1.0 - brake) * minf(1.0, pace)
			response -= absf(load-steer) * coast * 0.17
			slide += coast * 0.23
			corner_loss -= coast * 0.18
			yaw = -load * coast * 0.11
			roll = -load * 0.12
		"centurion":
			var suction := minf(1.0, pace * pace) * (1.0 - crest)
			traction += suction * 0.095 - crest * 0.13
			slide -= 0.12 * suction
			compression += 0.06 * suction
			wing = 0.72

	# A track conversion is possible on all ten frames, including the Pod.
	if racer.drive_id == "treads":
		debris = minf(debris,0.24)
		soft_drag *= 0.66
		traction += loose * 0.19
		slide *= 0.89
		corner_loss *= 1.0 + absf(load) * 0.12
		roll *= 0.48
	if airborne or pose.w > 0.0:
		wing = 0.0
	slope_force = -9.81 * clampf(grade.x,-0.36,0.36) * wing * smoothstep(0.1,6.0,racer.speed)
	bank_pull = -bank * minf(1.0,pace) * 0.64 * slide * wing
	var recovery := landing * (0.4 if racer.chassis_id in ["quadruped","hexapod"] else 1.0)
	response *= 1.0 - recovery * 0.22
	pose.x = roll
	pose.y = compression + recovery * 0.10
	pose.z = yaw


func launch(racer: RacerState) -> float:
	if racer.drive_id == "mecha_legs":
		if racer.chassis_id == "biped": return 0.58
		if racer.chassis_id == "quadruped": return 0.33
	if racer.drive_id == "hover_skids" and racer.boosting:
		return 0.23
	return 0.0
