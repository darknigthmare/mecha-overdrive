extends SceneTree

## Input-driven finish, instant review and results, with isolated profile files.
const OUTPUT := "res://../.tmp/bcast215/"
const Commentary := preload("res://scripts/audio/race_commentator.gd")
const Track := preload("res://scripts/world/track_factory.gd")
var capture := false
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _shot(id: String) -> void:
	if capture:
		await process_frame
		await RenderingServer.frame_post_draw
		_check(root.get_texture().get_image().save_jpg(OUTPUT + id + ".jpg", 0.94) == OK, "capture " + id)


func _press(node: Node, id: String) -> void:
	var button := node.find_child(id, true, false) as Button
	_check(button != null and button.visible and not button.disabled, "action " + id)
	if button:
		button.pressed.emit()


func _tap(control: Control) -> void:
	# GUI receives touch through Godot's mouse emulation on mobile and web.
	var center := control.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = center
		event.global_position = center
		root.push_input(event, true)


func _calls() -> void:
	var voice := Commentary.new()
	var state := {"elapsed": 0.7, "position": 3, "lap": 1, "total_laps": 2}
	state.warning = "JONCTION"
	_check(voice.update(state).is_empty(), "route instruction priority")
	state.warning = ""
	_check(voice.update(state).contains("parti"), "start call")
	state.elapsed = 3.2
	state.position = 2
	_check(voice.update(state).is_empty(), "commentary cooldown")
	state.elapsed = 6.0
	state.position = 1
	_check(voice.update(state).contains("leader"), "leader call")
	state.lap = 2
	_check(voice.update(state).contains("Dernier"), "last lap overrides cooldown")


func _run() -> void:
	capture = DisplayServer.get_name() != "headless" and "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
		print("French voices available ", DisplayServer.tts_get_voices_for_language("fr").size() if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) else 0)
	_calls()
	var save := root.get_node("SaveSystem") as SaveSystemService
	var session := root.get_node("GameSession") as GameSessionService
	var original := save.profile
	var paths := {}
	var prefix := "user://replay-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for key: String in ["_save_path", "_temp_path", "_backup_path", "_corrupt_path", "_backup_corrupt_path"]:
		paths[key] = save.get(key)
		save.set(key, prefix + key)
	save.profile = save._default_profile()
	save.profile.settings.season_intro_arc_2_seen = true
	_check(not save.profile.settings.tv_voice and save.profile.settings.sun_phase == "cycle", "defaults")
	_check(not save.update_settings({"sun_phase":"bad"}), "invalid phase")
	var app := MechaOverdriveApp.new()
	app._archive_path = prefix + ".mor"
	root.add_child(app)
	_press(app._active_screen, "Options")
	_press(app._active_screen, "tv_voice")
	for phase: String in ["day", "sunset", "night", "cycle", "day", "sunset"]:
		_press(app._active_screen, "sun_phase")
		_check(save.load_profile().settings.sun_phase == phase and save.profile.settings.tv_voice, "persist " + phase)
	_press(app._active_screen, "tv_voice")
	await _shot("options")
	var config := session.configure({"mode":"quick", "track_id":"tempest", "category_chassis_id":"tracked", "laps":1, "seed":159})
	app._start_race(config)
	var race := app._race
	race.set_process(false)
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	race._hud.hide_race_briefing()
	race._set_start_lights(0)
	var machine := race._player as RacerState
	for tick in 24000:
		var steer := clampf(-machine.lane * 3.2 - race._curvature_at(machine.distance) * 0.35, -1.0, 1.0)
		race._mobile_control_strengths[&"race_accelerate"] = 1.0
		race._mobile_control_strengths[&"race_left"] = maxf(0.0, -steer)
		race._mobile_control_strengths[&"race_right"] = maxf(0.0, steer)
		race._step_simulation(RaceController.FIXED_STEP)
		if tick == 120:
			race._update_racer_visuals(0.0)
			race._update_camera(2.0)
			race._update_feedback()
			_check(race._hud._warning_label.text.contains("NEXUS TV"), "live captions")
			await _shot("start")
		if race._finished:
			break
	_check(race._finished and race.has_replay(), "official finish")
	if race._finished:
		await race.race_finished
		await process_frame
		await process_frame
		await _board(app, race, session)
	if FileAccess.file_exists(app._archive_path):
		DirAccess.remove_absolute(app._archive_path)
	app.free()
	await create_timer(0.25).timeout
	for key: String in paths:
		var path := String(save.get(key))
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		save.set(key, paths[key])
	save.profile = original
	print("BROADCAST ", "PASS" if failures == 0 else "FAIL", " failures=", failures)
	quit(0 if failures == 0 else 1)


