extends "res://scripts/visual/xeno_sculpt.gd"
## Six terrestrial frames. Local coordinates in metres, looking down -Z.
## The cache stores rigid parts. Joint motion does not rebuild their meshes.

const SEAL := Color("242831")
const IRON := Color("526066")
const BONE := Color("af956a")
const MARROW := Color("6c4a30")
const TEAL := Color("84f4ee")
const AMBER := Color("df741f")

class Strut:
	var upper: Node3D
	var lower: Node3D
	var hip: Vector3
	var first: Vector3
	var last: Vector3
	var pad: Vector3
	var bend: Vector3
	var shift: float

var _struts: Array[Strut] = []
var _trunk: Node3D
var _head: Node3D
var _lobes: Array[Node3D] = []
var _digits: Array[Node3D] = []
var _signal: Array[Node3D] = []
var _height := 0.0
var _reach := 0.0
var _coil: Node3D
var _coil_tip := Vector3.ZERO
var _stride := 0.0
var _last_tick := 0.0

func sculpt() -> void:
	match species:
		6: _neris()
		7: _dorsan()
		8: _savax()
		9: _orvek()
		10: _mycelium()
		11: _lithra()
	_height = _trunk.position.y
	_reach = _trunk.position.z

# Two-link chains in their actual rest orientation. A long inward shin,
# an outward knee and a columnar foreleg all use the same geometric solve.
func _strut(hip: Vector3, knee: Vector3, pad: Vector3, shift: float, width: float, shell: Color, lining: Color) -> Strut:
	var leg := Strut.new()
	leg.hip = hip
	leg.first = knee-hip
	leg.last = pad-knee
	leg.pad = pad
	leg.bend = leg.first.slide((pad-hip).normalized()).normalized()
	leg.shift = shift
	leg.upper = joint(self,hip)
	leg.lower = joint(self,knee)
	var a := leg.first
	var b := leg.last
	if compact:
		tube(leg.upper,[Vector3.ZERO,a],[0.84*width,width],shell,PLATE,5)
		tube(leg.lower,[Vector3.ZERO,b],[width,0.22*width],lining,PLATE,5)
		return leg
	_struts.append(leg)
	var surface := ROCK if species==11 else PLATE
	tube(leg.upper,[Vector3.ZERO,a*0.18,a*0.76,a],[width*0.76,width*1.12,width,width*0.75],shell,surface,9)
	orb(leg.lower,Vector3.ZERO,Vector3.ONE*width*0.98,lining,Vector3.ZERO,SKIN)
	tube(leg.lower,[Vector3.ZERO,b*0.15,b*0.65,b*0.87,b],[width*0.71,width,width*0.69,width*0.54,width*0.19],shell,surface,9)
	tube(leg.lower,[b*0.84,b*0.94,b],[width*0.61,width*0.4,width*0.21],lining,surface,8)
	if species!=7:
		tube(leg.upper,[a*0.71,a*0.79],[width*1.04,width*1.025],lining,surface,9)
	return leg

# Adjacent poses can differ by less than a milliradian. Preserve these
# small rotations instead of snapping a nearly parallel pair to identity.
func _aim(rest: Vector3, target: Vector3) -> Quaternion:
	var axis := rest.cross(target)
	var cosine := rest.dot(target)+rest.length()*target.length()
	if cosine<=0.0000001:
		return Quaternion(rest.normalized(),target.normalized())
	return Quaternion(axis.x,axis.y,axis.z,cosine).normalized()

func _walk(t: float, pace: float, offset: Vector3) -> void:
	# Plant the feet on a shared plane. During the return the limb lifts,
	# with the folded knee always staying on the same side of the leg.
	_stride = fposmod(_stride+clampf(t-_last_tick,0.0,0.11)*(6.6+pace*6.4),TAU)
	_last_tick = t
	var swing := 0.13 if species==7 else 0.091
	for leg in _struts:
		var step := _stride+leg.shift
		var forward := asin(clampf(sin(step),-1.0,1.0))*2.0/PI
		var lift := maxf(0.0,-cos(step))
		if lift>0.0: forward *= 2.0-forward*forward
		var foot := leg.pad + pace*swing*Vector3(0,lift*lift*0.84,forward)
		var origin := leg.hip+offset
		var axis := foot-origin
		var d := axis.length()
		axis /= d
		var u := (leg.first.length_squared()-leg.last.length_squared()+d*d)/(2.0*d)
		var h := sqrt(maxf(0.0,leg.first.length_squared()-u*u))
		var thigh := axis*u+leg.bend.slide(axis).normalized()*h
		leg.upper.position = origin
		leg.upper.quaternion = _aim(leg.first,thigh)
		leg.lower.position = origin+thigh
		leg.lower.quaternion = _aim(leg.last,foot-leg.lower.position)

# Guarded ceramic coupling. Insulator, paint and pins are carried by the
# organ driving the machine, not a helmet floating above the pilot.
func _jack(host: Node3D, at: Vector3, normal: Vector3, radius: float) -> void:
	var axis := normal.normalized()*radius
	var enamel := paint.lerp(SEAL,0.42)
	tube(host,[at-axis*0.47,at,at+axis*0.22],[radius*0.85,radius,radius*0.9],enamel,METAL,12)
	if not compact:
		ring(host,at+axis*0.05,normal,radius*0.95,radius*0.105,IRON,METAL)
		ring(host,at+axis*0.225,normal,radius*0.77,radius*0.062,accent,LIGHT)
		for i in 2+suit:
			var a := TAU*i/(2+suit)
			var u := normal.cross(Vector3.RIGHT if absf(normal.x)<0.85 else Vector3.UP).normalized()
			var pin := (u*cos(a)+normal.normalized().cross(u)*sin(a))*radius*0.49
			tube(host,[at+pin+axis*0.2,at+pin+axis*0.34],[radius*0.12,radius*0.106],BONE,METAL,7)

