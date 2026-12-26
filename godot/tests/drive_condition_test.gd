extends SceneTree

const Condition := preload("res://scripts/race/drive_condition.gd")
const STEP := 1.0 / 120.0
const GAS := {"throttle": 1.0}
var failures := 0


func _initialize() -> void:
	call_deferred(&"_test")


func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1


func _test() -> void:
	for chassis: Dictionary in GameDatabase.get_all_chassis():
		_run_pair(chassis.id)
	_recovery()
	_contacts()
	_audio()
	_rules()
	_service()
	if failures == 0:
		print("DRIVE CONDITION PASS - 10 classes, 8 circuits, controls, repairs, AI, stereo and isolated records")
	quit(0 if failures == 0 else 1)


func _driver(id: String, enabled: bool = true) -> RacerState:
	var unit := RacerState.new().configure({"lane": 0.0, "distance": 0.0, "chassis_id": id, "drive_damage": enabled})
	unit.speed = unit.top_speed * 0.78
	unit._throttle_memory = 1.0
	return unit


func _run_pair(id: String) -> void:
	var left := _driver(id)
	var right := _driver(id)
	var full := _driver(id, false)
	var counter := _driver(id)
	left.drive.strike(0.78, -1.0)
	right.drive.strike(0.78, 1.0)
	counter.drive.strike(0.78, -1.0)
	for frame in 144:
		left.step(STEP, GAS, {})
		right.step(STEP, GAS, {})
		full.step(STEP, GAS, {})
		counter.step(STEP, {"throttle": 1.0, "steer": 0.26}, {"grip": 0.60})
	_check(left.speed < full.speed * 0.94 and is_equal_approx(left.speed, right.speed), id + " power loss")
	_check(left.lane < -0.035 and is_equal_approx(left.lane, -right.lane), id + " mirrored yaw")
	_check(counter.lane > 0.0, id + " countersteer on low grip")
	_check(left.drive.power.x < 0.6 and left.drive.power.y == 1.0, id + " unilateral power")
	var ai := left.ai_controls({})
	_check(not ai.boost and float(ai.throttle) < 0.5, id + " cool while moving")
	print("DRIVE %s full %.2f km/h, hit %.2f km/h, lane %.3f" % [id, full.speed * 3.6, left.speed * 3.6, left.lane])


func _recovery() -> void:
	var coast := Condition.new()
	var hot := Condition.new()
	for drive: Condition in [coast, hot]:
		drive.strike(1.0, 1.0)
	for i in 120:
		coast.advance(STEP, 0.0, 0.0, 0.0, false, 1.0)
		hot.advance(STEP, 1.0, 0.0, 0.0, true, 1.0)
	_check(coast.thermal.y < 0.1 and hot.thermal.y > 0.90 and coast.wear.y < hot.wear.y, "throttle vs cooling")
	_check(hot.power.y >= 0.199 and hot.power.x == 1.0, "power bounded")
	for i in 300:
		coast.advance(STEP, 0.0, 0.0, 0.0, false, 0.4)
	_check(coast.power == Vector2.ONE and coast.repairs == 0, "passive recovery")
	var results: Array[Vector2] = []
	for hz: int in [30, 60, 120]:
		var rig := Condition.new()
		rig.strike(0.66, -1.0)
		for frame in hz:
			rig.advance(1.0 / hz, 1.0, 0.0, 0.1, false, 0.8)
		results.append(rig.power)
	_check(results[0].distance_to(results[2]) < 0.005, "bench cadence")
	var full := _driver("tracked")
	full.drive.strike(1.0, 0.0)
	_check(full.drive.power.x == full.drive.power.y and full.drive.power.y < 1.0, "centred impact")
	full.item = "repair"
	full.armor = full.armor_max * 0.4
	full.use_item()
	_check(full.drive.power == Vector2.ONE and full.drive.thermal == Vector2.ZERO and full.drive.repairs == 1, "repair drone")
	_check(is_equal_approx(full.armor, full.armor_max * 0.74), "armour restored")
	_check(full.snapshot().drive_repaired and full.drive.peak_loss.x > 0.25, "confirmation and history")
	full.configure({"drive_damage": true})
	_check(full.drive.peak_loss == Vector2.ZERO and not full.snapshot().drive_repaired, "new race resets damage")


func _contacts() -> void:
	var unit := _driver("biped")
	unit.apply_hit(20.0, 0.4)
	_check(unit.drive.wear.x > 0.5 and unit.drive.wear.y == 0.0, "positive shove hits left")
	unit = _driver("tracked")
	var hull := unit.armor
	unit.apply_hit(0.4, -0.48, true)
	_check(hull - unit.armor < 0.2 and unit.armor < hull, "rubbing spares most armor")
	hull = unit.armor
	_check(unit.drive.wear == Vector2.ZERO, "ignore rubbing")
	unit.apply_hit(1.6, -0.48, true)
	_check(is_equal_approx(hull - unit.armor, 1.6), "heavy rams still cost full armor")
	var first := unit.drive.wear
	unit.apply_hit(1.6, -0.48, true)
	_check(first.y > 0.0 and first == unit.drive.wear, "contact debounced")
	unit = _driver("biped", false)
	unit.apply_hit(25.0, -0.3)
	_check(unit.drive.wear == Vector2.ZERO and unit.armor < unit.armor_max, "legacy dynamics")
	unit = _driver("tracked")
	unit.item = "shield"
	unit.use_item()
	unit.apply_hit(25.0, 0.3)
	_check(unit.drive.wear == Vector2.ZERO and not unit.apply_ground_mine(), "shield and airborne drive")
	unit = _driver("biped")
	unit.apply_hit(10.0, 0.3, false, false)
	unit.apply_emp(1.0)
	_check(unit.drive.wear == Vector2.ZERO, "electrical interference")
	unit.lane = unit.lane_limit - 0.002
	unit.lane_velocity = 1.0
	unit.step(STEP, {"steer": 1.0}, {})
	var after := unit.drive.wear.y
	for frame in 90:
		unit.step(STEP, {"steer": 1.0}, {})
	_check(after > 0.12 and unit.drive.wear.y < after and unit.drive.wear.x == 0.0, "one hit on right rail")


