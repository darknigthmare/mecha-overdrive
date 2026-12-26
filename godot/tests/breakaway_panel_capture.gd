extends SceneTree

## Run with --fixed-fps 30 --resolution 1280x720. Set -- --film to include
## every frame. The actual garage bench supplies all drive and repair signals.
const DIR := "res://../.tmp/distinct14/"
var movie := false
var frame := 0

func _initialize() -> void:
	call_deferred(&"_shoot")


func _shoot() -> void:
	movie = "--film" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var service := root.get_node("SaveSystem") as SaveSystemService
	service.profile = service._default_profile()
	var screen := preload("res://scenes/garage.tscn").instantiate() as GarageScreen
	root.add_child(screen)
	await process_frame
	await process_frame
	screen._show_chassis(6)
	screen.open_drawer("bench")
	var bench := screen.bench
	bench._fault_toggle.pressed.emit()
	var preview := screen.garage_preview as GaragePreview
	preview.rotate(1.86)
	preview.zoom(-0.09)
	await _roll(30, "01-stock")
	bench._fault_action(bench.Fault.LEFT)
	await _roll(5, "02-impact")
	await _roll(7, "03-free")
	await _roll(10, "04-bounce")
	bench._fault_action(bench.Fault.PUSH)
	await _roll(33, "05-expire")
	bench._fault_action(bench.Fault.REPAIR)
	await _roll(7, "06-weld")
	await _roll(32, "07-clear")
	screen.close_drawer()
	screen._show_chassis(0)
	screen.open_drawer("bench")
	bench._fault_toggle.pressed.emit()
	preview.zoom(0.0)
	await _roll(25, "08-biped")
	bench._fault_action(bench.Fault.RIGHT)
	await _roll(8, "09-right")
	await _roll(17, "10-dent")
	bench._fault_action(bench.Fault.REPAIR)
	await _roll(14, "11-repair")
	await _roll(25, "12-reset")
	screen.queue_free()
	await process_frame
	await _race()


func _race() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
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
	var flights := 0
	for tick in 190:
		if tick == 16:
			unit.apply_hit(29.0, 0.27)
			race._visuals["player"].notify_impact(0.84, 1.0)
		if tick == 161:
			race._set_camera_mode("fps", false)
		var target := float(pad.lane) if unit.distance > float(pad.progress) - 100.0 else 0.0
		var steer := clampf((target - unit.lane) * 2.4 - race._curvature_at(unit.distance) * 0.35 + (unit.drive.power.y - unit.drive.power.x) * 0.16, -1.0, 1.0)
		race._mobile_control_strengths[&"race_accelerate"] = 1.0
		race._mobile_control_strengths[&"race_left"] = maxf(0.0, -steer)
		race._mobile_control_strengths[&"race_right"] = maxf(0.0, steer)
		race._mobile_control_strengths[&"race_boost"] = float(tick >= 42 and tick < 67)
		race._process(1.0 / 30.0)
		if unit.drive.repairs > 0 and repaired_at < 0:
			repaired_at = tick
		var shot := {15:"13-race", 21:"14-hit", 28:"15-flight", 38:"16-bounce", 78:"17-missing", 175:"20-cockpit"}.get(tick, "") as String
		if repaired_at > 0 and tick == repaired_at + 6:
			shot = "18-weld"
		if repaired_at > 0 and tick == repaired_at + 31:
			shot = "19-ready"
		await _roll(1, shot)
		var panel := race._visuals["player"].impact_rig.sides[0].panel
		if panel != null and panel.fragment != null and panel.fragment.visible:
			flights += 1
	print("BREAKAWAY FILM ", frame, " airborne ", flights, " repair frame ", repaired_at)
	race.queue_free()
	await process_frame
	quit(0 if repaired_at > 0 and flights > 0 else 1)


func _roll(frames: int, label: String) -> void:
	for i in frames:
		await process_frame
		if movie or (not label.is_empty() and i == frames - 1):
			await RenderingServer.frame_post_draw
			var capture := root.get_texture().get_image()
			if movie:
				assert(capture.save_jpg(DIR + "frame-%04d.jpg" % frame, 0.94) == OK)
			if not label.is_empty() and i == frames - 1:
				assert(capture.save_jpg(DIR + label + ".jpg", 0.96) == OK)
		frame += 1