func _neris() -> void:
	focus = Vector3(0,0.79,-0.46)
	close_size = 1.03
	var carapace := Color("1e3741")
	var band := Color("36575e")
	var seam := Color("172831")
	_trunk = joint(self,Vector3(0,0.595,0),"Prosoma")
	orb(_trunk,Vector3(0,-0.105,0),Vector3(0.46,0.186,0.51),seam)
	orb(_trunk,Vector3(0,0.043,-0.054),Vector3(0.579,0.258,0.51),carapace,Vector3(0.1,0,0),PLATE)
	for j in 3:
		var width := 0.43-0.058*j
		orb(_trunk,Vector3(0,0.025-0.041*j,0.301+0.135*j),Vector3(width,0.18-j*0.026,0.256),carapace.lerp(seam,j*0.17),Vector3(0.2,0,0),PLATE)
	tube(_trunk,[Vector3(0,-0.05,0.55),Vector3(0,-0.08,0.76),Vector3(0,-0.21,0.97)],[0.08,0.044,0.003],band,PLATE,8)
	_jack(_trunk,Vector3(0,0.07,-0.55),Vector3.FORWARD,0.087)
	if not compact:
		# Paired chitin folds protect the smaller feeding limbs.
		for s: int in [-1,1]:
			for j in 3:
				var p := Vector3(s*(0.059+0.037*j),-0.108,-0.367)
				tube(_trunk,[p,p+Vector3(s*0.058,-0.051,-0.154),p+Vector3(-s*0.041,-0.138,-0.184+j*0.029)],[0.051,0.043,0.003],band.darkened(0.081*j),PLATE,8)
			tube(_trunk,[Vector3(s*0.062,0.09,-0.548),Vector3(s*0.307,0.061,-0.46),Vector3(s*0.576,0.004,-0.081),Vector3(s*0.497,0.021,0.347)],[0.027,0.041,0.031,0.009],seam,ROCK,8)
		var flank := []
		var radius := []
		for i in 29:
			var a := lerpf(-2.01,2.01,i/28.0)
			flank.append(Vector3(0.571*sin(a),0.032-0.04*cos(a),-0.058-0.497*cos(a)))
			radius.append(0.02+0.01*sin(a*4.0))
		tube(_trunk,flank,radius,band,PLATE,8)
		tube(_trunk,[Vector3(0,0.135,-0.508),Vector3(0,0.284,-0.193),Vector3(0,0.313,0.069),Vector3(0,0.16,0.409)],[0.023,0.046,0.034,0.008],band,PLATE,9)
	_head = joint(_trunk,Vector3(0,0.145,-0.307),"Ommatidia")
	for side: int in [-1,1]:
		var antenna := Vector3(side*0.211,0.268,-0.146)
		tube(_head,[Vector3(side*0.154,-0.046,0.03),Vector3(side*0.172,0.166,-0.103),antenna],[0.067,0.034,0.042],seam,SKIN,9)
		eye(_head,antenna,0.063,AMBER,Vector3(side*0.24,0.06,-1).normalized())
		# Shield crests follow the dome. Behind the widest section each
		# crescent terminates in three free spines.
		if not compact:
			for j in 4:
				var lane := 0.19+0.11*j
				var crest := 0.314-0.55*lane*lane
				tube(_trunk,[Vector3(side*lane*0.7,crest*0.6,-0.409+0.035*j),Vector3(side*lane*0.94,crest,-0.094),Vector3(side*lane,crest*0.83,0.138),Vector3(side*(lane+0.02),crest*0.36,0.387)],[0.006,0.015,0.011,0.002],band,PLATE,7)
			for j in 3:
				var a := Vector3((0.427-j*0.058)*side,0.053-0.029*j,0.207+0.136*j)
				tube(_trunk,[a,a+Vector3(side*0.068,0.004,0.14),a+Vector3(side*0.049,-0.095,0.284)],[0.094,0.064,0.003],carapace,PLATE,9)
			for j in 6:
				orb(_trunk,Vector3(side*(0.175+0.046*j),0.083-0.008*j,-0.542+0.006*j*j+0.015*j),Vector3(0.012,0.019,0.011),BONE,Vector3.ZERO,PLATE)
		for j in 4:
			var z := (j-1.5)*0.209
			var x := 0.7+0.105*sin(j*PI/3.0)
			var leg := _strut(Vector3(side*0.36,0.511,z),Vector3(side*x,0.478+0.044*sin(j*2.7),z*1.37),Vector3(side*(x+0.096),0.012,z*1.83),PI*j+side*1.06,0.060,carapace,band)
			if not compact:
				var b := leg.last
				tube(leg.lower,[Vector3.ZERO,b*0.178,b*0.653,b],[0.051,0.068,0.028,0.004],seam,PLATE,8)
				tube(leg.lower,[b*0.128,b*0.221+Vector3(side*0.076,0,0),b*0.402+Vector3(side*0.059,0,0)],[0.053,0.029,0.001],carapace,PLATE,7)
				tube(leg.lower,[b*0.58,b*0.71,b*0.99],[0.051,0.033,0.004],MARROW,PLATE,7)
		var claw := joint(_trunk,Vector3(side*0.248,-0.15,-0.263))
		_lobes.append(claw)
		tube(claw,[Vector3.ZERO,Vector3(side*0.2,-0.06,-0.212),Vector3(side*0.138,0.033,-0.351)],[0.081,0.075,0.066],seam,PLATE,10)
		var palm := Vector3(side*0.135,0.067,-0.38)
		orb(claw,palm,Vector3(0.124,0.126,0.18),band,Vector3(0.32,side*0.34,0),PLATE)
		tube(claw,[palm,palm+Vector3(side*0.068,0.086,-0.158),palm+Vector3(-side*0.022,0.2,-0.259),palm+Vector3(-side*0.106,0.216,-0.274)],[0.083,0.069,0.035,0.002],BONE,PLATE,10)
		var thumb := joint(claw,palm+Vector3(-side*0.041,-0.024,-0.064))
		_digits.append(thumb)
		tube(thumb,[Vector3.ZERO,Vector3(-side*0.106,0.043,-0.088),Vector3(-side*0.151,0.178,-0.157)],[0.057,0.039,0.003],BONE,PLATE,9)
		if not compact:
			for j in 6:
				var start := palm+Vector3(side*(0.051-0.012*j),0.107+j*0.017,-0.127-j*0.021)
				tube(claw,[start,start+Vector3(-side*0.054,0.004,0.031)],[0.022,0.002],BONE.darkened(0.24),PLATE,7)
			ring(claw,Vector3(side*0.16,0.016,-0.31),Vector3(side*0.3,-0.5,1.0).normalized(),0.096,0.018,paint,METAL)
			tube(claw,[palm+Vector3(side*0.024,0.071,-0.173),palm+Vector3(-side*0.074,0.095,-0.144)],[0.018,0.004],MARROW,PLATE,7)

