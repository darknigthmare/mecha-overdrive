extends "res://scripts/visual/garage_fabrication.gd"

## One surface per assembly. Keep the same vertex format as GarageFabrication
## so metal, the light strips and the hand-shaped ridges can be drawn together.
const FINISH := preload("res://scripts/visual/scenery_finish.gdshader")
const STEEL := Color("8494af")
const GUNMETAL := Color("475571")
const WHITE := Color("dfe7ed")
const CERAMIC := Color("aabdcd")
const NIGHT := Color("182336")
const AMBER := Color("ffac41")
const ICE := Color("69edff")

var sides := 10
var far := false
var detail := false
var rng := RandomNumberGenerator.new()


static func coating_for(spec: Dictionary, infrastructure := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FINISH
	var palette: Dictionary = spec.get("palette", {})
	var source := MaterialLibrary.infrastructure(Color.WHITE) if infrastructure else MaterialLibrary.prop_for(spec)
	material.set_shader_parameter("finish", source.albedo_texture)
	if not infrastructure and spec.get("prop_set") == "urban":
		material.set_shader_parameter("city", true)
		material.set_shader_parameter("facade", preload("res://assets/textures/openai/stratos.png"))
	var geology := ["desert", "ice", "volcanic", "jungle"].find(String(spec.get("prop_set", "")))
	if not infrastructure and geology >= 0:
		material.set_shader_parameter("strata", preload("res://assets/textures/openai/strata.png"))
		material.set_shader_parameter("rock", geology)
	material.set_shader_parameter("atmosphere", Color(palette.get("fog", "#32485a")))
	return material


func _metal(color: Color) -> Color:
	return Color(color.srgb_to_linear(), 0.5)


func _light(color: Color) -> Color:
	return Color(color.srgb_to_linear(), 0.0)


func _drum(center: Vector3, r: float, h: float, color: Color, tilt := Vector3.ZERO, top := 1.0) -> void:
	var shape := CylinderMesh.new()
	shape.height = h
	shape.top_radius = r * top
	shape.bottom_radius = r
	shape.radial_segments = sides
	shape.rings = 0
	part(shape, center, color, tilt)


func terrain(biome: String, kind: int, tier: String) -> ArrayMesh:
	far = tier == "background"
	detail = tier == "foreground"
	sides = 8 if far else 22 if detail else 12
	rng.seed = 923 + kind * 4579
	match biome:
		"desert", "ice", "volcanic": _outcrop(biome)
		"orbital": _satellite(kind)
		"industrial": _forge(kind)
		"urban": _arcology(kind)
		"jungle": _canopy()
		"abyss": _reef()
	return _tool.commit()


# A single profile swept along an irregular footprint. The ridge creases,
# overhangs and strata stay aligned all the way around each outcrop.
func _outcrop(biome: String) -> void:
	var sandstone := biome == "desert"
	var glacier := biome == "ice"
	var height := rng.randf_range(7.5, 15.0) * (0.55 if far else 1.0)
	var spread := rng.randf_range(3.9, 6.1) if sandstone else rng.randf_range(2.4, 3.8)
	var contour := PackedVector2Array([Vector2(1.45, 0), Vector2(0.95, 0.28), Vector2(0.75, 0.67), Vector2(0.68, 0.93), Vector2(0.52, 1.0)])
	var colors := [Color("91482b"), Color("c86539"), Color("a74c2e"), Color("e89256"), Color("efad68")]
	if not glacier:
		contour = PackedVector2Array([Vector2(1.56, 0), Vector2(1.18, 0.18), Vector2(1.16, 0.195), Vector2(0.89, 0.29), Vector2(0.84, 0.43), Vector2(0.78, 0.49), Vector2(0.86, 0.52), Vector2(0.80, 0.63), Vector2(0.66, 0.69), Vector2(0.60, 0.83), Vector2(0.67, 0.86), Vector2(0.63, 0.96), Vector2(0.49, 1.0)])
		colors = [Color("9e5431"),Color("c6784b"),Color("eba466"),Color("a64e32"),Color("b55835"),Color("883e29"),Color("da6d3b"),Color("d88548"),Color("ae532f"),Color("90452b"),Color("eb9355"),Color("ebaa6c"),Color("f1b176")]
	if glacier:
		contour = PackedVector2Array([Vector2(1.28, 0), Vector2(0.98, 0.19), Vector2(0.79, 0.72), Vector2(0.51, 0.92), Vector2(0.22, 1.0)])
		colors = [Color("155f96"), Color("3389ce"), Color("75d1f6"), Color("c7f7ff"), Color("f6ffff")]
	elif not sandstone:
		for i in colors.size():
			colors[i] = Color("372837") if i % 3 == 0 else Color("664245")
		colors[1] = Color("fe5124")
		colors[9] = Color("e45b2a")
	var copies := 2 if far else 4 if detail else 3
	for cluster in copies:
		var factor := 1.0 if cluster == 0 else rng.randf_range(0.24, 0.64)
		var center := Vector3.ZERO if cluster == 0 else Vector3(spread * 0.91, 0.0, 0.0).rotated(Vector3.UP, cluster * 2.45)
		var lean := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * (2.1 if glacier else 1.0)
		var points := PackedVector3Array()
		for i in sides:
			var angle := TAU * i / sides
			var radius := spread * rng.randf_range(0.77, 1.21)
			points.append(Vector3(cos(angle) * radius, rng.randf_range(-0.046, 0.046), 0.87 * sin(angle) * radius))
		var previous := PackedVector3Array()
		for layer in contour.size():
			var ring := PackedVector3Array()
			var level := contour[layer]
			for p in points:
				var pos := Vector3(p.x * level.x, height * level.y * (1.0 + p.y), p.z * level.x)
				# Offset shelves around the whole rim without opening seams.
				var seam := sin(1.43 * p.x + 0.88 * p.z + level.y * 1.8)
				pos.y += (0.32 if glacier else 0.15) * seam
				pos.x += 0.20 * seam
				pos.y -= 4.0 if layer == 0 else 0.0
				ring.append(center + (pos + lean * level.y) * factor)
			if layer > 0:
				for i in sides:
					var j := (i + 1) % sides
					var color: Color = colors[layer - 1]
					var shade := color.darkened(rng.randf_range(0.0, 0.1)).srgb_to_linear()
					if biome == "volcanic" and (layer == 2 or (layer == 10 and i % 4 == 0)):
						shade = _light(color)
					_facet(previous[i], previous[j], ring[i], shade)
					_facet(previous[j], ring[j], ring[i], shade)
			previous = ring
		for i in range(1, sides - 1):
			var cap: Color = colors.back()
			_facet(previous[0], previous[i], previous[i+1], cap.srgb_to_linear())


func _facet(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for pos: Vector3 in [a, b, c]:
		_tool.set_normal(normal)
		_tool.set_color(color)
		_tool.set_uv(Vector2(pos.x + 0.38 * pos.z, pos.y + 0.48 * pos.z) * 0.17)
		_tool.add_vertex(pos)
		_tool.add_index(_count)
		_count += 1


func _satellite(kind: int) -> void:
	# Two photovoltaic wings with an offset telescopic feeder and docking rings.
	var axis := Vector3(PI * 0.5, 0, 0)
	var reach := 4.0 if far else 5.2
	_drum(Vector3.ZERO, 1.15, 5.8, _metal(CERAMIC), axis, 0.79)
	for signum: float in [-1.0, 1.0]:
		_drum(Vector3(0, 0, 2.6 * signum), 1.22, 0.58, _metal(GUNMETAL), axis)
		_drum(Vector3(0, 0, 2.89 * signum), 0.85, 0.12, _light(AMBER if kind % 2 == 0 else ICE), axis)
		box(Vector3(signum * reach * 0.78, 0, 0), Vector3(reach * 1.55, 0.19, 0.34), _metal(STEEL))
		var panels := 2 if far else 4
		for i in panels:
			var x := signum * (1.72 + (i + 0.5) * reach / panels)
			box(Vector3(x, 0, 0), Vector3(reach / panels - 0.06, 0.15, 3.8), _metal(Color("5b66b4")), Vector3(0.36, 0, 0))
			if not far:
				box(Vector3(x, 0, 0), Vector3(0.045, 0.18, 3.9), _metal(CERAMIC), Vector3(0.36, 0, 0))
		if not far:
			_drum(Vector3(0, 0, 1.38 * signum), 1.25, 0.18, _metal(STEEL), axis)
			_drum(Vector3(0, 0, 1.60 * signum), 1.13, 0.09, _light(ICE), axis)
	if not far:
		_drum(Vector3(0, 1.41, 0), 0.13, 1.72, _metal(WHITE))
		_drum(Vector3(0, 2.45, 0), 0.38, 0.57, _metal(WHITE), Vector3.ZERO, 3.2)
		_drum(Vector3(0, 2.91, 0), 0.13, 0.73, _metal(AMBER))
	if detail:
		for i in 8:
			var r := Vector3(1.18, 0, 0).rotated(Vector3.FORWARD, TAU * i / 8.0)
			_drum(r, 0.11, 2.8, _metal(WHITE), axis)

func _forge(kind: int) -> void:
	var h := rng.randf_range(7.5, 16.0) * (0.53 if far else 1.0)
	var radius := 1.35 if kind % 2 else 1.9
	_drum(Vector3.UP * h * 0.5, radius, h, _metal(STEEL), Vector3.ZERO, 0.62)
	for ratio: float in [0.42, 0.83, 0.96]:
		var r := radius * (1.14 - ratio * 0.36)
		_drum(Vector3.UP * h * ratio, r, 0.4, _metal(GUNMETAL))
		_drum(Vector3.UP * (h * ratio + 0.28), r * 0.94, 0.16, _light(AMBER))
	if not far:
		for i in (6 if detail else 3):
			var offset := Vector3.RIGHT.rotated(Vector3.UP, i * 1.05) * radius * 1.03
			_drum(offset + Vector3.UP * h * 0.38, 0.19, h * 0.76, _metal(CERAMIC))
			box(offset * 0.75 + Vector3.UP * h * 0.76, Vector3(radius * 0.65, 0.31, 0.3), _metal(STEEL), Vector3(0, i * 1.05, 0))
	if detail:
		box(Vector3(1.7, h, 0), Vector3(10, 0.46, 1.25), _metal(AMBER))
		box(Vector3(2.8, h * 1.07, 0), Vector3(6, 0.15, 0.2), _metal(CERAMIC), Vector3(0, 0, -0.36))
		box(Vector3(5.85, h * 0.85, 0), Vector3(0.13, h * 0.3, 0.11), _metal(WHITE))
		box(Vector3(5.85, h * 0.7, 0), Vector3(1.0, 0.55, 1.0), _light(AMBER))


func _arcology(kind: int) -> void:
	var h := rng.randf_range(16.0, 30.0) * (0.46 if far else 1.0)
	var neon := Color("fb68ce") if kind % 3 == 0 else ICE
	# Foundations reach below the suspended circuit even on the steep descent.
	box(Vector3(0, h * 0.5 - 24, 0), Vector3(4.5, h + 48, 4.5), Color(STEEL, 0.86))
	for i in (2 if far else 4):
		var angle := TAU * i / (2.0 if far else 4.0)
		var offset := Vector3.RIGHT.rotated(Vector3.UP, angle)
		var wing := h * rng.randf_range(0.58, 0.94)
		box(offset * 2.45 + Vector3.UP * (wing * 0.5 - 18), Vector3(1.05, wing + 36, 3.8), Color(GUNMETAL, 0.86), Vector3(0, angle, 0))
		if not far:
			for y: float in [wing * 0.47, wing - 0.3]:
				box(offset * 2.48 + Vector3.UP * y, Vector3(1.38, 0.33, 4.08), _metal(GUNMETAL), Vector3(0, angle, 0))
				box(offset * 3.15 + Vector3.UP * y, Vector3(0.06, 0.09, 3.72), _light(neon), Vector3(0, angle, 0))
		box(offset * 3.0 + Vector3.UP * (wing * 0.5 - 6), Vector3(0.08, wing + 12, 0.14), _light(neon), Vector3(0, angle, 0))
		if not far:
			for floor_id in (9 if detail else 5):
				var y := (floor_id - 2) * 1.32
				box(offset * 3.0 + Vector3.UP * y, Vector3(0.075, 0.16, 2.95), _light(ICE if i % 2 else neon), Vector3(0, angle, 0))
	box(Vector3.UP * h, Vector3(5.25, 0.38, 5.25), _light(neon))
	box(Vector3.UP * (h + 0.7), Vector3(3.1, 1.3, 3.1), _metal(STEEL))
	if kind % 2:
		box(Vector3.UP * (h + 1.38), Vector3(2.5, 0.18, 2.5), _light(AMBER))
		box(Vector3.UP * (h + 2.0), Vector3(2.08, 1.12, 2.08), _metal(GUNMETAL))
		if not far:
			for side: int in [-1, 1]:
				var aerial := Vector3(side * 0.76, h + 3.55, -0.5)
				_drum(aerial, 0.055, 2.8, _metal(WHITE))
				_drum(aerial + Vector3.UP * 1.4, 0.085, 0.14, _light(neon))
	if not far:
		_drum(Vector3.UP * (h + 2.3), 0.13, 3.2, _metal(CERAMIC))
		_drum(Vector3.UP * (h + 3.86), 0.17, 0.32, _light(AMBER))


func _shoot(start: Vector3, end: Vector3, r: float, top: float, tint: Color, segments := 6) -> void:
	# A tapered branch, open where it enters the next joint or crown.
	var normal := (end - start).normalized()
	var right := normal.cross(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.FORWARD).normalized()
	var tangent := normal.cross(right)
	var last := right
	for i in range(1, segments + 1):
		var angle := TAU * i / segments
		var point := right * cos(angle) + tangent * sin(angle)
		var shade := tint.darkened(0.13 if i % 2 == 0 else 0.0)
		_facet(start + last * r, end + last * top, start + point * r, shade)
		_facet(start + point * r, end + last * top, end + point * top, shade)
		last = point


func escarpment(reef: bool) -> ArrayMesh:
	# The top sits on the local road elevation. A single tapered, buttressed
	# pedestal is stretched down to the actual ground at each growth site.
	var rock := Color("255572" if reef else "4d4635").srgb_to_linear()
	var moss := Color("298695" if reef else "345c39").srgb_to_linear()
	rng.seed = 1239
	var last := PackedVector3Array()
	var widths := [1.0, 0.63, 0.58, 0.92, 0.73, 0.14]
	var heights := [-1.0, -0.65, -0.38, -0.13, -0.035, 0.016]
	var tints := [rock.darkened(0.35), rock, rock.lightened(0.09), moss.darkened(0.22), moss]
	for layer in heights.size():
		var line := PackedVector3Array()
		for i in 16:
			var angle := TAU * i / 16.0
			var r := float(widths[layer]) * rng.randf_range(0.78 if i % 2 else 0.53, 1.0)
			var y := float(heights[layer]) + (rng.randf_range(-0.06, 0.04) if layer in [1,2,3] else 0.0)
			line.append(Vector3(r * cos(angle), y, r * sin(angle)))
		if layer != 0:
			for i in 16:
				var j := (i + 1) % 16
				var tint: Color = tints[layer - 1]
				_facet(last[i], last[j], line[i], tint)
				_facet(line[i], last[j], line[j], tint)
		last = line
	for i in range(1, 15):
		_facet(last[0], last[i], last[i+1], moss)
	return _tool.commit()


func _fronds(pos: Vector3, size: float, tint: Color, count: int, droop: float) -> void:
	# Each leaf has a distinct ridge, folded edges and a tapered tip.
	for i in count:
		var azimuth := 2.4 * i + pos.x
		var ray := Vector3.RIGHT.rotated(Vector3.UP, azimuth)
		var span := ray.cross(Vector3.UP) * size * rng.randf_range(0.17, 0.32)
		var length := size * rng.randf_range(0.62, 1.24)
		var start := pos - ray * 0.13
		var ridge := start + ray * length * 0.48 + Vector3.UP * length * rng.randf_range(0.15, 0.38)
		var tip := start + ray * length + Vector3.UP * length * rng.randf_range(-droop, 0.18)
		var color := tint.darkened(rng.randf_range(0.0, 0.31))
		for sign_x: float in [-1, 1]:
			var edge := ridge + sign_x * span - Vector3.UP * size * 0.14
			var shade := color if sign_x < 0 else color.lightened(0.11)
			_facet(start, ridge, edge, shade)
			_facet(edge, ridge, tip, shade)


func _canopy() -> void:
	var h := rng.randf_range(10.0, 17.0) * (0.50 if far else 1.0)
	var bark := _metal(Color("634134"))
	var moss := _metal(Color("266155"))
	var lean := Vector3(rng.randf_range(-1.5, 1.5), 0.0, rng.randf_range(-1.2, 1.2))
	var waist := Vector3.UP * h * 0.36 - lean * 0.5
	var fork := Vector3.UP * h * 0.68 + lean
	var top := Vector3.UP * h + lean * 0.58
	var rings := 7 if far else 11
	_shoot(Vector3.ZERO, waist, 1.65, 0.87, bark, rings)
	_shoot(waist, fork, 0.94, 0.71, bark, rings)
	_shoot(fork, top, 0.77, 0.38, moss, rings)
	if not far:
		for i in 7:
			var root := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * rng.randf_range(2.2, 4.68)
			var knee := waist.lerp(root, 0.53) - Vector3.UP * 0.8
			_shoot(waist, knee, 0.47, 0.63, bark)
			_shoot(knee, root + Vector3.UP * 0.08, 0.65, 0.16, moss)
			_fronds(knee, 1.35, _metal(Color("3eae83")), 6, 0.45)
	var branches := 5 if far else 10 if detail else 7
	var palette := [Color("46ad71"), Color("a6dd68"), Color("27be94"), Color("0d735a")]
	for i in branches:
		var t := float(i) / branches
		var lateral := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var origin := fork.lerp(top, maxf(0.0, 0.82 - t * 1.2))
		var goal := top + lateral * (0.8 + t * 4.4) - Vector3.UP * h * 0.4 * t
		var joint := origin.lerp(goal, 0.62) - Vector3.UP * 0.56
		_shoot(origin, joint, 0.46, 0.31, moss, 5)
		_shoot(joint, goal, 0.32, 0.18, moss, 5)
		var size := rng.randf_range(2.26, 3.52)
		var leaf: Color = palette[(i + 1) % palette.size()]
		_fronds(goal - Vector3.UP * 0.38, size, leaf.darkened(0.31).srgb_to_linear(), 9 if far else 14, 0.38)
		_fronds(goal, size * 0.81, leaf.srgb_to_linear(), 9 if far else 17, 0.21)
		if far:
			continue
		var bud := goal - Vector3.UP * 0.3
		# Pendant vines and split clusters of bioluminescent seed pods.
		for j in (3 if detail else 1):
			var length := rng.randf_range(1.6, 4.15)
			var end := bud - Vector3.UP * length + lateral * (0.69 + j * 0.46)
			_shoot(bud, end, 0.105, 0.047, moss, 4)
			var blossom := Color("ff9357") if i % 3 == 0 else Color("49e6ae")
			_shoot(end, end - Vector3.UP * 0.38, 0.18, 0.023, _light(blossom), 5)
			if detail:
				_fronds(bud.lerp(end, 0.66), 0.48, _metal(leaf), 4, 0.8)
		if detail:
			_fronds(goal + Vector3.UP * 0.16, size * 0.62, _metal(leaf), 12, 0.24)


func _reef() -> void:
	var height := rng.randf_range(8.9, 13.5) * (0.62 if far else 1.0)
	var count := 4 if far else 7 if detail else 5
	var palette := [Color("ff687c"), Color("42efde"), Color("f6ae57"), Color("bb62fc")]
	var base := _metal(Color("275974"))
	for i in count:
		var ray := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var fan := ray.cross(Vector3.UP)
		var h := height * (1.0 - 0.092 * i)
		var tint: Color = palette[i % palette.size()]
		var mid := _metal(tint.darkened(0.24))
		var upper := _metal(tint)
		var root := ray * i * 0.36
		var joint := root + ray * 1.27 + Vector3.UP * 0.38 * h
		var crown := joint + Vector3.UP * 0.30 * h - ray * 0.45
		_shoot(root, joint, 1.11, 0.65, base)
		_shoot(joint, crown, 0.69, 0.34, mid)
		# Arborescent fan coral. Each fork carries a smaller fork, then a soft tip.
		var shoots := 3 if far else 5 if detail else 4
		for j in shoots:
			var side := -1.0 + 2.0 * j / float(shoots - 1)
			var start := crown.lerp(joint, absf(side) * 0.83)
			var bend := start + (fan * side + Vector3.UP * 0.6) * h * 0.21
			var tip := bend + Vector3.UP * h * rng.randf_range(0.12, 0.28) + ray * 0.33
			_shoot(start, bend, 0.38, 0.31, mid, 5)
			_shoot(bend, tip, 0.32, 0.155, upper, 5)
			_shoot(tip, tip + Vector3.UP * 0.39, 0.18, 0.038, _light(tint), 5)
			if not far:
				var spur := bend.lerp(tip, 0.48) + fan * (0.48 if j % 2 else -0.6)
				var end := spur + Vector3.UP * 0.79
				_shoot(bend, spur, 0.18, 0.145, upper, 4)
				_shoot(spur, end, 0.17, 0.063, _light(tint), 4)
				if detail:
					_fronds(tip, 0.52, upper, 5, 0.24)
		var ledges := 2 if far else 4 if detail else 3
		for k in ledges:
			var t := float(k) / ledges
			var shelf := root.lerp(joint, t) + ray * 0.45
			var rim := _light(tint) if k % 3 == 0 else _metal(tint.lightened(0.13))
			_fronds(shelf, 2.31 - t, rim, 6 if far else 10, 0.18)


func support(height: float, color: Color) -> ArrayMesh:
	box(Vector3.ZERO, Vector3(1.35, height, 1.55), _metal(STEEL))
	for side: float in [-1, 1]:
		box(Vector3(side * 0.69, 0, 0), Vector3(0.26, height, 1.72), _metal(CERAMIC))
		box(Vector3(0, 0, side * 0.83), Vector3(0.36, height * 0.87, 0.15), _light(color))
		box(Vector3(0, side * (height * 0.5 - 0.64), 0), Vector3(2.2, 1.28, 2.48), _metal(STEEL))
	return _tool.commit()


func bridge(span: float, color: Color) -> ArrayMesh:
	for side: float in [-1.0, 1.0]:
		box(Vector3(0, side * 0.83, 0), Vector3(span, 0.4, 1.78), _metal(CERAMIC))
		box(Vector3(0, -0.86, side * 0.92), Vector3(span - 1.25, 0.16, 0.09), _light(color))
		box(Vector3(side * span * 0.41, 0, 0), Vector3(span * 0.19, 2.35, 2.1), _metal(GUNMETAL))
		for n in 4:
			box(Vector3(side * (span * 0.37 + n * 0.98), 0, 1.1), Vector3(0.32, 1.8, 0.16), _light(color), Vector3(0, 0, -side * 0.41))
	var spacing := span / 28.0
	for i in 28:
		var x := spacing * (i - 13.5)
		box(Vector3(x, 0, 0), Vector3(sqrt(spacing * spacing + 2.56), 0.24, 1.12), _metal(STEEL), Vector3(0, 0, atan2(1.6, spacing) * (-1 if i % 2 else 1)))
	box(Vector3.ZERO, Vector3(9.0, 2.5, 2.2), _metal(NIGHT))
	for i in 5:
		box(Vector3((i - 2) * 1.45, 0, 1.14), Vector3(1.0, 0.44, 0.15), _light(WHITE if i == 2 else color))
	return _tool.commit()
