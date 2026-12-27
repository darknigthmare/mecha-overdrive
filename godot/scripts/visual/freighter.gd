extends "res://scripts/visual/scenery_fabrication.gd"
## Built as one indexed hull plus a pair of replaceable engine beds and
## their rotors. Local -Z is forward. Base airframe 16 m by 23 m.
const SWATCH := ["4e979b","ebe3ce","ef6a17","46414a","b0d44a","3884ec"]
const STRIPE := ["e59927","cc3826","e3eff8","ffb333","e4e6d3","ffb32e"]
const X := Vector3(PI*0.5,0,0)
const INK := Color("172337")
var hull := _metal(INK)
var plate := _metal(Color("767c88"))
var white := _metal(Color("eee7d6"))
var hot := _light(Color("ff7e2a"))
var glass := _light(Color("4fe8ff"))



# Double-chine bridge. Each horizontal section shares the same clipped
# planform. Hard edges receive their own normal along the armoured sill.
func _chine(lo: Vector4, hi: Vector4, tint: Color, cut: float) -> void:
	var a := _section(lo,cut)
	var b := _section(hi,cut)
	for i in 8:
		var j := (i+1)%8
		var n := (a[j]-a[i]).cross(b[i]-a[i]).normalized()
		for corner: Vector3 in [a[i],b[i],b[j],a[j]]:
			_tool.set_normal(n)
			_tool.set_color(tint)
			_tool.set_uv(Vector2(corner.x+corner.z,corner.y)*0.25)
			_tool.add_vertex(corner)
		for index: int in [0,1,2,2,3,0]:
			_tool.add_index(_count+index)
		_count+=4


func _section(c: Vector4, bevel: float) -> PackedVector3Array:
	var width:=c.x
	var y:=c.y
	var z:=c.z
	var back:=c.w
	return PackedVector3Array([
		Vector3(width-bevel,y,z),Vector3(-width+bevel,y,z),
		Vector3(-width,y,z+bevel),Vector3(-width,y,back-bevel),
		Vector3(-width+bevel,y,back),Vector3(width-bevel,y,back),
		Vector3(width,y,back-bevel),Vector3(width,y,z+bevel)])