func _dorsan() -> void:
	focus = Vector3(0,0.958,-0.64)
	close_size = 1.12
	var hide_color := Color("6b4227")
	var mantle := Color("332f2c")
	var scruff := Color("875734")
	_trunk = joint(self,Vector3(0,0.77,0.137),"Mantle")
	orb(_trunk,Vector3.ZERO,Vector3(0.448,0.421,0.72),hide_color)
	orb(_trunk,Vector3(0,0.151,-0.226),Vector3(0.495,0.445,0.442),hide_color)
	for j in 5:
		var factor := 1.0-j*0.09
		var crest := Vector3(0,0.356-0.016*j*j,-0.366+0.237*j)
		var rim := Vector3(0.587*factor,0.314*factor,0.249)
		var dusk := mantle.lightened(0.025*(j%2))
		orb(_trunk,crest,rim,dusk,Vector3(-0.2+0.133*j,0,0),ROCK)
		if not compact:
			for s: int in [-1,1]:
				for lane in 3:
					var f := 0.141+0.331*lane
					var span := 0.213*factor
					var axis := crest+Vector3(rim.x*s*f,rim.y*sqrt(1.0-f*f)-0.011,0)
					var left := [axis+Vector3(-s*span*0.61,-0.068,-0.155),axis+Vector3(-s*span*0.81,0.018,0),axis+Vector3(-s*span*0.24,0.026,0.212)]
					var right := [axis+Vector3(s*span*0.57,-0.102,-0.142),axis+Vector3(s*span*0.48,-0.037-0.042*lane,0.012),axis+Vector3(s*span*0.16,0.002-0.019*lane,0.18)]
					foil(_trunk,left,right,dusk.lightened(0.037*lane),ROCK,s*0.031)
					tube(_trunk,right,[0.024,0.018,0.007],mantle,ROCK,7)
				var flank := Vector3(rim.x*s*0.69,0,-0.015)
				tube(_trunk,[crest+flank,crest+flank*1.29+Vector3(0,0.178*factor,0.103),crest+flank*1.48+Vector3(0,0.222*factor,0.243)],[0.121*factor,0.079*factor,0.002],dusk,ROCK,6)
				tube(_trunk,[crest+Vector3(0,rim.y,0),crest+Vector3(s*rim.x*0.69,rim.y*0.717,0),crest+Vector3(s*rim.x,0,0.03)],[0.04,0.039,0.012],scruff,ROCK,7)
	_head = joint(_trunk,Vector3(0,0.089,-0.49),"Crown")
	orb(_head,Vector3(0,-0.007,-0.18),Vector3(0.37,0.342,0.303),hide_color,Vector3.ZERO,SKIN)
	orb(_head,Vector3(0,-0.135,-0.411),Vector3(0.246,0.161,0.183),scruff)
	var chin := joint(_head,Vector3(0,-0.194,-0.279),"Jaw")
	_digits.append(chin)
	orb(chin,Vector3(0,-0.061,-0.134),Vector3(0.212,0.106,0.177),hide_color)
	tube(_head,[Vector3(0,0,-0.417),Vector3(0,0.154,-0.535),Vector3(0,0.319,-0.584),Vector3(0,0.419,-0.538)],[0.123,0.089,0.046,0.002],BONE,PLATE,11)
	for side: int in [-1,1]:
		orb(_head,Vector3(side*0.112,-0.145,-0.565),Vector3(0.05,0.027,0.023),SEAL,Vector3(0,0,-side*0.28))
		var base := Vector3(side*0.223,0.15,-0.237)
		tube(_head,[base,base+Vector3(side*0.148,0.133,-0.12),base+Vector3(side*0.193,0.311,-0.173),base+Vector3(side*0.16,0.482,-0.142)],[0.111,0.08,0.047,0.002],BONE,PLATE,11)
		var normal := Vector3(side*0.69,0.05,-0.74).normalized()
		for j in (1 if compact else 2):
			eye(_head,Vector3(side*(0.203+0.082*j),0.043-0.008*j,-0.419+j*0.065),0.048-0.013*j,AMBER,normal)
		_jack(_head,Vector3(side*0.328,-0.044,-0.258),normal,0.102)
		if not compact:
			tube(_head,[Vector3(side*0.124,0.098,-0.399),Vector3(side*0.207,0.141,-0.428),Vector3(side*0.319,0.115,-0.327),Vector3(side*0.369,0.07,-0.23)],[0.048,0.065,0.058,0.025],mantle,ROCK,10)
			tube(_head,[Vector3(side*0.041,-0.196,-0.57),Vector3(side*0.146,-0.213,-0.54),Vector3(side*0.194,-0.216,-0.466)],[0.008,0.009,0.007],mantle,SKIN,8)
			tube(_head,[Vector3(side*0.373,0.104,-0.13),Vector3(side*0.531,0.092,0.032),Vector3(side*0.582,0.137,0.163)],[0.114,0.073,0.001],scruff,SKIN,10)
			for j in 5:
				var start := base+Vector3(side*0.096,0.086,-0.077)+Vector3(side*0.014,0.021,-0.008)*j
				ring(_head,start,Vector3(side*0.45,0.88,-0.42).normalized(),0.087-0.003*j,0.009,MARROW,PLATE)
			tube(_trunk,[Vector3(0,0.606,-0.11),Vector3(side*0.425,0.513,-0.132),Vector3(side*0.561,0.298,-0.119),Vector3(side*0.476,0.063,-0.101),Vector3(side*0.419,-0.153,-0.096)],[0.047,0.055,0.055,0.056,0.052],paint,METAL,9)
			_jack(_trunk,Vector3(side*0.523,0.144,-0.106),Vector3(side,0,0),0.084)
		for j in 2:
			var z := -0.286+0.794*j
			var leg := _strut(Vector3(side*0.323,0.765,z),Vector3(side*0.467,0.407,z-0.19+0.408*j),Vector3(side*0.422,0.099,z),PI*j+PI*0.5*side,0.174-0.021*j,hide_color,mantle)
			orb(leg.lower,leg.last,Vector3(0.165,0.098,0.186),mantle,Vector3.ZERO,ROCK)
			if not compact:
				for k in 6:
					var thick := (0.157-0.021*j)*(1.0-k*0.028)
					var p := leg.last*(0.095+k*0.11)
					orb(leg.lower,p,Vector3(thick,0.082,thick),hide_color.darkened(0.033*(k%2)),Vector3(-0.15+0.318*j,0,side*0.108))
				orb(leg.upper,Vector3.ZERO,Vector3(0.197,0.248,0.228),hide_color)
				orb(leg.lower,Vector3.ZERO,Vector3(0.169,0.153,0.185),mantle,Vector3.ZERO,ROCK)
				for k in 3:
					orb(leg.lower,leg.last+Vector3(0.084*(k-1),-0.031,-0.137),Vector3(0.043,0.054,0.064),BONE,Vector3.ZERO,PLATE)

