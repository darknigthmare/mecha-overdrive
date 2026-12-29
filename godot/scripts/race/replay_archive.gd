extends RefCounted

## Last completed race only. The profile, rewards and session are independent.
## Read JSON + fixed-width numeric channels, never objects or resource paths.
const Tape := preload("res://scripts/race/finish_tape.gd")
const Residue := preload("res://scripts/mecha/armor_residue.gd")
const Rush := preload("res://scripts/race/frontier_rush.gd")
const PATH := "user://nexus-tv.mor"
const MAGIC := 0x31524F4D # MOR1
const HEADER_MAX := 98304
const COAT_MAX := int(Tape.MAX_SECONDS / Residue.INTERVAL) + 2
const FILE_MAX := HEADER_MAX + Tape.MAX_SAMPLES * (8 + 8 * Tape.WORLD_STRIDE * 4) + 8 * COAT_MAX * Residue.KEY_BYTES + 40
const CONFIG_KEYS := ["track_id", "mode", "laps", "grid_policy", "category_chassis_id", "performance_class_id", "drive_damage", "tape_sun", "racer_count", "roster", "k17_id", "route_version", "cut_at", "variant", "track_changes", "pit_log", "tide_version", "special"]


static func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	return digest.finish()


static func write(tape: Tape, path := PATH) -> bool:
	# A solo film can reuse a previous grid's config. Never carry the
	# opening from a different event onto its fixed time-trial route.
	var config: Dictionary = tape.config
	if config.get("mode") == "time_trial" and config.has("cut_at"):
		config = config.duplicate()
		config.erase("cut_at")
	var meta := {
		"config": config, "grid": tape.grid, "moments": tape.moments,
		"count": tape.clock.size(),
	}
	if not _valid(meta) or tape.samples.size() != tape.clock.size() * tape.grid.size() * Tape.stride_for(config):
		return false
	# Append in grid order, never in the order the visuals happened to load.
	var tracks := PackedByteArray()
	if not tape.coats.is_empty():
		var counts: Array[int] = []
		var matched := 0
		for row in tape.grid:
			if not tape.coats.has(row.racer_id):
				counts.append(0)
				continue
			matched += 1
			var data := tape.coats[row.racer_id]
			if data.size() > COAT_MAX * Residue.KEY_BYTES or not Residue.valid_track(data, tape.clock[-1]):
				return false
			counts.append(data.size() / Residue.KEY_BYTES)
			tracks.append_array(data)
		if matched != tape.coats.size():
			return false
		if not tracks.is_empty():
			meta.coats = {"version": 1, "counts": counts}
	var body := JSON.stringify(meta).to_utf8_buffer()
	var size := body.size()
	if size > HEADER_MAX:
		return false
	body.append_array(tape.clock.to_byte_array())
	body.append_array(tape.samples.to_byte_array())
	body.append_array(tracks)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	var ok := file.store_32(MAGIC) and file.store_32(size) and file.store_buffer(_digest(body)) and file.store_buffer(body)
	file.flush()
	ok = ok and file.get_error() == OK
	file.close()
	if ok and DirAccess.rename_absolute(temp, path) == OK:
		return true
	DirAccess.remove_absolute(temp)
	return false