func hull_mesh(region: int) -> ArrayMesh:
	var skin := _metal(Color(SWATCH[region]))
	var stripe := _metal(Color(STRIPE[region]))
	# A stepped keel, a suspended bridge, recessed window band and sunshades.
	box(Vector3(0,-1.45,0),Vector3(6.7,1.7,20.2),hull)
	box(Vector3(0,-2.36,0),Vector3(4.8,0.42,16.3),plate)
	box(Vector3(0,0,1.8),Vector3(8.6,1.63,16.7),skin)
	box(Vector3(0,0.83,1.8),Vector3(8.8,0.49,16.9),hull)
	var sill:=Vector4(3.12,-2.14,-9.6,-4.58)
	var keel:=Vector4(3.73,-1.7,-10.26,-4.42)
	var shell:=Vector4(4.06,1.31,-11.34,-4.54)
	var brow:=Vector4(4.23,1.52,-11.65,-4.5)
	var roof:=Vector4(4.42,2.83,-11.97,-4.65)
	_chine(sill,keel,plate,0.98)
	_chine(keel,shell,skin,0.98)
	_chine(shell,brow,stripe,0.98)
	_chine(brow,roof,hull,0.98)
	_chine(roof,Vector4(4.29,3.14,-11.62,-4.54),plate,0.98)
	_chine(Vector4(4.29,3.14,-11.62,-4.54),Vector4(3.35,3.48,-10.8,-5.22),skin,0.98)
	box(Vector3(0,3.4,-7.93),Vector3(5.43,0.16,4.52),skin)
	box(Vector3(0,3.34,-8.13),Vector3(4.51,0.25,5.39),skin)
	box(Vector3(0,-2.1,-7.1),Vector3(4.32,0.15,4.9),hull)
	box(Vector3(0,3.59,-8.2),Vector3(3.32,0.21,2.46),plate)
	for j in 5:
		box(Vector3((j-2)*1.285,2.18,-11.865),Vector3(1.13,0.78,0.116),glass,Vector3(-0.234,0,0))
		box(Vector3((j-2)*1.285,2.47,-11.99),Vector3(1.13,0.138,0.107),_light(Color("c5fcff")),Vector3(-0.234,0,0))
	box(Vector3(0,0.04,-10.96),Vector3(2.84,1.42,0.25),plate,Vector3(-0.34,0,0))
	for i in 6:
		box(Vector3(0,-0.45+i*0.19,-10.95-i*0.07),Vector3(2.53,0.091,0.28),hull,Vector3(0.35,0,0))
	for j in 10:
		box(Vector3((j-4.5)*0.28,3.695,-8.2),Vector3(0.14,0.082,2.19),hull)
	for i in 6:
		box(Vector3(0,-2.62,-6.7+2.55*i),Vector3(3.19,0.2,0.66),hull)
		box(Vector3(0,-2.75,-6.7+2.55*i),Vector3(2.84,0.08,0.32),hot)
	# Twin ramp cheeks and recessed, fully armoured cargo door.
	box(Vector3(0,0.26,10.43),Vector3(6.8,4.7,0.57),hull)
	for j in 7:
		box(Vector3(0,-1.33+0.52*j,10.75),Vector3(5.5,0.42,0.14),plate)
	for side: int in [-1,1]:
		box(Vector3(side*4.03,0.4,-7.5),Vector3(0.45,2.31,4.5),stripe,Vector3(0,0,-0.14*side))
		for j in 3:
			box(Vector3(side*4.35,2.13,-9.96+1.23*j),Vector3(0.16,0.78,1.02),glass,Vector3(0,0,-side*0.161))
		box(Vector3(side*3.86,2.15,-11.36),Vector3(1.18,0.83,0.14),glass,Vector3(-0.231,-0.785*side,0))
		for j in 2:
			box(Vector3(side*(2.04+0.54*j),0.58,-11.31),Vector3(0.41,0.33,0.42),hull,Vector3(-0.27,0,0))
			box(Vector3(side*(2.04+0.54*j),0.58,-11.51),Vector3(0.32,0.23,0.14),_light(Color("ffd99b")),Vector3(-0.27,0,0))
		box(Vector3(side*2.53,-0.22,-11.04),Vector3(1.35,0.59,0.31),stripe,Vector3(-0.34,0,0))
		for i in 3:
			box(Vector3(side*(2.18+0.39*i),-0.18,-11.28),Vector3(0.16,0.49,0.18),hull,Vector3(-0.34,0,-side*0.4))
		for i in 4:
			box(Vector3(side*4.41,0.92,-9.1+i*0.39),Vector3(0.14,0.92,0.19),plate,Vector3(-0.21,0,0))
		box(Vector3(side*3.55,0.24,10.68),Vector3(1.4,4.72,0.85),skin)
		box(Vector3(side*3.61,1.18,11.19),Vector3(0.26,1.81,0.16),hot)
		box(Vector3(side*3.40,0,-10.05),Vector3(0.84,0.43,0.59),glass)
		box(Vector3(side*2.7,-1.64,-10.32),Vector3(1.28,1.16,1.83),plate,Vector3(-0.4,0,0))
		for i in 3:
			box(Vector3(side*1.35,-0.98+0.98*i,10.97),Vector3(2.61,0.28,0.12),stripe if i==1 else white,Vector3(0,0,-0.31*side))
			box(Vector3(side*4.17,0.24,-3.3+5.25*i),Vector3(1,1.73,2.9),stripe)
			box(Vector3(side*4.2,0.22,-1.7+5.25*i),Vector3(0.59,1.41,0.35),white)
		for j in 5:
			box(Vector3(side*3.99,2.25,-4+3.46*j),Vector3(0.2,2.49,0.16),hull)
		box(Vector3(side*3.99,3.41,2.9),Vector3(0.16,0.16,14.2),plate)
		box(Vector3(side*2.68,4.44,-7.22),Vector3(0.13,2.52,0.13),hull)
		box(Vector3(side*2.68,5.72,-7.22),Vector3(0.27,0.17,0.27),hot)
	# Identical mounts carry six distinct industrial payloads.
	if region==0:
		for j in 3:
			box(Vector3(0,2.24,4*j-2.03),Vector3(7,2.4,3.84),stripe)
			var anchor:=Vector3(0,5.52,4*j-1.6)
			box(anchor,Vector3(8.85,4.49,0.17),hull,Vector3(-0.42,0,0))
			for k in 5:
				box(anchor+Vector3((k-2)*1.72,-0.06,-0.12),Vector3(1.62,4.17,0.12),_metal(Color("183c70")),Vector3(-0.42,0,0))
				box(anchor+Vector3((k-2)*1.72,0.05,0.13),Vector3(1.57,3.9,0.09),_metal(Color("1d3861")),Vector3(-0.42,0,0))
	elif region in [1,5]:
		sides=21
		for j in 2:
			var center:=Vector3(0,3.72,j*6.82-0.8)
			_drum(center,2.8,6.43,white if region==1 else _metal(Color("692e8d")),X)
			for k: int in [-1,1]:
				_drum(center+Vector3.BACK*k*2.72,2.93,0.58,stripe,X)
				_drum(center+Vector3.BACK*k*3.27,2.54,0.14,plate,X)
				_drum(center+Vector3.BACK*k*3.42,1.3,0.23,hull,X)
			if region==5:
				for k in 8:
					_drum(center+Vector3.BACK*(k-3.5)*0.6,2.835,0.123,_light(Color("ea87ff")),X)
	elif region==4:
		for j in 3:
			var pod:=Vector3(0,2.9,-1.8+4.35*j)
			dome(pod,Vector3(3.43,2.96,2.1),_metal(Color("e5a331")))
			dome(pod+Vector3.UP*1.28,Vector3(2.39,1.94,1.52),_light(Color("ffe77c")))
		for j in 4:
			for k in 6:
				var theta:=PI*(k+0.5)/6
				box(Vector3(3.8*cos(theta),2.64+4.29*sin(theta),-4.1+j*4.51),Vector3(0.27,2.49,0.39),skin,Vector3(0,0,theta))
		box(Vector3(0,6.67,2.61),Vector3(0.39,0.39,13.71),white)
	else:
		sides=6
		for j in 11:
			var pt:=Vector3((j%3-1)*1.75,2.49,-2.38+floorf(j/3.0)*3.02)
			var tint:=Color("54aeef") if region==2 else Color("b24119")
			_drum(pt,1.91,3.35+sin(j)*1.69,_metal(tint),Vector3(0.38,0,sin(j)*0.46),0.64)
			_drum(pt+Vector3.UP*0.97,1.37,3.61,_light(Color("65d9ff") if region==2 else Color("ff672a")),Vector3(-0.27,j,0.44),0.22)
		for side: int in [-1,1]:
			box(Vector3(3.42*side,2.35,2.82),Vector3(0.58,2.55,13.45),plate)
	return _tool.commit()

