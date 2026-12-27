extends SceneTree

const Lines := preload("res://scripts/world/track_lines.gd")
const Junction := preload("res://scripts/world/foundry_junction.gd")
const DT := RaceController.FIXED_STEP
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	_check(Lines.briefing("unknown").is_empty(), "Unknown track")
	_check(Lines.PROFILES.size() == GameDatabase.TRACKS.size(), "All circuits")
	var shapes := {}
	for spec: Dictionary in GameDatabase.TRACKS:
		var id := String(spec.id)
		_check(not Lines.briefing(id).is_empty(), id + " paddock briefing")
		for config: Dictionary in [{"mode":"time_trial"}, {"k17_id":"k17"}, {"tape_sun":"cycle"}, {"tape_sun":"day","route_version":1}]:
			config["track_id"] = id
			_check(not Lines.enabled(config), id + " preserve older tracks")
		for mode: String in ["quick", "grand_prix", "elimination"]:
			_check(Lines.enabled({"track_id":id, "mode":mode}), id + " " + mode)
		_check(Lines.enabled({"track_id":id, "tape_sun":"night", "route_version":2.0}), id + " new tape")
		var track := TrackFactory.begin_track(spec)
		var lines := Lines.new()
		lines.install(track)
		var length := TrackFactory.track_length(track)
		var fork: Dictionary = Junction.SECTORS.get(id, {"split":Junction.SPLIT,"span":Junction.MERGE-Junction.SPLIT})
		_check(lines.line_start > float(fork.split + fork.span) + 15.0, id + " first junction clear")
		_check(lines.line_start > length * 7.0/12.0 and lines.line_end < length * 10.0/12.0, id + " outside hazards")
		_check(absf(lines.plate - length * 13.75/19.0) > 8, id + " workshop clear")
		_check(lines.has_node("Beacon_" + id) and lines.has_node("Induction"), id + " markers")
		_check(lines.profile.aid in lines.notice(lines.plate - 22.0, 0), id + " overhead display")
		_check("14 %" in lines.notice(lines.line_start - 30.0, 0), id + " advance warning")
		var right_edge := TrackSafety.offroad_lane_threshold(spec.width, TrackSafety.MAX_HOMOLOGATED_WIDTH)
		_check(absf(lines.service) + Lines.SERVICE_WIDTH <= right_edge, id + " widest service clearance")
		for index in 101:
			var lane := lines.target(lerpf(lines.line_start, lines.line_end, index/100.0))
			_check(absf(lane) + Lines.WIDTH <= right_edge, id + " widest model clearance")
		shapes[lines._path] = true
		_services(lines, id, length)
		_trial(lines, id, length)
		track.free()
	_check(shapes.size() == 8, "Each trajectory has its own pattern")
	print("TRACK LINES ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _services(lines: Lines, id: String, length: float) -> void:
	var pilot := RacerState.new().configure({"track_length":length, "total_laps":3, "drive_damage":true})
	pilot.item = "emp"
	for lap: int in [0, 1]:
		var crossing := lap * length + lines.plate
		pilot.distance = crossing - 0.02
		pilot.lane = lines.target(lines.plate)
		pilot.speed = pilot.top_speed
		var fast := {}
		lines.prepare(fast, pilot.snapshot())
		_check(is_equal_approx(fast.get("induction", 0.0), Lines.POWER) and not fast.has("charge_distance"), id + " separate lines")
		for repeat in 2:
			pilot.distance = crossing - 0.02
			pilot.lane = lines.service
			pilot.heat = 0.72
			pilot.boost_energy = 0.08
			pilot.armor = 0.42 * pilot.armor_max
			pilot._shield_time = 0
			pilot.drive.strike(0.35, 1)
			var context := {}
			lines.prepare(context, pilot.snapshot())
			_check(not context.has("induction") and context.get("line_target",0.0) == lines.service, id + " AI chooses assistance")
			pilot.step(DT, {}, context)
			_check(context.get("charge_fired", false) == (repeat == 0) and pilot.item == "emp", id + " once per lap and keeps item")
			if repeat == 0:
				match lines.profile.aid:
					"CHARGE": _check(pilot.boost_energy == 1, id + " charge")
					"FROID": _check(pilot.heat == 0, id + " cool")
					"BOUCLIER": _check(pilot._shield_time > 0, id + " shield")
					"RÉPARATION": _check(pilot.armor > pilot.armor_max * 0.70 and pilot.drive.power == Vector2.ONE, id + " repair")
					_: _check(false, id + " service not implemented")


func _trial(lines: Lines, id: String, length: float) -> void:
	# Two vehicles use the same throttle / steering law. Neither collects
	# items, brakes nor boosts. Only the first gets the circuit's field.
	var times := []
	for active: bool in [true, false]:
		var unit := RacerState.new().configure({"chassis_id":"tracked","track_length":length, "total_laps":2,
			"distance":lines.line_start - 15.0, "lane":lines.target(lines.line_start)})
		unit.speed = unit.top_speed
		var peak := 0.0
		for tick in 1600:
			var context := {}
			if active:
				lines.prepare(context, unit.snapshot())
			var steer := clampf((lines.target(unit.distance + unit.speed * 0.18) - unit.lane) * 3.2, -1.0, 1.0)
			unit.step(DT, {"steer":steer,"throttle":1.0}, context)
			peak = maxf(peak, unit.speed / unit.top_speed)
			if unit.distance >= lines.line_end:
				times.append((tick+1)*DT)
				break
		_check(peak <= 1.141 and (not active or peak > 1.10), id + " induction cap")
	_check(times.size() == 2 and times[0] < times[1], id + " steering has a measurable effect")
	print(id, " — seconds on line / neutral ", times)
