extends SceneTree

const Front := preload("res://scripts/visual/weather_front.gd")
const OUT := "res://../.tmp/lights215/"
var failures := 0
var capture := false


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _snap(name: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_jpg(OUT + name + ".jpg", 0.96) == OK, "Save " + name)


func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	for id: String in ["dunes","tempest","canopy","glacier","orbital","abyss","foundry","caldera"]:
		var reduced := id == "caldera"
		save.profile.settings.reduced_motion = reduced
		save.profile.settings.sun_phase = "sunset"
		save.profile.settings.dynamic_shadows = id != "canopy"
		root.set_meta(&"weather_quality",2)
		var race := RaceController.new()
		root.add_child(race)
		race.start({"track_id":id, "mode":"quick", "category_chassis_id":"tracked", "racer_count":3,
			"drive_damage":true, "items_enabled":false, "laps":3, "camera_view":"tps"})
		race.set_process(false)
		race._briefing_remaining = 0.0
		race._countdown = 0.0
		race._running = true
		race._hud.hide_race_briefing()
		race._apply_player_camera_mode()
		race._set_start_lights(0)
		var weather := race._weather
		_check(weather.phase == "sunset" and weather._env.tonemap_mode == Environment.TONE_MAPPER_FILMIC, id+" phase")
		_check(not weather._coatings.is_empty(), id+" reactive coating")
		_check(weather._key.shadow_enabled == (id != "canopy"), id+" shadow option")
		var n := 0
		for entry in race._racers:
			var unit := entry as RacerState
			unit.distance = race._track_length*(0.32 if id == "tempest" else 0.18)+float(n)*8.0
			unit.lane = [0.0,-0.36,0.28][n%3]
			unit.speed = 54.0
			unit._throttle_memory = 0.9
			n += 1
		race._update_racer_visuals(0.0)
		race._update_camera(2.0)
		race._hud.hide()
		for phase: String in ["day","sunset","night"]:
			weather.phase = phase
			race._present_world(8.5)
			var original := weather.sun
			race._present_world(20.0)
			_check(weather.sun.is_equal_approx(original),id+" stable fixed sun")
			_check(is_equal_approx(original.length(), 1.0),id+" light orientation")
			if phase == "night":
				_check(weather.solar_height < 0 and weather._env.background_energy_multiplier < 0.5,id+" night sky")
			if phase == "day":
				_check(weather.solar_height > 0.5 and weather._env.background_energy_multiplier > 0.9,id+" noon")
			var scene_time := 8.5 if id in ["tempest","canopy","abyss","orbital"] else 3.0
			race._present_world(scene_time)
			if id in ["tempest","dunes","glacier","canopy"] or phase == "day":
				await _snap(id + "-" + phase)
		weather.phase = "cycle"
		race._present_world(0.0)
		var start := weather.sun
		race._present_world(48.0)
		_check(weather.sun.is_equal_approx(start if reduced else -start),id+" orbital travel")
		race._present_world(Front.ORBIT_SECONDS)
		_check(weather.sun.is_equal_approx(start),id+" loop")
		race._present_world(8.5)
		if race._wake:
			var wake := race._wake
			_check(wake.visible != reduced,id+" spray motion preference")
			_check(int(weather._road.get_shader_parameter("mirrors")) == (n if id in ["tempest","canopy","abyss"] else 0),id+" reflection count")
			if not reduced:
				_check(wake.multimesh.visible_instance_count == n*84,id+" ultra wake")
				root.set_meta(&"weather_quality",0)
				race._present_world(8.5)
				_check(wake.multimesh.visible_instance_count == n*16 and int(weather._road.get_shader_parameter("mirrors")) == 0,id+" eco")
				var still := {}
				for entry in race._racers:
					var state := entry as RacerState
					still[state.racer_id] = {"speed":0.0}
				race._present_world(8.5,still)
				_check(not wake.visible,id+" replay speed")
		if capture and id in ["canopy","glacier","dunes"]:
			root.set_meta(&"weather_quality",2)
			race._present_world(3.0)
			race._camera.look_at(race._camera.global_position + weather.sun - Vector3.UP*0.31,Vector3.UP)
			await _snap(id+"-rays")
		race.free()
	root.remove_meta(&"weather_quality")
	print("Solar cycle, selected phases, world lighting, reflection volumes, quality and replay spray / failures ",failures)
	quit(1 if failures else 0)
