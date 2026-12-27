extends "res://scripts/visual/scenery_fabrication.gd"
## Assemblies in local space, with the same vertex masks as circuit props.
## Each kit can be instanced, including the independent rotor and collector.

const INK := Color("162338")
const BONE := Color("e9eddf")
const OXIDE := Color("eb6230")


func monolith(region: int, variation: int, distant: bool) -> ArrayMesh:
	# The buried skirt is the collision footprint. Split each summit into
	# wind-cut buttes, terraced coral stacks or leaning shear blades.
	rng.seed = 19014 + variation * 661 + region
	var palette := ["502821","793928","ad492b","cb6a3d","f6ac6a","eea166"]
	if region==1:
		palette = ["193f42","215759","285445","1c6657","568d4b","abc96c"]
	if region==2:
		palette = ["092058","0a4474","236da9","4ac7ed","b5f4fe","e6fbff"]
	if region==3:
		palette = ["1d1828","583142","302738","443643","534156","f76431"]
	if region==4:
		palette = ["261d1e","5c3026","7a3a22","9f4f28","ad7533","dd9e48"]
	if region==5:
		palette = ["1c1536","282040","282353","352755","533d86","9b91e4"]
	var width := 1.0 if not distant else 0.9
	var mass := _stack(region,8 if distant else 18,Vector3.ZERO,Vector2(width,0.98),0.38,0,palette,distant)
	if distant and variation==9:
		return _tool.commit()
	var count := (2 if distant else 3) + variation%3
	var alpha := rng.randf_range(0,TAU)
	for i in count:
		var az := alpha + i*2.39
		var span := 0.45 if i==0 else rng.randf_range(0.39,0.63)
		var base := Vector3(cos(az),0,sin(az)) * span
		var r := 0.56 if i==0 else rng.randf_range(0.16,0.38)
		var h := 1.0 if i==0 else rng.randf_range(0.35,1.08)
		if variation%3==0:
			# Broken tableland. Adjacent columns share a level brow.
			h = 0.83+0.12*sin(az*1.6)
			r = minf(0.97-Vector2(base.x,base.z).length()*0.79,r*1.18)
		elif variation%3==1:
			# Split spires leave the skyline visible between the peaks.
			h *= 0.58 if i>1 else 1.06
			r *= 0.68 if i>0 else 0.75
		if region in [2,5]:
			r *= 0.76
		if i==0:
			base *= 0.55
		var top := _stack(region,7 if distant else 13,base,Vector2(r,r*rng.randf_range(0.61,1.1)),h,i+1,palette,distant)
		if not distant and region==1:
			for j in 3:
				_fronds(top[j*4],0.18+r*0.36,_metal(Color("76b550").darkened(rng.randf()*0.22)),6,0.074)
	if region==4 and variation!=9:
		_elder(variation,distant)
	if not distant:
		_rim_detail(region,variation,mass,palette)
	return _tool.commit()


# Giant orchard trees. Wide leaf plates stay above vehicle height, while
# the exposed roots share the collision radius of the underlying outcrop.
func _elder(variation: int, distant: bool) -> void:
	var trunk := Color("75412e").srgb_to_linear()
	var height := 1.37+0.14*(variation%3)
	var joint := Vector3.UP*height+Vector3(0.093*sin(variation),0,0.12*cos(variation))
	_shoot(Vector3.UP*0.15,joint,0.53,0.24,trunk,10)
	var arms := 6 if distant else 11
	for index in arms:
		var yaw := TAU*index/arms+variation*0.43
		var aim := Vector3.RIGHT.rotated(Vector3.UP,yaw)
		var reach := rng.randf_range(0.54,1.31)
		var bough := joint+aim*reach*0.44-Vector3.UP*(0.07+0.21*sin(index*3.9))
		var tip := joint+aim*reach+Vector3.UP*(0.09+0.18*cos(index*1.58))
		_shoot(joint*0.71,bough,0.135,0.077,trunk)
		_shoot(bough,tip,0.084,0.043,trunk,5)
		if not distant and index%2:
			var end := tip+Vector3.DOWN*rng.randf_range(0.23,0.42)
			_shoot(tip,end,0.014,0.006,trunk,4)
			_shoot(end,end+Vector3.DOWN*0.066,0.014,0.028,_light(AMBER),6)
		for k in (5 if distant else 7):
			var axis := aim.rotated(Vector3.UP,k*2.39+variation)
			var b := tip+Vector3.UP*(0.012+0.094*sin(index*3.1+k))
			var stem := axis*(0.39+0.1*sin(k*1.72))+Vector3.UP*(0.19+0.12*cos(k*3.3+index))
			var width := axis.cross(Vector3.UP)*(0.47+0.16*cos(index+k*0.57))
			_leaf_fan(b,stem,width,(index+k+variation)%4)


