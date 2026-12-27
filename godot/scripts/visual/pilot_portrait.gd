extends "res://scripts/visual/garage_fabrication.gd"

## Reuse face geometry across classes. Alpha is a region index for eyelids,
## irises, jaw and brows. The shader never discards opaque face fragments.
const SKIN := ["a8664a", "eab086", "49bca9", "cd593f", "b67bd6", "91c6ee"]
const DARK := Color("121c2d")
const ALLOY := Color("8193a6")
const BONE := Color("ece2c9")
const HEAD := preload("res://scripts/visual/pilot_portrait.gdshader")
const SKULL := [
	# jaw to crown, x radius, depth and front/back offset
	Vector4(-0.177,0.043,0.048,-0.084), Vector4(-0.151,0.087,0.104,-0.037),
	Vector4(-0.098,0.127,0.147,0.007), Vector4(-0.027,0.145,0.156,0.014),
	Vector4(0.026,0.149,0.149,0.024), Vector4(0.059,0.152,0.161,0.019),
	Vector4(0.117,0.148,0.155,0.021), Vector4(0.165,0.122,0.127,0.024),
	Vector4(0.197,0.074,0.092,0.027), Vector4(0.207,0.005,0.005,0.028)
]
static var _faces := {}
static var _balls := {}
var _small := false


static func install(holder: Node3D, species: int, visor: bool, trim: Color, offset: float) -> MeshInstance3D:
	var choice := clampi(species, 0, SKIN.size() - 1)
	var key := choice + (10 if visor else 0)
	if not _faces.has(key):
		var face := new()
		face._small = visor
		face._model(choice)
		_faces[key] = face._tool.commit()
	var mesh := MeshInstance3D.new()
	mesh.name = "Headset"
	mesh.mesh = _faces[key]
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = HEAD
	material.set_shader_parameter("tint", trim)
	material.set_shader_parameter("phase", offset + 0.67 * choice)
	material.set_shader_parameter("onboard", visor)
	mesh.material_override = material
	holder.add_child(mesh)
	return mesh


static func animate(holder: Node3D, active: bool) -> void:
	var head := holder.get_node_or_null("Helmet/Headset") as MeshInstance3D
	if head:
		(head.material_override as ShaderMaterial).set_shader_parameter("active", active)


func _oval(pos: Vector3, radii: Vector3, col: Color, angles := Vector3.ZERO) -> void:
	var slices := 6 if _small else 14
	if not _balls.has(slices):
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = slices
		ball.rings = 2 if _small else 5
		_balls[slices] = ball.get_mesh_arrays()
	_append(_balls[slices], pos, col, angles, radii)


