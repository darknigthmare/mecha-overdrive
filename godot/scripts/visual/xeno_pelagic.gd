extends "res://scripts/visual/xeno_sculpt.gd"
## Six buoyant pilots. All articulated pieces use local pivots. There are no
## per-frame mesh updates. For the cockpit the sculptor bakes the resting pose.
const ALLOY := Color("394852")
const EDGE := Color("c2c3ad")
const GOLD := Color("f4bd63")
var _float: Node3D
var _root_y := 0.0
var _fans: Array[Node3D] = []
var _fins: Array[Node3D] = []
var _feelers: Array[Node3D] = []
var _organ: Node3D


func sculpt() -> void:
	match species:
		12: _manta()
		13: _nautilus()
		14: _medusa()
		15: _aster()
		16: _school()
		17: _dragon()
	_root_y = _float.position.y


func animate(t: float, pace: float, work: float, radio: float) -> void:
	if compact: return
	# Leave wing frequency continuous when changing speed. Work brings the
	# sensitive part towards the console instead of rescaling the whole body.
	var buoyancy := sin(t*1.72)
	_float.position.y = _root_y+buoyancy*(0.024+pace*0.022)*(1.0-0.8*work)
	match species:
		12: _fin_stroke(t,pace,work,radio)
		13: _grasp(t,pace,work,radio)
		14: _pump(t,pace,work,radio)
		15: _spread(t,pace,work,radio)
		16: _orbit(t,pace,work,radio)
		17: _steer(t,pace,work,radio)


# Eïra. Span stations describe a swept pectoral fin. The points defining
# the leading edge, fringe and scale markings follow the same cambered foil.
func _wing_point(side: float, u: float, v: float) -> Vector3:
	var z := -0.37+0.54*pow(u,1.34)
	var chord := 0.056+0.717*pow(1.0-u,0.78)
	var arc := 0.106*sin(u*TAU)-0.161*v*u+0.241*pow(u,5.0)
	return Vector3(side*0.90*u,arc+0.115*sin(v*PI)*(1.0-u),z+chord*v)


func _wing(side: float) -> void:
	var spar := joint(_float,Vector3(side*0.131,0,0))
	_fans.append(spar)
	var n := 5 if compact else 13
	var top: Array = []
	var keel: Array = []
	for row in (3 if compact else 7):
		var v := float(row)/(3.0 if compact else 7.0)
		var rear := float(row+1)/(3.0 if compact else 7.0)
		var near: Array = []
		var far: Array = []
		for i in n+1:
			var u := float(i)/n
			near.append(_wing_point(side,u,v))
			far.append(_wing_point(side,u,rear))
		var ink := Color("1d3255").lerp(Color("101d2e"),v)
		foil(spar,near,far,ink,SKIN,0.003*side)
		if row==0: top = near
		keel = far
	var weights: Array = []
	for i in n+1: weights.append(lerpf(0.054,0.009,float(i)/n))
	tube(spar,top,weights,Color("284454"),PLATE)
	tube(spar,keel,weights.map(func(r: float) -> float: return 0.32*r),Color("879d99"),VEIL,6)
	if compact: return
	for i in 12:
		var u := (float(i)+1.0)/13.0
		var line: Array = []
		var width: Array = []
		for k in 6:
			line.append(_wing_point(side,u,0.04+0.19*k))
			width.append(lerpf(0.0075,0.002,float(k)/5.0))
		tube(spar,line,width,Color("476474"),SKIN,5)
		var root := _wing_point(side,u,0.94)
		var tip := root+Vector3(-0.018*side,-0.068,0.077+0.124*(1.0-u))
		var adj := _wing_point(side,u+0.067,0.94)
		foil(spar,[root,tip],[adj,tip+Vector3(side*0.017,0,-0.027)],Color("476577"),VEIL,0.006)
		var a := _wing_point(side,u,0.29+0.08*sin(u*11.0))
		var b := _wing_point(side,u+0.017,0.67+0.082*sin(u*14.0))
		orb(spar,a,Vector3(0.015,0.010,0.017)*(1.35-u*0.61),GOLD,Vector3.ZERO,LIGHT)
		orb(spar,b,Vector3(0.009,0.009,0.014),Color("e2be75"),Vector3.ZERO,PLATE)
		for j in 10:
			var q := u+0.026*sin(1.7*i+4.0*j)
			var p := _wing_point(side,q,0.51+0.432*cos(3.43*i+4.15*j))
			var r := 0.004+0.004*absf(sin(i+0.7*j))
			tube(spar,[p-Vector3.UP*0.004,p+Vector3.UP*0.005],[r,r],Color("c39148"),PLATE,5)