func _leaf_fan(at: Vector3, stem: Vector3, side: Vector3, quadrant: int) -> void:
	# Two sides bend away from the stem. The middle seam also keeps the
	# root fixed when the frond twists in the vertex shader.
	var origin := Vector2(quadrant%2,floori(quadrant*0.5))*0.5
	var n := side.cross(stem).normalized()
	for j in 2:
		for uv: Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]:
			var st := Vector2(0.5*(uv.x+j),uv.y)
			var spread := st.x*2.0-1.0
			var pos := at+side*spread+stem*(0.92-st.y)-Vector3.UP*(spread*spread*0.087)
			_tool.set_normal(n)
			_tool.set_uv(origin+Vector2(0.006,0.003)+st*Vector2(0.488,0.494))
			_tool.set_color(Color(0.9,0.57,0.18,0.32))
			_tool.add_vertex(pos)
			_tool.add_index(_count)
			_count += 1


# The outside faces are scaled with the rock body, not the terrain grid.
# These ledges and fans stay within the footprint or high above the pilot.
func _rim_detail(region: int, variation: int, mass: PackedVector3Array, tones: Array) -> void:
	for i in 12:
		var radial := Vector3.RIGHT.rotated(Vector3.UP,(i+0.12*variation)*TAU/12)
		var across := radial.cross(Vector3.UP)
		var scale := rng.randf_range(0.69,1.12)
		var foot := radial*rng.randf_range(0.66,0.83)+Vector3.DOWN*0.14
		var shelf := mass[(i*3+variation)%mass.size()]
		var tint := Color(tones[2+i%3]).srgb_to_linear()
		match region:
			0:
				# Sandstone fluting and stepped caprock. Build an irregular
				# ring of buttes, with occasional narrow mushroom spires.
				var y := (0.28 + 0.41*pow(sin(i*0.46+variation),2))*scale
				var top := foot + Vector3.UP*(y+0.12) - radial*0.11
				var r := minf(0.98-Vector2(foot.x,foot.z).length(),0.20*scale)
				_shoot(foot,top,r,r*0.69,tint,7)
				_crown(top,r*0.85,r*0.55,tint.lightened(0.092),0.013)
				if i%3==0:
					_crown(top-Vector3.UP*0.105,r*1.04,r*0.67,tint.darkened(0.14),0.025)
			1:
				# Tide-worn pillars with bracket coral, polyps, hanging roots
				# and a distinct canopy above the waterline.
				var branch := foot + Vector3.UP*rng.randf_range(0.42,0.77) - radial*0.08
				_shoot(foot,branch,0.119,0.055,tint.darkened(0.26),6)
				var coral := Color("fb8c61" if i%4==0 else "17a497" if i%2==0 else "69ab62")
				for k in 3:
					var ledge := branch + Vector3.UP*(0.01+k*0.031) + across*(0.055*k-0.058)
					_crown(ledge,(0.136-k*0.024)*scale,0.078,_metal(coral.darkened(0.34-k*0.14)),0.008)
				if i%2==0:
					for k in 4:
						var vine := branch + radial*0.073 + across*(0.037*k-0.052)
						var tip := vine + Vector3.DOWN*rng.randf_range(0.06,0.22) + radial*0.017
						_shoot(vine,tip,0.011,0.003,_metal(Color("61aa6b")),4)
						_shoot(tip,tip+Vector3.DOWN*0.017,0.006,0.001,_light(coral),4)
			2:
				# Tall frozen blades, separated by snow shelves and icicles.
				var edge := shelf - Vector3.UP*0.034
				_crown(edge,0.185*scale,0.067,Color("d9f9ff").srgb_to_linear(),0.013)
				for j in 3:
					var tooth := edge+across*(0.042*j-0.052)+radial*0.083
					_shoot(tooth,tooth-Vector3.UP*rng.randf_range(0.062,0.28),0.029,0.001,tint,5)
				var spike := foot + Vector3.UP*rng.randf_range(0.5,0.98) - radial*0.112
				_shoot(foot,spike,0.133,0.008,tint.lightened(0.16),5)
			4:
				var root := foot + radial*0.024
				var joint := radial*0.46+Vector3.UP*(0.25+scale*0.13)
				_shoot(root,joint,0.15,0.081,tint,7)
				_shoot(joint,Vector3.UP*0.74,0.085,0.062,tint.darkened(0.08),6)
				if i%3==0:
					_crown(joint,0.27,0.09,_metal(Color("d66721")),0.021)
			5:
				var axle := foot+Vector3.UP*scale*rng.randf_range(0.45,0.97)-radial*0.17
				_shoot(foot,axle,0.122,0.052,tint,5)
				_shoot(axle,axle+Vector3.UP*0.094,0.052,0.001,tint.lightened(0.23),5)
				if i%4==0:
					_shoot(foot+radial*0.062,axle,0.011,0.004,_light(Color("a887ff")),3)
			3:
				# Columnar joints. Tiny hot seams follow the broken caps.
				var top := foot + Vector3.UP*(0.34+0.54*scale*absf(sin(i*0.4+variation)))
				var r := 0.123*scale
				_shoot(foot,top,r,r,tint,6)
				var ember := i%4==variation%4
				_crown(top,r*1.015,r*0.92,_light(Color("ff6322")) if ember else tint,0.006)
				_crown(top+Vector3.UP*0.022,r*0.98,r*0.79,tint.darkened(0.18),0.015)


