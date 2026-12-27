extends SceneTree

const Cut := preload("res://scripts/world/shortcut.gd")
const Lines := preload("res://scripts/world/track_lines.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
const DT := RaceController.FIXED_STEP
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	_check(Cut.briefing("unknown").is_empty(), "Unknown track")
	_check(Cut.PROFILES.size() == GameDatabase.TRACKS.size(), "Every circuit")
	for spec: Dictionary in GameDatabase.TRACKS:
		var id := String(spec.id)
		for config: Dictionary in [{"mode":"time_trial"}, {"k17_id":"k17"}, {"tape_sun":"cycle"}, {"tape_sun":"day","route_version":1}, {"tape_sun":"night","route_version":2.0}]:
			config["track_id"] = id
			_check(not Cut.enabled(config), id + " protect historical routes")
		for mode: String in ["quick", "grand_prix", "elimination"]:
			_check(Cut.enabled({"track_id":id, "mode":mode}), id + " " + mode)
		var track := TrackFactory.begin_track(spec)
		var cut := Cut.new()
		cut.install(track)
		_check(cut.travel + 5.0 < float(cut.profile.span), id + " actual shorter arc")
		_check(cut.exit_at < TrackFactory.track_length(track), id + " before finish")
		_check(absf(float(cut.profile.lane)) < TrackSafety.offroad_lane_threshold(spec.width, TrackSafety.MAX_HOMOLOGATED_WIDTH), id + " widest vehicle")
		for metre in int(cut.profile.span):
			var hazard := TrackHazardSystem.sample(spec, TrackFactory.track_length(track), cut.gate + metre, cut.profile.lane)
			_check(not hazard.active, id + " safe line")
		_drive(cut, id)
		track.free()
	await _archive()
	print("SHORTCUT ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)


func _racer(cut: Cut, id: String, ratio: float, lap := 0) -> RacerState:
	var racer := RacerState.new().configure({"racer_id":id, "distance":cut.gate - 0.05 + lap * cut._length, "track_length":cut._length, "lane":cut.profile.lane})
	racer.speed = racer.top_speed * ratio
	return racer


func _step(cut: Cut, racer: RacerState, boost := false) -> Dictionary:
	var context := {"speed_multiplier":1.0}
	cut.prepare(context, racer.snapshot(), 3.0)
	racer.step(DT, {"throttle":1.0, "boost":boost}, context)
	return context


func _drive(cut: Cut, id: String) -> void:
	var slow := _racer(cut, "slow", 0.5)
	slow.boost_energy = 0.0
	_check("BOOST" in cut.notice(slow.snapshot()), id + " upcoming shutter")
	var first := _step(cut, slow, true)
	_check(first.has("deflected") and slow.distance < cut.gate and cut.opened_at < 0, id + " empty boost rejected")
	for i in 36:
		_check(not _step(cut, slow).has("deflected"), id + " single impact")
	_check(slow.distance > cut.gate and absf(slow.lane) < 0.30, id + " clears obstruction")
	var bypass := _racer(cut, "outside", 1.0)
	bypass.lane = 0.0
	_step(cut, bypass)
	_check(bypass.distance > cut.gate and cut.opened_at < 0, id + " free bypass")
	var rammer := _racer(cut, "rammer", 0.50)
	rammer.ai_trait = "rammer"
	var context := {}
	cut.prepare(context, rammer.snapshot(), 3.0)
	_check(rammer.ai_controls(context).boost and context.junction_target == cut.profile.lane, id + " AI commits")
	rammer.ai_trait = "defensive"
	context = {}
	cut.prepare(context, rammer.snapshot(), 3.0)
	_check(not context.shutter_boost and float(context.junction_target) * rammer.lane < 0.0, id + " defensive bypass")
	_check(_step(cut, rammer, true).has("shattered"), id + " low speed boost opens")
	_check(cut.opened_at == 3.0 and float(_step(cut, rammer).speed_multiplier) > 1, id + " inner arc")
	bypass.lane = cut.profile.lane
	_check(_step(cut, bypass).speed_multiplier == 1, id + " cannot join halfway")
	rammer.lane = 0.0
	_step(cut, rammer)
	rammer.lane = cut.profile.lane
	_check(_step(cut, rammer).speed_multiplier == 1, id + " leaving forfeits gain")
	for lap in 3:
		var follower := _racer(cut, "other", 0.48, lap)
		_check("OUVERTE" in cut.notice(follower.snapshot()), id + " open signal")
		_check(not _step(cut, follower).has("shattered"), id + " single breach")
		_check(float(_step(cut, follower).speed_multiplier) > 1, id + " shares opening lap %d" % (lap + 1))
	cut.present(4.0)
	_check(not cut._shutter.visible, id + " cleared")
	cut.present(3.2)
	var fragment := cut._shutter.multimesh.get_instance_transform(1)
	cut.present(2.0)
	_check(cut._shutter.visible and not cut._green, id + " rewind")
	cut.present(3.2)
	_check(cut._shutter.multimesh.get_instance_transform(1) == fragment, id + " deterministic debris")
	cut._reduced = true
	cut.present(3.2)
	_check(not cut._shutter.visible, id + " reduced motion")


func _archive() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	var race := RaceController.new()
	root.add_child(race)
	race.start({"track_id":"foundry", "mode":"quick", "category_chassis_id":"tracked", "racer_count":3, "laps":3})
	race.set_process(false)
	race._running = true
	var player := race._player as RacerState
	player.distance = race._shortcut.gate - 0.05
	player.lane = race._shortcut.profile.lane
	player.speed = player.top_speed
	race._refresh_snapshots_from_racers()
	for i in 90:
		race._step_simulation(DT)
	var tape := race._tape
	var file := "user://shortcut-test.mor"
	_check(tape.config.has("cut_at") and race._shortcut.opened_at == DT, "Fast unassisted breach recorded")
	_check(Archive.write(tape, file), "Save current tape")
	var saved := Archive.read(file)
	_check(saved != null and Cut.enabled(saved.config) and Lines.enabled(saved.config), "Reload both routes")
	if saved:
		var restored := Cut.new()
		restored.install(race._track, saved.config.cut_at)
		restored.present(0.0)
		_check(not restored._green, "Archive before event")
		restored.present(0.5)
		_check(restored._green, "Archive after event")
	tape.config["cut_at"] = -2.0
	_check(not Archive.write(tape, file), "Reject invalid breach time")
	tape.config["cut_at"] = 0.4
	tape.config["route_version"] = 2
	_check(not Archive.write(tape, file), "No gate in v2 tapes")
	tape.config.erase("cut_at")
	_check(Archive.write(tape, file), "Keep legacy archive")
	saved = Archive.read(file)
	_check(saved != null and not Cut.enabled(saved.config) and Lines.enabled(saved.config), "Legacy line only")
	DirAccess.remove_absolute(file)
	race._audio._player.stop()
	race.queue_free()
	await process_frame