# A tiled spiral keeps the coil intact when the cockpit simplifies long paths.
func _savax() -> void:
	focus = Vector3(0,1.30,-0.419)
	close_size = 0.912
	var scales := Color("1b472f")
	var lapis := Color("1b5148")
	var belly := Color("526d41")
	_trunk = joint(self,Vector3.ZERO,"Serpent")
	_coil = joint(_trunk,Vector3.ZERO,"Anneaux")
	var points: Array = []
	var widths: Array = []
	for i in 65:
		var u := i/64.0
		var angle := -1.02+u*TAU*1.83
		var r := 0.762-u*0.484
		var w := lerpf(0.028,0.161,smoothstep(0.0,0.218,u))
		var p := Vector3(r*sin(angle),w+0.011+0.301*smoothstep(0.313,0.944,u),r*cos(angle))
		points.append(p)
		widths.append(w)
		if not compact and i>6:
			var radial := Vector3(sin(angle),0,cos(angle))
			var lateral := Vector3(cos(angle),0,-sin(angle))
			# Slanted ridges on the upper and outer surface of the coil.
			for j in 2:
				var vein := []
				for k in 7:
					var b := -1.32+k*0.631
					var tip := p+(radial*cos(b)+Vector3.UP*sin(b))*w+lateral*(j*0.041+0.035*absf(b-0.5))
					vein.append(tip)
				tube(_coil,vein,[0.002,0.005,0.006,0.006,0.004,0.003,0.001],scales.lightened(0.086 if j==0 else 0.016),PLATE,5)
		if not compact and i>6 and i%8==0:
			var normal := Vector3(cos(angle),0,-sin(angle))
			ring(_coil,p,normal,w*0.995,0.007,scales.darkened(0.17),PLATE)
		if i%8==0 and i>0:
			tube(_coil,points,widths,scales,PLATE,14)
			points = [p]
			widths = [w]
	_coil_tip = Vector3(points[0])
	var nape := joint(_trunk,_coil_tip,"Nape")
	_lobes.append(nape)
	var spine := [Vector3.ZERO,Vector3(0.089,0.09,0.117),Vector3(0.27,0.193,0.19),Vector3(0.359,0.36,0.118),Vector3(0.345,0.56,0),Vector3(0.301,0.756,-0.116),Vector3(0.284,0.926,-0.261)]
	tube(nape,spine,[0.158,0.151,0.158,0.179,0.18,0.144,0.152],scales,SKIN,14)
	if not compact:
		for j in 13:
			var z := 0.075-j*0.021
			orb(nape,Vector3(0.341-j*0.002,0.273+j*0.042,z-0.077),Vector3(0.143,0.043,0.055),belly,Vector3(-0.3,0,0),PLATE)
		ring(nape,Vector3(0.342,0.479,0.049),Vector3(0,0.88,-0.5).normalized(),0.189,0.03,paint,METAL)
	_jack(nape,Vector3(0.342,0.47,-0.141),Vector3.FORWARD,0.064)
	_head = joint(nape,Vector3(spine.back()),"Rostrum")
	orb(_head,Vector3(0,0.039,-0.117),Vector3(0.261,0.17,0.251),scales,Vector3(-0.16,0,0),PLATE)
	orb(_head,Vector3(0,-0.002,-0.271),Vector3(0.189,0.098,0.195),scales,Vector3.ZERO,SKIN)
	var jaw := joint(_head,Vector3(0,-0.071,-0.087))
	_signal.append(jaw)
	orb(jaw,Vector3(0,-0.029,-0.132),Vector3(0.174,0.057,0.21),belly)
	for s: int in [-1,1]:
		var fan := joint(nape,Vector3(0.309+s*0.077,0.651,-0.014))
		_lobes.append(fan)
		var prev := []
		var ribs := 12 if compact else 24
		for j in ribs:
			var a := lerpf(-1.064,1.298,float(j)/(ribs-1))
			var extent := 0.586+0.067*a-0.054*cos(a*3.1)
			var step := Vector3(s*cos(a),sin(a),0)*extent
			var start := Vector3(0,a*0.145,0)
			var tip := step+Vector3(0,0,0.24+a*0.035)
			var beam := [start,step*0.32+Vector3(0,a*0.09,-0.037),step*0.85+Vector3(0,a*0.035,0.127),tip]
			if j>0:
				foil(fan,prev,beam,lapis.lightened(0.047*(j%3)),VEIL,0.015*s)
				if not compact:
					tube(fan,[(prev[2] as Vector3).lerp(prev[3],0.48),(beam[2] as Vector3).lerp(tip,0.48)],[0.012,0.012],belly,PLATE,6)
			if not compact or j%3==1:
				tube(fan,beam,[0.023,0.014,0.007,0.002],scales,PLATE,7)
			prev = beam
		eye(_head,Vector3(s*0.169,0.064,-0.275),0.055,Color("cf8f26"),Vector3(s*0.472,0,-0.881).normalized())
		if not compact:
			tube(_head,[Vector3(s*0.24,0.027,-0.045),Vector3(s*0.191,0.137,-0.231),Vector3(s*0.076,0.092,-0.368)],[0.013,0.046,0.016],lapis,PLATE,9)
			orb(_head,Vector3(s*0.077,0.041,-0.436),Vector3(0.021,0.018,0.012),SEAL)
			tube(_head,[Vector3(s*0.134,-0.097,-0.277),Vector3(s*0.149,-0.146,-0.325),Vector3(s*0.136,-0.207,-0.344)],[0.026,0.016,0.002],BONE,PLATE,10)
		var prong := joint(_head,Vector3(s*0.164,-0.031,-0.228))
		_digits.append(prong)
		tube(prong,[Vector3.ZERO,Vector3(s*0.127,-0.038,-0.134),Vector3(s*0.147,-0.151,-0.252),Vector3(s*0.097,-0.225,-0.314)],[0.028,0.019,0.014,0.005],belly,SKIN,8)
		orb(prong,Vector3(s*0.097,-0.225,-0.314),Vector3(0.018,0.017,0.022),accent,Vector3.ZERO,LIGHT)

