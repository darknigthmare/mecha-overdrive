extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred(&"_test")


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)


func _test() -> void:
	for chassis: Dictionary in GameDatabase.CHASSIS:
		for hero: bool in [true, false]:
			var model := MechaFactory.build(chassis, Color.WHITE, hero)
			_exercise(model, String(chassis.id) + (" hero" if hero else " rival"))
			model.free()
	_race()
	_bench()
	if failures == 0:
		print("IMPACT RIG PASS - 10 frames, 2 LODs, cable, hinges, weld, repeat impact, FPS, reduced motion, race and bench")
	quit(0 if failures == 0 else 1)


func _tick(model: RacerVisual, frames: int) -> void:
	for i in frames:
		model._process(1.0 / 60.0)


func _exercise(model: RacerVisual, label: String) -> void:
	var rig := model.impact_rig
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO)
	_tick(model, 1)
	_check(not rig._bound, label + " no fault cost on grid")
	model.set_drive_condition(Vector2(1, 0), Vector2(0.9, 0))
	_tick(model, 1)
	_check(rig.dent.x > 0 and rig.dent.x < 1 and rig.dent.y == 0, label + " progressive crush")
	_tick(model, 18)
	var left := rig.sides[0]
	var right := rig.sides[1]
	var hinges := 0
	var cable := false
	_check(left.active and not right.active and not right.plates.is_empty(), label + " one side only")
	for plate in left.plates:
		_check(plate.part.material_override == plate.surface and plate.surface != null, label + " local material")
		if plate.hinged:
			hinges += 1
			var moved := plate.part.transform
			var rest: Transform3D = plate.part.get_meta("animation_base_transform")
			var base := model.pod_dynamics._body
			if base == null:
				for part in model.get_children():
					if part.is_in_group("mecha_chassis_detail"):
						base = part as Node3D
						break
			var relative := base.transform.affine_inverse() * moved
			var pin := Vector3(0, 0, -0.39)
			_check((relative * pin).distance_to(rest * pin) < 0.001, label + " seated hinge")
			_check(not relative.basis.is_equal_approx(rest.basis), label + " bent plate")
			_check(relative.basis.get_scale().distance_to(rest.basis.get_scale()) < 0.001, label + " rigid livery")
		if String(plate.part.name).begins_with("Feed_"):
			cable = true
			_check(bool(plate.surface.get_shader_parameter("feed")) and (plate.part.mesh as CylinderMesh).rings == 5, label + " cable tension")
	_check(hinges > 0, label + " hinges exist")
	if model._drive_id == "twin_antigrav":
		_check(cable and model.pod_dynamics._pods[0].flap.rotation.x < -0.45, label + " damaged pod")
	for plate in right.plates:
		_check(plate.part.material_override == plate.original, label + " intact flank")
	for i in 28:
		model.set_drive_condition(Vector2.ZERO, Vector2.ZERO, true)
		_tick(model, 1)
	_check(left.remaining > 0.44 and left.remaining < 0.52 and rig.dent.x > 0.1 and rig.dent.x < 0.9, label + " single repair edge")
	var timer := left.remaining
	model._process(0.0)
	_check(timer == left.remaining, label + " pause")
	model.set_camera_mode("fps")
	for plate in left.plates:
		_check(not plate.part.visible, label + " cockpit clear")
	_tick(model, 40)
	model.set_camera_mode("tps")
	_check(not left.active and rig.dent == Vector2.ZERO, label + " weld complete")
	for plate in left.plates:
		_check(plate.part.material_override == plate.original, label + " restored paint")
	model.set_drive_condition(Vector2.ONE, Vector2.ONE)
	_tick(model, 10)
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO, true)
	_tick(model, 8)
	model.set_drive_condition(Vector2(0, 0.77), Vector2.ZERO)
	_tick(model, 6)
	_check(left.remaining > 0 and right.remaining == 0, label + " isolated interruption")
	model.set_accessibility(true)
	_tick(model, 1)
	_check(not left.active and right.active and right.previous.z == -1, label + " reduced motion")
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO, true)
	_tick(model, 1)
	_check(not right.active, label + " reduced instant reset")
	model.set_accessibility(false)
	model.set_drive_condition(Vector2.ZERO, Vector2(1, 0))
	_tick(model, 1)
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO, true)
	_tick(model, 1)
	_check(left.remaining > 0 and rig.dent == Vector2.ZERO, label + " heat-only service cannot dent the shell")


func _race() -> void:
	var race := RaceController.new()
	root.add_child(race)
	race.set_process(false)
	race._config = {"track_id":"dunes", "mode":"quick", "category_chassis_id":"tracked", "racer_count":1, "drive_damage":true}
	race._build_track()
	race._build_racers()
	var unit := race._player as RacerState
	var model := race._visuals["player"]
	unit.drive.strike(0.75, -1.0)
	race._update_racer_visuals(0.0)
	_tick(model, 15)
	var pad: Dictionary = race._workshops[0]
	unit.distance = float(pad.progress)
	unit.lane = float(pad.lane)
	# Deliver the normal service event without starting an audio stream.
	race._audio = AudioDirector.new()
	race._process_marker_contact(unit, unit.snapshot())
	race._audio.free()
	race._update_racer_visuals(0.0)
	_tick(model, 5)
	_check(unit.drive.repairs == 1 and model.impact_rig.sides[0].remaining > 0.7, "track service reached the visual")
	race.free()


func _bench() -> void:
	var service := root.get_node("SaveSystem") as SaveSystemService
	service.profile = service._default_profile()
	var garage := preload("res://scenes/garage.tscn").instantiate() as GarageScreen
	root.add_child(garage)
	garage._show_chassis(6)
	garage.open_drawer("bench")
	var bench := garage.bench
	bench._fault_toggle.pressed.emit()
	bench._fault_action(bench.Fault.RIGHT)
	_tick(bench._visual, 15)
	bench._fault_action(bench.Fault.REPAIR)
	_tick(bench._visual, 5)
	_check(bench._visual.impact_rig.sides[1].remaining > 0.7, "garage service reached the visual")
	garage.free()