func _crown(at: Vector3, radius: float, cap: float, tint: Color, thick: float) -> void:
	# Two six-sided rings and a closed crown, with normals facing out.
	var foot := at-Vector3.UP*thick
	var peak := at+Vector3.UP*thick
	var last := Vector3.RIGHT
	for j in range(1,7):
		var dir := Vector3.RIGHT.rotated(Vector3.UP,-j*PI/3.0)
		var upper := peak+last*cap
		var next := peak+dir*cap
		_facet(foot+last*radius,foot+dir*radius,upper,tint)
		_facet(upper,foot+dir*radius,next,tint)
		_facet(peak,upper,next,tint)
		_facet(foot,foot+dir*radius,foot+last*radius,tint.darkened(0.46))
		last = dir


func _stack(region: int, count: int, center: Vector3, radii: Vector2, height: float, index: int, palette: Array, distant: bool) -> PackedVector3Array:
	var profile := PackedVector2Array([Vector2(1.03,-0.54),Vector2(1.0,0),Vector2(0.87,0.16),Vector2(0.69,0.32),
		Vector2(0.81,0.35),Vector2(0.73,0.43),Vector2(0.61,0.5),Vector2(0.84,0.56),Vector2(0.72,0.67),
		Vector2(0.51,0.77),Vector2(0.67,0.82),Vector2(0.61,0.94),Vector2(0.48,1)])
	if region == 1:
		profile = PackedVector2Array([Vector2(1.04,-0.55),Vector2(1,0),Vector2(0.81,0.19),Vector2(0.64,0.41),
			Vector2(0.7,0.49),Vector2(0.68,0.67),Vector2(0.94,0.79),Vector2(1.03,0.94),Vector2(0.76,1)])
	if region == 2:
		profile = PackedVector2Array([Vector2(1.04,-0.55),Vector2(1,0),Vector2(0.92,0.18),Vector2(0.69,0.58),
			Vector2(0.44,0.85),Vector2(0.13,1)])
	if region==3:
		profile = PackedVector2Array([Vector2(1.0,-0.5),Vector2(0.89,0),Vector2(0.92,0.19),Vector2(0.77,0.22),
			Vector2(0.78,0.83),Vector2(0.68,0.85),Vector2(0.68,0.98),Vector2(0.62,1.0)])
	if region==4:
		profile = PackedVector2Array([Vector2(1,-0.5),Vector2(1,0),Vector2(0.86,0.14),Vector2(0.69,0.29),
			Vector2(0.59,0.55),Vector2(0.54,0.72),Vector2(0.45,0.83),Vector2(0.30,1)])
	if region==5:
		profile = PackedVector2Array([Vector2(1,-0.5),Vector2(0.97,0),Vector2(0.79,0.24),Vector2(0.82,0.35),
			Vector2(0.72,0.38),Vector2(0.59,0.81),Vector2(0.56,0.84),Vector2(0.025,1)])
	if index==0:
		profile = PackedVector2Array([Vector2(1.0,-0.58),Vector2(0.98,0.03),Vector2(0.95,0.46),Vector2(0.73,0.74),Vector2(0.66,1.0)])
	elif distant and region!=2:
		profile = PackedVector2Array([profile[0],profile[1],profile[3],profile[-5],profile[-3],profile[-1]])
	var tilt := Vector3(rng.randf_range(-0.15,0.21),0,rng.randf_range(-0.14,0.19))
	if region==2:
		tilt += Vector3(0.31,0,0.08)
	if index==0:
		tilt *= 0.05
	var rim := PackedVector3Array()
	var slopes := PackedFloat32Array()
	for i in count:
		var a := TAU*i/count
		var radius := rng.randf_range(0.92,1.04) if index==0 else rng.randf_range(0.73,1.23)
		rim.append(Vector3(cos(a)*radii.x,0,sin(a)*radii.y)*radius)
		slopes.append(rng.randf_range(-0.07,0.075)+sin(a)*0.07)
	var last := PackedVector3Array()
	var cut := rng.randf_range(0.0,0.28)
	for l in profile.size():
		var pair := profile[l]
		var y := pair.y*height if l else -0.51
		var layer := PackedVector3Array()
		var ledge := pair.x * (1.0 - cut*maxf(0,pair.y)) * (1.0 if l<2 else rng.randf_range(0.85,1.09))
		for i in count:
			var stagger := slopes[i]*height + rng.randf_range(-0.009,0.009)
			var point := center+rim[i]*ledge + tilt*y + Vector3.UP*(y + stagger)
			# Large stone meshes must not protrude through drivable ground.
			# Abutments built in metres are not normalized rock instances.
			if not distant and height<=1.2:
				var cap_xz := Vector2(point.x,point.z).limit_length(1.0 + smoothstep(0.24,0.92,point.y)*0.092)
				point.x = cap_xz.x
				point.z = cap_xz.y
			layer.append(point)
		if l > 0:
			var color := Color(palette[clampi(roundi(y*4.5+0.15),0,5)]).srgb_to_linear()
			if l+1<profile.size() and profile[l+1].x>pair.x:
				color = color.darkened(0.41)
			for i in count:
				var j := (i+1)%count
				var tone := color.darkened(rng.randf_range(0.0,0.25))
				_facet(last[i],last[j],layer[i],tone)
				_facet(layer[i],last[j],layer[j],tone)
		last = layer
	var cap := center+(Vector3.UP+tilt)*height
	for i in count:
		_facet(cap,last[i],last[(i+1)%count],Color(palette[5]).srgb_to_linear())
	return last


