extends SceneTree

## Off-line art review. Place a real race at matching distances without
## recording a result or changing the active save.
const WORLDS := ["foundry", "dunes", "glacier", "orbital", "canopy", "tempest", "abyss", "caldera"]
const RIDES := ["biped", "tracked", "hover", "monowheel", "quadruped", "tracked", "tripod", "biped"]


func _initialize() -> void:
	call_deferred(&"_shoot")


func _shoot() -> void:
	var service := root.get_node("SaveSystem") as SaveSystemService
	service.profile = service._default_profile()
	for i in WORLDS.size():
		var track_id := String(WORLDS[i])
		var chassis := String(RIDES[i])
		var race := RaceController.new()
		root.add_child(race)
		race.start({"track_id": track_id, "category_chassis_id": chassis, "mode": "quick", "laps": 3})
		race.set_process(false)
		race._briefing_remaining = 0.0
		race._countdown = 0.0
		race._running = true
		race._elapsed = 8.33
		race._hud.hide_race_briefing()
		race._apply_player_camera_mode()
		for j in race._racers.size():
			var racer := race._racers[j]
			racer.set("distance", race._track_length * 0.22 + 15.0 * j)
			racer.set("speed", 54.0)
		race._player.set("lane", -0.08)
		race._player.set("boosting", track_id in ["dunes", "orbital", "caldera"])
		race._update_racer_visuals(0.1)
		race._update_camera(2.0)
		race._update_feedback()
		for frame in 18:
			await process_frame
		await RenderingServer.frame_post_draw
		var filename := "res://../.tmp/view-%s.jpg" % track_id
		var pic := root.get_texture().get_image()
		if pic.save_jpg(filename, 0.94) != OK:
			quit(1)
			return
		print("REVIEW ", track_id, " ", race._player.get("chassis_id"), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		race.queue_free()
		await process_frame
	quit(0)