func _manta() -> void:
	_float = joint(self,Vector3(0,1.075,0),"Mantle")
	focus = Vector3(0,1.106,-0.404)
	close_size = 0.91
	var navy := Color("132c47")
	orb(_float,Vector3.ZERO,Vector3(0.311,0.151,0.51),navy)
	orb(_float,Vector3(0,-0.078,-0.031),Vector3(0.292,0.112,0.428),Color("abbbab"))
	orb(_float,Vector3(0,-0.078,-0.444),Vector3(0.137,0.028,0.043),Color("12202b"),Vector3.ZERO,DARK)
	# Dorsal radio comb and reinforced root of a bifurcated steering tail.
	foil(_float,[Vector3(0,0.10,0.03),Vector3(0,0.24,0.20),Vector3(0,0.221,0.29)],
		[Vector3(0,0.072,0.18),Vector3(0,0.037,0.388),Vector3(0,0.026,0.47)],Color("547884"),VEIL,0.015)
	var tail := joint(_float,Vector3(0,-0.006,0.35))
	_fins.append(tail)
	tube(tail,[Vector3.ZERO,Vector3(0,0.02,0.204),Vector3(0,0.071,0.349)],[0.103,0.038,0.026],navy,SKIN)
	_organ = joint(_float,Vector3(0,0.065,-0.305))
	orb(_organ,Vector3.ZERO,Vector3(0.059,0.064,0.112),ALLOY,Vector3.ZERO,METAL)
	orb(_organ,Vector3(0,0.038,-0.048),Vector3(0.041,0.038,0.064),accent,Vector3.ZERO,LIGHT)
	for side: float in [-1,1]:
		_wing(side)
		tube(tail,[Vector3(0,0.071,0.34),Vector3(side*0.046,0.132,0.448),Vector3(side*0.156,0.163,0.634)],
			[0.032,0.018,0.003],Color("c49f57"),PLATE,7)
		var fin := joint(_float,Vector3(side*0.12,-0.032,-0.379))
		_feelers.append(fin)
		tube(fin,[Vector3.ZERO,Vector3(side*0.052,-0.052,-0.118),Vector3(side*0.068,-0.029,-0.20),Vector3(side*0.05,0.022,-0.25)],
			[0.065,0.043,0.023,0.012],Color("657e86"),VEIL)
		orb(fin,Vector3(side*0.05,0.024,-0.25),Vector3(0.017,0.024,0.027),GOLD,Vector3.ZERO,LIGHT)
		eye(_float,Vector3(side*0.163,0.045,-0.397),0.047,Color("33a0de"),Vector3(side*0.26,0.12,-1).normalized())
		tube(_float,[Vector3(side*0.30,-0.04,-0.136),Vector3(side*0.216,0.104,-0.14),Vector3(side*0.066,0.147,-0.185),Vector3(0,0.125,-0.198)],
			[0.027,0.028,0.027,0.029],paint,METAL,8)
		if compact: continue
		# Ventrally visible gill arches.
		for i in 5:
			var z := -0.262+i*0.065
			tube(_float,[Vector3(side*0.04,-0.161,z),Vector3(side*0.141,-0.162,z+0.019),Vector3(side*0.237,-0.129,z+0.076)],
				[0.004,0.012,0.002],Color("3c5661"),SKIN,6)


func _fin_stroke(t: float, pace: float, work: float, radio: float) -> void:
	var beat := sin(2.31*t)*(0.16+0.35*pace)+0.086*pace*sin(4.62*t)
	_float.rotation.x = -0.23+0.081*sin(2.31*t-0.48)-0.18*pace-0.11*work
	_fins[0].rotation.y = sin(t*2.31-1.6)*(0.31+0.39*pace)
	for i in 2:
		var side := 2.0*i-1.0
		_fans[i].rotation.z = side*(beat+0.19*work)
		_fans[i].rotation.y = -side*pace*0.23
		_feelers[i].rotation.y = side*(work*0.52+0.12*sin(2.31*t+i)-radio*0.24)
		_feelers[i].rotation.x = 0.08*radio-0.48*work
	_organ.scale.y = 1.0+0.42*radio


# Ulm. A logarithmic coil in the sagittal plane, with widening ribs around
# the last chamber. Its opening is at the forward ventral end.
func _coil(u: float) -> Vector3:
	var a := (u-1.0)*TAU*1.78 + 0.31
	var r := 0.313*exp((u-1.0)*2.09)
	return Vector3(0,-r*sin(a),-r*cos(a))