func rostrum(region: int) -> ArrayMesh:
	# Two packed mezzanines flank the start. Only the lamp and crowd wave
	# use a second draw. Clearance is defined by the site, not this mesh.
	var main := _metal([Color("be5537"),Color("208778"),Color("4261a6"),Color("753457"),Color("c78129"),Color("694ccc")][region])
	var glow := _light([Color("ffb453"),ICE,AMBER,Color("ff6930"),Color("9eff56"),Color("a7a5ff")][region])
	var alloy := _metal(BONE)
	var shade := _metal(INK)
	sides = 10
	for side: int in [-1,1]:
		var dir := float(side)
		for j in 3:
			var x := dir * (17.0 - j*1.52)
			_drum(Vector3(x,5.25,0),1.18,8.0,shade,Vector3(0,0,dir*0.06))
			_drum(Vector3(x,8.75,0),1.47,2.2,main)
		_drum(Vector3(17*dir,15.2,0),0.17,13,alloy)
		_drum(Vector3(17*dir,22.0,0),0.32,1.3,glow)
		for i in 4:
			box(Vector3(17.5*dir,16.3+i*1.0,0),Vector3(0.9,0.22,0.48),glow)
		box(Vector3(16.6*dir,6.6,2.21),Vector3(1.2,10.2,1.2),alloy,Vector3(0,0,side*0.19))
		box(Vector3(18*dir,9.3,-1.7),Vector3(1,13,1.4),alloy)
		box(Vector3(18*dir,13.4,1.9),Vector3(0.49,10.3,0.51),shade,Vector3(-0.74,0,0))
		for j in 3:
			box(Vector3(19.2*dir,7+j*1.1,1.2),Vector3(0.9,0.55,5.9),glow)
		# Propulsion visible from below on the return line.
		for i in 2:
			var base := Vector3((11.0+4.4*i)*dir,1.4,0)
			_drum(base,2.4,1.5,shade)
			_drum(base+Vector3.DOWN*0.68,2.08,0.6,glow)
			_drum(base+Vector3.DOWN*0.92,1.52,0.42,main)
		box(Vector3(14.5*dir,2.6,0),Vector3(9.4,2.5,6.8),alloy)
	box(Vector3(0,4.45,0),Vector3(37.4,1.55,9.5),shade)
	for step in 4:
		box(Vector3(0,5.6+step*0.79,3.8-step*1.67),Vector3(35.2,0.92,1.75),main if step%2==0 else alloy)
	box(Vector3(0,5.37,5.51),Vector3(38.4,2.8,1.45),shade)
	for i in range(-8,9):
		var x := i*2.15
		box(Vector3(x,5.43,6.37),Vector3(1.18,1.68,0.43),glow if i%4==0 else main,Vector3(0,0,-0.43))
	box(Vector3(0,4.15,6.29),Vector3(38.3,0.21,0.15),glow)
	box(Vector3(0,14.4,1),Vector3(40,1.1,13.4),main,Vector3(-0.18,0,0))
	box(Vector3(0,15.67,7.36),Vector3(41.8,1.13,0.85),alloy)
	box(Vector3(0,15.13,7.8),Vector3(40,0.48,0.66),glow)
	for i in range(-5,6):
		box(Vector3(i*3.92,14.11,1),Vector3(0.22,0.54,14),alloy,Vector3(-0.18,0,0))
	for i in 4:
		box(Vector3((i-1.5)*7.5,7.48,-4.23),Vector3(7,5.2,2),shade)
		box(Vector3((i-1.5)*7.5,9.35,-3.15),Vector3(6.7,1.41,0.45),_light(Color("32738c")))
	return _tool.commit()


func sky_projector(region: int) -> ArrayMesh:
	# Recessed heat sinks, split shell and a luminous vertical comb.
	sides=12
	var skin := _metal(Color(["ebbe79","90ddc9","deeafc","f36f3b","efb86e","b6afff"][region]))
	var ink := _metal(INK)
	var core := _light(Color("ff3860"))
	var white := _light(Color("ffe7d6"))
	_drum(Vector3.ZERO,1.14,4.6,ink)
	_drum(Vector3.DOWN*2.7,1.25,1.3,skin,Vector3.ZERO,0.66)
	_drum(Vector3.DOWN*3.4,0.95,0.27,core)
	_drum(Vector3.UP*2.58,1.29,1.6,skin,Vector3.ZERO,0.76)
	_drum(Vector3.UP*3.39,0.52,0.32,white)
	for j in 5:
		_drum(Vector3.UP*(j-2.0)*0.82,1.19,0.44,core if j%2==0 else ink,Vector3.ZERO,0.95)
	for side: int in [-1,1]:
		box(Vector3(side*1.14,0.44,0),Vector3(0.35,6.0,1.21),skin)
		box(Vector3(side*1.37,0.33,0),Vector3(0.16,4.7,0.60),core)
		for z: float in [-1.0,1.0]:
			box(Vector3(side*0.77,-0.43,float(z)*1.0),Vector3(0.4,4.2,0.38),ink)
			box(Vector3(side*0.77,0.54,float(z)*1.22),Vector3(0.2,2.1,0.10),white)
	return _tool.commit()


