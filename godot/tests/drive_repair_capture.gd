extends SceneTree

## Scripted controls on the live track. The repair must be granted by a real
## marker contact. No writes to the player's career or campaign.
var frame := 0

func _initialize() -> void:
	call_deferred(&"_shoot")


func _shoot() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.tmp/drivemovie"))
	var service := root.get_node("SaveSystem") as SaveSystemService
	service.profile = service._default_profile()
	var race := RaceController.new()
	root.add_child(race)
	race.start({"track_id":"dunes", "mode":"quick", "category_chassis_id":"tracked", "racer_count":1,
		"drive_damage":true, "items_enabled":false, "laps":3, "camera_view":"tps"})
	race.set_process(false)
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	race._hud.hide_race_briefing()
	race._apply_player_camera_mode()
	race._set_start_lights(0)
	var unit := race._player as RacerState
	var pad: Dictionary = race._workshops[0]
	unit.distance = float(pad.progress) - 232.0
	unit.speed = 47.0
	unit._throttle_memory = 0.92
	unit.lane = 0.10
	race._update_racer_visuals(0.0)
	race._update_camera(2.0)
	for wait_frame in 12:
		await process_frame
	var repaired_at := -1
	for tick in 160:
		if tick == 16:
			unit.apply_hit(29.0, 0.27)
			race._visuals["player"].notify_impact(0.84, 1.0)
		if tick == 128:
			race._set_camera_mode("fps", false)
		var target := float(pad.lane) if unit.distance > float(pad.progress) - 100.0 else 0.0
		var steer := clampf((target - unit.lane) * 2.4 - race._curvature_at(unit.distance) * 0.35 + (unit.drive.power.y - unit.drive.power.x) * 0.16, -1.0, 1.0)
		race._mobile_control_strengths[&"race_accelerate"] = 1.0
		race._mobile_control_strengths[&"race_left"] = maxf(0.0, -steer)
		race._mobile_control_strengths[&"race_right"] = maxf(0.0, steer)
		race._mobile_control_strengths[&"race_boost"] = float(tick >= 28 and tick < 53)
		race._process(0.04)
		if unit.drive.repairs > 0 and repaired_at < 0:
			repaired_at = tick
		await process_frame
		await RenderingServer.frame_post_draw
		var path := "res://../.tmp/drivemovie/frame-%04d.jpg" % frame
		if root.get_texture().get_image().save_jpg(path, 0.94) != OK:
			quit(1)
			return
		frame += 1
	print("DRIVE FILM ", frame, " repair frame ", repaired_at, " peak loss ", unit.drive.peak_loss, " final ", unit.drive.power)
	race.queue_free()
	await process_frame
	quit(0 if repaired_at > 0 else 1)