func _nautilus() -> void:
	_float = joint(self,Vector3(0,1.213,0.017),"Spire")
	focus = Vector3(0,1.015,-0.36)
	close_size = 1.09
	var pearl := Color("e2ccaa")
	var grape := Color("47233d")
	var copper := Color("ab5737")
	var n := 20 if compact else 71
	var curve: Array = []
	var width: Array = []
	for i in n+1:
		var u := float(i)/n
		curve.append(_coil(u))
		width.append(0.046+0.166*pow(u,2.1))
	if compact:
		for i in range(0,n,4):
			tube(_float,curve.slice(i,i+5),width.slice(i,i+5),pearl,PLATE,8)
	else:
		tube(_float,curve,width,pearl,PLATE,18)
	orb(_float,Vector3.ZERO,Vector3(0.214,0.28,0.258),Color("b7774b"),Vector3.ZERO,PLATE)
	var ribs := 8 if compact else 22
	for i in ribs:
		var u := 0.481+0.519*i/(ribs-1.0)
		var tangent := (_coil(u+0.003)-_coil(u-0.003)).normalized()
		var r := 0.046+0.166*pow(u,2.1)
		ring(_float,_coil(u),tangent,r,0.014 if i<ribs-1 else 0.024,copper if i<ribs-1 else paint,PLATE)
		if not compact and i<ribs-1:
			ring(_float,_coil(u+0.005),tangent,r,0.008,Color("d4834a"),PLATE)
	for side: float in [-1,1]:
		var spiral: Array = []
		var ridges: Array = []
		for i in n+1:
			var u := float(i)/n
			var point := _coil(u)
			point.x = side*0.222*sqrt(maxf(0.05,1.0-pow(point.length()/0.39,2.0)))
			spiral.append(point)
			ridges.append(0.006+0.014*u)
		tube(_float,spiral,ridges,Color("f1e0c3"),PLATE,6)
		orb(_float,Vector3(0.216*side,0,0),Vector3(0.021,0.063,0.063),paint,Vector3.ZERO,METAL)
		orb(_float,Vector3(0.236*side,0,0),Vector3(0.011,0.03,0.03),accent,Vector3.ZERO,LIGHT)
		eye(_float,Vector3(0.142*side,-0.211,-0.458),0.042,Color("aa6423"),Vector3(0.28*side,0,-1).normalized())
	orb(_float,Vector3(0,-0.24,-0.342),Vector3(0.209,0.168,0.189),grape)
	_organ = joint(_float,Vector3(0,-0.293,-0.506))
	orb(_organ,Vector3.ZERO,Vector3(0.066,0.038,0.026),ALLOY,Vector3.ZERO,METAL)
	orb(_organ,Vector3(0,0,-0.023),Vector3(0.041,0.008,0.014),accent,Vector3.ZERO,LIGHT)
	for i in 8:
		var side := -1.0 if i%2==0 else 1.0
		var k := floorf(i*0.5)
		var arm := joint(_float,Vector3(side*(0.047+0.029*k),-0.326,-0.423+0.057*k))
		_feelers.append(arm)
		var tip := arm
		if not compact:
			tip = joint(arm,Vector3.ZERO)
			_fins.append(tip)
		var path: Array = []
		var radius: Array = []
		var steps := 7 if compact else 25
		var split := 15
		for j in steps+1:
			var v := float(j)/steps
			var wave := v*6.8+v*v*2.7
			var curl := 0.068*v*sin(wave+k)
			var p := Vector3(side*((0.047+0.044*k)*v+curl), -(0.62-0.049*k)*v+0.148*pow(v,5.0),
				sin(wave+k*0.59)*0.097*v-v*(0.18-0.046*k))
			var r := 0.054-0.051*v
			path.append(p)
			radius.append(r)
			if j==split:
				tube(arm,path,radius,grape.lerp(Color("a66689"),k*0.17),SKIN,8)
				tip.position = p
				path = [p]
				radius = [r]
			if not compact and j%2==1 and j>1:
				var owner3 := tip if j>=split else arm
				var center := p-tip.position if j>=split else p
				orb(owner3,center+Vector3(0,0,-r*0.95),Vector3(r*0.37,r*0.41,r*0.24),Color("996169"))
		if not compact:
			for j in path.size(): path[j] = Vector3(path[j])-tip.position
		tube(tip,path,radius,grape.lerp(Color("a66689"),k*0.17),SKIN,8)


func _grasp(t: float, pace: float, work: float, radio: float) -> void:
	_float.rotation = Vector3(0.055*sin(t*1.89)-0.21*pace,0.08*sin(t*0.7),0.05*cos(t*1.21))
	for i in _feelers.size():
		var side := -1.0 if i%2==0 else 1.0
		var u := sin(2.4*t+i*1.7)
		var reach := work*(0.85 if i<2 else 0.36)
		_feelers[i].rotation.x = 0.16*u-0.82*pace+reach
		_feelers[i].rotation.z = side*(0.08+0.18*u+0.18*floorf(i*0.5)+0.19*radio)
		_fins[i].rotation.x = 0.23*sin(2.4*t+i*1.7-0.75)+work*(0.68+0.32*u)
		_fins[i].rotation.z = -side*work*(0.31+0.18*u)
	_organ.scale = Vector3.ONE*(1.0+0.32*radio)


# Voa. The scalloped bell is an open cup with opaque iridescent lamellae.
# The vermilion organ beneath remains exposed from every steering angle.
func _cup(a: float, u: float) -> Vector3:
	var r := 0.451*sin(u*1.76)+0.018*cos(a*10.0)*u*u
	return Vector3(r*sin(a),0.313*cos(u*1.76)+0.030*cos(a*10.0)*u*u*u,r*cos(a))