func _orvek() -> void:
	focus = Vector3(0,1.015,-0.413)
	close_size = 1.12
	var horn := Color("17151a")
	var chitin := Color("753b20")
	var pigment := Color("aa682e")
	_trunk = joint(self,Vector3(0,0.764,-0.191),"Thorax")
	orb(_trunk,Vector3.ZERO,Vector3(0.263,0.263,0.434),horn,Vector3(0.215,0,0),PLATE)
	tube(_trunk,[Vector3(0,-0.063,0.237),Vector3(0,-0.139,0.46),Vector3(0,-0.143,0.76),Vector3(0,-0.061,1.024),Vector3(0,0.011,1.15)],[0.107,0.221,0.222,0.105,0.019],chitin,PLATE,13)
	if not compact:
		for j in 6:
			var z := 0.457+0.097*j
			ring(_trunk,Vector3(0,-0.146+pow(j*0.049,2.0),z),Vector3(0,0.057*j,1).normalized(),0.228-0.023*maxi(0,j-3),0.018,horn,PLATE)
	_jack(_trunk,Vector3(0,0.218,-0.084),Vector3(0,0.942,-0.335),0.156)
	_head = joint(_trunk,Vector3(0,0.18,-0.28),"Compound")
	orb(_head,Vector3(0,0.078,-0.075),Vector3(0.233,0.166,0.173),chitin,Vector3.ZERO,PLATE)
	for s: int in [-1,1]:
		var lens := Vector3(s*0.188,0.119,-0.148)
		orb(_head,lens,Vector3(0.114,0.151,0.106),Color("371f15"),Vector3(0,0,-s*0.353),GLASS)
		if not compact:
			# Glossy facets are scattered on the anterior hemisphere of each lens.
			for j in 7:
				var pitch := j*0.31-0.923
				for k in 6:
					var yaw := (k-2.03+(j%2)*0.43)*0.397+s*0.237
					var p := Vector3(sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))
					var tip := lens+(p*Vector3(0.112,0.151,0.104)).rotated(Vector3.BACK,-s*0.353)
					orb(_head,tip,Vector3.ONE*0.012,Color("6b3618").lerp(pigment,0.209+0.19*p.y),Vector3.ZERO,GLASS)
		var antenna := joint(_head,Vector3(s*0.045,0.188,-0.127))
		_signal.append(antenna)
		tube(antenna,[Vector3.ZERO,Vector3(s*0.071,0.228,-0.048),Vector3(s*0.231,0.421,-0.013),Vector3(s*0.354,0.488,0.142)],[0.028,0.014,0.011,0.006],pigment,PLATE,7)
		orb(antenna,Vector3(s*0.354,0.488,0.142),Vector3(0.019,0.015,0.035),AMBER,Vector3.ZERO,LIGHT)
		tube(_head,[Vector3(s*0.097,0.038,-0.176),Vector3(s*0.099,-0.044,-0.24),Vector3(s*0.024,-0.106,-0.231)],[0.06,0.049,0.002],horn,PLATE,9)
		var grasp := joint(_trunk,Vector3(s*0.148,-0.051,-0.243))
		_lobes.append(grasp)
		tube(grasp,[Vector3.ZERO,Vector3(s*0.238,-0.113,0.034),Vector3(s*0.318,0.163,-0.243)],[0.075,0.083,0.056],chitin,PLATE,9)
		var tip := joint(grasp,Vector3(s*0.318,0.163,-0.243))
		_digits.append(tip)
		tube(tip,[Vector3.ZERO,Vector3(-s*0.082,-0.227,-0.121),Vector3(-s*0.189,-0.393,-0.142),Vector3(-s*0.27,-0.433,-0.091)],[0.057,0.046,0.019,0.003],pigment,PLATE,10)
		if not compact:
			for j in 5:
				var origin := Vector3(-s*0.024*j,-0.041-0.048*j,-0.026*j-0.019)
				tube(tip,[origin,origin+Vector3(-s*0.016,-0.074,0.093)],[0.026,0.003],BONE,PLATE,6)
			_jack(tip,Vector3(s*0.021,-0.035,-0.035),Vector3(s*0.544,0,-0.839),0.049)
		# Elytra shelter a ribbed flight membrane that opens on throttle.
		var wing := joint(_trunk,Vector3(s*0.095,0.126,0.082))
		_lobes.append(wing)
		var leading := [Vector3.ZERO,Vector3(s*0.208,0.164,0.241),Vector3(s*0.283,0.237,0.577),Vector3(s*0.257,0.211,0.881),Vector3(s*0.166,0.138,1.02)]
		var trailing := [Vector3(-s*0.038,0,0),Vector3(-s*0.068,0.062,0.23),Vector3(-s*0.078,0.112,0.611),Vector3(s*0.031,0.122,0.85),Vector3(s*0.155,0.131,1.015)]
		foil(wing,trailing,leading,horn.lightened(0.087),VEIL,-s*0.043)
		tube(wing,leading,[0.045,0.042,0.031,0.023,0.007],pigment,PLATE,8)
		if not compact:
			for j in 6:
				var vein := []
				for n in 5:
					var mix := (j+1)/7.0
					var p := (leading[n] as Vector3).lerp(trailing[n],mix)
					p.y += 0.047*sin(mix*PI)
					vein.append(p)
				tube(wing,vein,[0.008,0.006,0.006,0.004,0.001],pigment,PLATE,6)
		for j in 3:
			var z := j*0.31-0.32
			var hip := Vector3(s*0.131,0.748,z)
			var knee := Vector3(s*(0.483+0.067*j),0.833-0.091*j,z*1.93+0.124)
			var pad := Vector3(s*(0.627+0.083*j),0.009,z*2.15+0.129)
			var leg := _strut(hip,knee,pad,j*PI+s*PI/2.0,0.039,horn,chitin)
			if not compact:
				var b := leg.last
				for k in 5:
					var at := b*(0.366+0.102*k)
					tube(leg.lower,[at,at+Vector3(s*0.045,-0.097,0.037)],[0.023,0.001],chitin,PLATE,6)
				for k in 3:
					tube(leg.lower,[b*0.92,b+Vector3(s*0.013,0.01,0),b+Vector3(s*0.054*cos(k*2.0),0,0.066*sin(k*2.0))],[0.021,0.013,0.001],horn,PLATE,6)
				tube(leg.lower,[b*0.101,b*0.147,b*0.369],[0.042,0.054,0.033],pigment,PLATE,7)

