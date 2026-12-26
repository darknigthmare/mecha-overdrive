extends SceneTree

const Weather := preload("res://scripts/visual/race_atmosphere.gd")
const REQUEST := {"mode": "time_trial", "track_id": "dunes", "category_chassis_id": "tracked", "laps": 1}

var failed := false


func _initialize() -> void:
	call_deferred(&"_test")


func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func _test() -> void:
	for world: String in Weather.WORLDS:
		var full := Weather.new()
		var mobile := Weather.new()
		full.configure(world, false)
		mobile.configure(world, true)
		_check(mobile.multimesh.instance_count < full.multimesh.instance_count and full.multimesh.instance_count <= 680, world + " budget")
		_check(not full.visible, "disabled on grid")
		var state := {"distance": 32.0, "speed": 42.0, "boosting": true}
		full.present(1.0, state, true)
		var mat := full.material_override as ShaderMaterial
		_check(full.visible and mat.get_shader_parameter("flight") == Vector4(1, 32, 42, 1), world + " parallax")
		_check(float(mat.get_shader_parameter("exposure_scale")) < 1.0, world + " cockpit")
		full.free()
		mobile.free()

	# Run real inputs and fixed physics until the result is committed.
	# Redirect every save path before configuring the session.
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var service := root.get_node("SaveSystem") as SaveSystemService
	var session := root.get_node("GameSession") as GameSessionService
	var path := "user://test_atmosphere_%s" % Time.get_ticks_usec()
	var original: Dictionary = service.profile
	var paths: Array[String] = [service._save_path, service._temp_path, service._backup_path]
	service._save_path = path + ".json"
	service._temp_path = path + ".tmp"
	service._backup_path = path + ".bak"
	service.profile = service._default_profile()
	service.profile.settings.reduced_motion = false
	var race := RaceController.new()
	root.add_child(race)
	race.start(session.configure(REQUEST))
	race.set_process(false)
	_check(not race._hud._mobile_controls._buttons[&"race_item"].visible, "solo hides unavailable item")
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	race._on_mobile_control_changed(&"race_accelerate", 1.0)
	race._process(0.05)
	_check(race._racers.size() == 1 and race._atmosphere.visible, "one solo vehicle in live atmosphere")
	_check(not (race._track.get_node("GameplayMarkers") as Node3D).visible, "no pickup markers")
	race._on_hud_pause(true)
	race._process(0.05)
	_check(race._echo.elapsed_ticks == 6, "pause freezes time")
	race._on_hud_pause(false)
	race._on_mobile_control_changed(&"race_accelerate", 1.0)
	for i in 1800:
		if race._finished:
			break
		race._process(0.066)
	var result := session.last_result
	_check(race._finished and result.get("ghost_saved", false), "real solo lap saved")
	_check(race._echo.splits.size() == 3 and not race._atmosphere.visible, "finish stops weather after sector 3")
	_check(is_equal_approx(float(result.get("elapsed", -1.0)), race._elapsed), "no extra finish frame")
	if race._finished:
		await race.race_finished
		await process_frame
	race.free()
	service.load_profile()
	var replay := RaceController.new()
	root.add_child(replay)
	replay.start(session.configure(REQUEST))
	replay.set_process(false)
	_check(replay._echo.display_reference and replay._echo.visual != null, "reference loaded in new race")
	# Give the audio thread a mix before closing each short-lived race.
	await create_timer(0.10).timeout
	replay.free()
	service.profile.settings.reduced_motion = true
	var steady := RaceController.new()
	root.add_child(steady)
	steady.start(session.configure(REQUEST))
	_check(steady._atmosphere == null and not steady._echo.display_reference, "reduced motion")
	steady.set_process(false)
	await create_timer(0.10).timeout
	steady.free()
	# Allow pending audio releases and deferred UI disposal to finish.
	await create_timer(0.25).timeout
	var pending := RaceBroadcast.finish_call({"mode":"time_trial", "save_failed":true, "new_record":true})
	_check(not String(pending.position).contains("VALID") and String(pending.title).contains("ATTENTE"), "no false save confirmation")
	for file: String in [service._save_path, service._temp_path, service._backup_path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	service._save_path = paths[0]
	service._temp_path = paths[1]
	service._backup_path = paths[2]
	service.profile = original
	if not failed:
		print("ATMOSPHERE PASS - eight climates, cockpit, solo lap, pause, replay, reduced motion")
	quit(1 if failed else 0)
