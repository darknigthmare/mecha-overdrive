extends RefCounted

## Each workplace has a 4.24 × 3.42 m footprint, including its operator.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const STEEL := Color("637790")
const DARK := Color("1b2836")
const IVORY := Color("d2dde4")
const AMBER := Color("ffbf43")

static func workshop(room: Node3D, port: Dictionary, index: int) -> void:
	var body := Batch.new()
	var lit := Batch.new()
	var c: Color = port.color
	body.box(Vector3(0,0.07,0),Vector3(4,0.14,3.2),DARK)
	body.box(Vector3(0,0.59,1.27),Vector3(3.64,1.04,0.7),STEEL)
	body.box(Vector3(0,1.09,1.27),Vector3(3.9,0.13,0.84),DARK)
	lit.box(Vector3(0,0.86,1.63),Vector3(3.45,0.07,0.04),c)
	for s: float in [-1,1]:
		var post := Vector3(1.59*s,0,-0.65)
		match port.id:
			"foundry":
				body.piston(post+Vector3.UP*2.35,0.41,4.7,STEEL)
				body.piston(post+Vector3.UP*3.48,0.54,1.58,DARK)
				for k in 6:
					lit.piston(post+Vector3.UP*(2.88+0.24*k),0.56,0.09,c)
				body.piston(post+Vector3.UP*4.85,0.45,0.82,STEEL,Vector3.ZERO,0.67)
				lit.piston(post+Vector3.UP*5.26,0.26,0.053,AMBER)
			"dunes":
				for z: float in [-0.62,1.68]:
					body.piston(post+Vector3(0,1.6,z),0.08,3.2,Color("643e25"))
				var cloth := Color("c64331") if index%2 else Color("18908b")
				for k in 8:
					var cloth_color := cloth if k%2 else Color("ffdf9a")
					body.box(Vector3(s*0.99,3.55,-1.34+k*0.405),Vector3(2.2,0.116,0.43),cloth_color,Vector3(0,0,-0.38*s))
					body.box(Vector3(s*1.94,3.05,-1.34+k*0.405),Vector3(0.13,0.39,0.4),cloth_color)
				for k in 3:
					body.piston(Vector3((0.71+0.39*k)*s,1.39,1.27),0.165,0.47,IVORY if k==1 else c)
					lit.piston(Vector3((0.71+0.39*k)*s,1.48,1.27),0.171,0.06,Color("72ffdc"))
			"glacier":
				body.box(post+Vector3.UP*1.76,Vector3(0.55,3.52,0.77),IVORY)
				lit.box(post+Vector3(0,1.76,0.4),Vector3(0.12,3,0.024),c)
				body.piston(post+Vector3.UP*4.13,0.57,1.29,STEEL)
				for j in 5:
					body.piston(post+Vector3.UP*(4.84+0.19*j),0.53-j*0.084,0.18,c,Vector3(0,0,0.16*s),0.75)
				body.box(Vector3(1.08*s,1.38,1.3),Vector3(0.61,0.46,0.4),c.lightened(0.26),Vector3(0,0.25,0))
			"orbital":
				body.piston(post+Vector3.UP*1.62,0.16,3.24,IVORY)
				body.piston(post+Vector3.UP*2.8,0.42,0.86,DARK)
				lit.piston(post+Vector3.UP*3.02,0.44,0.14,c)
				body.box(Vector3(1.02*s,1.48,1.37),Vector3(1,0.59,0.09),DARK,Vector3(-0.2,0,0))
				for k in 3: lit.box(Vector3(1.02*s,1.35+0.13*k,1.46),Vector3(0.71-0.09*k,0.051,0.042),c)
			"canopy":
				body.piston(post+Vector3.UP*1.8,0.4,3.6,Color("745335"),Vector3.ZERO,0.64)
				for k in 9:
					var a := k*2.4
					body.box(post+Vector3(sin(a)*0.43,2.88+0.15*k,cos(a)*0.43),Vector3(0.67,0.16,2.19),c.darkened(0.24+k*0.04),Vector3(-0.27,a,0))
					lit.dome(post+Vector3(sin(a)*0.44,2.69+0.11*k,cos(a)*0.44),Vector3.ONE*0.082,AMBER)
				body.piston(Vector3(1.21*s,1.38,1.27),0.32,0.47,Color("b56542"))
				body.dome(Vector3(1.21*s,1.63,1.27),Vector3(0.42,0.18,0.4),c)
			"tempest":
				var h := 4.6+0.47*s
				body.piston(post+Vector3.UP*h/2,0.14,h,DARK)
				for k in 6:
					body.box(post+Vector3.UP*(2.52+0.25*k),Vector3(1.04,0.18,0.68),STEEL)
					lit.box(post+Vector3(0,2.51+0.25*k,0.349),Vector3(0.87,0.062,0.07),c if k%2 else Color("61e6ff"))
				lit.piston(post+Vector3.UP*h,0.097,1.35,c)
			"abyss":
				body.piston(post+Vector3.UP*1.61,0.48,3.22,DARK)
				lit.dome(post+Vector3.UP*2.89,Vector3(0.45,0.86,0.45),c)
				for j in 5: body.piston(post+Vector3.UP*(0.37+j*0.46),0.52,0.085,IVORY)
				body.piston(post+Vector3.UP*3.59,0.55,0.19,STEEL)
			"caldera":
				body.box(post+Vector3.UP*2.51,Vector3(0.73,5.02,0.91),DARK)
				for k in 3:
					lit.box(post+Vector3(0,1.1+k*1.23,0.46),Vector3(0.4,0.92,0.075),c)
				var tray := Vector3(1.22*s,1.14,1.28)
				body.piston(tray+Vector3.UP*0.23,0.27,0.46,DARK,Vector3.ZERO,1.34)
				lit.piston(tray+Vector3.UP*0.47,0.32,0.042,AMBER)
	if port.id=="orbital":
		for k in 24:
			var a := k*TAU/24
			lit.box(Vector3(1.54*sin(a),2.65+1.54*cos(a),-0.63),Vector3(0.4,0.082,0.14),c,Vector3(0,0,-a))
	elif port.id=="caldera":
		body.box(Vector3(0,4.5,-0.64),Vector3(3.5,0.97,1.46),STEEL)
		body.piston(Vector3(0,3.52,-0.64),0.46,1.42,IVORY)
		body.box(Vector3(0,2.89,-0.64),Vector3(1.95,0.32,1.15),DARK)
	body.mount(room,"Métier",Batch.coating())
	lit.mount(room,"Indicateurs",Batch.coating(true))

