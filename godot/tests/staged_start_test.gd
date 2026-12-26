extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _run() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	var session := root.get_node("GameSession") as GameSessionService
	for dynamic: bool in [false, true]:
		save.profile = save._default_profile()
		save.profile.settings.dynamic_shadows = dynamic
		save.profile = save._sanitize_profile(save.profile)
		_check(save.profile.settings.dynamic_shadows == dynamic, "Shadow preference was lost")
		var race := RaceController.new()
		root.add_child(race)
		var count := 1 if dynamic else 8
		var calls: Array[String] = []
		var progress := func(label: String, index: int, total: int) -> void:
			calls.append(label)
			_check(not label.is_empty() and index == calls.size() and total == count + 8, "Unexpected loading step")
			_check(not race.is_processing() and not race.is_processing_unhandled_input(), "Race active under loading screen")
			_check(not race._running and race._elapsed == 0.0, "Clock advanced before grid")
		var config := session.configure({
			"mode": "time_trial" if dynamic else "quick", "track_id": "dunes",
			"category_chassis_id": "tracked", "drive_damage": true
		})
		await race.start_staged(config, progress)
		_check(calls.size() == count + 8, "Incomplete loading sequence")
		_check(race.is_processing() and race.is_processing_unhandled_input(), "Controls were not enabled")
		_check(race._briefing_remaining == RaceController.GRID_BRIEFING_SECONDS and not race.has_false_start(), "Briefing skipped")
		_check(race._racers.size() == count and race._player != null, "Incorrect grid")
		_check((race._track.get_node("KeyLight") as DirectionalLight3D).shadow_enabled == dynamic, "Wrong lighting")
		if dynamic:
			_check(race._road_surface == null and race._workshops.is_empty() and race._echo != null, "Trial leaks race setup")
		else:
			_check(race._workshops.size() == 2, "Repair strips not available")
			_check(race._road_surface != null and race._footprints.size() == count, "Missing contact shadows")
			for footprint in race._footprints:
				_check(footprint.z > 0.0 and footprint.w > 0.0, "Missing footprint dimensions")
		race.queue_free()
		await process_frame
		await process_frame
	# Let the audio mixer release the last engine playback before SceneTree quits.
	await create_timer(0.25, true, false, true).timeout
	if failures == 0:
		print("Staged starts OK: 16/9 steps, clock, controls, workshops, echo and lighting")
	quit(0 if failures == 0 else 1)