static func read(path := PATH) -> Tape:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() < 40 or file.get_length() > FILE_MAX or file.get_32() != MAGIC:
		return null
	var size := file.get_32()
	var checksum := file.get_buffer(32)
	var body := file.get_buffer(file.get_length() - 40)
	if size < 2 or size > HEADER_MAX or size >= body.size() or checksum != _digest(body):
		return null
	var json := JSON.new()
	if json.parse(body.slice(0, size).get_string_from_utf8()) != OK or not json.data is Dictionary:
		return null
	var meta: Dictionary = json.data
	if not _valid(meta):
		return null
	var count := int(meta.count)
	var stride := Tape.stride_for(meta.config)
	var offset := size + count * (8 + Array(meta.grid).size() * stride * 4)
	if offset > body.size():
		return null
	var tape := Tape.new()
	tape.clock = body.slice(size, size + count * 8).to_float64_array()
	tape.samples = body.slice(size + count * 8, offset).to_float32_array()
	tape.config = meta.config
	if tape.config.has("variant"): tape.config.variant = int(tape.config.variant)
	tape.grid.assign(meta.grid)
	tape.moments.assign(meta.moments)
	if tape.clock[0] != 0.0 or tape.clock[-1] < 0.5 or tape.clock[-1] > Tape.MAX_SECONDS + 1:
		return null
	for i in range(1, count):
		if not is_finite(tape.clock[i]) or tape.clock[i] <= tape.clock[i - 1]:
			return null
	if not _read_coats(tape, meta, body, offset):
		return null
	var player := tape.grid.find_custom(func(row: Dictionary) -> bool: return row.racer_id == "player")
	var rush := Tape.Atlas.rush(tape.config.track_id)
	var forks := Tape.Atlas.delta(tape.config.track_id) and not tape.config.has("special")
	var gates := 0
	if stride==Tape.WORLD_STRIDE:
		gates = String(tape.config.special).length() if tape.config.has("special") else Array(Tape.Atlas.ROUTES[tape.config.track_id][4]).size()
	for i in tape.samples.size():
		var value := tape.samples[i]
		if not is_finite(value) or absf(value) > (1000000.0 if i % stride == 0 else 3071.0 if rush and i%stride==19 else 1000.0):
			return null
		if stride == Tape.WORLD_STRIDE:
			match i % stride:
				11:
					if value < 0 or value > 6.3: return null
				12:
					if absf(value)>18.0: return null
				13:
					if value!=floorf(value) or value<0 or value>4 or (value>0 and tape.samples[i-2]!=0.0): return null
				14:
					if value!=0.0 and (not forks or value<0 or value>15 or value!=floorf(value)): return null
				16,17:
					if absf(value) > Tape.Atlas.LIMIT + 10: return null
				18:
					if absf(value) > PI + 0.01: return null
				19:
					var gate := int(value) & 31
					var pad := int(value) >> 5
					if value!=floorf(value) or gate < 1 or gate > gates:
						return null
					if forks:
						var choices := int(tape.samples[i-5])
						var valid := (1 << floori(gate/3.0))-1
						if gate in Tape.Atlas.FORKS[tape.config.track_id]:
							valid |= 8
						if choices & ~valid:
							return null
					if rush:
						if not Rush.valid(pad & 15,pad>>4,gate): return null
					elif pad < 0 or pad > gate:
						return null
	for i in count:
		if (int(tape.samples[(i * tape.grid.size() + player) * stride + 15]) & 1) == 0:
			return null
	tape.restore_finish()
	return tape


static func _read_coats(tape: Tape, meta: Dictionary, body: PackedByteArray, offset: int) -> bool:
	if not meta.has("coats"):
		return offset == body.size()
	if not meta.coats is Dictionary:
		return false
	var coats: Dictionary = meta.coats
	if not _number(coats.get("version"), 1, 1) or not coats.get("counts") is Array:
		return false
	var counts: Array = coats.counts
	if counts.size() != tape.grid.size():
		return false
	for i in counts.size():
		if not _number(counts[i], 0, COAT_MAX) or counts[i] != int(counts[i]):
			return false
		var end := offset + int(counts[i]) * Residue.KEY_BYTES
		if end > body.size():
			return false
		if end != offset:
			var data := body.slice(offset, end)
			if not Residue.valid_track(data, tape.clock[-1]):
				return false
			tape.coats[tape.grid[i].racer_id] = data
		offset = end
	return offset == body.size()


static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and value >= low and value <= high


