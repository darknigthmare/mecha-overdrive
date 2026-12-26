extends SceneTree

var _failures: Array[String] = []


func _initialize() -> void:
	for chassis: Dictionary in GameDatabase.CHASSIS:
		for hero: bool in [true, false]:
			var model := MechaFactory.build(chassis, Color.WHITE, hero)
			_check(model, String(chassis.id) + (" hero" if hero else " rival"))
			model.free()
	for failure in _failures:
		push_error(failure)
	if _failures.is_empty():
		print("DRIVE FX: PASS (10 chassis, hero/rival, wear, heat, output, impact, visibility)")
	quit(0 if _failures.is_empty() else 1)


func _check(model: RacerVisual, label: String) -> void:
	var jets := model.exhaust
	var material := jets.material_override as ShaderMaterial
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO)
	model.set_motion(0, 0, false, 0, 0)
	_step(model, 1)
	_expect(not jets.visible, label + " idle")
	model.set_module_inputs(1.0, 0.0, false)
	model.set_motion(1, 0, true, 0, 0)
	_step(model, 95)
	var normal := _pair(model)
	var full := _jets(material)
	_expect(normal.x > 0.9 and normal.y > 0.9 and full.x > 0.8 and full.y > 0.8, label + " steady boost")
	for side: int in [0, 1]:
		var damage := Vector2.ZERO
		damage[side] = 1.0
		model.set_drive_condition(damage, damage)
		model.set_motion(1, 0, true, 0.12 + side * 0.12, 0)
		_step(model, 1)
		var pulse: Vector3 = material.get_shader_parameter("hit")
		_expect(pulse.y > 0 and pulse.z == 2 * side - 1, label + " spark side")
		_step(model, 90)
		var ratio := Vector2.ONE - damage * 0.80
		_expect((_pair(model) / normal).distance_to(ratio) < 0.002, label + " telemetry")
		_expect((_jets(material) / full).distance_to(ratio) < 0.002, label + " jet output")
		_expect(material.get_shader_parameter("faults") == Vector4(damage.x, damage.y, damage.x, damage.y), label + " smoke side")
		_expect(material.get_shader_parameter("hit") == Vector3.ZERO, label + " expired spark")
	model.set_drive_condition(Vector2(0.5, 0), Vector2(0, 1))
	_step(model, 1)
	_expect((_pair(model) / normal).distance_to(Vector2(0.69, 0.82)) < 0.002, label + " independent heat and wear")
	model.set_module_inputs(0, 0, false)
	model.set_motion(0, 0, false, 0, 1)
	_step(model, 60)
	_expect(jets.visible and _jets(material).length() < 0.001, label + " fault visible at rest")
	model.set_camera_mode("fps")
	_step(model, 1)
	_expect(not jets.visible, label + " cockpit")
	model.set_camera_mode("tps")
	_step(model, 1)
	_expect(jets.visible, label + " external")
	model.set_accessibility(true)
	_step(model, 1)
	_expect(not jets.visible, label + " reduced motion")
	model.set_accessibility(false)
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO)
	_step(model, 1)
	_expect(not jets.visible, label + " repair")


func _step(model: RacerVisual, ticks: int) -> void:
	for i in ticks:
		model._process(1.0 / 60.0)


func _pair(model: RacerVisual) -> Vector2:
	var data := model.module_telemetry()
	return Vector2(data.left, data.right)


func _jets(material: ShaderMaterial) -> Vector2:
	return Vector2(material.get_shader_parameter("left_axis").w, material.get_shader_parameter("right_axis").w)


func _expect(pass_check: bool, message: String) -> void:
	if not pass_check:
		_failures.append(message)
