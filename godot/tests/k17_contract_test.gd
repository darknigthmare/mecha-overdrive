extends SceneTree

## The three missions run via controls at 120 Hz, without teleporting the
## driver or editing telemetry. Pass -- --capture for native visual proofs.
const K17 := preload("res://scripts/race/k17_contract.gd")
var failures := 0
var launched: Dictionary
var save: SaveSystemService
var session: GameSessionService
var capture := false


func _initialize() -> void:
	call_deferred(&"_run")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _snap(name: String) -> void:
	if not capture:
		return
	for frame in 7:
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_jpg("res://../.tmp/k17-" + name + ".jpg", 0.94) == OK, "capture " + name)


func _press(menu: MainMenuScreen, id: String) -> void:
	var button := menu.find_child(id, true, false) as Button
	_check(button != null and not button.disabled, id)
	if button and not button.disabled:
		button.pressed.emit()


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	session = root.get_node("GameSession") as GameSessionService
	save = root.get_node("SaveSystem") as SaveSystemService
	var path := "user://test_k17_%s" % Time.get_ticks_usec()
	save._save_path = path + ".json"
	save._temp_path = path + ".tmp"
	save._backup_path = path + ".bak"
	save.profile = save._default_profile()
	save.profile.settings.reduced_motion = true
	session.championship = {}
	_check(session.configure({"k17_id":"relay"}).is_empty(), "locked mission")
	_check(session.configure({"k17_id":"invalid"}).is_empty(), "unknown mission")
	_check(session.configure({"k17_id":"thaw", "mode":"grand_prix"}).is_empty(), "no championship override")
	_check(save._sanitize_profile({"k17_completed":99}).k17_completed == 0, "invalid checkpoint")
	_check(not K17.FROST in save.profile.unlocked_paints, "Givre initially locked")
	var lesson := K17.new("thaw")
	lesson.scan(-0.5)
	_check(not lesson.done, "repair before challenge")
	lesson.overheat = true
	lesson.scan(-0.5)
	_check(lesson.done and lesson.route == "Atelier", "alternate route")
	var echoes := K17.new("relay")
	echoes.scan(0.5)
	echoes.scan(0.5)
	_check(not echoes.done, "one antenna twice is not two signals")
	echoes.scan(-0.5)
	_check(echoes.done, "right then left")
	session.configure({"k17_id":"thaw"})
	var missed := session.complete_race({"finished":true, "elapsed":41.0, "laps_completed":2, "k17_report":{"success":false}})
	_check(missed.reward == 0 and not missed.k17_success and save.profile.k17_completed == 0, "objective missed")
	var menu := preload("res://scenes/main_menu.tscn").instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
	_press(menu, "Play")
	_press(menu, "Contracts")
	_check((menu.find_child("Job_relay", true, false) as Button).disabled, "locked chapter card")
	await _snap("list")
	_press(menu, "Job_thaw")
	await _snap("brief")
	_press(menu, "Back")
	_press(menu, "Back")
	_press(menu, "Back")
	_press(menu, "Career")
	_press(menu, "Contracts")
	_press(menu, "Job_thaw")
	_press(menu, "StartContract")
	menu.queue_free()
	await process_frame
	var expected := 1800
	for i in K17.IDS.size():
		var id := String(K17.IDS[i])
		var job: Dictionary = K17.JOBS[id]
		_check(launched.get("k17_id") == id and launched.track_id == job.track and launched.category_chassis_id == job.craft, "contract config " + id)
		_check(Array(launched.roster).size() == 1 and launched.laps == 2 and launched.drive_damage and not launched.items_enabled and launched.record_key == "", "solo contract")
		if i == 0:
			save._temp_path = "user://k17_missing_directory/error.tmp"
		await _run_course(id)
		var result := session.last_result
		var results := preload("res://scenes/results.tscn").instantiate() as ResultsScreen
		root.add_child(results)
		results.contract_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
		results.present(result)
		if i == 0:
			_check(result.get("save_failed", false) and not result.get("k17_success", true) and result.reward == 0, "provisional result")
			_check(save.profile.k17_completed == 0 and save.profile.credits == expected and not results.next_button.visible, "rollback")
			save._temp_path = path + ".tmp"
			result = session.retry_result_persistence()
			results.present(result)
			session.retry_result_persistence()
		print("K17 ", id, " ", result.get("k17_report"), " reward ",result.get("reward"), " elapsed ",result.get("elapsed"))
		if not result.get("k17_success", false):
			push_error("Not completed: " + id)
			quit(1)
			return
		expected += int(job.credits)
		_check(result.reward == int(job.credits) and result.persisted and not result.record_valid, "reward " + id)
		_check(save.profile.credits == expected and save.profile.k17_completed == i + 1, "checkpoint " + id)
		save.load_profile()
		_check(save.profile.credits == expected and save.profile.k17_completed == i + 1 and save.profile.stats.credits_earned == expected - 1800, "reload " + id)
		_check(save.profile.stats.podiums == 0 and save.profile.stats.wins == 0 and save.profile.records == {} and save.profile.class_records == {}, "no race bonuses")
		_check(save.record_race_result(result) and expected == save.profile.credits, "duplicate suppressed")
		_check(results.next_button.visible == (i < 2), "next button")
		await _snap("results-" + id)
		if i < 2:
			results.next_button.pressed.emit()
		results.queue_free()
		await process_frame
	_check(K17.FROST in save.profile.unlocked_paints, "Givre unlocked")
	session.configure({"k17_id":"relay"})
	var replay := session.complete_race({"finished":true, "elapsed":31.0, "laps_completed":2, "k17_report":{"success":true}})
	_check(replay.k17_success and replay.reward == 0 and save.profile.credits == expected, "replay safe")
	session.configure({"k17_id":"thaw"})
	var dnf := session.abort_race()
	_check(not dnf.k17_success and dnf.reward == 0, "abandon")
	var garage := preload("res://scenes/garage.tscn").instantiate() as GarageScreen
	root.add_child(garage)
	await process_frame
	_check(garage._swatches.size() == GameDatabase.DEFAULT_PAINTS.size() + 1, "bonus swatch")
	garage._swatches[-1].pressed.emit()
	_check(garage._draft_paint == K17.FROST, "Givre selectable")
	garage.queue_free()
	await process_frame
	for suffix: String in [".json", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if failures == 0:
		print("K17 PASS - three complete solo contracts, protected rewards, reload, Givre")
	quit(0 if failures == 0 else 1)


func _run_course(id: String) -> void:
	var race := RaceController.new()
	root.add_child(race)
	race.start(launched)
	race.set_process(false)
	_check(race._hud._pause_goal.visible and race._hud._pause_goal.text.contains("K-17"), "pause goal")
	if id == "thaw":
		await _snap("grid")
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	race._hud.hide_race_briefing()
	race._apply_player_camera_mode()
	race._set_start_lights(0)
	var unit := race._player as RacerState
	var photographed := false
	for tick in 15000:
		var ratio := unit.distance / race._track_length
		var goal := -0.5 if fposmod(ratio, 1.0) < 0.45 else 0.5
		if id != "relay":
			goal = 0.0
		var steer := clampf((goal - unit.lane) * 3.2 - race._curvature_at(unit.distance) * 0.35 + (unit.drive.power.y - unit.drive.power.x) * 0.16, -1.0, 1.0)
		var throttle := 1.0
		if id == "thaw" and ratio > 0.12 and ratio < 0.24:
			throttle = 0.0
		elif id == "beacon" and ratio < 1.0:
			throttle = 0.44 if unit.speed < unit.top_speed * 0.62 else 0.0
		race._mobile_control_strengths[&"race_accelerate"] = throttle
		race._mobile_control_strengths[&"race_left"] = maxf(0.0, -steer)
		race._mobile_control_strengths[&"race_right"] = maxf(0.0, steer)
		race._mobile_control_strengths[&"race_boost"] = float(id == "beacon" and ratio >= 1.0 and ratio < 1.14)
		race._step_simulation(RaceController.FIXED_STEP)
		if not photographed and ratio > {"thaw":0.115, "relay":0.275, "beacon":1.49}[id]:
			race._update_racer_visuals(0.0)
			race._update_camera(2.0)
			race._update_feedback()
			_check(race._hud._mode_label.text.contains("K-17"), "live radio")
			await _snap(id)
			photographed = true
		if race._finished:
			break
	_check(photographed and race._finished, "race complete")
	race.queue_free()
	await process_frame
	await process_frame
