extends RefCounted
## Indexed anatomy, in metres. Forward is -Z. UV2 tags flexible parts
## independently of the pigmented surface. Small fins, individual feathers,
## eyes, carapace rings and filaments share the same draw call.
var mesh:=SurfaceTool.new()
var count:=0
const SKIN := Color(1,1,1,0)
const WHITE := Color(0.94,0.93,0.75,0.5)
const DARK := Color(0.042,0.035,0.051,0.5)
const BLUE := Color(0.11,0.31,0.67,0.5)
const GLOW := Color(0.37,0.98,1.0,1.0)
const EMBER := Color(1.0,0.25,0.013,1.0)
const AMBER := Color(1.0,0.63,0.11,1.0)
const U := Vector3.UP
const R := Vector3.RIGHT
const Z := Vector3.BACK


func build(species: int) -> ArrayMesh:
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	match species:
		0: _ray()
		1: _bell()
		2: _tern()
		3: _wyrm()
		4: _atlas()
		5: _veil()
	return mesh.commit()


func _vertex(pos: Vector3, n: Vector3, uv: Vector2, c: Color, motion: float, phase:=0.0) -> void:
	mesh.set_normal(n.normalized())
	mesh.set_uv(uv)
	mesh.set_uv2(Vector2(motion,phase))
	mesh.set_color(c)
	mesh.add_vertex(pos)
	count+=1


func _cell(at: int, step: int) -> void:
	mesh.add_index(at)
	mesh.add_index(at+step)
	mesh.add_index(at+1)
	mesh.add_index(at+1)
	mesh.add_index(at+step)
	mesh.add_index(at+step+1)


func _oval(at:Vector3, scale:Vector3, tone:=SKIN, bend:=0.0, tilt:=0.0, n:=18) -> void:
	var rotate:=Basis(Vector3.UP,tilt)
	for y in 11:
		var lat:=(float(y)/10-0.5)*PI
		var h:=maxf(0.002,cos(lat))
		for x in n+1:
			var a:=TAU*x/float(n)
			var v:=Vector3(cos(a)*h,sin(lat),sin(a)*h)
			_vertex(at+rotate*(v*scale),rotate*(v/scale),Vector2(x/float(n),y*0.1),tone,bend)
			if y and x: _cell(count-n-3,n+1)


func _tube(points:PackedVector3Array, radius:float, tip:float, tone:Color, bend:=0.0, phase:=0.0, n:=8) -> void:
	var last:=points.size()-1
	var right:=Vector3.RIGHT
	for i in points.size():
		var t:=float(i)/last
		var tangent:=points[maxi(0,i-1)].direction_to(points[mini(last,i+1)])
		if absf(right.dot(tangent))>0.996: right=Z if absf(tangent.z)<0.95 else U
		right=(right-tangent*right.dot(tangent)).normalized()
		var up:=tangent.cross(right)
		for j in n+1:
			var a:=TAU*j/n
			var offset:=right*cos(a)+up*sin(a)
			var width:=lerpf(radius,tip,t)
			_vertex(points[i]+offset*width,offset,Vector2(t,j/float(n)),tone,bend,phase)
			if i and j: _cell(count-n-3,n+1)


func _eyes(at:Vector3,size:float,iris:Color,bend:=0.0) -> void:
	for s: int in [-1,1]:
		var p:=Vector3(s*at.x,at.y,at.z)
		_oval(p,Vector3(1,0.91,1.36)*size,DARK,bend,0,14)
		p+=Vector3(0.42*s,0.07,-0.41)*size
		_oval(p,Vector3.ONE*size*0.74,iris,bend,0,14)
		p+=Vector3(0.3*s,0,-0.36)*size
		_oval(p,Vector3(0.26,0.51,0.33)*size,DARK,bend,0,12)
		_oval(p+Vector3(s*0.1,0.22,-0.16)*size,Vector3.ONE*size*0.14,GLOW,bend,0,8)