func _model(index: int) -> void:
	var human := index < 2
	var skin := Color(SKIN[index])
	var hair := Color("261d21") if index == 0 else Color("8a4026")
	var sections := 10 if _small else 32
	# Vary cheeks, jawline and eye sockets without stretching the respirator.
	for ring in SKULL.size():
		var profile: Vector4 = SKULL[ring]
		var y := profile.x
		for i in sections:
			var a := TAU * float(i) / sections
			var x := sin(a) * profile.y
			var z := profile.w - profile.z * cos(a)
			var normal := Vector3(sin(a), clampf((y - 0.02) * 6.0,-1.0,1.0), -cos(a)).normalized()
			if cos(a) > 0.25:
				var cheek := exp(-pow((absf(x) - 0.073) / 0.045, 2.0))
				z -= cheek * maxf(0.0, 0.016 - absf(y + 0.027) * 0.34)
			if index == 1 and y < 0:
				x *= 0.93
			if index == 3 and y < 0:
				x *= 1.12
			var shade := skin.darkened(0.14 if ring <= 1 else 0.0)
			if index == 0 and y < -0.07:
				shade = skin.lerp(hair, 0.45 if ring == 2 else 0.96)
			_tool.set_color(Color(shade, 0.25 if ring <= 1 else 1.0))
			_tool.set_normal(normal)
			_tool.set_uv(Vector2(float(i)/sections, y + 0.5))
			_tool.add_vertex(Vector3(x,y,z))
			if ring > 0:
				var j := (ring - 1) * sections + (i + 1) % sections
				var k := (ring - 1) * sections + i
				for corner: int in [k, j, j + sections, k, j + sections, k + sections]:
					_tool.add_index(corner)
	_count += sections * SKULL.size()
	_oval(Vector3(0,-0.192,0.014),Vector3(0.088,0.124,0.084),skin.darkened(0.19))
	var lips := skin.darkened(0.22).lerp(Color("b75353"), 0.32)
	_oval(Vector3(0,-0.099,-0.141),Vector3(0.052,0.009,0.011),lips)
	_oval(Vector3(0,-0.108,-0.144),Vector3(0.041,0.004,0.008),Color(DARK,0.30))
	_oval(Vector3(0,-0.114,-0.142),Vector3(0.042,0.011,0.011),Color(lips.lightened(0.08),0.25))
	if human:
		_oval(Vector3(0,-0.014,-0.144),Vector3(0.018,0.055,0.024),skin,Vector3(0.29,0,0))
		_oval(Vector3(0,-0.05,-0.164),Vector3(0.024,0.02,0.022),skin)
		_oval(Vector3(0,0.14,0.035),Vector3(0.164,0.095,0.169),hair)
		for n in range(3 if _small else 10):
			var t := float(n)/(2.0 if _small else 9.0)
			var x := t * 0.242 - 0.12
			_oval(Vector3(x,0.125 + sin(t * PI) * 0.034 + (x * 0.27 if index == 1 else 0.033),-0.084 + x*x * 2.5),Vector3(0.068 if _small else 0.051,0.059,0.077),hair.lightened(0.025 * (n % 3)),Vector3(-0.38,0,1.3 - 1.48*t if index == 1 else 0.73))
		if index == 1:
			_oval(Vector3(0,0.124,0.21),Vector3(0.101,0.112,0.099),hair)
			_oval(Vector3(0.124,0.053,-0.084),Vector3(0.04,0.103,0.032),hair,Vector3(0.23,0,0.29))
		elif not _small:
			_oval(Vector3(0,-0.147,-0.111),Vector3(0.084,0.041,0.036),hair)
	if index == 4:
		_oval(Vector3(0,0.098,-0.139),Vector3(0.037,0.038,0.022),Color(BONE,0.68))
		_oval(Vector3(0,0.098,-0.16),Vector3.ONE * 0.016, Color(DARK,0.71))
	for side: float in [-1,1]:
		var x := side * (0.053 if human else 0.066)
		var eye := Vector3(0.033,0.013,0.016) if human else Vector3(0.056,0.046,0.033)
		var z := -0.126 if human else -0.127
		var tilt := Vector3(0, -side * 0.23, side * (0.07 if human else 0.34))
		_oval(Vector3(x,0.013,z),eye * Vector3(1.12,1.25,0.94),skin.darkened(0.28),tilt)
		_oval(Vector3(x,0.013,z-0.006),eye,Color(BONE if human else DARK,0.55),tilt)
		var pupil := 0.0105 if human else 0.019
		_oval(Vector3(x,0.013,z-eye.z-0.005),Vector3(pupil,pupil*1.1,0.007),Color(Color("33251a") if human else Color("ffc362"),0.59))
		_oval(Vector3(x-0.005,0.018,z-eye.z-0.012),Vector3.ONE*0.0045, Color(Color.WHITE,0.59))
		if human:
			_oval(Vector3(0.017 * side,-0.058,-0.159),Vector3(0.013,0.011,0.015),skin.darkened(0.09))
			_oval(Vector3(0.142 * side,0.091,0.04),Vector3(0.027,0.078,0.078),hair)
			if not _small and index == 0:
				_oval(Vector3(0.092*side,-0.11,-0.058),Vector3(0.034,0.088,0.039),hair, Vector3(0.65,0,-0.39*side))
		_oval(Vector3(x,0.051 if human else 0.079,-0.135),Vector3(0.049,0.008,0.008), Color(hair if human else skin.darkened(0.35),0.42),Vector3(0,-side*0.32,side*0.11))
		match index:
			2:
				for n in 3:
					piston(Vector3(side * 0.165, 0.17 - n * 0.04, 0.049 + n * 0.049), 0.062, 0.34 - n * 0.041, skin.lightened(n * 0.17), Vector3(0.52, 0, -side * 0.77), 0.04)
			3:
				piston(Vector3(side * 0.131, 0.205, 0.018), 0.089, 0.26, BONE, Vector3(0.24, 0, -side * 0.46), 0.1)
				piston(Vector3(side * 0.081, -0.08, -0.174), 0.031, 0.115, BONE, Vector3.ZERO, 0.08)
			4:
				for n in 3:
					_oval(Vector3(side * (0.056 + n * 0.058), 0.208 - n * 0.028, 0.045), Vector3(0.059, 0.149 - n * 0.031, 0.084), skin.lightened(n * 0.13))
			5:
				piston(Vector3(side * 0.142, 0.223, 0), 0.016, 0.252, ALLOY, Vector3(0, 0, -side * 0.36))
				_oval(Vector3(side * 0.187, 0.342, 0), Vector3.ONE * 0.045, Color("ffc94c"))
		for i in 3:
			piston(Vector3(side * (0.158 + i*0.016), -0.017, 0.023), 0.076 - i * 0.017, 0.024, [DARK, ALLOY, Color(Color.WHITE,0.1)][i], Vector3(0, 0, PI / 2))
		if _small:
			_oval(Vector3(side*0.172,-0.294,0.018),Vector3(0.139,0.127,0.155),Color(Color.WHITE,0.1))
			box(Vector3(side*0.14,-0.334,-0.098), Vector3(0.046,0.31,0.057),BONE,Vector3(0,0,-side*0.27))
	_oval(Vector3(-0.085,-0.10,-0.195),Vector3(0.022,0.013,0.016),ALLOY)
	piston(Vector3(-0.119,-0.067,-0.093),0.008,0.237,DARK,Vector3(1.26,-0.47,0))
	if _small:
		box(Vector3(0,-0.35,0.0),Vector3(0.414,0.29,0.26),DARK)
		for side: float in [-1,1]:
			piston(Vector3(side*0.226,-0.289,-0.111),0.077,0.29,DARK,Vector3(1.31,0,0))
			_oval(Vector3(side*0.226,-0.278,-0.258),Vector3(0.074,0.064,0.09),ALLOY)
			piston(Vector3(side*0.226,-0.319,-0.293),0.027,0.18,DARK)