static func _valid(meta: Dictionary) -> bool:
	if not _number(meta.get("count"), 2, Tape.MAX_SAMPLES) or int(meta.count) != meta.count or not meta.get("config") is Dictionary:
		return false
	var config: Dictionary = meta.config
	for key: String in config:
		if not key in CONFIG_KEYS:
			return false
	for key: String in ["track_id", "mode", "category_chassis_id", "performance_class_id", "grid_policy", "tape_sun"]:
		if not config.get(key) is String:
			return false
	if not GameDatabase.has_track(config.track_id) or not GameDatabase.has_chassis(config.category_chassis_id):
		return false
	if config.has("special"):
		if not preload("res://scripts/world/frontier_roadbook.gd").valid_request(config):
			return false
		if config.mode=="quick" and config.get("racer_count")!=8:
			return false
		if String(config.track_id).begins_with("na_") and not config.has("tide_version"):
			return false
	if config.has("tide_version"):
		if not String(config.track_id).begins_with("na_") or not _number(config.tide_version,1,1):
			return false
	if Tape.stride_for(config) == Tape.WORLD_STRIDE:
		# Atlas movies store world coordinates, not circuit lanes.
		if config.get("variant",0)!=0 or config.get("route_version",2)==3:
			return false
		if config.has("track_changes") or config.has("pit_log") or config.has("cut_at"):
			return false
		if config.mode=="grand_prix" and (config.grid_policy!="division" or config.get("racer_count")!=8):
			return false
		if (not config.has("special") and not config.mode in ["quick","grand_prix"]) or config.get("laps") != 1 or config.get("drive_damage",true) or config.has("k17_id"):
			return false
	if not config.mode in ["quick", "time_trial", "grand_prix", "elimination"] or not config.grid_policy in ["mixed", "division"]:
		return false
	if config.has("track_changes") and not preload("res://scripts/world/race_changes.gd").valid(config.track_changes): return false
	if config.has("pit_log") and not preload("res://scripts/race/pit_lane.gd").valid(config.pit_log): return false
	if config.has("variant"):
		if not _number(config.variant, 0, 3) or int(config.variant) != config.variant:
			return false
		if config.variant != 0 and config.has("k17_id"):
			return false
	if config.has("route_version") and not (_number(config.route_version, 1, 1) or _number(config.route_version, 2, 2) or _number(config.route_version, 3, 3)):
		return false
	if config.has("cut_at") and (config.get("route_version") != 3 or config.mode == "time_trial" or config.has("k17_id") or not _number(config.cut_at, 0, Tape.MAX_SECONDS)):
		return false
	if not config.tape_sun in ["day", "sunset", "night", "cycle"] or not config.get("drive_damage") is bool:
		return false
	if not config.get("k17_id", "") is String or not _number(config.get("laps"), 1, 100):
		return false
	if not meta.get("grid") is Array or not config.get("roster") is Array or not _number(config.get("racer_count"), 1, 8):
		return false
	var roster: Array = config.roster
	var grid: Array = meta.grid
	if config.racer_count != roster.size() or config.racer_count != grid.size() or (config.mode == "time_trial" and config.racer_count != 1):
		return false
	if not meta.get("moments") is Array or Array(meta.moments).is_empty() or Array(meta.moments).size() > 720:
		return false
	for value: Variant in meta.moments:
		if not value is Dictionary:
			return false
		var mark: Dictionary = value
		if not _number(mark.get("time"), 0, Tape.MAX_SECONDS + 1) or not mark.get("title") is String or String(mark.title).length() > 32:
			return false
	var seen := {}
	for index in grid.size():
		if not grid[index] is Dictionary or not roster[index] is Dictionary:
			return false
		var row: Dictionary = grid[index]
		var entrant: Dictionary = roster[index]
		if not _number(row.get("vehicle_width"), 0.1, 100) or not _number(row.get("vehicle_length"), 0.1, 100):
			return false
		for key: String in ["racer_id", "name", "pilot_id", "paint", "chassis_id", "locomotion_id"]:
			if not entrant.get(key) is String or String(entrant[key]).length() > 128:
				return false
		var id: String = entrant.racer_id
		if id.is_empty() or id != id.validate_node_name() or id != row.get("racer_id") or seen.has(id) or entrant.get("is_player") != (id == "player"):
			return false
		seen[id] = true
		if Tape.stride_for(config)==Tape.WORLD_STRIDE and config.grid_policy=="division" and entrant.chassis_id!=config.category_chassis_id:
			return false
		if not GameDatabase.has_chassis(entrant.chassis_id) or not entrant.get("loadout") is Dictionary or not entrant.get("identity") is Dictionary:
			return false
		for value: Variant in Dictionary(entrant.loadout).values():
			if not value is String:
				return false
		for key: String in entrant.identity:
			if not _number(entrant.identity[key], 0, 255):
				return false
			entrant.identity[key] = int(entrant.identity[key])
	return seen.has("player")