func sky_arrow() -> ArrayMesh:
	var hot := _light(Color("ff4165"))
	for side: int in [-1,1]:
		var a:=Vector3(side*13,1.3,0)
		_shoot(a,a+Vector3(side*2.75,-1.84,0),0.38,0.42,hot,6)
		_shoot(a+Vector3.UP*1.77,a+Vector3(side*2.75,-0.07,0),0.35,0.42,hot,6)
	return _tool.commit()


func sky_crown(region: int) -> ArrayMesh:
	var skin := _metal(Color(["4e2e28","155169","284178","512337","653719","2e2151"][region]))
	var trim := _metal(BONE)
	var hot := _light(Color("ff2952"))
	var white := _light(Color("f0ffff"))
	# Segmented top yoke. No post in the lane below the hovering structure.
	sides=8
	for i in 28:
		var az:=0.04+float(i)*(PI-0.08)/28.0
		var b:=az+(PI-0.08)/28.0
		var p := Vector3(cos(az)*17.2,7.8+sin(az)*10.0,0)
		var q := Vector3(cos(b)*17.2,7.8+sin(b)*10.0,0)
		_shoot(p,q,0.71,0.71,trim if i%7==0 else skin)
		_shoot(p-Vector3.UP*0.71,q-Vector3.UP*0.71,0.24,0.24,hot)
		for side: int in [-1,1]:
			var z:=Vector3(0,0,side)
			_shoot(p+z*0.88,q+z*0.88,0.17,0.17,white if i in [13,14] else hot)
			if i%2==0:
				_shoot(p+z*1.2,q+z*1.2+Vector3.UP*0.72,0.34,0.41,skin)
	for side: int in [-1,1]:
		var pos:=Vector3(side*17.16,6.2,0)
		_drum(pos,1.47,3.8,skin,Vector3.ZERO,0.81)
		_drum(pos-Vector3.UP*1.95,1.25,0.30,hot)
		_drum(pos-Vector3.UP*2.23,0.78,0.19,white)
		for i in 5:
			box(Vector3(side*16.75,7.0+i*0.74,0),Vector3(2.15,0.28,3.8),trim)
	return _tool.commit()


func courier() -> ArrayMesh:
	# Two ducted feet and a sealed carrier with a beacon on the rear.
	sides=16
	var white := _metal(Color("d4d8c6"))
	var hull := _metal(Color("304055"))
	var orange := _metal(Color("e66528"))
	var lit := _light(Color("44ffce"))
	box(Vector3.ZERO,Vector3(1.02,0.66,1.18),hull)
	box(Vector3(0,0.02,0),Vector3(0.94,0.59,1.23),orange)
	box(Vector3(0,0.24,0),Vector3(1.14,0.15,1.25),white)
	sides=12
	for side: int in [-1,1]:
		var anchor := Vector3(0.72*side,0.13,0)
		_drum(anchor,0.29,0.47,hull,Vector3.ZERO,1.18)
		_drum(anchor+Vector3.UP*0.24,0.27,0.05,lit)
		_drum(anchor+Vector3.UP*0.27,0.22,0.08,hull)
		_drum(anchor+Vector3.DOWN*0.29,0.20,0.17,lit,Vector3.ZERO,1.37)
		box(Vector3(0.33*side,0,0),Vector3(0.071,0.756,1.32),hull)
		box(Vector3(0.33*side,0.08,0.672),Vector3(0.051,0.4,0.026),lit)
		for j in 3:
			box(Vector3(side*0.104,j*0.09-0.13,0.627),Vector3(0.214,0.042,0.034),white,Vector3(0,0,side*0.37))
	return _tool.commit()


func start_drone() -> ArrayMesh:
	# Two independent flight pods flank the timing lights. The three
	# recessed lenses are driven separately from the race countdown.
	var mount := _metal(INK)
	var paint := _metal(OXIDE)
	var trim := _metal(BONE)
	var cyan := _light(ICE)
	sides = 18
	box(Vector3.ZERO,Vector3(10,3.8,2.15),mount)
	for i in 3:
		_drum(Vector3((i-1)*3.2,0,1.0),1.45,0.87,trim,Vector3(PI*0.5,0,0))
		_drum(Vector3((i-1)*3.2,0,1.38),1.30,0.4,mount,Vector3(PI*0.5,0,0))
	for side: int in [-1,1]:
		var p := Vector3(6.6*side,0,0)
		var rot := Vector3(0,0,side*0.13)
		box(Vector3(0,side*1.91,0),Vector3(11.9,0.23,2.36),trim)
		box(p,Vector3(3.2,1.1,2.8),mount)
		_drum(p,1.51,2.85,paint,rot,0.85)
		_drum(p+Vector3.DOWN*1.51,1.28,0.4,cyan,rot)
		_drum(p+Vector3.UP*1.54,1.16,0.39,mount,rot)
		for j in 3:
			box(p+Vector3(side*(1.22+j*0.48),0,0),Vector3(0.22,1.72-j*0.36,0.75),cyan,rot)
		box(p+Vector3(side*0.75,1.6,0),Vector3(0.21,3.0,0.5),trim,Vector3(0,0,-0.36*side))
		box(p+Vector3(side*1.24,3.1,0),Vector3(0.32,0.46,0.56),cyan)
	return _tool.commit()