func _medusa() -> void:
	_float = joint(self,Vector3(0,1.36,0),"Bell")
	focus = Vector3(0,1.218,-0.116)
	close_size = 1.21
	var tide := Color("1b4051")
	var mist := Color("74bbc4")
	var coral := Color("e45f49")
	_organ = joint(_float,Vector3(0,-0.134,0))
	orb(_organ,Vector3.ZERO,Vector3(0.224,0.184,0.225),coral,Vector3.ZERO,GLASS)
	orb(_organ,Vector3(0,-0.123,0),Vector3(0.141,0.097,0.142),Color("f69058"),Vector3.ZERO,LIGHT)
	var bell := joint(_float,Vector3.ZERO)
	_fans.append(bell)
	var panels := 10 if compact else 40
	var arc := 4 if compact else 10
	for i in panels:
		var theta := TAU*i/panels
		var next := TAU*(i+1)/panels
		var left: Array = []
		var right: Array = []
		var ribs: Array = []
		for j in arc+1:
			var u := 0.011+0.989*j/arc
			left.append(_cup(theta,u))
			right.append(_cup(next,u))
			ribs.append(lerpf(0.019,0.005,u))
		var panel := tide.lerp(Color("3c9196"),0.4+0.3*cos(theta*10.0))
		foil(bell,left,right,panel,GLASS,0.004)
		if compact or i%4==0:
			tube(bell,left,ribs,mist,VEIL,6)
		if not compact:
			var vein: Array = []
			var weights: Array = []
			for j in 10:
				var f := 0.39+j*0.066
				var a := theta+f*0.096*sin(13.0*f+i)
				vein.append(_cup(a,f)*1.01)
				weights.append(0.0016+0.0016*absf(sin(a)))
			tube(bell,vein,weights,mist if i%2 else Color("b29479"),VEIL,5)
			var lip := _cup(theta,1.0)
			tube(bell,[lip,_cup(next,1.0)],[0.017,0.017],mist,GLASS,7)
			if i%2==0:
				var p := _cup(theta,0.83)*1.006
				orb(bell,p,Vector3(0.016,0.026,0.016),mist if i%4==0 else GOLD,Vector3.ZERO,LIGHT)
	orb(bell,Vector3(0,0.298,0),Vector3(0.107,0.045,0.11),mist,Vector3.ZERO,GLASS)
	# Collar transducers couple directly to the control bus.
	ring(_float,Vector3(0,-0.143,0),Vector3.UP,0.281,0.028,paint,METAL)
	for i in 10:
		var a := i*TAU/10
		var ray := Vector3(sin(a),0,cos(a))
		var tangent := Vector3(cos(a),0,-sin(a))
		var origin := ray*0.276-Vector3.UP*0.143
		var strand := joint(_float,origin)
		_feelers.append(strand)
		var cord: Array = []
		var ribbon: Array = []
		var width: Array = []
		var m := 5 if compact else 17
		for j in m+1:
			var u := float(j)/m
			var x := u*(0.187*sin(4.3*u+i*0.38)+0.07)
			var z := u*0.118*cos(7.1*u+0.39*i)
			var p := ray*x+Vector3.DOWN*u*(0.73+0.19*sin(i*1.74))+tangent*z
			cord.append(p)
			var flutter := 0.5+0.34*sin(u*28.0+i)
			ribbon.append(p+(tangent*0.212*(1.0-u)+ray*sin(13.0*u)*0.123)*flutter)
			width.append((0.022 if i%2==0 else 0.015)*(1.0-0.8*u))
		tube(strand,cord,width,Color("98dad8") if i%2==0 else Color("4c9fa7"),VEIL,6)
		if i%2==0:
			foil(strand,cord,ribbon,Color("815561"),VEIL,0.016)
			if not compact:
				tube(strand,ribbon,width.map(func(r: float) -> float: return 0.42*r),Color("e19b75"),VEIL,6)
		if not compact:
			var thread: Array = []
			var thickness: Array = []
			for j in m+1:
				var u := float(j)/m
				var offset := 0.058*sin(u*10.0+i)*u+0.048*u
				thread.append(Vector3(cord[j])+offset*ray+tangent*0.052*sin(11.3*u)-Vector3.UP*u*0.066)
				thickness.append(0.0045-0.003*u)
			tube(strand,thread,thickness,mist,VEIL,5)
			orb(_float,origin,Vector3(0.032,0.05,0.032),accent,Vector3.ZERO,LIGHT)
			var anchor := ray*0.16-Vector3.UP*0.098
			tube(_float,[anchor,origin,_cup(a,0.81)],[0.021,0.026,0.012],ALLOY,METAL,6)
			var end: Vector3 = cord.back()
			orb(strand,end,Vector3(0.009,0.022,0.009),mist,Vector3.ZERO,LIGHT)


