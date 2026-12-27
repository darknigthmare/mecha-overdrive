extends Node3D

## A breakable shutter on the inside of a bend. Every entrant shares its
## state. The clock of the first breach is sufficient to rewind the scenery.
const Variants := preload("res://scripts/data/track_variants.gd")
const PROFILES := {
	"foundry": {"name":"La trémie", "fraction":0.880, "span":62.0, "lane":0.55, "minimum":0.82},
	"dunes":   {"name":"Le silo", "fraction":0.831, "span":61.0, "lane":0.55, "minimum":0.84},
	"glacier": {"name":"La faille", "fraction":0.130, "span":52.0, "lane":-0.55, "minimum":0.76},
	"orbital": {"name":"Le sas fret", "fraction":0.104, "span":72.0, "lane":0.55, "minimum":0.74},
	"canopy":  {"name":"La serre", "fraction":0.150, "span":65.0, "lane":0.55, "minimum":0.80},
	"tempest": {"name":"Le paratonnerre", "fraction":0.190, "span":52.0, "lane":-0.55, "minimum":0.82},
	"abyss":   {"name":"L’écluse", "fraction":0.210, "span":46.0, "lane":-0.55, "minimum":0.78},
	"caldera": {"name":"La cheminée", "fraction":0.390, "span":60.0, "lane":-0.55, "minimum":0.86},
}
const WIDTH := 0.25
const APPROACH := 68.0
const CLOSED := Color("ff8538")
const OPEN := Color("34ffb7")
const PANELS := 8
const BURST := 0.68

var profile: Dictionary
var gate: float
var exit_at: float
var travel: float
var opened_at := -1.0
var _length: float
var _lane: float
var _entered := {}
var _deflected := {}
var _reduced := false
var _sign := Label3D.new()
var _shutter := MultiMeshInstance3D.new()
var _lights := MultiMeshInstance3D.new()
var _panel_width: float
var _panel_offset: float
var _open_lights := MaterialLibrary.emissive(OPEN)
var _green := false


static func briefing(track_id: String, variant := 0) -> Dictionary:
	if not PROFILES.has(track_id):
		return {}
	var data: Dictionary = (PROFILES[track_id] as Dictionary).duplicate()
	if variant > 0 and variant < Variants.TITLES.size():
		var route: Dictionary = Variants.ROUTES[track_id][variant-1]
		data.metres = absf(route.gate)
		data.fraction = float(data.metres) / float(route.metres)
		data.span = Variants.CUT_SPAN
		data.lane = signf(route.gate) * 0.55
	data["width"] = WIDTH
	var side := "gauche" if float(data.lane) < 0 else "droite"
	data["hint"] = "À %s, boost ou %d %% de vitesse pour briser la grille. Suis les balises vertes. Le passage reste ouvert à tous." % [side, roundi(float(data.minimum) * 100)]
	return data


static func enabled(config: Dictionary) -> bool:
	return PROFILES.has(config.get("track_id", "")) and config.get("mode") != "time_trial" and not config.has("k17_id") and (not config.has("tape_sun") or config.get("route_version") == 3)


func install(track: Node3D, breach := -1.0) -> void:
	name = "Shortcut"
	track.add_child(self)
	var spec: Dictionary = track.get_meta("spec")
	profile = briefing(spec.id, int(spec.get("variant",0)))
	_reduced = spec.get("reduced_motion", false)
	_length = TrackFactory.track_length(track)
	_lane = profile.lane
	gate = float(profile.get("metres", _length * float(profile.fraction)))
	exit_at = gate + float(profile.span)
	opened_at = breach
	_build(track)
	present(0.0)


func prepare(context: Dictionary, state: Dictionary, time: float) -> void:
	var distance := float(state.distance)
	var offset := fposmod(distance, _length)
	if offset < gate - APPROACH or offset >= exit_at:
		return
	var id := String(state.racer_id)
	var lap := floori(distance / _length)
	if offset >= gate:
		# Enter through the mouth, then actually hold the inside line.
		# Returning from the main road halfway through gives no free gain.
		if _entered.get(id) == lap:
			if absf(float(state.lane) - _lane) > WIDTH:
				_entered.erase(id)
				return
			context["speed_multiplier"] = float(context.get("speed_multiplier", 1.0)) * float(profile.span) / travel
			context["junction_target"] = _lane
		return
	if gate - offset < 8.0:
		context["shutter"] = cross_gate
		context["shutter_at"] = lap * _length + gate
		context["shutter_time"] = time
	if state.is_player or context.has("junction_target") or context.has("line_target"):
		return
	# Defensive drivers prefer the unobstructed road until the seal breaks.
	var can_push: bool = float(state.boost_energy) > 0.22 and float(state.heat) < 0.72 and state.drive_output == Vector2.ONE
	var ready := float(state.speed_ratio) >= float(profile.minimum)
	var attack: bool = opened_at >= 0.0 or (state.ai_trait != "defensive" and (ready or can_push))
	context["junction_target"] = _lane if attack else -_lane * 0.55
	context["shutter_boost"] = attack and can_push and not ready and opened_at < 0.0 and gate - offset < 24.0


