extends SceneTree

var errors: Array[String] = []


func _initialize() -> void:
	call_deferred(&"_test")


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)


func _test() -> void:
	var total := 0
	for slot: Dictionary in GameDatabase.MODULE_SLOTS:
		for option: Dictionary in slot.options:
			var id := String(option.id)
			var craft := ""
			for chassis in GameDatabase.get_all_chassis():
				if chassis.division_id in option.allowed_divisions:
					craft = String(chassis.id)
					break
			_check(not craft.is_empty(), id + " compatible frame")
			var config := {}
			config[slot.id] = id
			for hero: bool in [true, false]:
				var model := MechaFactory.build(GameDatabase.get_chassis(craft), Color.WHITE, hero, config)
				_verify_model(model, String(slot.id), id)
				model.free()
			total += 1
	_check(total == 18, "all catalogued motors")
	_compare_responses()
	_race()
	if errors.is_empty():
		print("MODULE DYNAMICS PASS - 18 independent assemblies, 2 detail tiers, thermal, shield, EMP, impacts, pause and FPS")
	for failure in errors:
		push_error(failure)
	quit(0 if errors.is_empty() else 1)


func _tick(model: RacerVisual, count: int, dt: float = 1.0 / 60.0) -> void:
	for frame in count:
		model._process(dt)


func _verify_model(model: RacerVisual, slot: String, id: String) -> void:
	var rack := model.get_node("Module%s_%s" % [slot.capitalize(), id]) as Node3D
	var installed := rack.transform
	var hinges: Array[Node3D] = []
	var rest: Array[Transform3D] = []
	for child in rack.get_children():
		if child.is_in_group("mecha_module_joint"):
			var hinge := child as Node3D
			hinges.append(hinge)
			rest.append(hinge.transform)
			_check(hinge.get_child_count() > 0, id + " empty pivot")
	_check(not hinges.is_empty(), id + " no joints")
	model.set_motion(1.0, -0.8, true, 0.0, 0.32)
	model.set_module_inputs(0.9, 0.86, true, 1.8)
	_tick(model, 48)
	var state := model.module_telemetry()
	_check(state[slot + "_id"] == id and float(state[slot]) > 0.1, id + " telemetry")
	for channel: String in ["left", "right", "hit_left", "hit_right", "core", "mobility", "utility"]:
		_check(float(state[channel]) >= 0.0 and float(state[channel]) <= 1.0, id + " " + channel)
	for i in hinges.size():
		var pose := hinges[i].transform
		_check(not rest[i].is_equal_approx(pose) and pose.is_finite(), id + " active pivot " + str(i))
		_check(pose.origin.distance_to(rest[i].origin) < 0.55 and is_equal_approx(pose.basis.determinant(), 1.0), id + " rigid stroke")
	model.set_module_focus(slot)
	_tick(model, 70)
	var deployed := rack.position
	_check(deployed.distance_to(installed.origin) > 1.0, id + " bench deployment")
	_tick(model, 60)
	_check(rack.position.distance_to(deployed) < 0.3, id + " no cumulative motion")
	model.set_module_focus("")
	model.set_accessibility(true)
	_tick(model, 1)
	_check(rack.transform.is_equal_approx(installed), id + " rack returned")
	for i in hinges.size():
		_check(hinges[i].transform.is_equal_approx(rest[i]), id + " no movement")
	model.set_camera_mode("fps")
	for hinge in hinges:
		for part in hinge.get_children():
			_check(not (part as Node3D).visible, id + " clear cockpit")


func _compare_responses() -> void:
	var config := {"utility":"utility_coolant", "mobility":"mobility_vector", "core":"core_overdrive"}
	var a := MechaFactory.build(GameDatabase.get_chassis("biped"), Color.WHITE, true, config)
	var b := MechaFactory.build(GameDatabase.get_chassis("biped"), Color.WHITE, true, config)
	a.set_module_inputs(0.0, 1.0, false)
	b.set_module_inputs(0.0, 0.0, false)
	_tick(a, 60)
	_tick(b, 60)
	var hot := a.module_telemetry()
	_check(hot.utility > 0.96 and hot.mobility == 0.0 and b.module_telemetry().utility == 0.0, "independent heat demand")
	var cold_rack := b.get_node("ModuleUtility_utility_coolant") as Node3D
	var hot_rack := a.get_node("ModuleUtility_utility_coolant") as Node3D
	var cold := cold_rack.get_meta("module_surface") as StandardMaterial3D
	var warm := hot_rack.get_meta("module_surface") as StandardMaterial3D
	_check(cold != warm and warm.emission != cold.emission, "per-racer material")
	a.set_module_inputs(1.0, 1.0, true)
	a.set_motion(1.0, 0.0, true, 0.0)
	_tick(a, 60)
	a.set_camera_mode("fps")
	a.notify_impact(1.0, 1.0)
	_tick(a, 3)
	var impact := a.module_telemetry()
	_check(impact.hit_left > 0.6 and impact.hit_right == 0.0 and impact.left < impact.right, "FPS left impulse")
	a.set_module_inputs(1.0, 1.0, true, 0.0, 1.0)
	_tick(a, 60)
	_check(a.module_telemetry().core < 0.2 and a.module_telemetry().utility < 0.2, "EMP suppresses actuation")
	a.free()
	b.free()
	var guard := MechaFactory.build(GameDatabase.get_chassis("tracked"), Color.WHITE, true, {"utility":"utility_aegis"})
	guard.set_module_inputs(0.0, 0.0, false, 4.0)
	_tick(guard, 45)
	_check(guard.module_telemetry().utility > 0.95 and guard.module_telemetry().mobility == 0.0, "shield response at rest")
	guard.free()


func _race() -> void:
	var race := RaceController.new()
	root.add_child(race)
	race.set_process(false)
	# Exercise the race-to-rig path without opening an unrelated audio stream.
	race._config = {"track_id":"dunes", "mode":"quick", "category_chassis_id":"tracked", "racer_count":1, "drive_damage":true}
	race._build_track()
	race._build_racers()
	var driver := race._player as RacerState
	var model := race._visuals["player"]
	driver.step(1.0 / 30.0, {"throttle":1.0}, {})
	driver.heat = 0.87
	driver.apply_emp(1.1)
	driver.drive.strike(0.65, -1.0)
	race._update_racer_visuals(0.05)
	_check(model._wear == driver.drive.wear and model._thermal == driver.drive.thermal, "live drive condition")
	_check(model._heat == driver.heat and model._throttle > 0 and model._emp > 0.0, "live race inputs")
	race._on_hud_pause(true)
	_check(not model.is_processing(), "freeze on pause")
	race._on_hud_pause(false)
	_check(model.is_processing(), "resume")
	race.free()
