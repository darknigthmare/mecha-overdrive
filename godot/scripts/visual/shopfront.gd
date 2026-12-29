extends RefCounted

## Each counter shares its structural and emissive batches with the roof.
## The two wings sit behind the original collision line, leaving the central
## merchant and the interaction circle unobstructed.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Signs := preload("res://scripts/visual/shopfront.gdshader")
const DARK := Color("111d30")
const RUBBER := Color("070f1c")
const STEEL := Color("6c8297")
const SILVER := Color("bbcdd5")
const AMBER := Color("ffbe51")
const COLD := Color("75e3ff")
const RED := Color("ff643a")
const IVORY := Color("fff3cf")
const FRONT := Vector3(PI*0.5,0,0)
const WASH := 0.25
const MECHANISM := 0.50
const PANEL := 0.75
var materials: Array[ShaderMaterial] = []
var _last_time := -1.0

func attach(signs: MeshInstance3D, site: int, night: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = Signs
	mat.set_shader_parameter("site",site)
	mat.set_shader_parameter("night",night)
	signs.material_override = mat
	materials.append(mat)

func relight(night: bool) -> void:
	for mat in materials: mat.set_shader_parameter("night",night)

func present(clock: float) -> void:
	if clock==_last_time: return
	_last_time = clock
	for mat in materials: mat.set_shader_parameter("local_time",clock)

func build(b: Batch, led: Batch, site: int, tint: Color) -> void:
	var steel := STEEL.lerp(tint,0.16)
	var warm := IVORY if site in [0,1,4,7] else COLD
	# Recess the counter between a steel plinth and projecting canopy.
	b.box(Vector3(0,1.92,-3.78),Vector3(12,3.84,0.44),DARK)
	b.box(Vector3(0,3.88,-2.36),Vector3(12.4,0.33,3.42),steel)
	b.box(Vector3(0,3.18,-0.72),Vector3(11.9,1.10,0.51),DARK)
	b.box(Vector3(0,3.18,-0.435),Vector3(8.51,0.96,0.12),RUBBER)
	b.box(Vector3(0,3.83,-0.72),Vector3(12.3,0.23,0.97),STEEL)
	b.box(Vector3(0,2.61,-0.77),Vector3(11.98,0.16,0.87),steel)
	led.box(Vector3(0,2.52,-0.60),Vector3(5.74,0.054,0.21),warm)
	b.box(Vector3(0,0.51,-0.06),Vector3(3.42,1.02,0.98),DARK)
	b.box(Vector3(0,0.55,0.43),Vector3(3.11,0.69,0.064),steel)
	b.box(Vector3(0,1.06,0),Vector3(3.73,0.12,1.04),RUBBER)
	led.box(Vector3(0,0.96,0.49),Vector3(3.46,0.058,0.05),tint)
	led.box(Vector3(0,0.54,0.477),Vector3(3.04,0.63,0.019),Color(tint,WASH))
	b.box(Vector3(-1.13,1.27,0.08),Vector3(0.62,0.38,0.16),DARK,Vector3(-0.49,0,0))
	led.box(Vector3(-1.13,1.32,0.16),Vector3(0.49,0.22,0.024),COLD,Vector3(-0.49,0,0))
	_emblem(b,led,site,tint)
	for side: int in [-1,1]:
		# Compartmented roof, diagonal knee braces, canopy and maintenance grille.
		b.box(Vector3(side*1.42,4.07,-2.18),Vector3(2.68,0.12,2.11),DARK)
		for j in 6:
			b.box(Vector3(side*1.42,4.14,-2.97+j*0.31),Vector3(2.48,0.08,0.16),steel,Vector3(0.2,0,0))
		b.box(Vector3(side*5.74,1.82,-1.92),Vector3(0.45,3.64,4.12),DARK)
		b.box(Vector3(side*5.68,1.41,0.09),Vector3(0.56,2.82,0.35),steel)
		b.box(Vector3(side*5.48,2.35,0.06),Vector3(0.25,1.0,0.29),DARK,Vector3(0,0,side*0.69))
		led.box(Vector3(side*5.67,1.44,0.28),Vector3(0.135,1.56,0.057),warm)
		for j in 3:
			b.box(Vector3(side*5.69,0.21+j*0.16,0.29),Vector3(0.53,0.091,0.11),RUBBER)
		led.box(Vector3(side*3.06,3.88,-0.21),Vector3(5.9,0.074,0.08),tint)
		if side==1:
			for j in 3:
				led.box(Vector3(4.56+j*0.36,3.18,-0.42),Vector3(0.17,0.71,0.11),tint,Vector3(0,0,0.41))
		# Window jambs leave a clear line of sight to the vendor.
		b.box(Vector3(side*1.99,1.30,-0.12),Vector3(0.19,2.62,0.27),STEEL)
		b.box(Vector3(side*3.7,0.28,-1.57),Vector3(3.35,0.56,3.36),DARK)
		b.box(Vector3(side*3.7,0.58,-1.51),Vector3(3.38,0.095,3.4),SILVER)
		led.box(Vector3(side*3.7,0.32,0.14),Vector3(3.12,0.37,0.043),Color(tint,WASH))
		led.box(Vector3(side*3.7,2.50,-0.43),Vector3(2.76,0.058,0.14),warm)
		b.box(Vector3(side*3.7,1.58,-2.72),Vector3(3.27,1.92,0.39),steel)
		for j in 3:
			led.box(Vector3(side*3.7,0.93+j*0.65,-2.50),Vector3(3.1,0.091,0.06),tint)
		_display(b,led,site,side,tint)

func _display(b: Batch,led: Batch,site: int,side: int,tint: Color) -> void:
	var p := Vector3(side*3.7,1.52,-0.59)
	match site:
		0: # Canteen. Copper boilers, heating collars and dose indicators.
			for j in range(-1,2):
				var stove := p+Vector3.RIGHT*j*1.03
				b.piston(stove-Vector3.UP*0.69,0.46,0.41,DARK)
				led.piston(stove-Vector3.UP*0.43,0.42,0.074,RED)
				b.piston(stove,0.38,0.81,Color("d47739"),Vector3.ZERO,1.14)
				b.piston(stove+Vector3.UP*0.50,0.46,0.17,SILVER,Vector3.ZERO,0.38)
				b.piston(stove+Vector3.UP*0.67,0.13,0.16,RUBBER)
				led.box(stove+Vector3(0,0,0.413),Vector3(0.093,0.54,0.069),Color(AMBER,PANEL))
		1: # Hotel. Two station clocks and their key racks.
			b.piston(p+Vector3.FORWARD*0.31,0.83,0.28,SILVER,FRONT)
			b.piston(p+Vector3.FORWARD*0.16,0.74,0.14,DARK,FRONT)
			for k in 12:
				var a := k*TAU/12
				led.box(p+Vector3(0.59*sin(a),0.59*cos(a),-0.069),Vector3(0.069,0.135,0.043),IVORY,Vector3(0,0,-a))
			led.box(p+Vector3.UP*0.25,Vector3(0.064,0.56,0.045),Color(IVORY,MECHANISM))
			led.box(p+Vector3(0.14,0,0.052),Vector3(0.36,0.085,0.048),AMBER)
			for j: int in [-1,1]:
				b.box(p+Vector3(j*1.17,0,-0.36),Vector3(0.46,1.73,0.28),DARK)
				for k in 4:
					led.box(p+Vector3(j*1.17,0.6-k*0.39,-0.20),Vector3(0.26,0.13,0.064),tint)
		2: # Night market. Refurbished thruster on a bench.
			b.piston(p+Vector3.FORWARD*0.46,0.85,1.12,STEEL,FRONT)
			b.piston(p+Vector3.BACK*0.11,0.73,0.09,RUBBER,FRONT)
			for k in 9:
				var a := k*TAU/9
				var v := Vector3(0.47*sin(a),0.47*cos(a),0.18)
				led.box(p+v,Vector3(0.16,0.39,0.031),Color(tint,MECHANISM),Vector3(0,0,0.54-a))
			led.piston(p+Vector3.BACK*0.19,0.24,0.079,AMBER,FRONT)
			for j: int in [-1,1]:
				for k in 2:
					b.box(p+Vector3(j*1.23,k*0.59-0.61,0),Vector3(0.63,0.55,0.98),STEEL if k else DARK)
		3: # Arcade. Two cabinets, tilt screens, joysticks and control buttons.
			for j: int in [-1,1]:
				var cab := p+Vector3(j*0.76,0,-0.22)
				b.box(cab,Vector3(1.38,1.79,1.02),DARK)
				led.box(cab+Vector3(0,0.31,0.51),Vector3(1.09,0.82,0.08),Color(COLD if j==1 else tint,PANEL))
				b.box(cab+Vector3(0,-0.28,0.64),Vector3(1.35,0.18,0.56),STEEL)
				b.piston(cab+Vector3(-0.32,-0.05,0.68),0.055,0.32,AMBER)
				for k in 2:
					led.piston(cab+Vector3(0.17+k*0.22,-0.16,0.73),0.081,0.072,AMBER if k else RED)
		4: # Residential post lockers, keypads and parcel slots.
			for j in range(-1,2):
				for k in 2:
					var v := p+Vector3(j*1.02,0.44-k*0.87,-0.42)
					b.box(v,Vector3(0.94,0.81,0.86),SILVER if k else STEEL)
					b.box(v+Vector3(0,0.12,0.44),Vector3(0.67,0.14,0.043),RUBBER)
					led.box(v+Vector3(0.26,-0.12,0.44),Vector3(0.12,0.087,0.053),tint if k else IVORY)
		5: # Sponsor podium and rotating award.
			b.piston(p+Vector3.DOWN*0.63,0.97,0.54,DARK,Vector3.ZERO,0.72)
			led.piston(p+Vector3.DOWN*0.34,0.69,0.068,tint)
			b.piston(p+Vector3.DOWN*0.18,0.15,0.31,SILVER)
			b.piston(p+Vector3.UP*0.23,0.22,0.57,AMBER,Vector3.ZERO,2.29)
			for s: int in [-1,1]:
				led.box(p+Vector3(s*0.55,0.28,0),Vector3(0.108,0.81,0.126),Color(AMBER,MECHANISM),Vector3(0,0,-s*0.64))
		6: # Press. Tracking lens on a gimbal.
			b.piston(p-Vector3.UP*0.52,0.17,0.77,SILVER)
			b.piston(p-Vector3.UP*0.42,0.45,0.14,STEEL)
			led.box(p,Vector3(1.16,0.79,0.72),Color(DARK,MECHANISM))
			led.piston(p+Vector3.BACK*0.46,0.37,0.39,Color(STEEL,MECHANISM),FRONT)
			led.piston(p+Vector3.BACK*0.67,0.28,0.064,Color(COLD,MECHANISM),FRONT)
			led.piston(p+Vector3.BACK*0.71,0.17,0.046,Color(RUBBER,MECHANISM),FRONT)
			led.box(p+Vector3(-0.42,0.41,0.22),Vector3(0.21,0.11,0.14),Color(RED,MECHANISM))
		7: # Supporters. Scarves hung from a crossbar.
			b.box(p+Vector3.UP*0.78,Vector3(3.21,0.11,0.12),SILVER)
			for j in 4:
				var hook := p+Vector3(-1.13+j*0.75,0.18-0.09*(j%2),0)
				b.box(hook,Vector3(0.52,1.27+0.18*(j%2),0.11),tint if j%2 else RED)
				for k in 3:
					led.box(hook+Vector3(0,k*0.16-0.5,0.059),Vector3(0.52,0.077,0.032),IVORY)

# Physical emblems stay legible in profile without another font or texture.
func _emblem(b: Batch,led: Batch,site: int,tint: Color) -> void:
	var p := Vector3(-5.03,3.18,-0.35)
	b.box(p+Vector3.FORWARD*0.061,Vector3(1.33,0.97,0.13),RUBBER)
	match site:
		0: # Cloche
			led.dome(p+Vector3.DOWN*0.09,Vector3(0.42,0.33,0.075),tint)
			b.box(p+Vector3(0,-0.30,0.08),Vector3(1,0.29,0.066),RUBBER)
			led.box(p+Vector3(0,-0.18,0.121),Vector3(1,0.089,0.045),IVORY)
			led.piston(p+Vector3.UP*0.28,0.081,0.15,IVORY)
		1: # Key
			led.piston(p+Vector3.LEFT*0.23,0.26,0.11,tint,FRONT)
			b.piston(p+Vector3(-0.23,0,0.068),0.105,0.043,RUBBER,FRONT)
			led.box(p+Vector3.RIGHT*0.25,Vector3(0.53,0.11,0.078),IVORY)
			led.box(p+Vector3(0.45,-0.13,0),Vector3(0.13,0.17,0.071),IVORY)
		2: # Crescent
			led.piston(p,0.395,0.13,tint,FRONT)
			b.piston(p+Vector3(0.15,0.10,0.078),0.333,0.055,RUBBER,FRONT)
		3: # Joystick
			led.box(p+Vector3.DOWN*0.23,Vector3(0.91,0.14,0.11),tint)
			led.box(p+Vector3(-0.19,0.062,0),Vector3(0.087,0.53,0.088),IVORY,Vector3(0,0,0.42))
			led.piston(p+Vector3(-0.28,0.25,0),0.14,0.18,tint,FRONT)
			led.box(p+Vector3(0.21,-0.09,0),Vector3(0.17,0.088,0.094),IVORY)
		4: # House
			led.box(p+Vector3.DOWN*0.11,Vector3(0.61,0.44,0.069),tint)
			b.box(p+Vector3(0,-0.21,0.053),Vector3(0.16,0.29,0.066),RUBBER)
			for side: int in [-1,1]:
				led.box(p+Vector3(side*0.216,0.21,0.04),Vector3(0.59,0.11,0.071),IVORY,Vector3(0,0,-0.62*side))
		5: # Cup
			led.piston(p+Vector3.UP*0.11,0.12,0.41,AMBER,Vector3.ZERO,2.4)
			led.piston(p+Vector3.DOWN*0.21,0.064,0.28,tint)
			led.box(p+Vector3.DOWN*0.34,Vector3(0.53,0.086,0.12),IVORY)
		6: # Camera
			led.box(p,Vector3(0.88,0.54,0.11),tint)
			led.box(p+Vector3(-0.18,0.31,0),Vector3(0.27,0.12,0.10),IVORY)
			b.piston(p+Vector3.BACK*0.066,0.21,0.055,RUBBER,FRONT)
			led.piston(p+Vector3.BACK*0.11,0.14,0.045,IVORY,FRONT)
		7: # Pennant
			led.box(p+Vector3.LEFT*0.36,Vector3(0.082,0.79,0.071),IVORY)
			for j in 4:
				led.box(p+Vector3(-0.23+0.18*j,0.143,0),Vector3(0.18,0.46-0.108*j,0.084),tint)