# Offset caps with uneven margins. Each radial section runs from the
# umbo to the edge, then turns under it to the base of a gill.
func _shelf(host: Node3D, at: Vector3, r: float, phase: float) -> void:
	var ochre := Color("8e4019").lerp(Color("b9672b"),0.37+0.29*sin(phase))
	var lift := Vector3.UP*r
	if compact:
		orb(host,at+lift*0.14,Vector3(1,0.323,0.846)*r,ochre,Vector3(0,0,0.11*cos(phase)))
		orb(host,at-lift*0.041,Vector3(1.02,0.165,0.849)*r,BONE)
		orb(host,at-Vector3(0,0.161,0.596)*r,Vector3.ONE*r*0.088,TEAL,Vector3.ZERO,LIGHT)
		return
	var previous := []
	for i in 16:
		var a := i*TAU/15.0
		var m := 1.0+0.084*sin(3.0*a+phase)+0.026*sin(7.0*a)
		var rim := r*m*Vector3(cos(a),0.112*cos(a+phase)+0.061*sin(4.0*a),sin(a)*0.863)
		var edge := [at+lift*0.416+rim*0.001,at+lift*0.397+rim*0.347,at+lift*0.241+rim*0.764,at+lift*0.071+rim*0.964,at+rim,at-lift*0.038+rim*0.902,at-lift*0.091+rim*0.388,at-lift*0.343+rim*0.117]
		if i>0:
			foil(host,previous.slice(0,4),edge.slice(0,4),ochre.darkened(0.055*absf(sin(a))),SKIN,r*0.011)
			foil(host,previous.slice(3),edge.slice(3),BONE,SKIN,r*0.016)
			tube(host,edge.slice(5),[0.006,0.014,0.009],MARROW.lightened(0.47),SKIN,5)
			if i%4==1:
				orb(host,edge[6],Vector3(0.019,0.026,0.02),TEAL,Vector3.ZERO,LIGHT)
			if i%3!=0:
				orb(host,edge[2],Vector3(0.018,0.008,0.021),BONE)
		previous = edge

