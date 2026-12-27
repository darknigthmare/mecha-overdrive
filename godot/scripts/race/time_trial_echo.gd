extends RefCounted

## Distance fixes the road tangent and bank. A sample adds lane, steering
## and boost to reconstruct the pose on the same version of the circuit.
const PHYSICS := "cz2"
const FoundryJunction := preload("res://scripts/world/foundry_junction.gd")
const FORMAT := 1
const HZ := 120
const STRIDE := 12
const BYTES := 6
const MAX_SECONDS := 1800
const MAX_ECHOES := 16
const MAX_CHARS := 1048576

var elapsed_ticks := 0
var length := 1.0
var laps := 1
var key := ""
var splits: Array[int] = []
var recording := PackedByteArray()
var reference := PackedByteArray()
var targets: Array = []
var target_ticks := 0
var display_reference := false
var visual: RacerVisual
var _hologram: ShaderMaterial


static func bracket(config: Dictionary, profile: Dictionary) -> String:
	# There is no auto-steering. Presentation aids (contrast, text and camera)
	# do not change physics. Reduced motion is the selectable driving aid.
	var settings: Dictionary = profile.get("settings", {})
	var rules := String(config.get("ruleset_id", "division_locked"))
	if not config.has("k17_id") and GameDatabase.get_track(String(config.get("track_id",""))).has("legacy_width"):
		rules += "+wide2"
	if int(config.get("variant",0))>0:
		rules += "+v%d" % int(config.variant)
	if FoundryJunction.enabled(config):
		rules += "+junction1"
	if config.get("mode") in ["quick", "elimination", "grand_prix"] and not config.has("k17_id"):
		rules += "+front1"
	if config.get("mode")=="quick" and config.get("drive_damage",false) and not config.has("k17_id"):
		rules += "+evolution2"
	if config.get("drive_damage", false) and config.get("mode") in ["quick", "elimination"]:
		rules += "+drive1"
	return "%s/%s/%s/%s/%s/%d/%s/%s" % [
		PHYSICS, config.get("track_id", ""), config.get("mode", "quick"),
		config.get("performance_class_id", "tuned"), config.get("category_chassis_id", "biped"),
		int(config.get("laps", 3)), "steady" if settings.get("reduced_motion", false) else "standard",
		rules,
	]


static func best(profile: Dictionary, id: String) -> float:
	var records: Dictionary = profile.get("class_records", {})
	return float(records.get(id, 0.0))


static func _valid(entry: Variant, id: String, expected_length: float = 0.0) -> bool:
	if not entry is Dictionary or not id.begins_with(PHYSICS + "/"):
		return false
	var data: Dictionary = entry
	if data.get("format") != FORMAT or data.get("key") != id or not data.get("samples") is String:
		return false
	if typeof(data.get("ticks")) not in [TYPE_INT, TYPE_FLOAT] or typeof(data.get("length")) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	var ticks := int(data.ticks)
	var road := float(data.length)
	if ticks < 1 or ticks > MAX_SECONDS * HZ or not is_finite(road) or road < 300.0 or road > 3000.0:
		return false
	if expected_length > 0.0 and absf(road - expected_length) > 0.05:
		return false
	var parts := id.split("/")
	if parts.size() != 8 or parts[2] != "time_trial" or not GameDatabase.has_track(parts[1]) or not GameDatabase.has_chassis(parts[4]):
		return false
	var rounds := int(parts[5])
	if rounds < 1 or rounds > 9 or not data.get("splits") is Array or Array(data.splits).size() != rounds * 3:
		return false
	var previous := 0
	for tick: Variant in data.splits:
		if typeof(tick) not in [TYPE_INT, TYPE_FLOAT] or int(tick) <= previous or int(tick) > ticks:
			return false
		previous = int(tick)
	var text := String(data.samples)
	var count := 1 + ceili(float(ticks) / STRIDE)
	if previous != ticks or text.length() != count * 8:
		return false
	# Every sample is six bytes. Its base64 encoding never needs padding.
	if RegEx.create_from_string("[^A-Za-z0-9+/]").search(text) != null:
		return false
	var bytes := Marshalls.base64_to_raw(text)
	if bytes.size() != BYTES * count:
		return false
	if bytes.decode_u32(0) != 0 or absi(bytes.decode_u32(bytes.size() - BYTES) - roundi(road * rounds * 100.0)) > 2:
		return false
	for offset in range(0, bytes.size(), BYTES):
		if bytes.decode_u32(offset) > road * rounds * 100.0 + 2.0:
			return false
	return true


static func clean_echoes(value: Variant, records: Dictionary) -> Dictionary:
	var clean := {}
	if not value is Dictionary:
		return clean
	var raw: Dictionary = value
	var size := 0
	for id: Variant in raw:
		if not id is String or not _valid(raw[id], id):
			continue
		var data: Dictionary = raw[id]
		if absf(float(data.ticks) / HZ - float(records.get(id, 0.0))) > 0.0001:
			continue
		var cost := String(data.samples).length()
		if clean.size() >= MAX_ECHOES or size + cost > MAX_CHARS:
			break
		clean[id] = data
		size += cost
	return clean