func _pump(t: float, pace: float, work: float, radio: float) -> void:
	var pulse := sin(t*2.83)
	var radius := 1.0-0.068*pulse-pace*(0.076+0.057*pulse)
	_fans[0].scale = Vector3(radius,1.0+0.13*pulse+work*0.12,radius)
	_float.rotation.x = -0.15*pace-0.081*work
	_organ.scale = Vector3.ONE*(1.0+radio*0.36+0.066*sin(2.83*t+0.62))
	for i in _feelers.size():
		var a := i*TAU/_feelers.size()
		var wave := 0.16*sin(2.83*t-0.86)+sin(t*1.75+i*0.75)*0.078
		var spread := wave+0.095*radio+work*(0.14+0.11*sin(i*1.2+t))
		_feelers[i].rotation = Vector3(-cos(a)*spread-0.53*pace+work*0.33,0.16*sin(t+i),sin(a)*spread)


# Oss. The five ambulacral grooves diverge from the hub. Fingers at the
# extremities of the arms are separate from the central sensory aperture.
func _aster() -> void:
	_float = joint(self,Vector3(0,1.003,0),"Disc")
	focus = Vector3(0,1.003,-0.166)
	close_size = 0.986
	var rust := Color("b34623")
	var brass := Color("a57545")
	var shell := Color("bd5826")
	orb(_float,Vector3.ZERO,Vector3(0.323,0.316,0.15),rust,Vector3.ZERO,PLATE)
	orb(_float,Vector3(0,0,0.114),Vector3(0.26,0.258,0.103),brass,Vector3.ZERO,PLATE)
	_organ = joint(_float,Vector3(0,0,-0.126))
	eye(_organ,Vector3(0,0,-0.038),0.121,Color("328ec9"))
	ring(_organ,Vector3(0,0,-0.071),Vector3.FORWARD,0.15,0.028,paint,METAL)
	if not compact:
		ring(_organ,Vector3(0,0,-0.084),Vector3.FORWARD,0.126,0.007,accent,LIGHT)
		# Tube feet emerge in a wavy corolla around the central cornea.
		for i in 41:
			var a := TAU*i/41
			var stem: Array = []
			var radii: Array = []
			for k in 8:
				var v := float(k)/7.0
				var twist := a+0.056*sin(i+v*8.6)
				var r := 0.136+(0.212+0.065*sin(i*1.6))*v
				stem.append(Vector3(r*sin(twist),r*cos(twist),-0.066-0.041*sin(v*PI)+0.029*v))
				radii.append(0.016-0.013*v)
			tube(_organ,stem,radii,brass if i%3==0 else shell,SKIN,6)
	for i in 5:
		var a := TAU*i/5.0
		var d := Vector3(sin(a),cos(a),0)
		var support := joint(_float,0.175*d)
		support.rotation.z = -a
		var ray := joint(support,Vector3.ZERO)
		_fans.append(ray)
		tube(ray,[Vector3.ZERO,Vector3(0,0.136,0),Vector3(0.019,0.289,0.03),Vector3(0.034,0.419,0.041),Vector3(0.02,0.551,-0.011)],
			[0.162,0.143,0.114,0.082,0.044],shell,PLATE,13)
		ring(ray,Vector3(0.024,0.309,0.03),Vector3.UP,0.112,0.022,ALLOY,METAL)
		orb(ray,Vector3(0.024,0.309,-0.091),Vector3(0.028,0.019,0.011),accent,Vector3.ZERO,LIGHT)
		var tip := joint(ray,Vector3(0.02,0.533,0))
		_feelers.append(tip)
		for s: float in [-1,1]:
			tube(tip,[Vector3.ZERO,Vector3(s*0.015,0.053,-0.034),Vector3(s*0.033,0.089,-0.073),Vector3(s*0.054,0.112,-0.138)],
				[0.044,0.024,0.012,0.004],rust,SKIN,7)
			if compact: continue
			tube(ray,[Vector3(0.081*s,0.017,-0.086),Vector3(0.067*s,0.135,-0.086),Vector3(0.062*s+0.018,0.282,-0.028),Vector3(0.031*s+0.03,0.428,0.002),Vector3(0.012*s+0.02,0.536,-0.038)],
				[0.019,0.017,0.014,0.013,0.007],brass,PLATE,6)
			for k in 5:
				var u := k/5.0
				var p := Vector3(s*(0.11-0.072*u)+u*0.031,0.126+0.377*u,0.034*u)
				var reach := 0.034+0.035*(1.0-u)
				var c := p+Vector3(s*reach,0.063,-0.037)
				tube(ray,[p,c,c+Vector3(0.009*s,0.036,-0.047)],[0.023,0.012,0.002],Color("c69d63"),PLATE,6)
		if compact: continue
		orb(_float,0.205*d+Vector3(0,0,-0.14),Vector3(0.039,0.039,0.028),accent,Vector3.ZERO,LIGHT)
		for k in 6:
			var v := float(k)/5.0
			var center := Vector3(0.024*v,0.091+0.361*v,-0.149+0.112*v)
			var size := Vector3(0.051,0.028,0.028)*(1.0-0.48*v)
			orb(ray,center,size,rust if k%2==0 else shell,Vector3.ZERO,PLATE)
			for s: float in [-1,1]:
				for j in 2:
					var p := center+Vector3(s*(0.6+j*0.52)*size.x,0.029*j,0.014)
					orb(ray,p,0.44*size,brass if j==0 else shell,Vector3.ZERO,PLATE)