func _board(app: MechaOverdriveApp, race: RaceController, session: GameSessionService) -> void:
	var board := app._active_screen as ResultsScreen
	var result := session.last_result.duplicate(true)
	var save := root.get_node("SaveSystem") as SaveSystemService
	var profile := save.profile.duplicate(true)
	var elapsed := race._elapsed
	var racers := race._snapshots.duplicate(true)
	var tape := race._tape
	for state: Dictionary in racers:
		if state.get("dnf", false):
			print("Retired ", state.racer_id, " ", state.reason)
	print("BROADCAST time=", elapsed, " samples=", tape.times.size(), " length=", tape.duration(), " position=", result.position)
	_check(not race.visible and board.visible and board._replay.visible, "race parked behind results")
	_check(tape.frames.size() == 121 and tape.duration() > 9.9 and tape.duration() < 10.01, "bounded ten seconds")
	_check(tape.frames[-1].size() == 8 and tape.times[-1] == elapsed, "all racers through finish")
	if capture:
		await create_timer(1.7).timeout
		await _shot("podium")
	_tap(board._replay)
	var console := race._replay
	if not console:
		_check(false, "pointer on results replay button")
		return
	var frame_start := console.cursor
	await process_frame
	await process_frame
	_check(console.cursor > frame_start, "replay runs while physics are stopped")
	console.set_process(false)
	console._jump(tape.times[0])
	console._pause()
	_check(not board.visible and race.visible and not race._hud.visible, "isolated replay")
	var start := console.cursor
	console._process(0.12)
	_check(is_equal_approx(console.cursor, start + 0.06), "half speed")
	_tap(console._rate)
	console._process(0.12)
	_check(is_equal_approx(console.cursor, start + 0.09), "quarter speed")
	_tap(console._play)
	var frozen := console.cursor
	console._process(1.0)
	_check(console.cursor == frozen and not console.playing, "pause")
	console._scrub.value = elapsed - 2.01
	var before := race._visuals["player"].position
	var pose: Dictionary = tape.at(console.cursor).player
	var expected := Track.sample_pose(race._track, float(pose.distance), float(pose.lane))
	_check(before.is_equal_approx(expected.origin), "pose interpolation")
	var cameras: Array[Vector3] = []
	for i in 4:
		var position := race._camera.global_position
		_check(not cameras.has(position) and position.is_finite(), "camera %d" % i)
		cameras.append(position)
		await _shot("camera%d" % console.angle)
		_tap(console._view)
	console._scrub.value = elapsed - 0.2
	_check(before.distance_to(race._visuals["player"].position) > 10, "moving tape")
	_press(console, "Play")
	console._process(1.0)
	_check(console.cursor == elapsed and not console.playing, "end hold")
	_press(console, "Play")
	_check(is_equal_approx(console.cursor, start), "play again")
	_tap(console._exit)
	await process_frame
	_check(board.visible and not race.visible and board._replay.has_focus(), "focus restored")
	_press(board, "Replay")
	var back := InputEventAction.new()
	back.action = "ui_cancel"
	back.pressed = true
	root.push_input(back, true)
	_check(board.visible and not race.visible, "cancel from replay")
	_check(session.last_result == result and race._elapsed == elapsed and race._snapshots == racers and save.profile == profile, "no standings, time or save changes")
	board.menu_button.pressed.emit()
	await process_frame
	_check(app._race == null and app._active_screen is MainMenuScreen, "released at menu")
