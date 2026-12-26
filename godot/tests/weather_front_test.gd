extends SceneTree

const Front := preload("res://scripts/visual/weather_front.gd")
const Echo := preload("res://scripts/race/time_trial_echo.gd")
const OUT := "res://../.tmp/fronts14/"
var failures := 0
var capture := false
var film := false
var frame := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	_check(picture.save_jpg(OUT + id + ".jpg", 0.94) == OK, "Save " + id)


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	film = "--film" in OS.get_cmdline_user_args()
	if capture or film:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.reduced_motion = false
	_check(Front.FIELD.get_depth() == 48, "Missing density slices")
	for spec: Dictionary in GameDatabase.get_all_tracks():
		var id := String(spec.id)
		var quick := Front.new(id, "quick", false)
		var steady := Front.new(id, "grand_prix", true)
		var solo := Front.new(id, "time_trial", false)
		var contract := Front.new(id, "contract", false)
		quick.advance(1.5)
		_check(quick.strength == 0.0 and quick.notice().contains("3 S"), id + " advance warning")
		for t: float in [0.0, 3.5, 6.0, 7.3, 8.5, 11.6, 14.0, 19.0, 31.0, 67.0]:
			quick.advance(t)
			steady.advance(t)
			solo.advance(t)
			contract.advance(t)
			_check(quick.strength == steady.strength and quick.grip == steady.grip, id + " same physical event")
			_check(solo.grip == 1.0 and contract.grip == 1.0, id + " solo rules")
			_check(steady.burst == 0.0 and quick.strength >= 0.0 and quick.strength <= 1.0, id + " motion settings")
			if t == 7.3:
				_check((quick.burst > 0.9) == (id == "tempest"), id + " light discharge")
			if t == 8.5:
				_check(quick.strength == 1.0 and (quick.grip < 1.0) == (id not in ["orbital","abyss"]), id + " peak")
		if film and id not in ["dunes","tempest","glacier","orbital"]:
			continue
		var race := RaceController.new()
		root.add_child(race)
		race.start({"track_id":id, "mode":"quick", "category_chassis_id":"tracked", "racer_count":1,
			"drive_damage":true, "items_enabled":false, "laps":3, "camera_view":"tps"})
		race.set_process(false)
		race._briefing_remaining = 0.0
		race._countdown = 0.0
		race._running = true
		race._hud.hide_race_briefing()
		race._apply_player_camera_mode()
		race._set_start_lights(0)
		var unit := race._player as RacerState
		unit.distance = race._track_length * (0.32 if id == "tempest" else 0.18)
		unit.speed = 48.0
		unit._throttle_memory = 0.9
		race._update_racer_visuals(0.0)
		race._update_camera(2.0)
		var weather := race._weather
		var fog := weather._env.fog_density
		for tier in 3:
			root.set_meta(&"weather_quality", tier)
			weather.advance(8.5)
			weather.present(8.5)
			_check(weather.quality == tier and weather._env.fog_density > fog, id + " quality")
			_check(weather._sky.get_shader_parameter("quality") == tier, id + " ray budget")
			_check(is_equal_approx(race._race_context().grip, race._track_grip() * weather.grip), id + " shared grip")
		for t: float in [0.0, 7.3, 8.5, 19.0]:
			race._elapsed = t
			weather.advance(t)
			race._update_feedback()
			if capture:
				await process_frame
				await _snap(id + ("-start" if t == 0.0 else "-flash" if t == 7.3 else "" if t == 8.5 else "-clear"))
			if t == 8.5:
				_check(weather.notice().begins_with(weather.label) and race._hud._mode_label.text == weather.notice(), id + " bulletin")
				_check(is_equal_approx(weather.wetness, weather._road.get_shader_parameter("wetness")), id + " road uniform")
				_check(race._audio.weather_level == 1.0, "Wind mix")
				race._on_hud_pause(true)
				race._process(0.05)
				_check(race._elapsed == t and weather.strength == 1.0 and race._audio.weather_level == 0.0, id + " frozen")
				race._on_hud_pause(false)
		_check(is_equal_approx(weather._env.fog_density, fog), id + " clearing")
		if not film:
			race._elapsed = 8.5
			weather.advance(8.5)
			race._set_camera_mode("fps", false)
			race._update_camera(2.0)
			race._update_feedback()
			await process_frame
			var visor := race._hud._first_person_overlay
			_check(visor._rain.visible == (id in ["canopy","tempest"] and visor._cockpit_layer.visible), id + " rain on glass")
			if capture:
				await _snap(id + "-cockpit")
			root.set_meta(&"weather_quality", 0)
			race._update_feedback()
			_check(not visor._rain.visible, id + " eco visor")
			root.set_meta(&"weather_quality", 2)
			race._set_camera_mode("tps", false)
			race._update_camera(2.0)
			race._update_feedback()
			_check(not visor._rain.visible, id + " exterior")
			if capture:
				race._hud.hide()
				race._camera.rotate_object_local(Vector3.RIGHT, 0.23)
				await _snap(id + "-sky")
		if film:
			race._elapsed = 5.3
			for i in 108:
				var steer := clampf(-unit.lane * 2.4 - race._curvature_at(unit.distance)*0.35,-1.0,1.0)
				race._mobile_control_strengths[&"race_accelerate"] = 1.0
				race._mobile_control_strengths[&"race_left"] = maxf(0.0,-steer)
				race._mobile_control_strengths[&"race_right"] = maxf(0.0,steer)
				if i == 79 and id == "tempest":
					race._set_camera_mode("fps", false)
				race._process(1.0 / 30.0)
				await _snap("frame-%04d" % frame)
				frame += 1
		race.queue_free()
		await process_frame
		await process_frame
	_check(not Echo.bracket({"mode":"time_trial"},{}).contains("+front1"), "Legacy time trials")
	_check(Echo.bracket({"mode":"quick"},{}).contains("+front1"), "Competition records")
	await create_timer(0.25, true, false, true).timeout
	print("WEATHER 8 climates, race clock, protected solo modes, adaptive tiers, audio and pause. Failures = ", failures)
	quit(0 if failures == 0 else 1)