# The six fan ducts share geometry, while the port and starboard banks
# bank separately and the two impellers spin in opposite directions.
func engine_bed(region: int) -> ArrayMesh:
	sides=21
	var skin:=_metal(Color(SWATCH[region]))
	var stripe:=_metal(Color(STRIPE[region]))
	box(Vector3(0,0.2,0),Vector3(1.75,1.18,13.3),hull)
	for i in 3:
		var p:=Vector3(0,0,5.75*(i-1))
		_drum(p,2.01,5.3,hull,X,0.91)
		_drum(p+Vector3.FORWARD*0.49,2.08,3.8,skin,X)
		_drum(p+Vector3.BACK*1.41,2.0,0.51,stripe,X)
		_drum(p+Vector3.FORWARD*1.64,2.15,0.34,plate,X)
		for j in 8:
			var a:=TAU*j/8.0+0.3927
			box(p+Vector3(2.10*cos(a),2.10*sin(a),0),Vector3(0.134,0.26,4.76),plate,Vector3(0,0,a))
			box(p+Vector3(2.14*cos(a),2.14*sin(a),-2.17),Vector3(0.17,0.32,0.25),stripe,Vector3(0,0,a))
		_drum(p+Vector3.BACK*2.67,1.66,0.23,hot,X)
		_drum(p+Vector3.FORWARD*2.68,1.85,0.23,plate,X)
		_drum(p+Vector3.FORWARD*2.83,1.61,0.16,hull,X)
		_drum(p+Vector3.BACK*2.85,1.23,0.17,hull,X)
		box(p+Vector3.UP*2.0,Vector3(0.65,0.23,2.47),white)
		box(p+Vector3.DOWN*2.03,Vector3(0.86,0.36,2.49),hot)
	return _tool.commit()


func impeller() -> ArrayMesh:
	sides=16
	_drum(Vector3.ZERO,0.65,0.46,plate,X,0.78)
	_drum(Vector3.FORWARD*0.247,0.47,0.28,hot,X,1.13)
	for i in 10:
		var yaw:=TAU*i/10.0
		box(Vector3.RIGHT.rotated(Vector3.BACK,yaw),Vector3(1.04,0.215,0.225),plate,Vector3(0,0,yaw+0.29))
	_drum(Vector3.BACK*0.29,0.32,0.23,hot,X,0.29)
	return _tool.commit()