func _spread(t: float, pace: float, work: float, radio: float) -> void:
	_float.rotation.z = 0.14*sin(0.62*t)+0.33*work
	_float.rotation.x = 0.31*pace
	for i in 5:
		var beat := sin(2.23*t+i*TAU/5.0)
		_fans[i].rotation.x = 0.13*beat+0.39*pace-0.52*work
		_feelers[i].rotation.x = 0.16*beat+0.39*pace-0.57*work-0.23*radio
		_feelers[i].rotation.y = 0.37*sin(2.54*t+i+work)
	_organ.rotation = Vector3(0.095*sin(t),0.13*cos(t*0.7),0.0)
	_organ.position.z = -0.126-0.071*radio


# Miiri. Each school follows one induction hoop. Local negative Z points
# along the tangent so a change of heading rotates the entire formation.
func _fry(fish: Node3D, size: float) -> void:
	var silver := Color("8ba3ae")
	var amber := Color("c0834a")
	var spine := [Vector3(0,0,-0.137),Vector3(0,0,-0.087),Vector3(0,0,0),Vector3(0.007,0,0.104),Vector3(0.011,0,0.138)]
	tube(fish,spine,[0.009,0.049,0.043,0.016,0.009],silver,PLATE,10)
	for side: float in [-1,1]:
		var tuft := Vector3(0.031,0.072*side,0.251)
		foil(fish,[Vector3(0.008,0,0.103),Vector3(-0.011,0.059*side,0.181),tuft],
			[Vector3(0.01,side*0.016,0.103),Vector3(0.006,0.014*side,0.17),tuft+Vector3(-0.002,-side*0.009,0.007)],amber,VEIL,0.005)
		if compact: continue
		foil(fish,[Vector3(0.035*side,0,-0.079),Vector3(0.109*side,-0.043,0.063)],
			[Vector3(0.036*side,-0.013,0.015),Vector3(0.087*side,-0.036,0.085)],GOLD,VEIL,0.006)
		orb(fish,Vector3(0.038*side,0.012,-0.094),Vector3(0.012,0.012,0.014),Color("0c2338"),Vector3.ZERO,GLASS)
		orb(fish,Vector3(0.048*side,0.012,-0.094),Vector3.ONE*0.0038,accent,Vector3.ZERO,LIGHT)
	if not compact:
		tube(fish,[Vector3(0,0.02,-0.12),Vector3(0,0.047,-0.08),Vector3(0,0.043,-0.01),Vector3(0.008,0.016,0.10)],
			[0.01,0.016,0.017,0.005],Color("2a4e61"),SKIN,7)
		foil(fish,[Vector3(0,0.036,-0.062),Vector3(0,0.099,0.019)],[Vector3(0,0.03,0.045),Vector3(0,0.021,0.091)],amber,VEIL,0.003)
		# Each juvenile tracks the pressure wave of an adult. Bake this
		# smaller silhouette on the same articulated surface as its leader.
		var wake := Vector3(0.104,0.077,0.084)
		var length3 := 0.53+0.07*cos(size*20.0)
		var points: Array = []
		for p: Vector3 in spine: points.append(wake+p*length3)
		tube(fish,points,[0.006,0.023,0.021,0.011,0.004],silver,PLATE,8)
		for side: float in [-1,1]:
			var tail := wake+Vector3(0.012,side*0.034,0.116)
			foil(fish,[points[3],tail],[points[4],tail+Vector3(0,-0.027*side,-0.024)],amber,VEIL,0.003)
			orb(fish,wake+Vector3(side*0.018,0.005,-0.092*length3),Vector3.ONE*0.006,ALLOY,Vector3.ZERO,GLASS)
		ring(fish,Vector3(0,0,-0.028),Vector3.FORWARD,0.046,0.006,paint,METAL)
	fish.scale = Vector3.ONE*size