# Closed wing profile from a row of elliptical sections. The two faces
# share a feather pattern so the animal also reads from underneath.
func _wing(kind: int,side: int) -> void:
	const ROW:=21
	for i in 37:
		var t:=float(i)/36
		var x:float
		var h:float
		var z:float
		var chord:float
		var width:float
		var spin:=0.0
		var weight:=1.0
		var camber:=sin(PI*t)
		match kind:
			0: # manta
				x=2.2+20.0*t
				h=0.4+sin(t*5.3)*1.02+2.6*t*t
				z=-0.2+6.6*t*t
				chord=8.5*pow(1.0-t,1.28)+0.085
				width=0.97*(1.0-t)+0.03
			1: # seabird
				x=0.9+22.0*t
				h=0.62+camber*2.35-0.4*t
				z=sin(t*PI*1.35)*1.1+t*3.2
				chord=(3.82+0.69*sin(t*5.6))*sqrt(1.0-pow(t,4.0))+0.049
				width=0.66*(1-t*t)+0.04
			2,3: # independent fore- and hindwings
				x=0.6+(17.6 if kind==2 else 13.7)*t
				h=0.4+t*2.9+0.6*camber
				z=-1.42-6.2*t if kind==2 else 2.45+5.25*t
				chord=0.12+pow(maxf(camber,0.002),0.46)*(6.53 if kind==2 else 5.85)
				width=0.23-0.135*t
				spin=0.0 if kind==2 else 1.0
				weight=2
			_: # swept squid fins
				x=1.65+t*9.15
				h=t*t*3.15
				z=-4.5-2.22*t+6.6*camber
				chord=6.4*pow(1-t,0.77)+0.08
				width=0.59-0.55*t
				weight=3
		for j in ROW:
			var a:=TAU*j/(ROW-1)
			var s:=sin(a)
			var c:=cos(a)
			var p:=Vector3(side*x,h+width*s-0.14*c*c,z+c*chord)
			var norm:=Vector3(side*(0.08+0.035*t),s*chord,c*width)
			_vertex(p,norm,Vector2(t,0.5+c*0.493),SKIN,weight,spin)
			if i and j: _cell(count-ROW-2,ROW)


func _ray() -> void:
	_oval(Vector3.ZERO,Vector3(4.5,2.1,9.3))
	_oval(Vector3(0,0.54,-8.04),Vector3(3.35,1.66,2.63))
	_eyes(Vector3(2.55,0.25,-9.6),0.65,AMBER)
	for i in 7:
		var r:=1.0-0.038*absf(3.0-i)
		_oval(Vector3(0,1.44,-4.55+1.65*i),Vector3(3.06*r,1.24*r,1.69),Color(0.94,0.51,0.11,0.5) if i%2 else SKIN)
	for side: int in [-1,1]:
		_wing(0,side)
		var jaw:=PackedVector3Array()
		for i in 16:
			var t:=i/15.0
			jaw.append(Vector3(side*(1.97+1.08*sin(t*4.4)),-0.19-2.36*t,-9.2-4.1*t))
		_tube(jaw,0.57,0.042,SKIN,0,0,12)
		for j in 6:
			_tube(PackedVector3Array([jaw[j*2],jaw[j*2]+Vector3(-0.74*side,-0.07,-0.18)]),0.23,0.01,WHITE)
	var tail:=PackedVector3Array()
	for i in 42:
		tail.append(Vector3(1.1*sin(i*0.114),i*0.055,6+i*0.68))
	_tube(tail,0.75,0.062,SKIN,4)


func _bell() -> void:
	const N:=49
	for i in 29:
		var t:=i/28.0
		for j in N:
			var a:=TAU*j/(N-1)
			var radial:=Vector3(cos(a),0,sin(a))
			var rib:=sin(12*a)
			var broad:=sin(maxf(t,0.001)*1.86)
			var point:=radial*(broad*(11.7+0.56*rib))+U*(cos(t*1.86)*7.0+rib*t*t*0.67)
			_vertex(point,radial*broad+U*cos(1.7*t),Vector2(j/float(N-1),t),SKIN,5)
			if i and j: _cell(count-N-2,N)
	_oval(Vector3.ZERO,Vector3(8.9,3.8,8.9),SKIN,5)
	for i in 12:
		var az:=TAU*i/12.0
		var line:=PackedVector3Array()
		for k in 21:
			var t:=k/20.0
			var r:=sin(maxf(t,0.001)*1.86)*12.03
			line.append(Vector3(cos(az)*r,cos(1.86*t)*7.05+0.15,sin(az)*r))
		_tube(line,0.19,0.095,GLOW,5)
		var cord:=PackedVector3Array()
		for k in 36:
			var t:=k/35.0
			var r:=6.0+2.3*sin(t*6.2)
			cord.append(Vector3(cos(az)*r,-1.7-t*(17.0+6.0*cos(3.0*az)),sin(az)*r+t*t*(26.0+6.0*sin(az))))
		_tube(cord,0.47,0.082,WHITE if i%2 else GLOW,6,az*0.41)

