extends SceneTree

const Archive := preload("res://scripts/race/replay_archive.gd")
const Film := preload("res://scripts/race/finish_tape.gd")
const Residue := preload("res://scripts/mecha/armor_residue.gd")
var failures := 0
var prefix := "user://film-residue-%s-%s" % [OS.get_process_id(), Time.get_ticks_usec()]
var archive := prefix + ".mor"


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _run() -> void:
	_interpolation()
	RaceController.Bindings.install({})
	var save := root.get_node("SaveSystem") as SaveSystemService
	var session := root.get_node("GameSession") as GameSessionService
	var original := save.profile
	var paths := {}
	for key: String in ["_save_path", "_temp_path", "_backup_path", "_corrupt_path", "_backup_corrupt_path"]:
		paths[key] = save.get(key)
		save.set(key, prefix + key)
	save.profile = save._default_profile()
	var race := RaceController.new()
	root.add_child(race)
	race.start(session.configure({"mode":"quick", "track_id":"tempest", "category_chassis_id":"tracked", "laps":1, "seed":159}))
	race.set_process(false)
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	var machine := race._player as RacerState
	for tick in 24000:
		var steer := clampf(-machine.lane * 3.2 - race._curvature_at(machine.distance) * 0.35, -1.0, 1.0)
		race._mobile_control_strengths[&"race_accelerate"] = 1.0
		race._mobile_control_strengths[&"race_left"] = maxf(0.0, -steer)
		race._mobile_control_strengths[&"race_right"] = maxf(0.0, steer)
		race._step_simulation(RaceController.FIXED_STEP)
		if race._finished:
			break
	var tape := race._tape
	_check(race._finished and tape.coats.size() == 8, "capture all eight finishes")
	var arrival := race.finish_residue()
	var expected := _frames(race, false)
	_check(not arrival.is_empty() and race.finish_residue() == arrival, "seeking preserves garage deposits")
	race.free()
	var profile := save.profile.duplicate(true)
	var result := session.last_result.duplicate(true)
	_check(Archive.write(tape, archive), "write complete race")
	var loaded := Archive.read(archive)
	_check(loaded != null and loaded.coats == tape.coats, "reopen exact keys by racer")
	if loaded:
		var viewer := RaceController.new()
		root.add_child(viewer)
		viewer.start(loaded.config)
		viewer.open_recording(loaded, func() -> void: pass)
		_check(_frames(viewer, true) == expected, "Nexus TV restores shader values during non-linear jumps")
		_check(viewer.finish_residue().is_empty(), "watching an archive leaves no garage deposits")
		_check(loaded.clock == tape.clock and loaded.samples == tape.samples, "unaltered motion channels")
		viewer.free()
		_format(loaded)
	_check(save.profile == profile and session.last_result == result, "watching preserves profile and classification")
	for key: String in paths:
		var path := String(save.get(key))
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		save.set(key, paths[key])
	if FileAccess.file_exists(archive):
		DirAccess.remove_absolute(archive)
	save.profile = original
	await process_frame
	print("FILM RESIDUE ", "PASS" if failures == 0 else "FAIL", " failures=", failures)
	quit(0 if failures == 0 else 1)


func _frames(race: RaceController, archived: bool) -> PackedVector4Array:
	var frames := PackedVector4Array()
	for seconds: float in [race._elapsed, 0.0, 7.24, 3.7, race._elapsed - 0.09, 7.24]:
		if archived:
			race._replay._jump(seconds)
		for row in race._tape.grid:
			var layers := race._visuals[row.racer_id].impact_rig.residue
			if not archived:
				layers.seek(seconds)
			var coat := layers._coats[0]
			frames.append(coat.get_shader_parameter("film"))
			frames.append(coat.get_shader_parameter("exposure"))
	_check(frames[0].x > 0.1 and frames[16] == Vector4.ZERO, "wet finish, clean grid")
	return frames


