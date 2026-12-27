extends SceneTree

const DT := RaceController.FIXED_STEP
const Convoy := preload("res://scripts/systems/convoy.gd")
var failures := 0
var session: GameSessionService
var save: SaveSystemService


func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _test() -> void:
	_parts()
	_repair()
	_timekeeping()
	session = root.get_node("GameSession") as GameSessionService
	save = root.get_node("SaveSystem") as SaveSystemService
	var path := "user://convoy_drive_%s" % Time.get_ticks_usec()
	save._save_path = path + ".json"
	save._temp_path = path + ".tmp"
	save._backup_path = path + ".bak"
	save.profile = save._default_profile()
	save.profile.convoy = Convoy.read({"version":1, "path":["forge"], "spares":2})
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	_controls()
	await _course(true)
	save.load_profile()
	_check(save.profile.convoy.spares == 1 and save.profile.convoy.locked == "signal", "abandonment consumes one spare")
	await _course(false)
	save.load_profile()
	_check(save.profile.convoy.step == 2 and "guard" in save.profile.convoy.parts, "unlocked guard on reload")
	for suffix: String in [".json", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("CONVOY DRIVE ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _car(parts: Array = [], objective := "clean") -> RacerState:
	var unit := RacerState.new().configure({"is_player": true, "drive_damage": true, "lane": 0.0, "distance": 0.0,
		"chassis_id": "tracked", "track_length": 600.0, "total_laps": 2, "convoy": {"parts": parts, "objective": objective}})
	unit.speed = 35.0
	return unit


func _controls() -> void:
	var race := RaceController.new()
	race._config = {"convoy":{}, "category_chassis_id":"tracked"}
	Input.action_press(&"pod_left_thrust", 0.8)
	Input.action_press(&"pod_right_thrust", 0.4)
	var input := race._player_controls()
	_check(is_equal_approx(input.throttle, 0.6) and is_equal_approx(input.steer, 0.4), "differential levers")
	Input.action_press(&"pod_right_thrust", 0.8)
	_check(is_zero_approx(race._player_controls().steer), "matched thrust")
	Input.action_release(&"pod_left_thrust")
	_check(race._player_controls().steer < 0.0, "single right lever turns left")
	race._start_penalty_remaining = 0.5
	_check(race._player_controls().throttle == 0.0, "no bypass of start penalty")
	race._start_penalty_remaining = 0.0
	race._config.category_chassis_id = "biped"
	_check(race._player_controls().throttle == 0.0, "no effect on other chassis")
	race._config = {"category_chassis_id":"tracked"}
	_check(race._player_controls().steer < 0 and race._player_controls().throttle > 0, "Pod levers outside convoy")
	Input.action_release(&"pod_right_thrust")
	race.free()


func _parts() -> void:
	var base := _car()
	var kit := _car(["fins", "ram", "coil"])
	for unit: RacerState in [base, kit]:
		unit.heat = 0.3
		unit.step(DT, {"throttle": 1.0, "boost": true}, {})
	_check(kit.speed > base.speed and kit.heat > base.heat and kit.boost_energy > base.boost_energy, "thrust, heat and reserve")
	for unit: RacerState in [base, kit]:
		unit.heat = 0.3
		unit.step(DT, {}, {})
	_check(kit.heat < base.heat, "fins")
	base = _car()
	kit = _car(["guard", "wake"])
	for unit: RacerState in [base, kit]:
		unit.step(DT, {}, {"racers": [{"racer_id":"lead", "speed":35.0, "distance":17.0, "lane":0.0}]})
		unit.apply_hit(0.25, 0.18, true)
		_check(unit.convoy.hits == 0, "light rubbing")
		unit.apply_hit(1.50, -0.3, true)
		unit.apply_hit(1.50, -0.3, true)
		_check(unit.convoy.hits == 1, "heavy collision debounced")
	_check(kit.armor > base.armor and kit.drive.wear.y < base.drive.wear.y, "guard absorbs hull and motor damage")
	_check(kit.boost_energy > base.boost_energy and base.drafting, "slipstream")
	for i in 80:
		kit.step(DT, {"throttle": 1.0}, {})
	kit.apply_hit(1.50, 0.3, true)
	kit.apply_hit(10.0, 0.4)
	_check(kit.convoy.hits == 2, "separate contacts, weapons ignored")
	kit.configure({"is_player": true})
	_check(kit.convoy == null, "next race clears loan parts")
	kit.configure({"is_player": false, "convoy": {"parts": ["guard"]}})
	_check(kit.convoy == null, "AI keeps its standard physics")


func _repair() -> void:
	var base := _car()
	var kit := _car(["bleed"])
	for unit: RacerState in [base, kit]:
		unit.drive.strike(1.0, -1.0)
		for i in 54:
			unit.step(DT, {}, {})
	_check(kit.drive.repairs == 1 and kit.drive.power == Vector2.ONE and base.drive.repairs == 0, "short repair")
	_check(kit.speed < base.speed * 0.90, "speed cost")
	base.step(DT, {"boost":true}, {})
	_check(base.convoy.coasting == 0.0, "boost interrupts")
	for i in 104:
		base.step(DT, {}, {})
	base.step(DT, {"throttle":1.0}, {})
	_check(base.convoy.coasting == 0.0 and base.drive.repairs == 0, "throttle interrupts")
	base.drive.strike(1.0, -1.0)
	for i in 108:
		base.step(DT, {}, {})
	_check(base.drive.repairs == 1, "normal repair")


func _timekeeping() -> void:
	var unit := _car([], "relay")
	var clock := unit.convoy
	var start := clock.seconds
	clock.on_time(0.1, 200.0)
	_check(clock.gates == 1 and clock.seconds > start, "first gate")
	clock.on_time(0.1, 185.0)
	clock.on_time(0.1, 201.0)
	_check(clock.gates == 1 and is_equal_approx(clock.seconds, start + clock.bonus - 0.3), "no time farming on reset")
	unit = _car([], "relay")
	unit.speed = 0.0
	for i in 1600:
		unit.step(DT, {}, {})
		if unit.dnf:
			break
	_check(unit.dnf and unit.reason == "convoy_timeout" and unit.convoy.gates == 0, "relay expired")
	unit = _car([], "relay")
	unit.convoy.seconds = DT / 2.0
	unit.distance = 1199.99
	unit.step(DT, {}, {})
	_check(unit.dnf and not unit.finished, "late arrival cannot save a timed-out run")


func _course(abandon: bool) -> void:
	var race := RaceController.new()
	root.add_child(race)
	var config := session.configure({"convoy_id":"signal", "category_chassis_id":"tracked", "risk":false})
	_check(not config.is_empty(), "relay available")
	if config.is_empty():
		race.queue_free()
		return
	race.start(config)
	race.set_process(false)
	var unit := race._player as RacerState
	_check(unit.convoy.total_gates == 6 and unit.convoy.cooling > 1.0 and unit.chassis_id == "tracked", "grid equipment")
	_check(race._track.has_node("RelayGate1") and race._track.has_node("RelayGate2"), "timing lines")
	_check(race._hud._pause_goal.visible and not race._hud._retry_button.visible, "no free restart")
	if abandon:
		race._hud.show_pause(true)
		race._hud._menu_button.pressed.emit()
		_check(race._finished and session.last_result.get("reason") == "abandoned" and session.last_result.get("dnf", false), "abandonment before the start")
	else:
		race._briefing_remaining = 0.0
		race._countdown = 0.0
		race._running = true
		race._hud.hide_race_briefing()
		race._update_feedback()
		_check(race._hud._objective_label.text.contains("1/6"), "first gate visible")
		for tick in 9600:
			var steer := clampf(-unit.lane * 3.2 - race._curvature_at(unit.distance) * 0.35, -1.0, 1.0)
			race._mobile_control_strengths[&"race_accelerate"] = 1.0
			race._mobile_control_strengths[&"race_left"] = maxf(0.0, -steer)
			race._mobile_control_strengths[&"race_right"] = maxf(0.0, steer)
			race._step_simulation(DT)
			if race._finished:
				break
		_check(race._finished and unit.finished and session.last_result.get("convoy_gates") == 6, "two complete laps")
		_check(session.last_result.convoy_report.passed and session.last_result.reward == 700, "reward on finish")
		_check(session.last_result.get("convoy_hits") == unit.convoy.hits, "hit telemetry")
		print("Glacier ", race._track_length, " m, ", unit.convoy.bonus, " s/gate, ", race._elapsed, " s elapsed, ", unit.convoy.seconds, " s left")
	race._audio._player.stop()
	race.queue_free()
	await process_frame
	await create_timer(0.25).timeout
