extends SceneTree

## Records a real fixed-clock race and opens it from a new app instance.
## Run with -- --capture on a real renderer to also check UI-free PNG output.
const Archive := preload("res://scripts/race/replay_archive.gd")
const Film := preload("res://scripts/race/finish_tape.gd")
const OUTPUT := "res://../.tmp/director216/"
var failures := 0
var capture := false
var prefix := "user://director-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
var archive := prefix + ".mor"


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


func _tap(control: Control) -> void:
	var center := control.get_global_rect().get_center()
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = center
		event.global_position = center
		root.push_input(event, true)


func _run() -> void:
	capture = DisplayServer.get_name() != "headless" and "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var save := root.get_node("SaveSystem") as SaveSystemService
	var session := root.get_node("GameSession") as GameSessionService
	var original := save.profile
	var paths := {}
	for key: String in ["_save_path", "_temp_path", "_backup_path", "_corrupt_path", "_backup_corrupt_path"]:
		paths[key] = save.get(key)
		save.set(key, prefix + key)
	save.profile = save._default_profile()
	save.profile.settings.season_intro_arc_2_seen = true
	save.profile.settings.sun_phase = "sunset"
	var app := MechaOverdriveApp.new()
	app._archive_path = archive
	root.add_child(app)
	_check(not app.find_child("NexusTV", true, false), "no recording on a fresh profile")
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
		race._mobile_control_strengths[&"race_boost"] = float(tick > 600 and tick < 765)
		race._step_simulation(RaceController.FIXED_STEP)
		if race._finished:
			break
	_check(race._finished, "official finish")
	if race._finished:
		await race.race_finished
		await process_frame
		await process_frame
	var tape := race._tape
	var looks := race._appearances.duplicate(true)
	_check(tape.clock[0] == 0 and tape.clock[-1] == race._elapsed and tape.clock.size() > 121, "whole race clock")
	_check(tape.moments.size() > 2 and tape.moments[0].title == "DÉPART" and tape.moments[-1].title == "ARRIVÉE", "actual highlight markers")
	print("DIRECTOR ", tape.clock.size(), " frames ", tape.moments, " archive ", FileAccess.get_file_as_bytes(archive).size(), " bytes")
	_check(FileAccess.file_exists(archive) and (app._active_screen as ResultsScreen).recording_saved, "archived at results")
	app.free()
	await process_frame
	var loaded := Archive.read(archive)
	_check(loaded != null, "saved film decoded")
	if loaded:
		_check(Archive.write(loaded, archive) and Archive.read(archive) != null, "replace an earlier race")
		_check(loaded.clock == tape.clock and loaded.samples == tape.samples, "lossless binary channels")
		for clock: float in [0.0, 0.75, 4.12, tape.clock[-1] - 3.4, tape.clock[-1]]:
			var source := tape.at(clock)
			var restored := loaded.at(clock)
			for id: String in source:
				_check(restored.has(id) and is_equal_approx(source[id].distance, restored[id].distance) and is_equal_approx(source[id].lane, restored[id].lane), "position " + id)
		save.profile.settings.sun_phase = "night"
		await _play(save, session, looks)
		_corrupt()
		_duration_limit(loaded)
	for key: String in paths:
		var path := String(save.get(key))
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		save.set(key, paths[key])
	if FileAccess.file_exists(archive):
		DirAccess.remove_absolute(archive)
	save.profile = original
	await create_timer(0.2).timeout
	print("DIRECTOR ", "PASS" if failures == 0 else "FAIL", " failures=", failures)
	quit(0 if failures == 0 else 1)