func _interpolation() -> void:
	var source := Residue.new()
	source._record(0.0)
	source.film = Vector4(0.8, 0.6, 0.4, 0.2)
	source.exposure = Vector4(1.06, 0.9, 0.7, 0.5)
	source._record(0.5)
	source.film = Vector4.ONE
	var track := source.finish_track(0.75)
	var replay := Residue.new()
	replay.load_track(track)
	replay.seek(0.625)
	_check(replay._last_film.is_equal_approx(Vector4(0.9, 0.8, 0.7, 0.6)), "partial final interval")
	replay.seek(0.25)
	_check(replay._last_film.is_equal_approx(Vector4(0.4, 0.3, 0.2, 0.1)), "interpolate all four deposits")
	_check(replay._last_exposure.is_equal_approx(Vector4(0.53, 0.45, 0.35, 0.0)), "spray, heat and ash without rinse")
	var long_run := Residue.new()
	for i in Archive.COAT_MAX - 1:
		long_run._record(i * Residue.INTERVAL)
	var end := Film.MAX_SECONDS + RaceController.FIXED_STEP
	var full := long_run.finish_track(end)
	_check(full.size() == Archive.COAT_MAX * Residue.KEY_BYTES and Residue.valid_track(full, end), "30 minutes plus final partial tick")


func _format(tape: Film) -> void:
	var intact := FileAccess.get_file_as_bytes(archive)
	var first: String = tape.grid[0].racer_id
	var track := tape.coats[first]
	var damaged := track.duplicate()
	damaged.encode_float(Residue.KEY_BYTES, damaged.decode_float(0))
	tape.coats[first] = damaged
	_check(not Archive.write(tape, archive) and FileAccess.get_file_as_bytes(archive) == intact, "invalid keys cannot replace the last movie")
	tape.coats[first] = track
	tape.coats["missing"] = track
	_check(not Archive.write(tape, archive), "unknown racer")
	tape.coats.erase("missing")
	var size := intact.decode_u32(4)
	var meta: Dictionary = JSON.parse_string(intact.slice(40, 40 + size).get_string_from_utf8())
	var payload := intact.slice(40 + size)
	var start := tape.clock.size() * 8 + tape.samples.size() * 4
	var invalid := payload.duplicate()
	invalid.encode_float(start, NAN)
	_reject(meta, invalid, "non-finite clock")
	invalid = payload.duplicate()
	invalid[start + 4] = 101
	_reject(meta, invalid, "invalid water")
	invalid = payload.duplicate()
	invalid.encode_float(start + track.size() - Residue.KEY_BYTES, tape.clock[-1] + 0.1)
	_reject(meta, invalid, "past the finish")
	_reject(meta, payload.slice(0, -1), "missing last byte")
	_reject(meta, payload + PackedByteArray([0]), "trailing byte")
	var coats: Dictionary = meta.coats
	coats.version = 2
	_reject(meta, payload, "unsupported format")
	coats.version = 1
	var counts: Array = coats.counts
	for bad: Variant in [0.5, -1, Archive.COAT_MAX + 1, "one"]:
		counts[0] = bad
		_reject(meta, payload, "invalid key count")
	counts.clear()
	_reject(meta, payload, "missing grid entries")
	tape.coats.clear()
	tape.coats[first] = track
	_check(Archive.write(tape, archive) and Archive.read(archive).coats == tape.coats, "partial grid")
	tape.coats.clear()
	_check(Archive.write(tape, archive), "legacy film without tracks")
	var old := Archive.read(archive)
	_check(old and old.coats.is_empty() and old.samples == tape.samples, "MOR1 backwards compatibility")


func _reject(meta: Dictionary, payload: PackedByteArray, detail: String) -> void:
	# A fresh checksum exercises the format checks, not just integrity.
	var body := JSON.stringify(meta).to_utf8_buffer()
	var file := FileAccess.open(archive, FileAccess.WRITE)
	file.store_32(Archive.MAGIC)
	file.store_32(body.size())
	body.append_array(payload)
	file.store_buffer(Archive._digest(body))
	file.store_buffer(body)
	file.close()
	_check(Archive.read(archive) == null, detail)
