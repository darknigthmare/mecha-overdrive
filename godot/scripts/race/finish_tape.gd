extends RefCounted

## Sample the fixed race clock at 12 Hz. Keep the final ten seconds for
## instant review and pack up to GameSession's 30-minute cap (up to 13.36 MiB).
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const INTERVAL := 1.0 / 12.0
const LIMIT := 121
const MAX_SECONDS := 1800
const MAX_SAMPLES := MAX_SECONDS * 12 + 2
const CONTINUOUS := [&"distance", &"lane", &"speed", &"speed_ratio", &"steer", &"brake", &"armor_ratio", &"heat", &"throttle", &"shield_time", &"emp_time"]
const FLAGS := [&"drifting", &"drive_repaired", &"boosting", &"drafting"]
const STRIDE := 16 # Continuous channels, two Vector2s, presence and flags.
const WORLD_STRIDE := STRIDE + 4 # XZ, yaw, and packed gate/charge indices.
var times := PackedFloat64Array()
var frames: Array[Dictionary] = []
var clock := PackedFloat64Array()
var samples := PackedFloat32Array()
# Optional sparse cosmetic tracks, independent from motion and race physics.
var coats: Dictionary[String, PackedByteArray] = {}
var grid: Array[Dictionary] = []
var config := {}
var moments: Array[Dictionary] = []
var _rank := 0
var _lap := 1


static func stride_for(request: Dictionary) -> int:
	return WORLD_STRIDE if request.get("track_id","") in Atlas.ROUTES else STRIDE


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
		pose.support = entry.get("support", Vector4.ZERO)
		for key: String in ["racer_id", "vehicle_width", "vehicle_length"]:
			pose[key] = entry[key]
		for key: StringName in CONTINUOUS:
			pose[key] = entry[key]
		for key: StringName in FLAGS:
			pose[key] = entry[key]
		if entry.has("xz"):
			pose.deck = entry.get("deck",-1)
			pose.lift = entry.get("lift",0.0)
			pose.vertical = entry.get("vertical",0.0)
			if entry.has("choices"):
				pose.choices = entry.choices
			if entry.has("rush_mask"):
				pose.rush_mask = entry.rush_mask
				pose.rush_target = entry.rush_target
			for key: String in ["xz","heading","gate","pad"]:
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
		if player.get("deck",-1)>=0 and before.get("deck",-1)<0:
			_mark(time, "VOIE HAUTE")
		elif player.get("lift",0.0) > 0.05 and before.get("lift",0.0)<=0.05:
			_mark(time, "TREMPLIN")
		elif player.has("gate") and player.gate > before.gate:
			_mark(time, "BALISE %02d" % (player.gate-1))
		elif rank > 0 and rank < _rank:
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
	var stride := stride_for(config)
	samples.resize(offset + stride * grid.size())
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
			# Bits 0–4 are presence and switches. A jump takes 0–30 more
			# levels, keeping the old stride and the archive limit of 1,000.
			if stride == STRIDE:
				flags |= clampi(roundi(float(pose.support.w)*40.0), 0, 30) << 5
			samples[offset + 15] = flags
			if stride == WORLD_STRIDE:
				# Damage is disabled in this class. Use the dormant wear
				# channels so the file size and circuit layout stay unchanged.
				samples[offset + 11] = pose.lift
				samples[offset + 12] = pose.vertical
				samples[offset + 13] = int(pose.deck)+1
				samples[offset + 14] = int(pose.get("choices",0))
				samples[offset + 16] = pose.xz.x
				samples[offset + 17] = pose.xz.y
				samples[offset + 18] = pose.heading
				var marker := int(pose.pad)
				if pose.has("rush_mask"):
					marker = int(pose.rush_mask) | (int(pose.rush_target)<<4)
				samples[offset + 19] = int(pose.gate) + (marker<<5)
		offset += stride


func _unpack(index: int) -> Dictionary:
	var frame := {}
	var stride := stride_for(config)
	var offset := index * stride * grid.size()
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
			pose.support = Vector4(0,0,0,clampi(flags >> 5,0,30) * 0.025 if stride == STRIDE else 0.0)
			if stride == WORLD_STRIDE:
				pose.lift = samples[offset+11]
				pose.vertical = samples[offset+12]
				pose.deck = int(samples[offset+13])-1
				pose.drive_heat = Vector2.ZERO
				pose.drive_wear = Vector2.ZERO
				pose.xz = Vector2(samples[offset+16],samples[offset+17])
				pose.heading = samples[offset+18]
				pose.gate = int(samples[offset+19]) & 31
				pose.pad = int(samples[offset+19]) >> 5
				if Atlas.delta(config.track_id) and not config.has("special"):
					pose.choices = int(samples[offset+14])
				if Atlas.rush(config.track_id):
					pose.rush_mask = int(pose.pad) & 15
					pose.rush_target = int(pose.pad) >> 4
					pose.pad = 0
			pose.eliminated = false
			frame[entrant.racer_id] = pose
		offset += stride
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
		if (Vector2(a.xz).distance_to(b.xz) > 24.0 if a.has("xz") else float(b.distance) < float(a.distance) - 5.0):
			result[id] = a
			continue
		var pose := a.duplicate()
		for key: StringName in CONTINUOUS:
			pose[key] = lerpf(float(a[key]), float(b[key]), weight)
		if a.has("xz"):
			pose.xz = Vector2(a.xz).lerp(b.xz,weight)
			pose.heading = lerp_angle(a.heading,b.heading,weight)
			pose.lift = lerpf(a.lift,b.lift,weight)
			pose.vertical = lerpf(a.vertical,b.vertical,weight)
		pose.drive_wear = Vector2(a.drive_wear).lerp(b.drive_wear, weight)
		pose.drive_heat = Vector2(a.drive_heat).lerp(b.drive_heat, weight)
		pose.support = Vector4(a.support).lerp(b.support, weight)
		result[id] = pose
	return result
