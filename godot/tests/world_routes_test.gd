extends "res://tests/junction_test.gd"

const Archive := preload("res://scripts/race/replay_archive.gd")
const Cut := preload("res://scripts/world/shortcut.gd")
const Lines := preload("res://scripts/world/track_lines.gd")
const Workshop := preload("res://scripts/data/workshop_style.gd")
const ROUTES := "res://../.tmp/routes217/"


func _run() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.sun_phase = "day"
	_geometry_modes()
	_check(Junction.SECTORS.size() == 7, "Seven new routes")
	var widths := {}
	for id: String in LocomotionCatalog.get_family_ids():
		var width := 0.0
		for model: Dictionary in LocomotionCatalog.get_configurations_for_chassis(id):
			var size := TrackSafety.vehicle_collision_size(id, model)
			_check(size.y < 9.0, id + " gate clearance")
			if size.x > width:
				width = size.x
				widths[id] = model.id
	_check(widths.size() == 10, "All divisions")
	for id: String in Junction.SECTORS:
		await _world(id, widths)
	await create_timer(0.25, true, false, true).timeout
	print("WORLD ROUTES ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _geometry_modes() -> void:
	var probe := RaceController.new()
	var keys := {}
	for spec: Dictionary in GameDatabase.TRACKS:
		for variant in 4:
			var request := {"track_id":spec.id,"mode":"time_trial","variant":variant}
			probe._prepare(request)
			var road := probe._track_spec()
			var key := Echo.bracket(request,{})
			_check(road.width==spec.width and road.variant==variant,spec.id+" variant geometry")
			_check(not keys.has(key) and ("+wide2" in key)==spec.has("legacy_width"),spec.id+" variant ghost")
			keys[key]=true
		probe._prepare({"track_id":spec.id,"mode":"quick","k17_id":"k17"})
		_check(probe._track_spec().width==spec.get("legacy_width",spec.width),spec.id+" K17 width")
	_check(keys.size()==32,"Separate keys for all layouts")
	for id: String in RaceController.Atlas.ROUTES:
		probe._prepare({"track_id":id,"mode":"quick","variant":3,"drive_damage":true,"laps":4,"weekend":1})
		var course := probe._track_spec()
		_check(course.has("frontier") and course.variant==0 and probe._config.laps==1,id+" atlas only")
		_check(not RaceController.PitLane.enabled(probe._config) and not RaceController.Changes.enabled(probe._config),id+" no circuit service")
	probe.free()


func _world(id: String, widths: Dictionary) -> void:
	var request := {"track_id":id, "mode":"quick", "category_chassis_id":"tracked", "racer_count":5,
		"drive_damage":true, "items_enabled":true, "laps":3, "camera_view":"tps"}
	var race := RaceController.new()
	root.add_child(race)
	race.start(request)
	race.set_process(false)
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	race._hud.hide_race_briefing()
	race._apply_player_camera_mode()
	race._set_start_lights(0)
	var fork := race._junction
	_check(fork != null and fork._world == id, id + " junction installed")
	_check(not Junction.enabled({"track_id":id,"k17_id":"k17"}), id + " contract unaffected")
	_check(not Junction.enabled({"track_id":id,"tape_sun":"cycle"}), id + " flat 2.16 recording")
	_check(Junction.enabled(race._tape.config), id + " new tape with junction")
	_check("+junction1" in Echo.bracket({"track_id":id,"mode":"time_trial"}, {}), id + " separate ghost")
	var spec := GameDatabase.get_track(id)
	_check(race._track_width==spec.width and race._tape.config.route_version==3, id+" current road")
	_check(race._shortcut!=null and race._changes!=null and race._pits!=null, id+" evolving course")
	_check(("+wide2" in Echo.bracket(request,{}))==spec.has("legacy_width"), id+" distinct ghost")
	var legacy := RaceController.new()
	legacy._config = race._tape.config.duplicate(true)
	legacy._config.route_version = 2
	_check(legacy._track_spec().width==spec.width and not Cut.enabled(legacy._config), id+" 2.18 wide road")
	legacy._config.route_version = 1
	_check(legacy._track_spec().width==spec.get("legacy_width",spec.width), id+" 2.17 width")
	legacy.free()
	_check(fork._inside > 1 and fork._outside < 1, id + " different route lengths")
	var span := fork.merge_at - fork.split_at
	print(id, " metres inside / outside: ", span / fork._inside, " / ", span / fork._outside)
	var mid := fork.split_at + span * 0.5
	var raised := TrackFactory.sample_pose(race._track, mid, -Junction.CENTRE)
	var lower := fork._curve.sample_baked_with_rotation(mid, true, true)
	lower.origin -= lower.basis.x.normalized() * Junction.CENTRE * fork._scale
	_check(raised.origin.y - lower.origin.y >= fork.lift - 0.01, id + " actual bridge")
	for family: String in widths:
		for side: int in [-1, 1]:
			_cross(fork, family, widths[family], side)
	_test_services(fork)
	var inside := _time(fork, 1, false)
	for lap in 2:
		var outside := _time(fork, -1, false, lap)
		var boosted := _time(fork, -1, true, lap)
		print(id, " lap ", lap + 1, " seconds inside, outer, boosted: ", inside, " ", outside, " ", boosted)
		_check(inside < outside and boosted < inside, id + " either line can win")
	_test_grid(race)
	if id == "dunes":
		_test_archive(race)
	if "--capture" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROUTES))
		await _snap(race, id + "-gate", fork.split_at - 34.0, -0.02)
		await _snap(race, id + "-high", fork._length + fork.split_at + 9.0, -0.56)
		race._set_camera_mode("fps", false)
		await _snap(race, id + "-inside", fork.split_at + 18.0, 0.56)
	race._audio._player.stop()
	race.queue_free()
	await process_frame


