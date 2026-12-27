extends RefCounted

## Sample the fixed race clock at 12 Hz. Keep the final ten seconds for
## instant review and pack up to GameSession's 30-minute cap (10.72 MiB).
const INTERVAL := 1.0 / 12.0
const LIMIT := 121
const MAX_SECONDS := 1800
const MAX_SAMPLES := MAX_SECONDS * 12 + 2
const CONTINUOUS := [&"distance", &"lane", &"speed", &"speed_ratio", &"steer", &"brake", &"armor_ratio", &"heat", &"throttle", &"shield_time", &"emp_time"]
const FLAGS := [&"drifting", &"drive_repaired", &"boosting", &"drafting"]
const STRIDE := 16 # Continuous channels, two Vector2s, presence and flags.
var times := PackedFloat64Array()
var frames: Array[Dictionary] = []
var clock := PackedFloat64Array()
var samples := PackedFloat32Array()
var grid: Array[Dictionary] = []
var config := {}
var moments: Array[Dictionary] = []
var _rank := 0
var _lap := 1


func record(time: float, entries: Array[Dictionary], final := false) -> void:
	if final and not moments.is_empty() and time == clock[-1]:
		_mark(time, "ARRIVÉE")
		return
	if clock.size() >= MAX_SAMPLES:
		return
	if not times.is_empty():
		var elapsed := time - times[-1]
		if elapsed <= 0.0 or (not final and elapsed + 0.00001 < INTERVAL):
			return
	var frame := {}
	var player: Dictionary
	for entry in entries:
		if clock.is_empty():
			grid.append({"racer_id": entry.racer_id, "vehicle_width": entry.vehicle_width, "vehicle_length": entry.vehicle_length})
		if entry.is_player:
			player = entry
		elif entry.eliminated:
			continue
		var pose := {"drive_wear": entry.drive_wear, "drive_heat": entry.drive_heat}
		for key: String in ["racer_id", "vehicle_width", "vehicle_length"]:
			pose[key] = entry[key]
		for key: StringName in CONTINUOUS:
			pose[key] = entry[key]
		for key: StringName in FLAGS:
			pose[key] = entry[key]
		pose.eliminated = false
		frame[entry.racer_id] = pose
	if not frame.has("player") or player.is_empty():
		if clock.is_empty():
			grid.clear()
		return
	_highlight(time, player, final)
	clock.append(time)
	_pack(frame)
	_remember(time, frame)


func _remember(time: float, frame: Dictionary) -> void:
	if frames.size() == LIMIT:
		frames.pop_front()
		times.remove_at(0)
	times.append(time)
	frames.append(frame)


func _highlight(time: float, player: Dictionary, final: bool) -> void:
	var rank := int(player.get("position", 0))
	var lap := int(player.get("lap", 1))
	if moments.is_empty():
		_mark(time, "DÉPART")
	elif final:
		_mark(time, "ARRIVÉE")
	elif lap > _lap:
		_mark(time, "TOUR %d" % lap)
	elif time - float(moments[-1].time) > 3.0:
		var before: Dictionary = frames[-1].player
		if rank > 0 and rank < _rank:
			_mark(time, "EN TÊTE" if rank == 1 else "DÉPASSEMENT")
		elif player.drive_repaired and not before.drive_repaired:
			_mark(time, "RÉPARATION")
		elif player.boosting and not before.boosting:
			_mark(time, "BOOST")
		elif float(player.armor_ratio) < float(before.armor_ratio) - 0.02:
			_mark(time, "IMPACT")
	_rank = rank
	_lap = lap


func _mark(time: float, title: String) -> void:
	moments.append({"time": time, "title": title})


func _pack(frame: Dictionary) -> void:
	# Snapshot order changes on overtakes. Columns always follow the grid.
	var offset := samples.size()
	samples.resize(offset + STRIDE * grid.size())
	for entrant in grid:
		var pose: Dictionary = frame.get(entrant.racer_id, {})
		if not pose.is_empty():
			for i in CONTINUOUS.size():
				samples[offset + i] = pose[CONTINUOUS[i]]
			samples[offset + 11] = pose.drive_wear.x
			samples[offset + 12] = pose.drive_wear.y
			samples[offset + 13] = pose.drive_heat.x
			samples[offset + 14] = pose.drive_heat.y
			var flags := 1
			for i in FLAGS.size():
				if pose[FLAGS[i]]:
					flags |= 2 << i
			samples[offset + 15] = flags
		offset += STRIDE


func _unpack(index: int) -> Dictionary:
	var frame := {}
	var offset := index * STRIDE * grid.size()
	for entrant in grid:
		var flags := int(samples[offset + 15])
		if flags & 1:
			var pose := entrant.duplicate()
			for i in CONTINUOUS.size():
				pose[CONTINUOUS[i]] = samples[offset + i]
			pose.drive_wear = Vector2(samples[offset + 11], samples[offset + 12])
			pose.drive_heat = Vector2(samples[offset + 13], samples[offset + 14])
			for i in FLAGS.size():
				pose[FLAGS[i]] = (flags & (2 << i)) != 0
			pose.eliminated = false
			frame[entrant.racer_id] = pose
		offset += STRIDE
	return frame


func restore_finish() -> void:
	for index in range(maxi(0, clock.size() - LIMIT), clock.size()):
		_remember(clock[index], _unpack(index))


func duration() -> float:
	return 0.0 if times.size() < 2 else times[-1] - times[0]


func at(time: float) -> Dictionary:
	if frames.is_empty():
		return {}
	var recent := time >= times[0]
	var stamps := times if recent else clock
	var upper := stamps.bsearch(time)
	if upper == 0:
		return frames[0] if recent else _unpack(0)
	if upper >= stamps.size():
		return frames[-1]
	var next: Dictionary = frames[upper] if recent else _unpack(upper)
	if is_equal_approx(stamps[upper], time):
		return next
	var previous: Dictionary = frames[upper - 1] if recent else _unpack(upper - 1)
	var weight := inverse_lerp(stamps[upper - 1], stamps[upper], time)
	var result := {}
	for id: String in previous:
		var a: Dictionary = previous[id]
		var b: Dictionary = next.get(id, a)
		# A checkpoint reset is a cut. Never drive through the intervening wall.
		if float(b.distance) < float(a.distance) - 5.0:
			result[id] = a
			continue
		var pose := a.duplicate()
		for key: StringName in CONTINUOUS:
			pose[key] = lerpf(float(a[key]), float(b[key]), weight)
		pose.drive_wear = Vector2(a.drive_wear).lerp(b.drive_wear, weight)
		pose.drive_heat = Vector2(a.drive_heat).lerp(b.drive_heat, weight)
		result[id] = pose
	return result