func begin(config: Dictionary, profile: Dictionary, track_length: float, state: Dictionary) -> void:
	key = bracket(config, profile)
	length = track_length
	laps = int(config.get("laps", 3))
	_sample(state)
	var archive: Dictionary = profile.get("echoes", {})
	var data: Variant = archive.get(key)
	if not _valid(data, key, length):
		return
	var echo: Dictionary = data
	target_ticks = int(echo.ticks)
	targets = echo.splits
	display_reference = bool(config.get("show_ghost", true))
	if display_reference:
		reference = Marshalls.base64_to_raw(echo.samples)


func _sample(state: Dictionary) -> void:
	var at := recording.size()
	recording.resize(at + BYTES)
	recording.encode_u32(at, roundi(maxf(0.0, float(state.distance)) * 100.0))
	recording.encode_s8(at + 4, roundi(clampf(float(state.lane), -1.12, 1.12) * 110.0))
	var steer := clampi(roundi(float(state.get("steer", 0.0)) * 63.0), -63, 63)
	recording[at + 5] = 63 + steer + (128 if state.get("boosting", false) else 0)


func advance(state: Dictionary) -> void:
	elapsed_ticks += 1
	var passed := float(state.distance)
	while splits.size() < laps * 3 and passed + 0.00001 >= length * (splits.size() + 1) / 3.0:
		splits.append(elapsed_ticks)
	if elapsed_ticks % STRIDE == 0 or state.get("finished", false):
		_sample(state)


func finish() -> Dictionary:
	if splits.size() != laps * 3 or elapsed_ticks > MAX_SECONDS * HZ:
		return {}
	return {"key": key, "format": FORMAT, "ticks": elapsed_ticks, "length": length,
		"splits": splits.duplicate(), "samples": Marshalls.raw_to_base64(recording)}


static func summary(data: Dictionary) -> String:
	var marks: Array = data.splits
	var last := marks.size() - 3
	var sectors := PackedStringArray()
	for i in range(last, marks.size()):
		var previous := 0 if i == 0 else int(marks[i - 1])
		sectors.append("S%d  %.3f" % [i - last + 1, (int(marks[i]) - previous) / float(HZ)])
	return "    ".join(sectors)


func delta_at(index: int) -> float:
	return (splits[index] - int(targets[index])) / float(HZ)


func sector_label() -> String:
	if splits.is_empty():
		return "S1  ·  DÉPART"
	var index := splits.size() - 1
	var name := "S%d" % (index % 3 + 1)
	if display_reference:
		return "%s  %+.3f" % [name, delta_at(index)]
	var before := 0 if index == 0 else splits[index - 1]
	return "%s  %.3f" % [name, (splits[index] - before) / float(HZ)]


func pose_at(tick: int) -> Vector4:
	if reference.is_empty():
		return Vector4.ZERO
	var t := clampi(tick, 0, target_ticks)
	var i := mini(floori(float(t) / STRIDE), reference.size() / BYTES - 2)
	var alpha := float(t - i * STRIDE) / mini(STRIDE, target_ticks - i * STRIDE)
	var a := i * BYTES
	var b := a + BYTES
	var distance := lerpf(reference.decode_u32(a), reference.decode_u32(b), alpha) * 0.01
	var lane := lerpf(reference.decode_s8(a + 4), reference.decode_s8(b + 4), alpha) / 110.0
	var steer := lerpf(reference[a + 5] & 127, reference[b + 5] & 127, alpha)
	return Vector4(distance, lane, (steer - 63.0) / 63.0, float(reference[a + 5] >> 7))


func attach(parent: Node3D, state: Dictionary, reduced: bool) -> void:
	if not display_reference:
		return
	var chassis := GameDatabase.get_chassis(String(state.chassis_id))
	var customization := {"locomotion_id": state.get("locomotion_id", "")}
	visual = MechaFactory.build(chassis, Color("71ffeb"), false, customization)
	visual.name = "PersonalGhost"
	# Exhaust vertices require their original shader and have no hologram pose.
	if visual.exhaust != null:
		visual.exhaust.free()
		visual.exhaust = null
	visual.set_accessibility(reduced)
	_hologram = ShaderMaterial.new()
	_hologram.shader = preload("res://scripts/visual/ghost.gdshader")
	for part in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		mesh.material_override = _hologram
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.visible = false
	parent.add_child(visual)


func draw_ghost(track: Node3D, player_pose: Vector3) -> void:
	if visual == null:
		return
	if elapsed_ticks >= target_ticks:
		visual.visible = false
		return
	var current := pose_at(elapsed_ticks)
	visual.transform = TrackFactory.sample_pose(track, current.x, current.y)
	var gap := visual.position.distance_to(player_pose)
	visual.visible = gap > 2.5 and gap < 170.0
	if not visual.visible:
		return
	_hologram.set_shader_parameter("strength", smoothstep(2.5, 6.0, gap) * (1.0 - smoothstep(145.0, 170.0, gap)))
	var next := pose_at(elapsed_ticks + STRIDE)
	visual.set_motion(clampf((next.x - current.x) / 5.6, 0.0, 1.23), current.z, current.w > 0.5, 0.0)