func _school() -> void:
	_float = joint(self,Vector3(0,1.016,0),"Shoal")
	focus = Vector3(0,1.016,0)
	close_size = 1.178
	_organ = joint(_float,Vector3.ZERO)
	orb(_organ,Vector3.ZERO,Vector3.ONE*0.142,Color("176798"),Vector3.ZERO,GLASS)
	for i in 3:
		var theta := TAU*i/3
		var axis := Vector3(cos(theta),sin(theta),0.38).normalized()
		ring(_organ,Vector3.ZERO,axis,0.17+0.039*i,0.019,paint if i==0 else ALLOY,METAL)
		if compact: continue
		ring(_organ,Vector3.ZERO,axis,0.186+0.039*i,0.007,Color("5bbffc"),LIGHT)
		for j in 4:
			var a := TAU*j/4+theta
			var tip := Vector3(0.119*cos(a),0.119*sin(a),0.082*(1-i))
			orb(_organ,tip,Vector3.ONE*0.032,accent,Vector3.ZERO,LIGHT)
	for band in 2:
		var rotor := joint(_float,Vector3.ZERO)
		_fans.append(rotor)
		var heading := 1.0 if band==0 else -1.0
		rotor.rotation = Vector3(0.40*heading,-heading*0.43,band*0.64)
		for i in 8:
			var a := TAU*i/8+0.12*sin(2.2*i)
			var radial := Vector3(cos(a),sin(a),0)
			var tangent := Vector3(-sin(a),cos(a),0)*heading
			var fish := joint(rotor,radial*(0.684-0.229*band)+Vector3.BACK*0.049*cos(3*i))
			fish.basis = Basis(tangent.cross(radial),radial,-tangent)
			_feelers.append(fish)
			_fry(fish,1.17-0.37*band+0.083*sin(i))


func _orbit(t: float, pace: float, work: float, radio: float) -> void:
	_organ.rotation = Vector3(t*0.36,-0.43*t,t*0.26+work)
	_organ.scale = Vector3.ONE*(1.0+0.20*radio)
	for i in 2:
		var d := 1.0 if i==0 else -1.0
		var spread := 0.98+0.018*radio-0.116*work+0.019*sin(2.7*t+d)
		_fans[i].scale = Vector3.ONE*spread
		_fans[i].rotation = Vector3(0.4*d+0.38*work,-d*(0.43+0.38*pace),d*(t*(0.78+0.24*i)+pace*0.18*sin(3.31*t))+i*0.64)
	for i in _feelers.size():
		var a := TAU*(i%8)/8+0.12*sin(2.2*(i%8))
		var band := 0 if i<8 else 1
		var radius := 0.684-0.229*band+0.032*sin(1.63*t+i*1.41)
		var wave := 0.076*sin(3.41*t+3.81*i)
		_feelers[i].position = Vector3(cos(a)*radius,sin(a)*radius,wave+0.041*radio)


# Lyss. The trunk, head and tail meet at short overlapping muscular cuffs.
# Each folded blade has a supporting stem and a pigmented midrib.
func _leaf(parent: Node3D, root: Vector3, reach: Vector3, across: Vector3, hue: Color) -> void:
	var left: Array = []
	var right: Array = []
	var nerve: Array = []
	var widths: Array = []
	var rows := 4 if compact else 9
	for i in rows+1:
		var u := float(i)/rows
		var position3 := root+reach*u+Vector3.UP*sin(u*PI)*0.024
		var wing := across*(0.01+sin(PI*u)*(0.69+0.34*sin(u*17.0)))
		left.append(position3-wing)
		right.append(position3+wing)
		nerve.append(position3)
		widths.append(0.012-0.009*u)
	foil(parent,left,right,hue,VEIL,0.007)
	if not compact: tube(parent,nerve,widths,Color("d3934c"),PLATE,6)