## Called in the physics step after actual boost and steering have resolved,
## before lap accounting. An unpowered hit slides the pilot out to safety.
func cross_gate(racer: RacerState, context: Dictionary) -> void:
	var id := racer.racer_id
	var aligned := absf(racer.lane - _lane) <= WIDTH
	if opened_at < 0.0 and racer.lane * signf(_lane) >= absf(_lane) - WIDTH:
		if aligned and (racer.boosting or racer.speed >= racer.top_speed * float(profile.minimum)):
			opened_at = context.shutter_time
			context["shattered"] = true
		else:
			if not _deflected.has(id):
				racer.speed *= 0.72
				_deflected[id] = true
				context["deflected"] = true
			racer.distance = float(context.shutter_at) - 0.001
			racer.lane_velocity = -signf(_lane) * 1.65
			return
	_deflected.erase(id)
	_entered.erase(id)
	if aligned:
		_entered[id] = floori(racer.distance / _length)


func notice(state: Dictionary) -> String:
	var distance := float(state.distance)
	var offset := fposmod(distance, _length)
	if offset < gate - APPROACH or offset >= exit_at:
		return ""
	if offset >= gate:
		return "RACCOURCI   ·   −%d M" % roundi(float(profile.span) - travel) if _entered.get(state.racer_id) == floori(distance / _length) else ""
	if _deflected.has(state.racer_id):
		return "GRILLE FERMÉE   ·   REPRENEZ LA PISTE"
	var side := "← GAUCHE" if _lane < 0.0 else "DROITE →"
	if opened_at >= 0.0:
		return "BRÈCHE OUVERTE   ·   " + side
	return "%s   ·   BOOST OU %d %%" % [side, roundi(float(profile.minimum) * 100)]


func _build(track: Node3D) -> void:
	transform = TrackFactory.sample_pose(track, gate, _lane)
	# Measure the real metre-by-metre arc the pilot will follow. The race
	# clock still uses the main road, like the viaduct and its tunnel.
	var previous := transform.origin
	travel = 0.0
	var guides: Array[Transform3D] = []
	for metre in range(-36, int(profile.span) + 1):
		var frame := TrackFactory.sample_pose(track, gate + metre, _lane)
		if metre > 0:
			travel += frame.origin.distance_to(previous)
		previous = frame.origin
		if metre % 4 == 0:
			for side: int in [-1, 1]:
				var mark := TrackFactory.sample_pose(track, gate + metre, _lane + side * WIDTH)
				mark = transform.affine_inverse() * mark
				mark.origin += Vector3.UP * 0.17
				mark.basis = mark.basis.rotated(mark.basis.y, side * 0.34).scaled_local(Vector3(0.36, 0.09, 2.45))
				guides.append(mark)
	_setup(_lights, guides.size(), MaterialLibrary.emissive(CLOSED))
	for i in guides.size():
		_lights.multimesh.set_instance_transform(i, guides[i])
	# Extend from the inner guide to the rail. A pilot slipping outside
	# the two marks cannot drive around the shutter on the shoulder.
	var road_width := float(track.get_meta("width"))
	var scale_m := road_width * TrackSafety.LANE_SCALE
	var span := road_width * 0.5 - (absf(_lane) - WIDTH) * scale_m
	_panel_width = span / PANELS
	_panel_offset = signf(_lane) * (span * 0.5 - WIDTH * scale_m)
	# High-contrast safety chequers keep the closed gate readable in
	# shadow, after dusk and under strongly coloured biome lighting.
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	_setup(_shutter, PANELS * 2, paint)
	for i in PANELS * 2:
		_shutter.multimesh.set_instance_color(i, Color("162130") if (i + int(i >= PANELS)) % 2 == 0 else CLOSED)
	_sign.text = _closed_text()
	_sign.position = Vector3(0, 6.7, 0.45)
	_sign.font_size = 74
	_sign.pixel_size = 0.020
	_sign.outline_size = 18
	_sign.modulate = CLOSED
	add_child(_sign)
	_panels(0.0)


func _closed_text() -> String:
	return "BOOST\nOU %d %%" % roundi(float(profile.minimum) * 100)


func _setup(node: MultiMeshInstance3D, count: int, material: Material) -> void:
	var box := BoxMesh.new()
	box.material = material
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_colors = node == _shutter
	node.multimesh.mesh = box
	node.multimesh.instance_count = count
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _panels(t: float) -> void:
	for i in PANELS * 2:
		_shutter.multimesh.set_instance_transform(i, _fragment(i,t))


func _fragment(i: int, t: float) -> Transform3D:
	var x := float(i % PANELS) - (PANELS - 1) * 0.5
	var point := Vector3(x * _panel_width + _panel_offset, 1.3 if i < PANELS else 3.9, 0.0)
	# Eject each half away from the driving line before the chase camera
	# reaches the shutter. A time-based pose stays identical on rewind.
	var side := 1.0 if point.x >= 0 else -1.0
	point.x += side * 5.0 * smoothstep(0.0,0.07,t)
	var velocity := Vector3(side * (6.0 + absf(x) * 3.0), 9.0 + i % 4 * 3.0, -8.0 - i % 5 * 4.0)
	point += velocity * t + Vector3.DOWN * 22.0 * t * t
	var size := Vector3(_panel_width * 0.91, 2.5, 0.42) * (1.0 - smoothstep(0.32, BURST, t))
	var basis := Basis(Vector3(0.5, x, 1.0).normalized(), t * (6 + i % 5))
	return Transform3D(basis.scaled_local(size), point)


func present(time: float) -> void:
	var open := opened_at >= 0 and time >= opened_at
	var t := time - opened_at
	if open != _green:
		_green = open
		_sign.text = "OUVERT" if open else _closed_text()
		_sign.modulate = OPEN if open else CLOSED
		_lights.material_override = _open_lights if open else null
		if not open:
			_panels(0.0)
	_shutter.visible = not open or (not _reduced and t < BURST)
	if open and _shutter.visible:
		_panels(t)
