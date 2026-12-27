extends SceneTree

const Echo := preload("res://scripts/race/time_trial_echo.gd")
const REQUEST := {"mode": "time_trial", "track_id": "dunes", "category_chassis_id": "tracked", "laps": 1}
const TICKS := 2731

class TrialSave extends SaveSystemService:
	var blocked := false
	func _write_profile() -> String:
		if blocked:
			return "test de refus"
		return super._write_profile()
	func _report_save_failure(message: String) -> void:
		save_failed.emit(message)

var errors: Array[String] = []


func _initialize() -> void:
	call_deferred(&"_test")


func _test() -> void:
	var service := TrialSave.new()
	var path := "user://test_echo_%s" % Time.get_ticks_usec()
	service._save_path = path + ".json"
	service._backup_path = path + ".bak"
	service._temp_path = path + ".tmp"
	service.profile = service._default_profile()
	service.profile.records = {"dunes": {"time_trial": 11.0}}
	var session := GameSessionService.new()
	session._save_system_override = service
	var config := session.configure(REQUEST)
	var track := TrackFactory.build(GameDatabase.get_track("dunes"))
	root.add_child(track)
	var length := TrackFactory.track_length(track)
	var recording := _run(config, service.profile, length, TICKS, 120)
	var data := recording.finish()
	var run := {"finished": true, "laps_completed": 1, "position": 1, "echo": data, "elapsed": TICKS / 120.0}
	var result := session.complete_race(run)
	_check(result.get("ghost_saved", false) and result.new_record and not result.has("echo"), "saved with result")
	_check(String(result.get("sector_summary", "")).contains("S3"), "three sectors")
	service.profile.clear()
	service.load_profile()
	var key := String(config.record_key)
	_check(service.profile.records.dunes.time_trial == 11.0, "legacy time retained separately")
	_check((service.profile.echoes as Dictionary).has(key), "persisted echo")
	_check(is_equal_approx(Echo.best(service.profile, key), TICKS / 120.0), "class time persisted")
	for hz: int in [30, 60, 120]:
		var echo := _run(config, service.profile, length, TICKS + 120, hz)
		_check(echo.display_reference and echo.splits.size() == 3, "reference restored")
		if not echo.display_reference:
			continue
		_check(absf(echo.delta_at(2) - 1.0) <= 1.0 / 120, "finish delta at %s Hz" % hz)
		_check(absf(echo.pose_at(TICKS).x - length) < 0.011, "unaligned last sample")
		_check(absf(echo.pose_at(120).x - 120.0 / TICKS * length) < 0.011, "sample position")
		_check(absf(echo.pose_at(115).y - 0.34) < 0.01, "lane interpolation")
		if hz == 60:
			echo.attach(track, {"chassis_id": "tracked"}, false)
			echo.elapsed_ticks = 120
			echo.draw_ghost(track, TrackFactory.sample_pose(track, 20.0).origin)
			_check(echo.visual.visible and echo.visual.find_children("*", "CollisionObject3D", true, false).is_empty(), "visible non-contact replay")
			echo.draw_ghost(track, echo.visual.position)
			_check(not echo.visual.visible, "fade over player")
			echo.elapsed_ticks = TICKS
			echo.draw_ghost(track, Vector3.ZERO)
			_check(not echo.visual.visible, "finish clears reference")
	var hidden := config.duplicate()
	hidden.show_ghost = false
	_check(not _run(hidden, service.profile, length, 120, 60).display_reference, "replay opt-out")
	for field: String in ["mode", "performance_class_id", "track_id", "laps", "ruleset_id", "category_chassis_id"]:
		var other := config.duplicate()
		other[field] = 2 if field == "laps" else "other"
		_check(Echo.best(service.profile, Echo.bracket(other, service.profile)) == 0.0, "separate " + field)
	_check(Echo.best(service.profile, Echo.bracket(config, {"settings":{"reduced_motion":true}})) == 0.0, "separate assists")
	for kind: String in ["format", "truncated", "sectors", "version", "length", "alphabet", "mismatch"]:
		var damaged := service.profile.duplicate(true)
		var entry: Dictionary = damaged.echoes[key]
		match kind:
			"format": entry.format = 99
			"alphabet": entry.samples = "@" + String(entry.samples).substr(1)
			"mismatch": damaged.class_records[key] = 60.0
			"truncated": entry.samples = String(entry.samples).left(10)
			"sectors": entry.splits = [3, 1, 2]
			"version": entry.key = "old/" + key
			"length": entry.length = 99.0
		var cleaned := service._sanitize_profile(damaged)
		_check((cleaned.echoes as Dictionary).is_empty() and Echo.best(cleaned, key) > 0.0, "safe recovery " + kind)
		_check(not _run(config, cleaned, length, 120, 30).display_reference, "solo fallback " + kind)
	session.configure(REQUEST)
	var slower := _run(config, service.profile, length, TICKS + 10, 120)
	run.elapsed = (TICKS + 10) / 120.0
	run.echo = slower.finish()
	var losing := session.complete_race(run)
	_check(not losing.new_record and not losing.has("ghost_saved") and service.profile.echoes[key].ticks == TICKS, "slower run cannot replace best")
	session.configure(REQUEST)
	run.elapsed = (TICKS - 120) / 120.0
	run.echo = _run(config, service.profile, length, TICKS - 120, 120).finish()
	service.blocked = true
	var failed := session.complete_race(run)
	_check(failed.save_failed and not failed.has("ghost_saved") and service.profile.echoes[key].ticks == TICKS, "no phantom commit")
	service.blocked = false
	var retried := session.retry_result_persistence()
	_check(retried.get("ghost_saved", false) and service.profile.echoes[key].ticks == TICKS - 120, "retry saves matching time and trace")
	for layout in range(1,4):
		var request := REQUEST.duplicate()
		request.variant=layout
		var other := session.configure(request)
		var track_spec := preload("res://scripts/data/track_variants.gd").spec("dunes",layout)
		var road := TrackFactory._build_curve(track_spec).get_baked_length()
		var layout_key := String(other.record_key)
		_check(layout_key!=key and other.variant==layout and not _run(other,service.profile,road,TICKS,120).display_reference,"no foreign ghost")
		run.elapsed = (TICKS+120*layout)/120.0
		run.echo = _run(other,service.profile,road,TICKS+120*layout,120).finish()
		var first := session.complete_race(run)
		_check(first.new_record and first.get("ghost_saved",false) and first.record_key==layout_key,"store alternative")
		service.profile.clear()
		service.load_profile()
		_check(_run(other,service.profile,road,TICKS,60).display_reference and service.profile.echoes[key].ticks==TICKS-120,"two ghosts restored")
		_check(is_equal_approx(float(Dictionary(service.profile.records.dunes).get("time_trial/v%d"%layout,0)),float(run.elapsed)),"layout record board")
	_check(service.profile.records.dunes.time_trial==11.0 and Dictionary(service.profile.echoes).size()==4, "four independent ghost slots")
	for file: String in [service._save_path, service._temp_path, service._backup_path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	track.free()
	service.free()
	session.free()
	if errors.is_empty():
		print("PERSONAL GHOST PASS - 30/60/120 Hz, sectors, collision-free, profile reload, rollback and compatible records")
	for message in errors:
		push_error(message)
	quit(0 if errors.is_empty() else 1)


func _run(config: Dictionary, profile: Dictionary, length: float, ticks: int, hz: int) -> Echo:
	var echo := Echo.new()
	var state := {"distance": 0.0, "lane": 0.34}
	echo.begin(config, profile, length, state)
	while echo.elapsed_ticks < ticks:
		for step in mini(120 / hz, ticks - echo.elapsed_ticks):
			state.distance = length * (echo.elapsed_ticks + 1) / ticks
			state["finished"] = echo.elapsed_ticks + 1 == ticks
			echo.advance(state)
	return echo


func _check(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