func _test_services(fork: Junction) -> void:
	var racer := RacerState.new().configure({"track_length":fork._length, "track_width":fork._scale / TrackSafety.LANE_SCALE})
	var name := fork._world
	var before := Transform3D.IDENTITY
	for lap: int in [0, 1, 0]:
		var start := lap * fork._length
		var gate := fork.charge_at(start, fork._length)
		var effect := fork.reward(gate)
		fork.present(start + fork.split_at)
		var motion := fork._mechanism.transform
		if before != Transform3D.IDENTITY:
			_check((lap == 0) == motion.is_equal_approx(before), name + " replay seek")
		else:
			before = motion
		_check(effect in fork._sign.text and effect in fork.notice(start + fork.entry_at - 8, 0), name + " anticipatory signs")
		_check(fork._early.visible == (lap == 0) and fork._late.visible == (lap == 1), name + " active gate follows lap")
		racer.distance = start + gate - 0.01
		racer.lane = Junction.CENTRE
		racer.speed = racer.top_speed * 0.55
		racer.boost_energy = 0.5
		var context := {"speed_multiplier":1.0}
		fork.prepare(context, racer.snapshot())
		racer.step(DT, {"boost":true}, context)
		_check(not racer.boosting and not context.get("charge_fired",false), name + " boost isolation")
		for retry in 2:
			racer.distance = start + gate - 0.01
			racer.lane = -Junction.CENTRE
			racer.boost_energy = 0.0
			racer.heat = 0.75
			racer.item = "emp"
			racer.armor = racer.armor_max * 0.5
			racer.speed = racer.top_speed * 0.5
			context = {"speed_multiplier":1.0}
			var fresh := racer.distance > racer._last_charge
			fork.prepare(context, racer.snapshot())
			racer.step(DT, {}, context)
			_check(context.get("charge_fired",false) == fresh and racer.item == "emp", name + " no duplicate or item overwrite")
			if fresh:
				match effect:
					"CHARGE": _check(racer.boost_energy == 1.0, name + " charge")
					"FROID": _check(racer.heat == 0.0, name + " coolant")
					"BOUCLIER": _check(racer._shield_time >= 4.0, name + " protection")
					"RÉPARATION": _check(racer.armor > racer.armor_max * 0.8, name + " repair")
					"POUSSÉE": _check(racer.speed > racer.top_speed * 0.7, name + " thrust")
					_: _check(false, name + " unknown service")


func _test_grid(race: RaceController) -> void:
	var fork := race._junction
	var i := 0
	for unit: RacerState in race._racers:
		unit.distance = fork.entry_at - 51.0 - 10 * i
		unit.lane = 0
		unit.speed = 48.0
		unit.boost_energy = 0.01 if i % 2 == 0 else 0.85
		unit.armor = unit.armor_max * (0.50 if i % 2 == 0 else 1.0)
		i += 1
	race._refresh_snapshots_from_racers()
	var left := false
	var right := false
	for tick in 650:
		race._step_simulation(DT)
		for rival: RacerState in race._racers:
			if not rival.is_player and rival.distance > fork.split_at and rival.distance < fork.merge_at:
				left = left or rival.lane < -0.25
				right = right or rival.lane > 0.25
	_check(left and right, fork._world + " AI uses both routes")
	for rival: RacerState in race._racers:
		if not rival.is_player:
			_check(rival.distance > fork.merge_at, fork._world + " AI clears merge")


func _test_archive(race: RaceController) -> void:
	var file := "user://world-routes-test.mor"
	var tape := race._tape
	_check(Archive.write(tape, file), "Save current tape")
	var saved := Archive.read(file)
	_check(saved != null and Junction.enabled(saved.config), "Reload raised route")
	var original := tape.config
	tape.config = original.duplicate(true)
	for option: String in ["cut_at","track_changes","pit_log"]:
		tape.config.erase(option)
	tape.config.route_version = 2
	_check(Archive.write(tape, file), "Save 2.18 tape")
	saved = Archive.read(file)
	_check(saved != null and Lines.enabled(saved.config) and not Cut.enabled(saved.config), "Reload v2 road without v3 gate")
	tape.config.route_version = 1
	_check(Archive.write(tape, file), "Save 2.17 tape")
	saved = Archive.read(file)
	_check(saved != null and saved.config.route_version == 1, "Reload 2.17 road")
	tape.config.erase("route_version")
	var additions := ["decal", "sponsor", "number", "finish", "accent", "placement", "size"]
	for entrant: Dictionary in tape.config.roster:
		for key: String in additions:
			(entrant.identity as Dictionary).erase(key)
	_check(Archive.write(tape, file), "Save tape using legacy schema")
	saved = Archive.read(file)
	_check(saved != null and not Junction.enabled(saved.config), "Reload pre-junction road")
	if saved:
		var style := Workshop.sanitize(saved.config.roster[0].identity)
		for key: String in additions:
			_check(style.get(key) == 0, "Default for absent legacy " + key)
	tape.config["route_version"] = 99
	_check(not Archive.write(tape, file), "Reject unsupported route version")
	tape.config = original
	DirAccess.remove_absolute(file)


func _output() -> String:
	return ROUTES