func district(region: int) -> ArrayMesh:
	# Airborne salvage depot, buoyed floodgate, or a suspended heat exchanger.
	# Everything stays above the navigation envelope, poles are holographic.
	var alloy := _metal(BONE)
	var shade := _metal(INK)
	var paint := _metal(OXIDE)
	var glow := _light(ICE if region!=2 else AMBER)
	var back := Vector3(PI*0.5,0,0)
	sides = 20
	for side: int in [-1,1]:
		var anchor := Vector3(side*63,0,0)
		_drum(anchor,11.0,32.0,shade,back,0.85)
		_drum(anchor+Vector3.BACK*14,10.7,3.3,alloy,back)
		_drum(anchor+Vector3.BACK*16,9.3,1.0,glow,back)
		_drum(anchor+Vector3.BACK*17,8.5,1.8,shade,back)
		_drum(anchor+Vector3.BACK*18,3.3,2.1,paint,back)
		_drum(anchor+Vector3.FORWARD*16,10.0,1.5,glow,back)
		for i in 11:
			box(anchor+Vector3.UP.rotated(Vector3.BACK,i*TAU/11)*6.8+Vector3.BACK*17.84,Vector3(1.2,5.1,0.9),_metal(STEEL),Vector3(0.26,0,i*TAU/11))
		for i in 3:
			_drum(anchor+Vector3.BACK*(i*6.9-10),11.7,2.2,paint if i==0 else alloy,back)
		if region == 0:
			for i in 6:
				var pos := anchor + Vector3(side*(18+i*9.1),i*2.0+1,0)
				box(pos,Vector3(9,1,29),_metal(Color("337091")),Vector3(0,0,side*0.2))
				box(pos+Vector3.BACK*13.9,Vector3(9,1.4,1.1),glow)
				box(pos+Vector3.UP*0.55,Vector3(0.71,0.68,30),alloy)
		elif region == 1:
			_drum(anchor+Vector3.UP*14,5.6,22.5,alloy,Vector3.ZERO,0.46)
			_drum(anchor+Vector3.UP*22,10,6.1,_metal(STEEL))
			_drum(anchor+Vector3.UP*25,12.4,1.26,glow)
			for i in 4:
				box(anchor+Vector3(0,10.7+i*2.9,0),Vector3(15,1.1,20),paint)
		else:
			for i in 4:
				var pos := anchor+Vector3(side*10,12+i*4,i*6-10)
				_drum(pos,2.65,22.5+i*4,shade)
				_drum(pos+Vector3.UP*(11+i*2),3.7,7.1,paint)
				_drum(pos+Vector3.UP*(15+i*2),3.95,1.8,glow)
	for i in range(-6,7):
		var pos := Vector3(i*8.15,2.2*sin(PI*i/6.0),0)
		box(pos,Vector3(8.7,6.3,12.8),shade)
		box(pos+Vector3.UP*3.6,Vector3(7.7,1.55,14.0),paint if i%5==0 else alloy)
		box(pos+Vector3.BACK*6.5,Vector3(7.5,2.85,0.56),_metal(STEEL))
		box(pos+Vector3.BACK*6.85-Vector3.UP*0.72,Vector3(6.2,0.52,0.25),glow)
		box(pos-Vector3.UP*3.5,Vector3(7.86,1.7,13.2),alloy)
		for j in 3:
			box(pos+Vector3((j-1)*2.1,-4.61,0),Vector3(0.43,1.21,10.5),glow if region==2 else shade)
	return _tool.commit()


func undergrowth(region: int) -> ArrayMesh:
	rng.seed = 1689
	for i in 5:
		var t := float(i)*2.39
		var ray := Vector3(cos(t),0,sin(t))
		var a := ray * rng.randf_range(0,1.7)
		var b := a + Vector3.UP*rng.randf_range(0.32,1.07) + ray*rng.randf_range(0.09,0.51)
		var hue: Color = [Color("de9942"),Color("77ba47"),Color("6bb2ef"),Color("bb694c"),Color("d89728"),Color("9577d9")][region]
		if region in [2,3,5]:
			_shoot(a-Vector3.UP*0.26,b,0.35,0.05,hue.lightened(rng.randf()*0.49),5)
		else:
			_shoot(a-Vector3.UP*0.21,b,0.105,0.01,_metal(hue.darkened(0.16)),3)
			_fronds(b,0.74,_metal(hue),3,0.15)
			if i%2==1:
				_shoot(b,b+Vector3.UP*0.51,0.081,0.033,_light(Color("ffc678") if region==0 else Color("ef7f46")),4)
	return _tool.commit()


