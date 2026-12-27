extends RefCounted

## Rolling ten seconds, sampled at 12 Hz from the fixed clock. Keep no racer,
## inventory or session references. The only consumer is the presentation.
const INTERVAL := 1.0 / 12.0
const LIMIT := 121
const CONTINUOUS := [&"distance", &"lane", &"speed", &"speed_ratio", &"steer", &"brake", &"armor_ratio", &"heat", &"throttle", &"shield_time", &"emp_time"]
const FLAGS := [&"racer_id", &"vehicle_width", &"vehicle_length", &"drifting", &"drive_repaired", &"boosting", &"eliminated", &"drafting"]
var times := PackedFloat64Array()
var frames: Array[Dictionary] = []


func record(time: float, entries: Array[Dictionary], final := false) -> void:
	if not times.is_empty():
		var elapsed := time - times[-1]
		if elapsed <= 0.0 or (not final and elapsed + 0.00001 < INTERVAL):
			return
	var frame := {}
	for entry in entries:
		var pose := {"drive_wear": entry.drive_wear, "drive_heat": entry.drive_heat}
		for key: StringName in CONTINUOUS:
			pose[key] = entry[key]
		for key: StringName in FLAGS:
			pose[key] = entry[key]
		if not entry.is_player and entry.eliminated:
			continue
		pose.eliminated = false
		frame[entry.racer_id] = pose
	if not frame.has("player"):
		return
	if frames.size() == LIMIT:
		frames.pop_front()
		times.remove_at(0)
	times.append(time)
	frames.append(frame)


func duration() -> float:
	return 0.0 if times.size() < 2 else times[-1] - times[0]


func at(time: float) -> Dictionary:
	if frames.is_empty():
		return {}
	var upper := times.bsearch(time)
	if upper == 0:
		return frames[0]
	if upper >= frames.size() or is_equal_approx(times[upper], time):
		return frames[mini(upper, frames.size() - 1)]
	var weight := inverse_lerp(times[upper - 1], times[upper], time)
	var previous: Dictionary = frames[upper - 1]
	var next: Dictionary = frames[upper]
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