func _mycelium() -> void:
	focus = Vector3(0.036,1.119,-0.282)
	close_size = 1.275
	_trunk = joint(self,Vector3(0,0.533,0),"Hyphes")
	var bark := Color("533425")
	var stem := Color("9c7658")
	var crown := Vector3(-0.109,0.802,0.038)
	tube(_trunk,[Vector3.ZERO,Vector3(-0.111,0.239,-0.043),Vector3(-0.018,0.541,0.079),crown],[0.278,0.18,0.154,0.121],stem,SKIN,12)
	_shelf(_trunk,crown,0.493,1.4)
	if not compact:
		for i in 11:
			var a := i*TAU/11.0
			var p := Vector3(sin(a),0,cos(a))
			tube(_trunk,[p*0.252,Vector3(-0.111,0.239,-0.043)+p*0.179,Vector3(-0.018,0.541,0.079)+p.rotated(Vector3.UP,0.7)*0.149,crown+p*0.096],[0.041,0.032,0.019,0.009],bark.lightened(0.36),SKIN,6)
		ring(_trunk,Vector3(-0.02,0.441,0.043),Vector3(0.281,0.932,0.229).normalized(),0.184,0.038,paint,METAL)
	_jack(_trunk,Vector3(-0.022,0.498,-0.133),Vector3.FORWARD,0.081)
	for i in 6:
		var a := i*TAU/6.0+0.326
		var out := Vector3(cos(a),0,sin(a))
		var turn := out.cross(Vector3.UP)
		var stalk := joint(_trunk,out*0.106+Vector3.UP*(0.092+0.184*(i%2)))
		_lobes.append(stalk)
		var reach := out*(0.39+0.057*sin(i*3.1))+Vector3.UP*(0.171+0.129*cos(2.46*i))
		var branch := reach*0.447-Vector3.UP*0.098
		tube(stalk,[Vector3.ZERO,branch,reach-Vector3.UP*0.061,reach],[0.113,0.081,0.066,0.083],stem,SKIN,9)
		_shelf(stalk,reach,0.326+0.066*sin(i*1.14),float(i))
		var sensor := joint(stalk,branch)
		_signal.append(sensor)
		var tip := out*0.162+Vector3.DOWN*0.169+turn*0.086
		tube(sensor,[Vector3.ZERO,out*0.156+Vector3.DOWN*0.057,tip],[0.025,0.019,0.009],stem)
		orb(sensor,tip,Vector3(0.02,0.042,0.02),TEAL,Vector3.ZERO,LIGHT)
		if not compact:
			_shelf(stalk,branch+turn*0.067,0.181,i+0.7)
	for i in 4:
		var a := i*TAU/4.0+0.7854
		var out := Vector3(cos(a),0,sin(a))
		var turn := out.cross(Vector3.UP)
		# Individual rootlets splay around the load-bearing taproot.
		var leg := _strut(out*0.179+Vector3.UP*0.523,out*0.442+turn*0.158+Vector3.UP*0.344,out*0.597+Vector3.UP*0.017,PI*(i%2)+i*0.132,0.073,bark,stem)
		if not compact:
			for j in 7:
				var b := j*TAU/7.0
				var fan := Vector3(sin(b),0,cos(b))
				var f := leg.last
				var fibre := bark.lerp(stem,0.52+0.42*sin(b*4.0))
				tube(leg.lower,[fan*0.031,f*0.31+fan*0.079,f*0.61+fan.rotated(Vector3.UP,1.2)*0.055,f*0.864+fan*0.076,f+fan*0.116],[0.017,0.022,0.014,0.015,0.005],fibre,SKIN,6)
				tube(leg.upper,[fan*0.086,leg.first*0.5+fan.rotated(Vector3.UP,0.7)*0.089,leg.first+fan*0.031],[0.036,0.027,0.017],fibre,SKIN,6)

# Separate planar faces preserve sharp quartz edges in grazing light.
func _prism(host: Node3D, at: Vector3, vector: Vector3, width: float, hue: Color, finish: int) -> void:
	if compact:
		tube(host,[at,at+vector*0.31,at+vector*0.76,at+vector],[width*0.61,width,width*0.794,0.004],hue,finish,5)
		return
	var axis := vector.normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x)<0.92 else Vector3.FORWARD).normalized()*width
	var last := []
	for i in 7:
		var cross_axis := u.rotated(axis,i*TAU/6.0)
		var shoulder := 0.714+0.064*cos(i*TAU/3.0)
		var line := [at+cross_axis*0.63,at+vector*0.279+cross_axis,at+vector*shoulder+cross_axis*0.822,at+vector+cross_axis*0.009]
		if i>0:
			var tint := hue.darkened(0.32*absf(cos(1.63*i)))
			foil(host,last.slice(0,3),line.slice(0,3),tint,finish)
			foil(host,last.slice(2),line.slice(2),tint.lightened(0.179),finish)
			if finish==GLASS and i%2==1:
				tube(host,line.slice(1),[0.004,0.006,0.001],hue.lightened(0.46),finish,4)
		last = line

func _lithra() -> void:
	focus = Vector3(0,1.134,-0.134)
	close_size = 1.326
	_trunk = joint(self,Vector3(0,0.755,0),"Gangue")
	var basalt := Color("26262a")
	var granite := Color("494345")
	var amethyst := Color("773e66")
	var quartz := Color("b7a4b9")
	orb(_trunk,Vector3.ZERO,Vector3(0.466,0.296,0.394),basalt,Vector3.ZERO,ROCK)
	_prism(_trunk,Vector3(0,0.084,0),Vector3(0.141,1.01,0.117),0.236,amethyst,GLASS)
	for i in 3:
		var a := i*TAU/3.0
		var out := Vector3(sin(a),0,cos(a))
		var hip := out*0.262+Vector3.UP*0.761
		var leg := _strut(hip,out*0.702+Vector3.UP*0.581,out*0.889+Vector3.UP*0.026,a,0.105,basalt,granite)
		_prism(leg.lower,-leg.last*0.149,leg.last*1.12,0.137,granite,ROCK)
		if not compact:
			_prism(leg.upper,-leg.first*0.093,leg.first*1.238,0.155,basalt,ROCK)
			for k in 3:
				var point := leg.last*k*0.241+out*(0.09-0.017*k)
				_prism(leg.lower,point,leg.last*0.379+out*0.043,0.061,basalt,ROCK)
				tube(leg.lower,[point,point+leg.last*0.276],[0.013,0.008],AMBER,LIGHT,5)
	for i in 8:
		var a := i*TAU/8.0+0.138
		var out := Vector3(sin(a),0,cos(a))
		var start := out*0.243
		_prism(_trunk,start-Vector3.UP*0.197,out*0.306+Vector3.UP*0.346,0.167,basalt,ROCK)
		if not compact:
			_prism(_trunk,start+Vector3.DOWN*0.189,out*0.24+Vector3.UP*0.078,0.121,granite,ROCK)
		var reed := joint(_trunk,start+Vector3.UP*0.086)
		_lobes.append(reed)
		var shaft := out*(0.315+0.073*sin(2.53*i))+Vector3.UP*(0.563+0.235*sin(4.022*i))
		_prism(reed,Vector3.ZERO,shaft,0.12+0.031*sin(i*4.3),quartz if i%3==0 else amethyst,GLASS)
		if not compact:
			for j in 3:
				var vein := out*(0.107+0.008*j)+out.cross(Vector3.UP)*(-0.048+j*0.026)
				tube(reed,[vein+shaft*0.096,vein+shaft*0.275,vein*0.988+shaft*(0.444+j*0.076),shaft*0.913+vein*0.32],[0.003,0.007,0.005,0.001],quartz,GLASS,5)
			_prism(reed,out*0.147,shaft*0.529,0.082,amethyst.lightened(0.167),GLASS)
			var pos := out*0.416
			tube(_trunk,[pos-Vector3.UP*0.197,pos+out*0.026,pos+out*0.071+Vector3.UP*0.083],[0.004,0.012,0.004],AMBER,LIGHT,6)
	# Opposed resonators transmit steering deflection through the harness.
	for s: int in [-1,1]:
		var plate := joint(_trunk,Vector3(s*0.088,-0.022,-0.287))
		_signal.append(plate)
		_prism(plate,Vector3.ZERO,Vector3(s*0.329,0.061,-0.158),0.1,granite,ROCK)
		tube(plate,[Vector3(0,0,-0.083),Vector3(s*0.138,0,-0.171),Vector3(s*0.297,0.04,-0.164)],[0.013,0.019,0.007],AMBER,LIGHT)
		tube(_trunk,[Vector3(s*0.44,0.1,0),Vector3(s*0.321,0.163,-0.319),Vector3(0,0.119,-0.443)],[0.038,0.034,0.04],paint,METAL,7)
	_jack(_trunk,Vector3(0,0.113,-0.454),Vector3.FORWARD,0.098)

