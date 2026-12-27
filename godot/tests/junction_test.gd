extends SceneTree

const Junction := preload("res://scripts/world/foundry_junction.gd")
const Echo := preload("res://scripts/race/time_trial_echo.gd")
const OUT := "res://../.tmp/junction216/"
const DT := 1.0 / 120.0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.sun_phase = "day"
	var request := {"track_id":"foundry", "mode":"quick", "category_chassis_id":"tracked", "racer_count":5,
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
	_check(fork != null, "Junction installed")
	_check(not Junction.enabled({"track_id":"unknown"}), "Unchanged elsewhere")
	_check(not Junction.enabled({"track_id":"foundry","k17_id":"k17"}), "Unchanged contracts")
	_check("+junction1" in Echo.bracket({"track_id":"foundry","mode":"time_trial"}, {}), "New record key")
	_check(fork._inside > 1 and fork._outside < 1, "Shorter tunnel and longer viaduct")
	print("Foundry routes in metres: ", 72.0/fork._inside, " / ", 72.0/fork._outside)
	for id: String in LocomotionCatalog.get_family_ids():
		var widest := ""
		var width := 0.0
		for model: Dictionary in LocomotionCatalog.get_configurations_for_chassis(id):
			var size := TrackSafety.vehicle_collision_size(id, model)
			_check(size.y < 9.0, id+" tunnel height")
			if size.x > width:
				width = size.x
				widest = model.id
		for sign_value: int in [-1,1]:
			_cross(fork, id, widest, sign_value)
	_check(LocomotionCatalog.get_family_ids().size() == 10, "All divisions tested")
	var tunnel := _time(fork, 1, false)
	var bridge := _time(fork, -1, false)
	var boost := _time(fork, -1, true)
	print("Tunnel, bridge, bridge with boost: ", tunnel, " / ", bridge, " / ", boost)
	_check(tunnel < bridge and boost < tunnel, "Both routes can win")
	_power(fork)
	_separator(race)
	_grid(race)
	if "--capture" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		await _snap(race, "approach", 238.0, -0.02)
		await _snap(race, "under", 302.0, 0.65)
		await _snap(race, "over", 278.0 + race._track_length, -0.57)
		await _snap(race, "merge", 335.0, -0.6)
		race._set_camera_mode("fps", false)
		await _snap(race, "cockpit", 233.0, 0.58)
	race._audio._player.stop()
	race.queue_free()
	await process_frame
	await create_timer(0.25, true, false, true).timeout
	print("FOUNDRY JUNCTION ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _cross(fork: Junction, id: String, widest: String, side: int) -> void:
	var racer := RacerState.new().configure({"chassis_id":id, "locomotion_id":widest, "track_length":fork._length,
		"track_width":fork._scale / TrackSafety.LANE_SCALE, "distance":fork.entry_at - 6, "lane":side*0.02, "total_laps":2})
	racer.speed = racer.top_speed
	var safe := true
	for tick in 650:
		var context := {"speed_multiplier":1.0}
		fork.prepare(context, racer.snapshot())
		var old := racer.distance
		racer.step(DT, {"steer":-side if old > fork.split_at else 0,"throttle":1.0}, context)
		if old >= fork.split_at and old < fork.merge_at:
			var offset := racer.lane * fork._scale * side
			var edge := Junction.INNER_EDGE if side > 0 else Junction.OUTER_EDGE
			safe = safe and offset - racer.vehicle_width * 0.5 > edge and racer.distance > old
		if racer.distance > fork.merge_at + 2.0:
			break
	_check(safe and racer.distance > fork.merge_at and racer.laps_completed == 0, id+" clears median")
	racer.distance = fork._length - 0.05
	for tick in 10:
		racer.step(DT, {"throttle":1.0}, {})
	_check(racer.laps_completed == 1 and racer.lap == 2 and not racer.finished, id+" one lap")


func _time(fork: Junction, side: int, boost: bool, lap := 0) -> float:
	var racer := RacerState.new().configure({"chassis_id":"tracked", "track_length":fork._length,
		"track_width":fork._scale / TrackSafety.LANE_SCALE, "distance":fork.split_at + lap * fork._length, "total_laps":3, "lane":side*Junction.CENTRE})
	racer.speed = racer.top_speed
	for tick in 1000:
		var context := {"speed_multiplier":1.0}
		fork.prepare(context, racer.snapshot())
		racer.step(DT, {"throttle":1.0,"boost":boost}, context)
		if racer.distance >= fork.merge_at + lap * fork._length:
			return (tick+1)*DT
	return INF


func _power(fork: Junction) -> void:
	var racer := RacerState.new().configure({"track_length":fork._length, "track_width":36})
	for lap in 2:
		var start := lap * fork._length
		fork.present(start)
		_check(fork._early.visible == (lap == 0) and fork._late.visible == (lap == 1), "Live plate follows lap")
		racer.distance = start + Junction.EARLY - 0.01
		racer.lane = Junction.CENTRE
		racer.speed = 34.0
		racer.boost_energy = 0.55
		var context := {"speed_multiplier":1.0}
		fork.prepare(context, racer.snapshot())
		racer.step(DT, {"boost":true}, context)
		_check(not racer.boosting and racer.boost_energy == 0.55, "No boost under cover")
		for i: int in [0,1,1]:
			racer.distance = start + (Junction.EARLY if i == 0 else Junction.LATE) - 0.01
			racer.lane = -Junction.CENTRE
			racer.boost_energy = 0.0
			context = {"speed_multiplier":1.0}
			var fresh := racer.distance > racer._last_charge
			fork.prepare(context, racer.snapshot())
			racer.step(DT, {}, context)
			_check((racer.boost_energy == 1.0) == (i == lap and fresh), "No false charge after reset")


func _grid(race: RaceController) -> void:
	var i := 0
	for unit: RacerState in race._racers:
		unit.distance = 201.0 - 11 * i
		unit.lane = 0
		unit.speed = 38.0
		unit.boost_energy = 0.01 if i % 2 == 0 else 0.85
		i += 1
	var left := false
	var right := false
	race._refresh_snapshots_from_racers()
	for tick in 960:
		race._step_simulation(DT)
		for rival: RacerState in race._racers:
			if not rival.is_player and rival.distance > 280 and rival.distance < 330:
				left = left or rival.lane < -0.25
				right = right or rival.lane > 0.25
	_check(left and right, "AI uses both routes")
	for rival: RacerState in race._racers:
		if not rival.is_player:
			_check(rival.distance > Junction.MERGE, rival.racer_id+" clears merge")


func _separator(race: RaceController) -> void:
	var player := race._player as RacerState
	var rival := race._racers[1] as RacerState
	if rival == player:
		rival = race._racers[0] as RacerState
	player.distance = 297.0
	player.lane = -0.56
	rival.distance = 301.0
	rival.lane = 0.56
	var before := rival.armor
	_check(race._nearest_racer(player, true, 72.0) == null, "Shots cannot pass the tunnel wall")
	race._apply_item(player, "emp")
	_check(before == rival.armor, "EMP blocked by wall")
	rival.lane = -0.56
	_check(race._nearest_racer(player, true, 72.0) == rival, "Hits on the same road")
	for side: int in [-1, 1]:
		player.distance = 315.0
		player.lane = side * player.lane_limit
		player._reset_cooldown = 0.0
		_check(race._try_reset_player() and player.lane * side > 0.5, "Safe reset on the same road")
	var high := TrackFactory.sample_pose(race._track, 308, -0.56)
	var flat := TrackFactory.sample_pose(race._track, 308, 0)
	_check(high.origin.y - flat.origin.y > 3.0, "Viaduct clearance")


func _output() -> String:
	return OUT


func _snap(race: RaceController, id: String, distance: float, lane: float) -> void:
	var i := 0
	for unit: RacerState in race._racers:
		unit.distance = distance + i * 14
		unit.lap = 1 + floori(unit.distance / race._track_length)
		unit.lane = lane if i == 0 else (0.62 if i % 2 == 0 else -0.56)
		unit.speed = 43
		unit.lane_velocity = 0.0
		i += 1
	race._refresh_snapshots_from_racers()
	race._update_racer_visuals(0.0)
	race._update_camera(2.0)
	race._update_feedback()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_jpg(_output() + id + ".jpg", 0.96) == OK, "Save " + id)
