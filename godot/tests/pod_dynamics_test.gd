extends SceneTree

var failed := false
const DRIVES := ["twin_antigrav", "hover_skids", "ducted_fans"]


func _initialize() -> void:
	for drive: String in DRIVES:
		for hero: bool in [true, false]:
			var model := _build("tracked", drive, hero)
			_test_rig(model, drive)
			model.free()
	_test_response()
	_test_clearance()
	if not failed:
		print("POD DYNAMICS PASS - nozzles, jets, links, heat, side impacts, brake, 30/60/120 Hz, reduced motion")
	quit(1 if failed else 0)


func _build(id: String, drive: String, hero: bool) -> RacerVisual:
	return MechaFactory.build(GameDatabase.get_chassis(id), Color.WHITE, hero,
			{"locomotion_id": "%s__%s__balanced" % [id, drive]})


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _frames(model: RacerVisual, count: int) -> void:
	for tick in count:
		model._process(1.0 / 60.0)


func _test_rig(model: RacerVisual, drive: String) -> void:
	model.set_motion(1, 0.88, true, 0.0, 0.0)
	model.set_module_inputs(1.0, 0.2, false)
	_frames(model, 44)
	var rig := model.pod_dynamics
	_check(rig.thrust.x > rig.thrust.y + 0.2 and rig.thrust.x <= 1.0, drive + " turn differential")
	var material := model.exhaust.material_override as ShaderMaterial
	var left: Vector4 = material.get_shader_parameter("left_axis")
	var right: Vector4 = material.get_shader_parameter("right_axis")
	_check(left.w > right.w and right.w > 0.0, drive + " asymmetric jets")
	var ports := 0
	for pod in rig._pods:
		_check(not pod.links.is_empty(), drive + " linked to hull")
		for rod in pod.links:
			var start: Vector3 = rod.get_meta("body_anchor")
			var end: Vector3 = rod.get_meta("pod_anchor")
			_check((rod.transform * (Vector3.DOWN * 0.5)).is_equal_approx(rig._body.transform * start), drive + " hull end")
			_check((rod.transform * (Vector3.UP * 0.5)).is_equal_approx(pod.node.transform * end), drive + " pod end")
		if pod.port == null:
			continue
		ports += 1
		var point: Vector4 = material.get_shader_parameter("left_port" if pod.side < 0 else "right_port")
		var axis := left if pod.side < 0 else right
		var pose := pod.node.transform * pod.nozzle.transform * pod.port.transform
		_check(pose.origin.is_equal_approx(Vector3(point.x, point.y, point.z)), drive + " jet position")
		_check(pose.basis.z.normalized().is_equal_approx(Vector3(axis.x, axis.y, axis.z)), drive + " jet direction")
	_check(ports == 2, drive + " port count")
	model.set_motion(0.7, 0.0, false, 0.0, 1.0)
	model.set_module_inputs(0.0, 1.0, false)
	_frames(model, 18)
	_check(not model.exhaust.visible and rig.thrust.length() < 0.01, drive + " braking")
	for pod in rig._pods:
		if pod.flap != null:
			_check(pod.flap.rotation.x < -0.75, drive + " brake flap")
		if pod.port != null:
			var lamp := pod.port.material_override as StandardMaterial3D
			_check(lamp.albedo_color.r > lamp.albedo_color.b, drive + " hot outlet")
	model.set_camera_mode("fps")
	model.set_motion(0.9, -0.8, true, 0.0, 0.0)
	model.set_module_inputs(1.0, 0.0, false)
	_frames(model, 40)
	_check(not model.exhaust.visible and rig.thrust.y > rig.thrust.x, drive + " cockpit telemetry")
	model.set_camera_mode("tps")
	model.set_accessibility(true)
	_frames(model, 3)
	for pod in rig._pods:
		_check(pod.node.transform.is_equal_approx(pod.rest), drive + " reduced motion")
	_check(not model.exhaust.visible, drive + " reduced jets")


func _test_response() -> void:
	var model := _build("tracked", "twin_antigrav", true)
	model.set_motion(1.0, 0.0, true, 0.0, 0.0)
	model.set_module_inputs(1.0, 0.1, false)
	_frames(model, 70)
	var rig := model.pod_dynamics
	for side: int in [-1, 1]:
		model.notify_impact(1.0, -side)
		_frames(model, 3)
		var struck := 0 if side < 0 else 1
		var other := 1 - struck
		_check(rig.thrust[other] - rig.thrust[struck] > 0.3, "local spool loss")
		_check(rig._pods[struck].offset.z > rig._pods[other].offset.z + 0.08, "local recoil")
		_frames(model, 85)
		_check(absf(rig.thrust.x - rig.thrust.y) < 0.01, "spool recovered")
	var reference := Vector3.ZERO
	for hz: int in [30, 60, 120]:
		rig.bind(model, model._propulsion_pods)
		for frame in hz:
			rig.advance(1.0 / hz, 0.96, 0.7, 1.0, 0.0, 1.0, 0.22, false)
		var offset := rig._pods[0].offset
		if hz == 30:
			reference = offset
		_check(reference.distance_to(offset) < 0.01, "spring cadence %d" % hz)
	model.free()


## Exercise actual vertices on the two long frames whose compact dampers
## previously let an intake dip below the road when hit mid-corner.
func _test_clearance() -> void:
	for id: String in ["tracked", "centurion"]:
		var shape := id + "__twin_antigrav__racing"
		var model := MechaFactory.build(GameDatabase.get_chassis(id), Color.WHITE, true, {"locomotion_id": shape})
		var width := TrackSafety.vehicle_footprint(id, LocomotionCatalog.get_configuration(shape)).x * 0.5
		model.set_motion(1.0, 1.0, true, 0.0, 0.0)
		model.set_module_inputs(1.0, 0.6, false)
		_frames(model, 40)
		model.notify_impact(1.0, -1.0)
		_frames(model, 4)
		for pod in model.pod_dynamics._pods:
			for part in pod.node.find_children("*", "MeshInstance3D", true, false):
				var mesh := part as MeshInstance3D
				var local := mesh.transform
				var parent := mesh.get_parent() as Node3D
				while parent != model:
					local = parent.transform * local
					parent = parent.get_parent() as Node3D
				var points: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				for point in points:
					var v := local * point
					if v.y < 0.0 or absf(v.x) > width:
						_check(false, "%s %s outside clearance" % [shape, mesh.name])
						break
		model.free()