func _tern() -> void:
	_oval(Vector3.ZERO,Vector3(2.94,1.9,7))
	_oval(Vector3(0,0.44,-5.71),Vector3(1.86,1.66,2.7),WHITE)
	_eyes(Vector3(1.48,0.72,-6.84),0.38,BLUE)
	_tube(PackedVector3Array([Vector3(0,0.47,-7.2),Vector3(0,0.34,-9.6),Vector3(0,-0.17,-10.65),Vector3(0,-0.77,-10.94)]),0.97,0.124,WHITE,0,0,14)
	for side: int in [-1,1]:
		_wing(1,side)
		for i in 21:
			var u:float=(i+1)/22.0
			var x:=0.9+22*u
			var y:=0.68+sin(u*PI)*2.35-0.4*u
			var a:=sin(u*PI*1.35)*1.1+u*3.2
			var z:=a+2.89+0.93*u-0.7*pow(u,5)
			_oval(Vector3(x*side,y,z),Vector3(0.82,0.26,3.54),WHITE if i%4==0 else SKIN,1,side*(0.14+0.89*pow(u,3)),12)
		for i in 5:
			var long:=1.0+i*0.163
			_oval(Vector3(side*(0.43+0.82*i),0.36,8.52),Vector3(1.32,0.34,4.0*long),SKIN,4,0.094*i*side,12)


func _wyrm() -> void:
	_oval(Vector3(0,0,-13),Vector3(3.4,2.81,5.67),SKIN,7)
	_oval(Vector3(0,-1.23,-15),Vector3(2.7,1.17,4.24),DARK,7)
	_eyes(Vector3(2.89,0.28,-16.31),0.72,EMBER,7)
	for i in 22:
		var t:=i/21.0
		var r:=3.15*sqrt(1.0-t)+0.4
		var p:=Vector3(0,0,-9.3+2.38*i)
		_oval(p,Vector3(r,r*0.75,1.64),SKIN,7,0,14)
		if i<21:
			_oval(p+Z*1.19,Vector3(r*0.993,r*0.751,0.402),EMBER,7,0,12)
		for side: int in [-1,1]:
			var v:=R*r*side
			_tube(PackedVector3Array([p+v*0.52,p+v*1.24+Z*1.7-U*0.94,p+v*1.92+Z*4.74-U*1.42]),r*0.24,0.026,SKIN,7)
		_tube(PackedVector3Array([p,p+U*r*1.1+Z*1.5,p+U*r*1.45+Z*2.9]),r*0.23,0.01,DARK,7)
	for side: int in [-1,1]:
		_tube(PackedVector3Array([Vector3(1.8*side,1,-16),Vector3(3*side,4.6,-14),Vector3(3.56*side,6.12,-10),Vector3(3.21*side,6.71,-5)]),0.51,0.045,SKIN,7)


func _atlas() -> void:
	_oval(Vector3(0,0,2.36),Vector3(1.81,1.54,5.3),SKIN)
	_oval(Vector3(0,0,-1.1),Vector3(2.14,1.94,3.6),SKIN)
	_oval(Vector3(0,0,-4.25),Vector3(1.64,1.5,2.09),DARK)
	_eyes(Vector3(1.15,0.51,-5.41),0.68,AMBER)
	for side: int in [-1,1]:
		_wing(2,side)
		_wing(3,side)
		var thread:=PackedVector3Array()
		for j in 17:
			var d:=Vector3((0.94+j*0.31)*side,0.61+3.46*sin(j*0.11),-5.3-0.33*j)
			thread.append(d)
			_tube(PackedVector3Array([d,d+Vector3(0.32*side,0.84*sin(j*0.194),-0.12)]),0.123,0.023,WHITE)
		_tube(thread,0.173,0.04,DARK)
		for i in 3:
			_tube(PackedVector3Array([Vector3(0,0,-2+i),Vector3(1.6*side,-1.3,-1+1.05*i),Vector3(1.83*side,-2.74,-3.3+2.11*i)]),0.206,0.038,DARK)


func _veil() -> void:
	_oval(Vector3(0,0,-4),Vector3(4.29,3.18,10.5),SKIN,3)
	_oval(Vector3(0,-0.23,3.78),Vector3(3.65,2.94,5.87),SKIN,3)
	_eyes(Vector3(3.63,0.28,1.19),0.975,GLOW,3)
	for side: int in [-1,1]:
		_wing(4,side)
		for top: int in [-1,1]:
			var arm:=PackedVector3Array()
			var stripe:=PackedVector3Array()
			for i in 45:
				var t:=i/44.0
				var p:=Vector3(side*(1.71+3.77*t+sin(t*5.45)),top*(0.91+t*2.87),4.37+t*(31.0+top*3.64))
				arm.append(p)
				stripe.append(p+R*side*(0.65-0.54*t))
			_tube(arm,0.76,0.088,SKIN,4,side+top*0.85,10)
			_tube(stripe,0.17,0.046,GLOW,4,side+top*0.85)
		for k in 5:
			_oval(Vector3(2.9*side,1.12,-6.24+k*1.28),Vector3(0.8,1.08,0.26),GLOW,3)