func collector() -> ArrayMesh:
	# Open, broken heliostat with mirrored scales and golden collecting rim.
	for i in 52:
		if i in [3,4,5,6,9,13,16,17,28,29]:
			continue
		var phi := TAU * float(i) / 52.0
		var up := Vector3.UP.rotated(Vector3.BACK,phi)
		var rot := Vector3(0,0,phi)
		var pos := up*155.0
		box(pos,Vector3(18.9,8,11),_metal(INK),rot)
		box(pos + up*3,Vector3(17.2,3.8,14),_metal(OXIDE if i%7 == 1 else BONE),rot)
		box(pos - up*4.6,Vector3(18.1,1.9,6.8),_light(AMBER),rot)
		if i%2 == 0:
			box(pos+up*11,Vector3(4,27,5),_metal(CERAMIC),rot)
			box(pos+up*15,Vector3(32,11,2),_metal(GUNMETAL),Vector3(0.18,0.15,phi))
			box(pos+up*20,Vector3(28,0.85,4),_light(ICE),rot)
	return _tool.commit()


func pump(region: int) -> ArrayMesh:
	var top := 126.0 if region == 1 else 85.0
	var light := _light(AMBER if region != 1 else ICE)
	sides = 16
	_drum(Vector3.UP*(top*0.5-9),15,top+18,_metal(INK),Vector3.ZERO,0.44)
	for i in 8:
		var r := TAU*i/8.0
		var axis := Vector3.FORWARD.rotated(Vector3.UP,r)
		var arms := Vector3(0.105,r,0)
		box(axis*10.4 + Vector3.UP*(top*0.46),Vector3(6,top*0.87,2.4),_metal(OXIDE if i%4 == 0 else BONE),arms)
		box(axis*11.8 + Vector3.UP*(top*0.46),Vector3(0.87,top*0.54,0.4),light,arms)
	for i in 4:
		var offset := 33.0 + i * 5.2
		_drum(Vector3.UP*offset,14.6,1.65,_metal(STEEL))
	for i in 3:
		_drum(Vector3.UP*(top-12+i*4.6),9.2,2.4,_metal(WHITE) if i == 0 else light)
	if region == 1:
		_drum(Vector3.UP*top,6.2,26,_metal(WHITE),Vector3(PI*0.5,0,0),0.7)
	else:
		_drum(Vector3.UP*(top+1.5),12.8,4,_metal(OXIDE))
		for i in 6:
			var axis := Vector3.FORWARD.rotated(Vector3.UP,i*TAU/6)
			_drum(axis*10+Vector3.UP*(top+7),1.85,19,_metal(BONE))
			_drum(axis*10+Vector3.UP*(top+17),1.1,3.4,light)
	return _tool.commit()


func current_wheel() -> ArrayMesh:
	sides = 24
	_drum(Vector3.ZERO,6,9,_metal(INK),Vector3(PI*0.5,0,0))
	_drum(Vector3.FORWARD*5,4,2,_light(AMBER),Vector3(PI*0.5,0,0))
	for blade in 3:
		var phi := TAU*blade/3
		var up := Vector3.UP.rotated(Vector3.BACK,phi)
		var edge := Vector3.RIGHT.rotated(Vector3.BACK,phi)
		for j in 9:
			var t := j/8.0
			var rot := Vector3(0,0,phi-0.42*t)
			var pos := up*(5.2+6.6*j)+edge*t*t*10.0
			var width := 5.3+6.3*sin(PI*t)
			box(pos,Vector3(width,7.4,1.5),_metal(WHITE if j != 7 else OXIDE),rot)
			box(pos+edge*width*0.34+Vector3.FORWARD,Vector3(1.2,7.2,0.75),_light(ICE),rot)
	return _tool.commit()


func relay() -> ArrayMesh:
	sides = 16
	var light := _light(Color("ffc650"))
	_drum(Vector3.UP*0.65,4.0,4.2,_metal(INK),Vector3.ZERO,0.66)
	_drum(Vector3.UP*9.5,1.1,18,_metal(CERAMIC))
	for i in 3:
		var axis := Vector3.FORWARD.rotated(Vector3.UP,TAU*i/3.0)
		_shoot(axis*4.4-Vector3.UP,Vector3.UP*10,1.3,0.46,_metal(OXIDE))
		box(axis*1.5+Vector3.UP*13.8,Vector3(1,6.2,0.9),light)
	for j in 3:
		_drum(Vector3.UP*(18+j*1.1),2.6-j*0.54,0.55,light)
	return _tool.commit()


func crest(tint: Color) -> ArrayMesh:
	# Holographic flag, intentionally permeable.
	var lamp := _light(tint)
	var metal := _metal(INK)
	box(Vector3(0,11.0,0),Vector3(1.5,23,1.55),metal)
	box(Vector3(0,14.6,0),Vector3(0.61,22,1.82),lamp)
	box(Vector3(0,18,0),Vector3(1.91,15,0.49),lamp)
	for j in 3:
		for side: int in [-1,1]:
			box(Vector3(1.72*side,25.0+j*3,0),Vector3(4.1,0.95,1.35),lamp,Vector3(0,0,0.50*side))
	return _tool.commit()



