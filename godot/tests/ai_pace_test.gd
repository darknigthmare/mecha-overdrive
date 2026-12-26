extends SceneTree

## Standing-start solo benchmark. RaceController supplies all three road samples,
## grip, local hazards, difficulty and the production 120 Hz AI/physics step.
const PILOTS := ["vex", "k17", "rook"]
const LEVELS := ["rookie", "pilot", "ace"]
const POD := "tracked"
const DT := RaceController.FIXED_STEP
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not InputMap.has_action(&"race_item"):
		InputMap.add_action(&"race_item")
	var started := Time.get_ticks_msec()
	var total := Vector3.ZERO
	var exits := Vector3i.ZERO
	var drifts := Vector3i.ZERO
	var brakes := Vector3i.ZERO
	var tuning := _pod_spec()
	for pilot: String in PILOTS:
		for level: String in LEVELS:
			_test_reaction(pilot, level, tuning)
	print("track       rookie | pilot | ace (s) | R-P | P-A | offroad R/P/A")
	for track: Dictionary in GameDatabase.TRACKS:
		var race := RaceController.new()
		race._config = {"track_id": track.id, "mode": "quick", "laps": 1, "items_enabled": false}
		race._running = true
		# Same curve and dimensions as TrackFactory.build, without scenery or pickups.
		var curve := TrackFactory._build_curve(track)
		race._track = Node3D.new()
		race.add_child(race._track)
		race._track_length = curve.get_baked_length()
		race._track_width = maxf(track.get("width", TrackFactory.DEFAULT_WIDTH), TrackSafety.minimum_road_width())
		race._track.set_meta("curve", curve)
		race._track.set_meta("length", race._track_length)
		race._track.set_meta("width", race._track_width)
		var means := Vector3.ZERO
		var fastest := Vector3.ONE * RaceController.MAX_RACE_SECONDS
		var slowest := Vector3.ZERO
		var offroad := Vector3i.ZERO
		for pilot: String in PILOTS:
			var times := Vector3.ZERO
			for i in LEVELS.size():
				var data := _lap(race, pilot, LEVELS[i], tuning)
				times[i] = data.time
				offroad[i] += data.exits
				drifts[i] += data.drift
				brakes[i] += data.brake
			if times.x <= times.y or times.y <= times.z:
				_fail("Difficulty order %s %s %s" % [track.id, pilot, times])
			means += times / PILOTS.size()
			fastest = fastest.min(times)
			slowest = slowest.max(times)
		print("%s | %.3f | %.3f | %.3f | %.3f | %.3f | %s | spread %s" % [track.id, means.x, means.y, means.z,
			means.x - means.y, means.y - means.z, offroad, slowest - fastest])
		if not (means.x > means.y and means.y > means.z):
			_fail("Difficulty order on " + String(track.id))
		total += means
		exits += offroad
		race.free()
	print("Overall ", total / GameDatabase.TRACKS.size(), " exits ", exits, " brake ticks ", brakes, " drift ticks ", drifts)
	print("AI PACE: ", "FAIL" if failed else "PASS", " ", Time.get_ticks_msec() - started, " ms")
	quit(1 if failed else 0)


func _pod_spec() -> Dictionary:
	var race := RaceController.new()
	var drive := LocomotionCatalog.get_configuration(LocomotionCatalog.get_default_configuration_id(POD))
	var stats := race._module_stats(race._default_loadout(POD))
	var drive_stats: Dictionary = drive.stats
	for key: String in stats:
		stats[key] += drive_stats.get(key, 0.0)
	race.free()
	return {"chassis_id": POD, "module_stats": stats, "locomotion_id": drive.id, "total_laps": 1,
		"seed": 733, "grid_index": 0, "distance": 0.0, "lane": 0.0}


func _lap(race: RaceController, pilot: String, level: String, tuning: Dictionary) -> Dictionary:
	var spec := tuning.duplicate()
	spec.merge({"racer_id": pilot, "pilot_id": pilot, "difficulty": level,
		"track_length": race._track_length, "track_width": race._track_width})
	var racer := RacerState.new().configure(spec)
	race._config.difficulty = level
	race._racers.assign([racer])
	race._elapsed = 0.0
	race._snapshots.clear()
	race._finish_order.clear()
	var exits := 0
	var outside := false
	var brake := 0
	var drift := 0
	while not racer.finished and not racer.dnf and race._elapsed < RaceController.MAX_RACE_SECONDS:
		race._step_simulation(DT)
		var next := absf(racer.lane) > racer.offroad_lane
		exits += int(next and not outside)
		outside = next
		brake += int(racer.brake_input > 0.0)
		drift += int(racer.drift_active)
	if not racer.finished or racer.finish_time <= 0.0:
		_fail("No finish %s %s %s" % [race._config.track_id, pilot, level])
	return {"time": racer.finish_time, "exits": exits, "brake": brake, "drift": drift}


func _fail(reason: String) -> void:
	failed = true
	push_error(reason)


func _test_reaction(pilot: String, level: String, tuning: Dictionary) -> void:
	# Compare the first decision on a clear straight at the same speed.
	var spec := tuning.duplicate()
	spec.merge({"pilot_id": pilot, "difficulty": level, "drive_damage": true})
	var racer := RacerState.new().configure(spec)
	racer.speed = racer.top_speed * 0.72
	var clean := racer.ai_controls({})
	racer.drive.strike(1.0, -1.0)
	var damaged := racer.ai_controls({})
	var serviced := racer.service_drive()
	var repaired := racer.ai_controls({})
	if not clean.boost or damaged.boost or damaged.throttle >= clean.throttle or not serviced or not repaired.boost:
		_fail("Boost and throttle response %s %s" % [pilot, level])
