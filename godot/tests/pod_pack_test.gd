extends SceneTree

## Optional long run. Eight AI Pods, same three grid offsets. No human catch-up
## or profile writes. The ordinary contact, weapon and workshop rules run at 120 Hz.
func _initialize() -> void:
	call_deferred(&"_run")

func _run() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var session := root.get_node("GameSession") as GameSessionService
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	var failures := 0
	for laps: int in [1, 3]:
		for i in 3:
			var offset := int([0, 73, 733][i])
			# Pin the same three starting rosters independent of session order.
			var roster_seed := int(GameDatabase.get_track("dunes").seed) + 97 * (2 + 2 * i)
			var config := session.configure({
				"mode": "quick", "track_id": "dunes", "category_chassis_id": "tracked",
				"drive_damage": true, "laps": laps, "seed": roster_seed,
			})
			config.items_enabled = true
			var race := RaceController.new()
			root.add_child(race)
			race.start(config)
			race.set_process(false)
			race._briefing_remaining = 0.0
			race._countdown = 0.0
			race._running = true
			for r: RacerState in race._racers:
				if r.total_laps != laps or r.chassis_id != "tracked" or not r.drive_enabled:
					push_error("Pod pack configuration mismatch")
					quit(1)
					return
				r.seed += offset
				r.is_player = false
			race._player = null
			race._refresh_snapshots_from_racers()
			race._sort_and_rank_snapshots()
			var contacts := 0
			for _tick in 10500:
				race._step_simulation(RaceController.FIXED_STEP)
				for cooldown: float in race._contact_cooldowns.values():
					if cooldown > 0.099: contacts += 1
				var done := true
				for r: RacerState in race._racers:
					if not r.finished and not r.dnf: done = false
				if done: break
			var dnf := 0
			var fixes := 0
			var count := 0
			var times := 0.0
			for r: RacerState in race._racers:
				if r.dnf: dnf += 1
				if r.finished:
					times += r.finish_time
					count += 1
				fixes += r.drive.repairs
			print("PACK laps %d roster %d offset %d finished %d DNF %d repairs %d mean %.3f contacts %d" % [
				laps, roster_seed, offset, count, dnf, fixes, times / maxf(count, 1.0), contacts,
			])
			if race._racers.size() != 8 or count + dnf != 8 or count < 6 or contacts == 0:
				push_error("Missing or depleted Pod grid, offset %d, laps %d" % [offset, laps])
				failures += 1
			race.queue_free()
			await process_frame
	await process_frame
	quit(0 if failures == 0 else 1)