func animate(t: float, pace: float, work: float, radio: float) -> void:
	if compact:
		return
	var air := sin(t*1.73+species)
	var sweep := sin(t*2.7)
	var pulse := radio*(0.62+0.38*sin(t*16.1))
	# The stand display changes from setting the contacts to applying
	# pressure at 2.6 s. Keep both phases continuous around this instant.
	var load_phase := smoothstep(2.29,2.91,t)
	var grip := work*load_phase
	var steer := work*sin(t*3.47+0.42)*(0.43+0.57*load_phase)
	if species!=8:
		var offset := Vector3(0.021*sin(_stride)*pace,0.008*air+0.016*pace*sin(2.0*_stride),-0.017*work)
		if species==7:
			offset.x += 0.074*steer
			offset.y -= 0.071*work
		elif species==11:
			offset.y -= 0.049*work
		_trunk.position = Vector3(0,_height,_reach)+offset
		_walk(t,pace,offset)
	match species:
		6:
			_head.rotation = Vector3(-0.15*work+0.09*pulse,0.176*sweep+0.29*steer,0.051*air)
			for i in 2:
				var s := i*2.0-1.0
				_lobes[i].rotation = Vector3(0.051*s*air+0.24*work+0.093*steer*s,0.04*sweep+0.093*steer,0.19*s*work)
				_digits[i].rotation.y = -s*(0.091*pulse-0.177*work+0.575*grip+0.09*steer*s)
		7:
			_head.rotation = Vector3(-0.259*work+0.023*air+0.048*pulse,0.041*air+0.213*steer,-0.072*steer)
			_digits[0].rotation.x = -0.024*(1.0+air)-0.25*pulse
		8:
			_trunk.rotation.y = pace*0.19*sweep
			var squeeze := grip*(0.133+0.033*sin(t*6.2))
			_coil.scale = Vector3(1.0-squeeze+pace*0.064*sweep,1.0+squeeze*0.41,1.0-0.67*squeeze-pace*0.071*sweep)
			_lobes[0].position = _coil_tip*_coil.scale
			_lobes[0].rotation = Vector3(-work*0.139+0.014*air,0.064*sweep,0.051*air+pace*0.086*sweep)
			_head.rotation = Vector3(0.083*work-0.032*air,0.174*steer-0.104*sweep,0.072*sweep)
			_signal[0].rotation.x = -0.255*pulse
			for i in 2:
				var s := i*2.0-1.0
				_lobes[1+i].rotation.y = -s*(0.415-0.346*work-0.133*pulse+0.062*air)
				_digits[i].rotation = Vector3(0.46*work+0.084*s*steer,s*(0.049*air+0.369*work+0.098*s*steer),0)
		9:
			_head.rotation = Vector3(-0.079*work+0.045*sweep,0.131*air+0.166*steer,0.072*air)
			for i in 2:
				var s := i*2.0-1.0
				_lobes[2*i].rotation = Vector3(work*0.349+s*steer*0.113,s*(-0.216*work+0.421*grip),0.066*s*air)
				_lobes[2*i+1].rotation = Vector3(-0.279*work-0.06*air-0.059*pulse,s*(0.279*work+pace*0.135),0.041*s*sweep)
				_digits[i].rotation.x = 0.038*air+0.255*grip+0.091*s*steer
				_signal[i].rotation = Vector3(-0.17*pulse+0.072*air,0.116*sweep,s*(0.167*pulse+0.084*air))
		10:
			for i in _lobes.size():
				var wave := sin(t*2.173-TAU*i/6.0)
				_lobes[i].rotation = Vector3(-0.087*work+0.076*wave,0.121*steer,0.107*wave)
				_signal[i].scale = Vector3.ONE*(1.0+work*0.325+grip*wave*0.166)
				_signal[i].rotation = Vector3(work*0.55+0.519*pulse,0.393*wave,0.147*wave+steer*0.236)
		11:
			for i in _lobes.size():
				var a := i*TAU/8.0+0.138
				var tilt := 0.048*air+0.192*work+(0.079*radio+0.128*grip)*sin(t*11.3-a)
				_lobes[i].rotation = Vector3(cos(a)*tilt,0.074*steer,-sin(a)*tilt+0.138*steer)
			for i in 2:
				var s := i*2.0-1.0
				_signal[i].rotation.z = 0.203*steer-s*(0.053*air+0.163*pulse+0.221*work)