## Transit engines float high above the approach. The frame and the suspended
## lens turn independently. Their clear central aperture marks the safe side.
func transit(color: Color, inner: bool) -> ArrayMesh:
	var ink := _metal(INK)
	var paint := _metal(BONE)
	var glow := _light(Color("d4fffc"))
	var signal_color := _light(color)
	if inner:
		for i in 12:
			var angle:=TAU*i/12.0
			var b:=Basis(Vector3.BACK,angle)
			var pos:=b*Vector3.UP*9.3
			var pivot:=Vector3(0,0,angle)
			box(pos,Vector3(4.5,1.3,1.9),ink,pivot)
			box(pos*1.04,Vector3(3.2,0.64,2.1),paint,pivot)
			box(pos*0.91,Vector3(3.8,0.7,1.45),signal_color,pivot)
			for side: int in [-1,1]:
				box(pos+Vector3.BACK*side*1.14,Vector3(0.7,1.18,0.21),glow,pivot)
				if i%3==0:
					_shoot(pos*0.84+Vector3.BACK*side*1.4,pos*0.41+Vector3.BACK*side*2.7,0.64,0.14,paint)
		return _tool.commit()
	for i in 3:
		var b:=Basis(Vector3.BACK,TAU*i/3.0)
		var lower:=b*Vector3.UP*-16.5
		var pivot:=b.get_euler()
		for j in 9:
			var tile:=lower+b*Vector3.RIGHT*(j-4)*5.82
			box(tile,Vector3(5.78,4.0,5.1),ink,pivot)
			box(tile+b*Vector3.DOWN*2.12,Vector3(5.07,0.74,4.5),paint,pivot)
			box(tile+b*Vector3.UP*2.24,Vector3(5.7,0.67,4.3),signal_color,pivot)
			for side: int in [-1,1]:
				var mask:=tile+Vector3.BACK*side*2.65
				box(mask,Vector3(5.63,3.8,0.35),paint if j%3!=0 else ink,pivot)
				box(mask+Vector3.BACK*side*0.4,Vector3(5.04,1.76,0.63),ink,pivot)
				box(mask+Vector3.BACK*side*0.76,Vector3(3.84,0.6,0.32),glow if j==4 else signal_color,pivot)
		var apex:=b*Vector3.UP*32.5
		_shoot(apex-Vector3.BACK*3.1,apex+Vector3.BACK*3.1,4.2,4.2,ink,10)
		for side: int in [-1,1]:
			var bearing:=apex+Vector3.BACK*side*3.18
			_drum(bearing,3.94,1.21,paint,Vector3(PI*0.5,0,0))
			_drum(bearing+Vector3.BACK*side*0.66,3.13,0.58,ink,Vector3(PI*0.5,0,0))
			_drum(bearing+Vector3.BACK*side*1.44,2.57,1.25,signal_color,Vector3(PI*0.5,0,0))
			_drum(bearing+Vector3.BACK*side*2.05,1.56,0.45,glow,Vector3(PI*0.5,0,0))
			_shoot(b*Vector3(side*3.84,33.48,0),b*Vector3(side*6,39.73,0),0.8,0.18,paint)
	return _tool.commit()


func levitator(violet: Color) -> ArrayMesh:
	# Two interrupted induction hoops. A clear aperture leaves the pilot
	# visible through the top in orbit cameras and through the side in TPS.
	var ink := _metal(INK)
	var paint := _metal(BONE)
	var purple := _light(violet)
	var glow := _light(Color("fff3ff"))
	for i in 20:
		var angle := TAU*i/20.0
		var b := Basis(Vector3.UP,angle)
		var rot := Vector3(0,angle,0)
		var rim := b*Vector3(0,0,10.6)
		box(rim,Vector3(3.38,1.3,1.7),ink,rot)
		box(rim+Vector3.UP*0.68,Vector3(3.19,0.22,1.38),paint,rot)
		box(rim+b*Vector3.BACK*0.94,Vector3(2.7,0.66,0.34),purple,rot)
		box(rim-Vector3.UP*0.62,Vector3(2.55,0.29,1.46),glow,rot)
		if i%2==0:
			box(rim+b*Vector3(0,0.5,-1.7),Vector3(1.3,1.1,3.8),paint,rot)
			box(rim+b*Vector3(0,0,-2.8),Vector3(1.0,2.1,1.0),purple,rot)
			box(rim+b*Vector3(0,-1.7,0.4),Vector3(0.82,1.7,1.63),ink,rot)
			box(rim+b*Vector3(0,-2.45,0.51),Vector3(1.23,0.55,1.8),purple,rot)
		if i%5==0:
			for floor in 2:
				for side: int in [-1,1]:
					var tilt := (b*Basis(Vector3.BACK,-0.6*side)).get_euler()
					box(rim+b*Vector3(side*1.6,3.4+floor*2.9,0),Vector3(4.2,0.99,0.8),purple,tilt)
	return _tool.commit()


func mast(color: Color) -> ArrayMesh:
	var glow := _light(color)
	for side: int in [-1,1]:
		var tilt := Vector3(0,0,-0.13*side)
		box(Vector3(side*3.1,5,0),Vector3(1.5,16,1.7),_metal(INK),tilt)
		box(Vector3(side*3.1,7,0),Vector3(0.65,12.5,1.9),glow,tilt)
	box(Vector3(0,14,0),Vector3(13.4,1.22,2.25),glow)
	return _tool.commit()
