extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred(&"_test")


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)


func _tick(model: RacerVisual, frames: int) -> void:
	for frame in frames:
		model._process(1.0 / 60.0)


func _test() -> void:
	for chassis: Dictionary in GameDatabase.CHASSIS:
		for hero: bool in [true, false]:
			var model := MechaFactory.build(chassis, Color("fdb732"), hero)
			root.add_child(model)
			model.set_process(false)
			_exercise(model, String(chassis.id) + (" hero" if hero else " rival"), hero)
			model.free()
	root.set_meta(&"weather_quality", 0)
	var compact := MechaFactory.build(GameDatabase.CHASSIS[6], Color.WHITE, true)
	root.add_child(compact)
	compact.set_drive_condition(Vector2.ONE, Vector2.ONE)
	_tick(compact, 10)
	for unit in compact.accumulators:
		_check(unit.debris != null and unit.debris.fragment == null and not unit.part.visible, "Eco reserves debris for shell")
	compact.free()
	root.remove_meta(&"weather_quality")
	if failures == 0:
		print("HYDRAULICS PASS - 10 chassis, 2 LODs, stroke, thermal isolation, progressive rupture, repair, cockpit and Eco")
	quit(0 if failures == 0 else 1)


func _exercise(model: RacerVisual, label: String, hero: bool) -> void:
	_check(model.accumulators.size() == 2, label + " two units")
	if model.accumulators.size() != 2:
		return
	var left := model.accumulators[0]
	var right := model.accumulators[1]
	_check(left.part.mesh == right.part.mesh and left.part.mesh.get_surface_count() == 1, label + " shared mesh")
	_check(left.coating != right.coating and left.coating.get_shader_parameter("servo") != null, label + " isolated paint")
	_check(left.part.position.x < 0 and right.part.position.x > 0, label + " flank assignment")
	model.set_motion(0.75, 1, false, 0)
	model.set_drive_condition(Vector2.ZERO, Vector2(1,0))
	_tick(model, 35)
	_check(right.stroke - left.stroke > 0.4, label + " differential stroke")
	_check(left._previous.y == 1 and right._previous.y == 0, label + " one hot unit")
	var stroke := left.stroke
	model._process(0.0)
	_check(left.stroke == stroke, label + " frozen suspension")
	model.set_drive_condition(Vector2(0.72,0), Vector2.ZERO)
	_tick(model, 8)
	_check(left.part.visible and left.debris == null, label + " shell first")
	model.set_drive_condition(Vector2(0.97,0), Vector2.ONE)
	_tick(model, 6)
	_check(left.debris != null and not left.part.visible and right.part.visible, label + " unilateral release")
	if left.debris == null:
		return
	if hero and not DisplayServer.is_touchscreen_available():
		_check(left.debris.fragment != null and left.debris.fragment.visible, label + " airborne")
	else:
		_check(left.debris.fragment == null, label + " compact opponent")
	model.set_camera_mode("fps")
	model.set_drive_condition(Vector2.ONE, Vector2.ONE)
	_tick(model, 8)
	model.set_camera_mode("tps")
	_check(right.debris.fragment == null and not right.part.visible and not left.part.visible, label + " cockpit safety")
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO, true)
	_tick(model, 7)
	_check(right.part.visible and right.debris.detached, label + " seating")
	_tick(model, 58)
	_check(left.part.visible and right.part.visible and not right.debris.detached, label + " service")
	model.set_drive_condition(Vector2.ONE, Vector2.ONE)
	_tick(model, 10)
	model.set_accessibility(true)
	_tick(model, 1)
	_check(left.part.visible and right.part.visible and is_zero_approx(left.stroke), label + " reduced motion")