func _play(save: SaveSystemService, session: GameSessionService, looks: Dictionary) -> void:
	var profile := save.profile.duplicate(true)
	var results := session.last_result.duplicate(true)
	var app := MechaOverdriveApp.new()
	app._archive_path = archive
	root.add_child(app)
	await process_frame
	await _shot("home")
	_tap(app.find_child("NexusTV", true, false) as Button)
	var race := app._race
	if not race or not race._replay:
		_check(false, "Nexus TV from home")
		app.free()
		return
	var console := race._replay
	_check(console.cursor == 0.0 and console.speed == 0 and console.playing, "normal speed from grid")
	_check(race._appearances == looks and race._weather.phase == "sunset", "restore archived vehicle and light")
	console.set_process(false)
	await process_frame
	_tap(console._next)
	_check(console.cursor > 0.0 and console.cursor < race._elapsed, "next highlight")
	_tap(console._prev)
	_check(console.cursor == 0.0, "back to start")
	_tap(console._start_over)
	_check(console.cursor == race._tape.times[0], "instant finish")
	_tap(console._start_over)
	_check(console.cursor == 0.0, "back to full film")
	console._jump(5.35)
	await _shot("full")
	_tap(console._photo)
	var studio := console._studio
	_check(studio != null and not console.playing, "photo mode")
	if studio:
		var initial := race._camera.global_transform
		var move := InputEventMouseMotion.new()
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		move.relative = Vector2(48, 12)
		move.position = root.get_visible_rect().get_center()
		root.push_input(move, true)
		_check(not initial.basis.is_equal_approx(race._camera.global_basis), "drag to aim")
		var forward := studio._move["Avant"] as Button
		for down: bool in [true, false]:
			var touch := InputEventMouseButton.new()
			touch.button_index = MOUSE_BUTTON_LEFT
			touch.pressed = down
			touch.position = forward.get_global_rect().get_center()
			touch.global_position = touch.position
			root.push_input(touch, true)
			if down:
				studio._process(0.15)
		_check(initial.origin.distance_to(race._camera.global_position) > 0.1, "free flight")
		studio._zoom(-5.0)
		await _shot("camera")
		if capture:
			_tap(studio._shutter)
			var path: String = await studio.captured
			_check(not path.is_empty() and FileAccess.file_exists(path), "actual PNG file")
			if not path.is_empty():
				var png := Image.load_from_file(path)
				_check(not png.is_empty() and png.get_size() == root.get_texture().get_image().get_size(), "PNG dimensions")
				png.save_png(OUTPUT + "photo.png")
				DirAccess.remove_absolute(path)
		var cancel := InputEventAction.new()
		cancel.action = "ui_cancel"
		cancel.pressed = true
		root.push_input(cancel, true)
		_check(console._studio == null and initial.is_equal_approx(race._camera.global_transform), "restore tracking")
		var shortcut := InputEventKey.new()
		shortcut.pressed = true
		shortcut.keycode = KEY_P
		root.push_input(shortcut, true)
		_check(console._studio != null, "P opens studio instead of race pause")
		if console._studio:
			root.push_input(cancel, true)
	_tap(console._exit)
	await process_frame
	_check(app._race == null and app._active_screen is MainMenuScreen, "back to menu")
	_check(save.profile == profile and session.last_result == results, "replay changes neither wallet nor results")
	app.free()


func _corrupt() -> void:
	var file := FileAccess.open(archive, FileAccess.READ_WRITE)
	file.seek_end(-1)
	var byte := file.get_8()
	file.seek_end(-1)
	file.store_8(byte ^ 1)
	file.close()
	_check(Archive.read(archive) == null, "tampered payload rejected")
	var app := MechaOverdriveApp.new()
	app._archive_path = archive
	root.add_child(app)
	var button := app.find_child("NexusTV", true, false) as Button
	button.pressed.emit()
	_check(button.disabled and not app._race, "invalid film leaves menu usable")
	app.free()


func _duration_limit(source: Film) -> void:
	# Time trials may run for the full thirty minutes. Verify the last partial
	# tick and the ten-second review window independently of GPU performance.
	var tape := Film.new()
	tape.config = source.config.duplicate(true)
	tape.config.mode = "time_trial"
	tape.config.racer_count = 1
	tape.config.roster = [source.config.roster[0]]
	var pose := Dictionary(source.at(0.0).player).duplicate()
	pose.is_player = true
	var rows: Array[Dictionary] = [pose]
	for i in Film.MAX_SAMPLES - 1:
		tape.record(i * Film.INTERVAL, rows)
	tape.record(Film.MAX_SECONDS + RaceController.FIXED_STEP, rows, true)
	_check(tape.clock.size() == Film.MAX_SAMPLES and tape.frames.size() == 121, "30-minute sample budget")
	_check(Archive.write(tape, archive), "write solo film")
	var restored := Archive.read(archive)
	_check(restored != null and tape.clock[-1] == restored.clock[-1] and restored.at(901.0).has("player"), "full solo film restored")