static func horizon(parent: Node3D, port: Dictionary, body: Batch, lit: Batch) -> void:
	var id := String(port.id)
	var c: Color = port.color
	var base := Color(GameDatabase.get_track(id).palette.ground)
	body.box(Vector3(78,-12,-29),Vector3(82,0.65,149),base)
	for i in 12:
		var y := 5.3+3.1*cos(2.44*i)
		var x := 31.0+8.31*i
		var p := Vector3(x,0,-108.0-6.1*sin(i*1.7))
		var q := Vector3(105+3*sin(i),0,24-i*4.12)
		for edge: Vector3 in [p,q]:
			match id:
				"foundry":
					body.piston(edge-Vector3.UP,2.24,15+y,DARK)
					for k in 5: lit.piston(edge+Vector3.UP*(y*0.5+k),2.32,0.27,c)
				"dunes":
					body.dome(edge-Vector3.UP*8.6,Vector3(10,9+y,11),Color("bf784d").lightened(0.13*sin(i)))
				"glacier":
					body.box(edge-Vector3.UP,Vector3(4.7,13+2*y,3.1),c.lerp(IVORY,i/17.0),Vector3(0,0.42*i,0.3*sin(i)))
				"canopy":
					body.piston(edge-Vector3.UP*2,1.72,22,Color("5f462f"))
					for k in 3:
						body.dome(edge+Vector3(2.6*cos(k*TAU/3),5+y*0.57+k*2,2.6*sin(k*TAU/3)),Vector3(5,3.7,5),c.darkened(0.66-k*0.092))
				"tempest":
					body.box(edge+Vector3.UP*y,Vector3(4.5,25+y,4.5),DARK)
					for k in 12:
						lit.box(edge+Vector3.UP*(y-7.5+1.48*k),Vector3(4.53,0.23,4.53),c if i%2 else Color("53c3ff"))
				"abyss":
					for k in 4:
						body.piston(edge+Vector3(k,-6,0),0.41,10+y,c.darkened(0.52),Vector3(0,0,sin(k+i)*0.33),0.57)
						lit.dome(edge+Vector3(0.47*k,0.76*y+k,0),Vector3.ONE*(0.12+0.08*k),c)
				"caldera":
					body.piston(edge,3.16,18+y,DARK,Vector3(0,0,sin(i)*0.14),1.42)
					body.piston(edge+Vector3.UP*7,3.17,9.5,DARK,Vector3.ZERO,0.82)
	if id in ["foundry","caldera"]:
		lit.box(Vector3(80,-7.2,-28),Vector3(72,0.36,134),Color("d53819"))
		for i in 23:
			lit.box(Vector3(55+i*2,-6.98,2*sin(i)),Vector3(0.41,0.077,57),AMBER,Vector3(0,0.23*sin(i),0))
		if id=="caldera":
			# Leave room for the high camera even above the descending ramp.
			body.box(Vector3(80,25,-34),Vector3(76,4,126),DARK)
			for i in 17:
				body.piston(Vector3(51+i*3.1,18.3,-42+3*sin(i)),1.28,12+2*sin(2.34*i),DARK,Vector3.ZERO,2.43)
	elif id in ["abyss","orbital"]:
		_glass(parent,c)
		for i in 6:
			var x := 61.3+5.52*i
			body.box(Vector3(x,3,-22.27),Vector3(0.19,6,0.18),STEEL)
			lit.box(Vector3(x,5.2,-22.17),Vector3(0.24,0.52,0.19),c)
		body.box(Vector3(75,6.12,-22.25),Vector3(29,0.23,0.43),STEEL)
		if id=="orbital":
			lit.dome(Vector3(88,16,-89),Vector3.ONE*21,c.darkened(0.34))
			lit.dome(Vector3(96,19,-86),Vector3.ONE*21,c.darkened(0.63))
			for i in 142:
				lit.box(Vector3(70+54*sin(51.3*i),-11+fposmod(i*1.41,46.6),-101),Vector3.ONE*0.11,IVORY)
		else:
			for i in 48:
				var pos := Vector3(43+72*fposmod(i*0.622,1),2+7*sin(0.73*i),-62+6*sin(3.87*i))
				body.dome(pos,Vector3(1.16,0.36,0.41),c.darkened(0.32))
				body.box(pos+Vector3(1.2,0,0),Vector3(0.54,0.61,0.14),c,Vector3(0,0,0.67))

static func _glass(parent: Node3D, c: Color) -> void:
	var glass := Batch.new()
	glass.box(Vector3(75,3,-22.26),Vector3(28,6,0.042),c)
	var mat := Batch.coating(true)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1,1,1,0.096)
	glass.mount(parent,"Baie panoramique",mat)
