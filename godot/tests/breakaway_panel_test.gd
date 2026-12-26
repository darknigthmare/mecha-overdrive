extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred(&"_test")


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)


func _tick(model: RacerVisual, frames: int) -> void:
	for i in frames:
		model._process(1.0 / 60.0)


func _build(chassis: Dictionary, hero: bool) -> RacerVisual:
	var model := MechaFactory.build(chassis, Color.WHITE, hero)
	root.add_child(model)
	model.set_process(false)
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO)
	_tick(model, 1)
	return model


func _test() -> void:
	for chassis: Dictionary in GameDatabase.CHASSIS:
		for hero: bool in [true, false]:
			var model := _build(chassis, hero)
			_exercise(model, String(chassis.id) + (" hero" if hero else " rival"))
			model.free()
	_budget()
	_race()
	_bench()
	if failures == 0:
		print("BREAKAWAY PASS - 10 chassis, 2 LODs, real panels, sparks, gravity, rebounds, lifetime, service, FPS, reduced motion, eco, track and bench")
	quit(0 if failures == 0 else 1)


func _exercise(model: RacerVisual, label: String) -> void:
	var left := model.impact_rig.sides[0]
	var right := model.impact_rig.sides[1]
	model.set_drive_condition(Vector2(0.48, 0), Vector2.ONE)
	_tick(model, 4)
	_check(left.panel == null and right.panel == null, label + " minor damage or heat")
	model.set_drive_condition(Vector2(0.89, 0), Vector2.ONE)
	_tick(model, 4)
	var panel := left.panel
	_check(panel != null and right.panel == null, label + " unambiguous release")
	if panel == null:
		return
	var piece := panel.fragment
	var start := piece.global_position
	var initial := panel.velocity
	_check(piece.visible and piece.top_level and not panel.socket.visible, label + " one visible body")
	_check(piece.mesh == panel.socket.mesh and piece.material_override == left.cover.surface, label + " reuse damaged finish")
	if left.trim != null:
		_check(not left.trim.part.visible and piece.get_child_count() == 1, label + " inlay stays attached to free panel")
	var sparks: Vector4 = model.exhaust._material.get_shader_parameter("fracture")
	_check(sparks.w == 1 and model.exhaust._hit.z == -1, label + " sparks at socket")
	model.position.x += 8.0
	_tick(model, 8)
	_check(piece.global_position.x < start.x and panel.velocity.y < initial.y, label + " free flight and gravity")
	var age := panel.age
	model._process(0.0)
	_check(age == panel.age, label + " freeze on pause")
	_tick(model, 56)
	_check(panel.bounces > 0 and piece.visible, label + " rebound")
	_tick(model, 40)
	_check(not piece.visible and panel.detached and not panel.socket.visible, label + " no debris after expiry")
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO, true)
	_tick(model, 6)
	_check(panel.socket.visible and panel.detached and not piece.visible, label + " incoming replacement")
	_tick(model, 54)
	_check(not panel.detached and panel.socket.visible and panel.socket.material_override == left.cover.original, label + " restored")
	if left.trim != null:
		_check(left.trim.part.visible, label + " inlay restored")
	model.set_drive_condition(Vector2(0.88, 0), Vector2.ZERO)
	_tick(model, 5)
	_check(panel.fragment == piece and piece.visible and panel.age < 0.1, label + " reusable geometry")
	model.set_camera_mode("fps")
	_check(not piece.visible and not panel.socket.visible, label + " clear on cockpit transition")
	model.set_drive_condition(Vector2.ONE, Vector2.ZERO)
	_tick(model, 4)
	model.set_camera_mode("tps")
	_check(right.panel != null and right.panel.fragment == null and not right.cover.part.visible, label + " cockpit damage retained without burst")
	_check(not piece.visible and not panel.socket.visible, label + " no stale debris")
	model.set_accessibility(true)
	_tick(model, 1)
	_check(not panel.detached and panel.socket.visible and right.cover.part.visible, label + " static reduced-motion damage")
	model.set_drive_condition(Vector2.ZERO, Vector2.ZERO, true)
	_tick(model, 1)
	model.set_drive_condition(Vector2.ONE, Vector2.ZERO)
	_tick(model, 6)
	_check(not piece.visible and panel.socket.visible and not model.exhaust.visible, label + " no reduced burst")


func _budget() -> void:
	root.set_meta(&"weather_quality", 0)
	for hero: bool in [true, false]:
		var model := _build(GameDatabase.CHASSIS[6], hero)
		model.set_drive_condition(Vector2.ONE, Vector2.ONE)
		_tick(model, 8)
		var left := model.impact_rig.sides[0]
		var right := model.impact_rig.sides[1]
		_check((left.panel != null) == hero and right.panel == null, "eco reserves one panel for the player")
		model.free()
	root.remove_meta(&"weather_quality")


func _race() -> void:
	var race := RaceController.new()
	root.add_child(race)
	race.set_process(false)
	race._config = {"track_id":"dunes", "mode":"quick", "category_chassis_id":"tracked", "racer_count":1, "drive_damage":true}
	race._build_track()
	race._build_racers()
	var unit := race._player as RacerState
	var model := race._visuals["player"]
	unit.distance = race._track_length - 1.0
	unit.speed = 48.0
	unit.drive.strike(0.87, -1.0)
	race._update_racer_visuals(0.0)
	_tick(model, 4)
	var panel := model.impact_rig.sides[0].panel
	_check(panel != null and panel._curve != null and panel.velocity.length() > 40.0, "track frame and inherited speed")
	if panel != null:
		_tick(model, 65)
		_check(panel._road_at > race._track_length + 5.0 and panel.bounces > 0, "debris crosses lap seam and bounces")
	var pad: Dictionary = race._workshops[0]
	unit.distance = float(pad.progress)
	unit.lane = float(pad.lane)
	race._audio = AudioDirector.new()
	race._process_marker_contact(unit, unit.snapshot())
	race._audio.free()
	race._update_racer_visuals(0.0)
	_tick(model, 60)
	_check(unit.drive.repairs == 1 and panel != null and not panel.detached and panel.socket.visible, "track workshop restores cover")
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
	_tick(bench._visual, 12)
	var panel := bench._visual.impact_rig.sides[1].panel
	_check(panel != null and panel.detached and panel.fragment.visible, "garage fault ejects casing")
	bench._fault_action(bench.Fault.REPAIR)
	_tick(bench._visual, 62)
	_check(panel != null and not panel.detached and panel.socket.visible and not panel.fragment.visible, "garage service")
	garage.free()