func _dragon() -> void:
	_float = joint(self,Vector3(0,1.01,0),"Keel")
	focus = Vector3(0,1.46,-0.199)
	close_size = 0.975
	var red := Color("8e362e")
	var jade := Color("505e36")
	var amber := Color("a45439")
	var body := [Vector3(0,-0.34,0.073),Vector3(0,-0.206,-0.026),Vector3(0,-0.051,-0.077),
		Vector3(0,0.122,0.012),Vector3(0,0.257,0.072),Vector3(0,0.379,0.041),Vector3(0,0.446,-0.122)]
	var girths := [0.081,0.138,0.177,0.147,0.094,0.082,0.093]
	tube(_float,body,girths,jade,SKIN,15)
	var head := joint(_float,Vector3(0,0.424,-0.093))
	_organ = head
	orb(head,Vector3(0,0.028,-0.081),Vector3(0.146,0.133,0.211),jade,Vector3.ZERO,PLATE)
	var snout := joint(head,Vector3(0,0.012,-0.211))
	_feelers.append(snout)
	tube(snout,[Vector3.ZERO,Vector3(0,-0.063,-0.127),Vector3(0,-0.171,-0.24),Vector3(0,-0.211,-0.328)],
		[0.086,0.059,0.044,0.05],Color("847846"),PLATE,12)
	ring(snout,Vector3(0,-0.21,-0.324),Vector3(0,-0.44,-1).normalized(),0.05,0.014,amber,PLATE)
	orb(snout,Vector3(0,-0.219,-0.346),Vector3(0.038,0.036,0.028),accent,Vector3.ZERO,LIGHT)
	for side: float in [-1,1]:
		eye(head,Vector3(side*0.096,0.055,-0.208),0.037,GOLD,Vector3(side*0.49,0.08,-1.0).normalized())
		var crest := joint(head,Vector3(side*0.074,0.123,-0.095))
		_fans.append(crest)
		_leaf(crest,Vector3.ZERO,Vector3(side*0.127,0.191,0.153),Vector3(side*0.066,-0.024,-0.06),red)
		_leaf(crest,Vector3(0,-0.021,0.112),Vector3(side*0.21,0.12,0.215),Vector3(side*0.028,0.065,-0.055),jade)
		if not compact:
			for j in 3:
				var start := Vector3(0,-0.051,-0.087+0.039*j)
				var end := start+Vector3(side*(0.081+0.034*j),0.234+0.054*sin(j),-0.037+0.092*j)
				var mid := 0.44*end+0.56*start-Vector3.FORWARD*0.042
				tube(crest,[start,mid,end],[0.021,0.013,0.002],red,SKIN,7)
				_leaf(crest,mid,Vector3(0.111*side,0.055,0.118),Vector3(0,0.032,0),jade)
			for j in 4:
				var point := Vector3(side*0.066,0.064,0.026)-Vector3(0.011*side,0.057,0.081)*j
				tube(snout,[point,point+Vector3(0.036*side,0.019,-0.043)],[0.019,0.003],amber,PLATE,6)
		var fin := joint(_float,Vector3(side*0.115,0.044,-0.034))
		_fans.append(fin)
		for i in 3:
			var q := float(i)
			_leaf(fin,Vector3(0,-q*0.062,q*0.025),Vector3(side*(0.357-0.069*q),0.134-0.16*q,0.14+0.117*q),
				Vector3(-0.006,0.083,0.036),red if i==1 else Color("67763e"))
		if not compact:
			for i in 5:
				var p: Vector3 = body[i+1]
				var r: float = girths[i+1]
				for k in 3:
					var start := p+Vector3(side*r*0.58,0.051-k*0.042,-r*0.67)
					var end := start+Vector3(side*r*0.72,-0.147,0.136)
					tube(_float,[start,start+Vector3(0.066*side,-0.057,-0.013),end],
						[0.023,0.017,0.002],amber if k%2 else red,PLATE,7)
				_leaf(_float,p+Vector3(0.56*side*r,0,r*0.59),
					Vector3(0.164*side,-0.093,0.134),Vector3(0,0.066,0.019),jade)
	var tail := joint(_float,Vector3(0,-0.332,0.066))
	_fins.append(tail)
	var curve: Array = []
	var radii: Array = []
	var n := 11 if compact else 33
	for i in n+1:
		var u := float(i)/n
		var a := TAU*1.37*u
		var r := 0.263-0.242*u
		var p := Vector3(sin(a)*r,-0.263+cos(a)*r,0.13*u+0.15*sin(a)*r)
		curve.append(p)
		radii.append(lerpf(0.086,0.013,u))
	if compact:
		# Keep the curl legible through the canopy.
		for i in range(0,n,4):
			tube(tail,curve.slice(i,i+5),radii.slice(i,i+5),jade,SKIN,6)
	else:
		# Four nested arcs let the distal curl tighten around the yoke.
		var segment := tail
		for i in range(0,n,9):
			var start := Vector3(curve[i])
			if i>0:
				segment = joint(segment,start-Vector3(curve[i-9]))
				_fins.append(segment)
			var end := mini(i+10,n+1)
			var arc: Array = []
			for k in range(i,end):
				var point := Vector3(curve[k])-start
				arc.append(point)
				if k%2!=0: continue
				var a := TAU*1.37*k/n
				var normal := Vector3(cos(a),-sin(a),0.0)
				ring(segment,point,normal,float(radii[k]),0.009,amber,PLATE)
			tube(segment,arc,radii.slice(i,end),jade,SKIN,10)
	ring(_float,Vector3(0,0.092,0.006),Vector3.UP,0.167,0.032,paint,METAL)
	orb(_float,Vector3(0,0.092,-0.171),Vector3(0.081,0.068,0.028),ALLOY,Vector3.ZERO,METAL)
	orb(_float,Vector3(0,0.092,-0.198),Vector3(0.056,0.024,0.014),accent,Vector3.ZERO,LIGHT)


func _steer(t: float, pace: float, work: float, radio: float) -> void:
	_float.rotation.x = -0.37*pace-0.11*work
	_organ.rotation = Vector3(0.08*sin(t*1.63)-0.25*work,0.16*cos(t*0.84)+0.08*radio,0)
	_fins[0].rotation = Vector3(0.17*sin(t*1.91)+pace*0.69+work*0.49,0.24*cos(t*1.43),0.31*sin(1.34*t)-work*0.48)
	for i in range(1,_fins.size()):
		_fins[i].rotation.z = 0.077*sin(t*1.91-i*0.67)-0.25*work
	_feelers[0].rotation.x = 0.06*sin(t*2.7)+radio*0.28-0.12*work
	_feelers[0].scale.z = 1.0+work*0.23
	for i in 2:
		var side := 2.0*i-1.0
		_fans[i*2].rotation.z = -side*(0.15*sin(1.91*t)+0.32*radio+0.31*work)
		_fans[i*2+1].rotation.y = side*((0.43+0.31*pace)*sin(5.1*t)+0.65*work)
