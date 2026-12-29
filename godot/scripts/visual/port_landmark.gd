extends Node3D
## A trackside industry at the west hairpin, on the outside of the barriers.
## All moving parts are keyed to the same clock as the city race.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const DARK := Color("162338")
const IRON := Color("576e85")
const EDGE := Color("c4d7e3")
const AXLE := Vector3(PI*0.5,0,0)
const NAMES := ["Creuset","Héliostat","Trépan","Anneaux","Pétales","Aérogénérateur","Roue à aubes","Presse"]
var joint := Node3D.new()
var rotor := Node3D.new()
var _region := 0

func _ring(b: Batch, radius: float, z: float, width: float, color: Color, step := 1) -> void:
	for i in range(0,40,step):
		var a := i*TAU/40.0
		b.box(Vector3(sin(a)*radius,cos(a)*radius,z),Vector3(radius*0.161,width,width),color,Vector3(0,0,-a))

func build(port: Dictionary) -> void:
	_region = port.index
	name = NAMES[_region]
	position = Vector3(-55.5,0,6)
	scale = Vector3.ONE*1.27
	rotation.y = PI*0.5
	var accent := Color(port.color)
	var frame := Batch.new()
	var lit := Batch.new()
	var body := Batch.new()
	var lamps := Batch.new()
	add_child(joint)
	joint.add_child(rotor)
	joint.position.y = 11.6
	frame.piston(Vector3(0,-1.1,0),5.0,6.4,DARK,Vector3.ZERO,0.82)
	for side: int in [-1,1]:
		var pad := Vector3(side*3.1,0,-1.85)
		frame.piston(pad+Vector3.UP*5.4,0.93,13.2,IRON,Vector3.ZERO,0.55)
		for j in 6:
			frame.piston(pad+Vector3.UP*(j*1.76+2.38),0.89-j*0.05,0.23,DARK)
			lit.piston(pad+Vector3.UP*(j*1.76+2.58),0.87-j*0.05,0.088,accent)
		frame.box(Vector3(side*2.28,7.77,-2.14),Vector3(0.52,9.3,0.68),EDGE,Vector3(0,0,side*0.48))
	frame.box(Vector3(0,11.6,-2.02),Vector3(8.7,1.56,1.4),DARK)
	frame.piston(Vector3(0,11.6,-0.98),1.04,2.1,IRON,AXLE)
	frame.piston(Vector3(0,2.4,0),4.6,0.64,IRON)
	lit.piston(Vector3(0,2.82,0),4.52,0.12,accent)
	match _region:
		0: # Pivoting refractory pot and open pouring lip
			body.piston(Vector3.ZERO,2.36,5.6,DARK,Vector3.ZERO,1.42)
			for k in 6:
				body.piston(Vector3.UP*(k-2.5),2.65+0.18*k,0.23,IRON)
				lamps.piston(Vector3.UP*(k-2.36),2.59+0.18*k,0.08,accent)
			lamps.piston(Vector3.UP*2.85,3.2,0.14,Color("ffea7e"))
			body.box(Vector3(3.55,2.41,0),Vector3(2.2,0.6,2.25),IRON,Vector3(0,0,-0.16))
			lamps.box(Vector3(3.66,2.74,0),Vector3(2.14,0.085,1.55),accent,Vector3(0,0,-0.16))
		1: # Discrete mirrors around a solar receiver
			for i in range(-4,5):
				for j in range(-3,4):
					if i*i+j*j>18: continue
					var p := Vector3(i*1.5,j*1.52,0.05*(i*i+j*j))
					body.box(p,Vector3(1.43,1.45,0.12),Color("488ee8").lerp(EDGE,0.14*posmod(j*3+i,5)),Vector3(-j*0.08,i*0.08,0))
			for s: int in [-1,1]:
				body.box(Vector3(s*1.83,0,1.84),Vector3(0.17,0.19,4.81),IRON,Vector3(0,-s*0.9,0))
			lamps.dome(Vector3(0,0,3.45),Vector3.ONE*0.74,accent)
		2: # Ice auger
			body.piston(Vector3.ZERO,2.1,11.0,IRON)
			for i in 56:
				var a := i*0.36
				var p := Vector3(2.52*cos(a),i*0.18-5.0,2.52*sin(a))
				body.box(p,Vector3(2.21,0.47,1.22),EDGE,Vector3(0,-a,0))
				lamps.box(p+Vector3.UP*0.34,Vector3(1.8,0.09,1.21),accent,Vector3(0,-a,0))
			body.piston(Vector3.DOWN*6.37,0.25,1.83,EDGE,Vector3.ZERO,9.0)
		3: # Counter-rotating gimbals
			_ring(body,6.05,0,0.54,IRON)
			_ring(lamps,6.05,0.33,0.23,accent,2)
			var inner := Batch.new()
			_ring(inner,4.31,0,0.46,EDGE)
			inner.piston(Vector3.ZERO,0.22,8.52,DARK)
			inner.mount(joint,"Cardan",Batch.coating())
			lamps.dome(Vector3.ZERO,Vector3.ONE*1.81,accent)
		4: # Suspended seed pods, leaf membranes and irrigation pipe
			body.piston(Vector3.ZERO,0.68,7.5,IRON)
			for i in 8:
				var a := i*TAU/8
				var p := Vector3(cos(a),0,sin(a))
				body.box(p*3,Vector3(5.83,0.27,0.5),DARK,Vector3(0,-a,0.14))
				body.dome(p*4.92+Vector3.UP*0.99,Vector3(1.51,2.61,1.51),Color("408f62") if i%2==0 else Color("94cf44"))
				lamps.piston(p*4.92,1.53,0.18,accent)
				body.dome(p*4.92-Vector3.UP*1.31,Vector3(1.31,0.94,1.31),IRON)
		5: # Swept turbine with navigation lights
			for i in 3:
				var a := i*TAU/3.0
				for j in 6:
					var v := Vector3(0.038*j*j,1.2+j*1.22,0).rotated(Vector3.BACK,a)
					body.box(v,Vector3(1.51-0.18*j,1.37,0.33),EDGE,Vector3(0,0,a-j*0.052))
					if j==5: lamps.box(v+Vector3.BACK*0.19,Vector3(0.58,0.72,0.13),accent,Vector3(0,0,a-j*0.052))
			body.dome(Vector3.ZERO,Vector3(1.38,1.38,2.38),IRON)
			lamps.dome(Vector3.BACK*2.1,Vector3.ONE*0.58,accent)
		6: # A tidal wheel with staggered buckets
			for z: float in [-1,1]: _ring(body,5.4,z,0.43,IRON)
			_ring(lamps,5.39,1.26,0.16,accent)
			for i in 16:
				var a := i*TAU/16
				var radial := Vector3(sin(a),cos(a),0)
				body.box(radial*5.62,Vector3(0.24,2.12,2.34),EDGE,Vector3(0,0,0.38-a))
				if i%2==0: body.box(radial*2.76,Vector3(0.4,5.5,0.8),IRON,Vector3(0,0,-a))
				lamps.box(radial*5.21,Vector3(0.18,0.56,2.44),accent,Vector3(0,0,0.38-a))
			body.piston(Vector3.ZERO,1.2,3.22,DARK,AXLE)
		7: # Twin geothermal rams
			for s: int in [-1,1]:
				frame.piston(Vector3(s*2.4,5.4,0),1.78,5.2,IRON)
				body.piston(Vector3(s*2.4,-1.44,0),1.44,10.64,EDGE)
				for i in 7: lamps.piston(Vector3(s*2.4,i*0.53,0),1.53,0.21,accent)
			body.box(Vector3.UP*4,Vector3(9.9,2.31,4.0),DARK)
			lamps.box(Vector3(0,4.21,2.05),Vector3(8.89,0.32,0.17),accent)
	frame.mount(self,"Infrastructure",Batch.coating())
	lit.mount(self,"Balisage",Batch.coating(true))
	body.mount(rotor,"Mécanisme",Batch.coating())
	lamps.mount(rotor,"Balises mobiles",Batch.coating(true))

func present(t: float) -> void:
	match _region:
		0: rotor.rotation.z = -0.56*(sin(t*0.46)+1.0)
		1: rotor.rotation.x = -0.46+0.24*sin(t*0.17)
		2: rotor.rotation.y = -0.94*t
		3:
			joint.rotation.y = 0.39*t
			rotor.rotation = Vector3(0.56*t,-0.78*t,0)
		4: rotor.rotation.y = 0.13*t
		5: rotor.rotation.z = 0.83*t
		6: rotor.rotation.z = -0.24*t
		7: rotor.position.y = 1.65*sin(t*1.2)