func _audio() -> void:
	var mix := AudioDirector.new()
	mix.music_gain = 0.0
	mix.sfx_gain = 0.0
	mix.drive_power = Vector2(0.24, 1.0)
	var energy := Vector2.ZERO
	for i in 3400:
		energy += mix._sample_frame().abs()
	_check(energy.x < energy.y * 0.65 and energy.x > 0.0, "stereo motor")
	mix.muted = true
	_check(mix._sample_frame() == Vector2.ZERO, "mute")
	mix.free()


func _rules() -> void:
	var race := RaceController.new()
	_check(is_equal_approx(race._item_damage(25.0), 25.0), "classic item damage preserved")
	race._config = {"drive_damage": true}
	_check(is_equal_approx(race._item_damage(25.0), 7.5), "mechanical race weapon balance")
	race.free()
	var session := GameSessionService.new()
	var save := SaveSystemService.new()
	var path := "user://test_drive_%s" % Time.get_ticks_usec()
	save._save_path = path + ".json"
	save._backup_path = path + ".bak"
	save._temp_path = path + ".tmp"
	save.profile = save._default_profile()
	session._save_system_override = save
	var keys: Array[String] = []
	for enabled: bool in [false, true]:
		var config := session.configure({"mode":"quick", "track_id":"dunes", "drive_damage":enabled})
		keys.append(String(config.record_key))
		_check(config.drive_damage == enabled, "quick option")
		var result := session.complete_race({"elapsed":51.0 if enabled else 49.0, "position":1, "finished":true,
			"drive_peak_loss":Vector2(0.42, 0.0), "drive_repairs":1})
		_check(result.new_record and result.has("drive_peak_loss") == enabled, "separate race report")
		if enabled:
			_check(result.drive_repairs == 1 and result.drive_peak_loss.x > 0.4, "repair report")
	save.load_profile()
	var records: Dictionary = save.profile.class_records
	_check(keys[0] != keys[1] and records.get(keys[0]) == 49.0 and records.get(keys[1]) == 51.0, "records after reload")
	_check(session.configure({"mode":"elimination","drive_damage":true}).drive_damage, "elimination")
	for mode: String in ["time_trial", "grand_prix"]:
		var cfg := session.configure({"mode":mode, "drive_damage":true, "championship_id":"command_cup"})
		_check(not cfg.drive_damage and not String(cfg.record_key).contains("+drive"), mode + " protected")
	for file: String in [save._save_path, save._temp_path, save._backup_path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	session.free()
	save.free()


func _service() -> void:
	for world: Dictionary in GameDatabase.get_all_tracks():
		var race := RaceController.new()
		race._config = {"track_id":world.id, "drive_damage":true, "items_enabled":false}
		race._build_track()
		_check(race._workshops.size() == 2, world.id + " two workshops")
		for zone in TrackHazardSystem.zones(world, race._track_length):
			var distance := float(zone.center_distance)
			var lane := float(zone.lane_center)
			var expected := TrackHazardSystem.sample(world, race._track_length, distance, lane)
			var cached := race._hazard_sample(distance, lane)
			_check(cached == expected and cached.active, world.id + " cached risk")
			cached.clear()
			_check(race._hazard_sample(distance, lane) == expected, world.id + " isolated sampling")
		for marker: Dictionary in race._workshops:
			var driver := _driver("tracked")
			driver.item = "shield"
			driver.drive.strike(0.8, 1.0)
			driver.distance = float(marker.progress) - 74.0
			var approach := {}
			race._service_approach(driver.snapshot(), approach)
			_check(is_equal_approx(float(approach.get("service_distance", 0.0)), 74.0), "distance to service")
			driver.distance = marker.progress
			driver.lane = 0.0
			race._process_marker_contact(driver, driver.snapshot())
			_check(driver.drive.wear.y > 0.0, "missed workshop")
			driver.lane = marker.lane
			race._process_marker_contact(driver, driver.snapshot())
			_check(driver.drive.power == Vector2.ONE and driver.drive.repairs == 1 and driver.item == "shield", "workshop repairs without using item")
			driver.drive.strike(0.6, 1.0)
			race._process_marker_contact(driver, driver.snapshot())
			_check(driver.drive.repairs == 1, "workshop cooldown")
			race._update_marker_cooldowns(3.0)
			race._process_marker_contact(driver, driver.snapshot())
			_check(driver.drive.repairs == 2, "workshop ready again")
		race.free()
