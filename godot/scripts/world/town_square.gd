extends Node3D
## All sites are full-scale streetside spaces. The low front walls stay
## open so pointing at the interior floor also works on a touch screen.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Crowd := preload("res://scripts/visual/paddock_crowd.gd")
const Life := preload("res://scripts/data/town_life.gd")
const Sprint := preload("res://scripts/world/town_sprint.gd")
const BOUNDS := Rect2(-48,-24,96,60)
const ENTRANCE := Vector2(0,30)
# Each city sets the width of the north and south alleys independently.
# From left to right, each value is the inner then the outer setback.
const STREETS := [
	Vector4(14,30,15,36),Vector4(12,35,19,35),
	Vector4(18,34,13,31),Vector4(14,36,14,36),
	Vector4(13,31,16,32),Vector4(16,36,19,36),
	Vector4(15,32,14,32),Vector4(18,36,16,35)
]
const INK := Color("172338")
const METAL := Color("698299")
const GOLD := Color("ffce56")
const WHITE := Color("def2ff")
const TEAL := Color("57fff4")
var positions: Array[Vector2] = []
var obstacles: Array[Rect2] = []
var houses: Array[Node3D] = []
var citizens: Array[Pilot] = []
var walkers: Array[Pilot] = []
var supporters := Crowd.new(2*3*21)
var _detail_bias := 0.0
var arena := Sprint.new()
var port: Dictionary
var local: Array
const SceneLight := preload("res://scripts/visual/scene_light.gd")
var radiance := SceneLight.new()
var plant := preload("res://scripts/visual/port_landmark.gd").new()
var weather := preload("res://scripts/visual/street_weather.gd").new()
var _root := Batch.new()
var _lit := Batch.new()
var _sky := WorldEnvironment.new()
var _sun := DirectionalLight3D.new()
var _quiet := false
var _merchant := Node3D.new()
var _shuttle := Node3D.new()
var _shutter := Node3D.new()
var _time := 0.0
var _travel := 0.0


func build(source: Dictionary, quiet: bool, night: bool) -> void:
	port = source
	local = Life.CITIES[port.id]
	_quiet = quiet
	positions.resize(11)
	_sky.environment = Environment.new()
	add_child(_sky)
	add_child(_sun)
	_sun.rotation_degrees = Vector3(-48,37,0)
	lighting(night)
	radiance.install(self,_sky.environment,"town",port.id,quiet)
	radiance.relight(night)
	var paving := Batch.new()
	for i in 12:
		for j in 8:
			var tone := Color(local[5]).lightened(0.055 if (i+j)%2==0 else 0.0)
			paving.box(Vector3(i*8-44,-0.23,j*8-20),Vector3(7.98,0.44,7.98),tone)
	SceneLight.architecture(paving.mount(self,"Pavage",Batch.coating())).material_override = radiance.pavement
	for x: int in [-47,47,-6,6]:
		_root.box(Vector3(x,0,6), Vector3(0.34,0.04,59),INK)
		for j in 12:
			_lit.box(Vector3(x,0.025,-21+5*j),Vector3(0.078,0.034,3.8),port.color)
	for z: int in [-3,5,20,26]:
		for i in range(-46,48,3):
			if absi(i)<7: continue
			_lit.box(Vector3(i,0.022,z),Vector3(1.38,0.019,0.09),WHITE)
	for i in range(-20,25,5):
		for sign_x: float in [-1,1]:
			_lit.box(Vector3(sign_x*0.48,0.035,i),Vector3(1.25,0.03,0.18),port.color,Vector3(0,-sign_x*0.36,0))
	_skyline()
	var road:Vector4=STREETS[int(port.index)]
	var sites:=[Vector2(-road.y,-9),Vector2(-road.x,-9),Vector2(road.x,-9),Vector2(-road.z,12),
		Vector2(road.z,12),Vector2(-road.w,13),Vector2(road.w,13),Vector2(road.y,-9)]
	for i in 8:
		var site := int(local[7][i])
		var center:Vector2=sites[i]
		positions[site] = center+Vector2(0,2.1)
		_house(site,center)
	add_child(weather)
	weather.install(port,radiance.pavement,houses,quiet)
	positions[8] = Vector2(0,-21.5)
	positions[10] = ENTRANCE
	_ring(_lit,positions[8],GOLD)
	_ring(_lit,ENTRANCE,TEAL)
	_sign(self,"HANGAR 08",Vector3(0,0.07,32),TEAL,0.011,true)
	_sign(self,"TRIBUNES",Vector3(0,0.07,-19.5),GOLD,0.014,true)
	_sign(self,String(local[0]).to_upper(),Vector3(0,0.07,25),WHITE,0.011,true)
	_grandstand()
	var exterior := SceneLight.architecture(_root.mount(self,"Ville",Batch.coating()))
	preload("res://scripts/visual/dock_paint.gd").finish(exterior,"room",port.color)
	SceneLight.neon(_lit.mount(self,"Balisage",Batch.coating(true)))
	_peddler()
	for i in 6:
		var walker := _person(self,Vector3(0,0,0),i+2,Color(port.color).lerp(TEAL,i*0.1),i%3==0)
		walkers.append(walker)
	_detail_bias = _target_bias()
	add_child(arena)
	arena.open(port)
	advance(0,ENTRANCE,false)

func lighting(night: bool) -> void:
	_shutter.visible = not night
	var env := _sky.environment
	env.background_mode = Environment.BG_SKY
	env.background_energy_multiplier = 0.26 if night else 0.90
	env.fog_enabled = true
	env.fog_light_color = Color("1a2552") if night else Color(local[6]).lerp(Color("acbdd1"),0.55)
	env.fog_density = 0.0056 if night else 0.0048
	env.fog_sky_affect = 0.16
	env.background_color = Color("101939") if night else Color(local[6])
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6c2ff") if night else Color("def2ff")
	env.ambient_light_energy = 0.74 if night else 1.02
	if radiance.env: radiance.relight(night)
	_sun.light_energy = 0.96 if night else 1.55
	_sun.light_color = Color("7298ff") if night else Color("ffe6cd")

func _sign(parent: Node3D,text: String,p: Vector3,tint: Color,pixel: float,ground := false) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = p
	label.pixel_size = pixel
	label.font_size = 56
	label.outline_size = 7
	label.modulate = tint
	label.visibility_range_end = 63
	if ground: label.rotation.x = -PI/2
	parent.add_child(label)

func _ring(b: Batch,center: Vector2,col: Color) -> void:
	for i in 12:
		var a := i*TAU/12
		b.box(Vector3(center.x+sin(a),0.075,center.y+cos(a)),Vector3(0.40,0.028,0.11),col,Vector3(0,a,0))

func _person(parent: Node3D,p: Vector3,idx: int,tint: Color,carry := false) -> Pilot:
	var pilot := Pilot.new()
	parent.add_child(pilot)
	pilot.fit(posmod(idx+int(port.index),6),idx%4,tint,_quiet,carry)
	pilot.position = p
	pilot.rotation.y = PI
	return pilot

func _house(site: int, center: Vector2) -> void:
	var room := Node3D.new()
	room.name = "Lieu%d"%site
	add_child(room)
	houses.append(room)
	room.position = Vector3(center.x,0,center.y)
	var b := Batch.new()
	var led := Batch.new()
	var tint := Color(port.color).lerp(Color([GOLD,TEAL,Color("ff587b"),Color("be8aff")][site%4]),0.62)
	# Walls, merchant and counter share a single inaccessible footprint.
	obstacles.append(Rect2(center+Vector2(-6,-4),Vector2(12,4.6)))
	b.box(Vector3(0,1.92,-3.78),Vector3(12,3.84,0.45),INK)
	b.box(Vector3(0,3.9,-2.36),Vector3(12.4,0.32,3.42),METAL)
	b.box(Vector3(0,3.19,-0.78),Vector3(11.9,1.18,0.28),INK)
	led.box(Vector3(0,3.85,-0.61),Vector3(12.13,0.14,0.15),tint)
	_sign(room,String(Life.PLACES[site]).to_upper(),Vector3(0,3.2,-0.6),WHITE,0.013)
	b.box(Vector3(0,0.51,0),Vector3(3.42,1.02,1.01),METAL)
	b.box(Vector3(0,1.06,0),Vector3(3.72,0.12,1.05),INK)
	led.box(Vector3(0,0.94,0.527),Vector3(3.46,0.12,0.05),tint)
	citizens.append(_person(room,Vector3(0,0,-0.98),site,tint))
	_ring(led,Vector2(0,2.1),tint)
	if site==2:
		room.add_child(_shutter)
		var curtain := Batch.new()
		for row in 9:
			curtain.box(Vector3(0,0.15+row*0.30,0.19),Vector3(11.0,0.29,0.10),INK if row%2==0 else Color("27394d"))
		curtain.mount(_shutter,"Rideau",Batch.coating())
		_sign(_shutter,"OUVERT LA NUIT",Vector3(0,1.81,0.25),GOLD,0.009)
	for side: int in [-1,1]:
		_roof(b,led,side)
		b.box(Vector3(side*5.74,1.8,-1.92),Vector3(0.45,3.6,4.12),INK)
		led.box(Vector3(side*5.74,1.86,0.151),Vector3(0.19,3.37,0.13),tint)
		for k in 3:
			led.box(Vector3(side*3.67,0.75+k*0.82,-3.51),Vector3(3.10,0.087,0.06),tint)
		match site:
			0:
				b.box(Vector3(side*3.7,0.88,-1.6),Vector3(3.2,0.14,1.2),GOLD)
				for k in 4:
					b.piston(Vector3(side*(2.63+k*0.72),1.25,-1.48),0.16,0.62,tint)
					b.piston(Vector3(side*(2.63+k*0.72),1.58,-1.48),0.09,0.17,WHITE)
			1,4:
				b.box(Vector3(side*3.68,0.42,-1.62),Vector3(2.26,0.78,3.39),INK)
				b.box(Vector3(side*3.68,0.85,-1.62),Vector3(2.23,0.16,3.38),tint)
				b.box(Vector3(side*3.68,1.06,-2.7),Vector3(1.86,0.23,0.72),WHITE)
			2:
				for k in 3:
					b.box(Vector3(side*(2.55+k*1.03),0.68,-1.3),Vector3(1.0,1.36,1.34),METAL)
					b.piston(Vector3(side*(2.55+k*1.03),1.71,-1.3),0.42,0.76,INK,Vector3(1.5,0,0))
					led.piston(Vector3(side*(2.55+k*1.03),1.71,-0.88),0.22,0.08,tint,Vector3(1.5,0,0))
			3:
				for k in 2:
					var v := Vector3(side*(2.85+k*1.46),0,-1.55)
					b.box(v+Vector3.UP*1.10,Vector3(1.37,2.2,1.36),INK)
					led.box(v+Vector3(0,1.59,0.72),Vector3(1.08,0.83,0.09),tint)
					b.box(v+Vector3(0,1.03,0.93),Vector3(1.34,0.14,0.6),METAL)
					b.piston(v+Vector3(0.22,1.21,0.89),0.06,0.31,GOLD)
			_:
				b.piston(Vector3(side*3.46,1.13,-1.5),0.11,2.26,METAL)
				if site==6:
					b.box(Vector3(side*3.46,2.1,-1.5),Vector3(1.22,0.86,1.12),INK)
					led.piston(Vector3(side*3.46,2.10,-0.81),0.24,0.27,TEAL,Vector3(PI*0.5,0,0))
				else:
					b.box(Vector3(side*4.34,1.68,-1.5),Vector3(1.81,1.11,0.12),tint)
					led.box(Vector3(side*4.34,1.55,-1.43),Vector3(1.8,0.16,0.06),WHITE)
	var interior := SceneLight.architecture(b.mount(room,"Mobilier",Batch.coating()))
	preload("res://scripts/visual/dock_paint.gd").finish(interior,"room",port.color,true)
	SceneLight.neon(led.mount(room,"Enseigne",Batch.coating(true)),1.28)

func _roof(b: Batch, led: Batch, side: int) -> void:
	var base := Vector3(side*3.93,4.0,-2.46)
	var tint := Color(port.color)
	match port.id:
		"foundry":
			b.piston(base+Vector3.UP*0.94,0.75,1.88,INK,Vector3.ZERO,0.73)
			for j in 3: led.piston(base+Vector3.UP*(1.31+0.29*j),0.66,0.11,tint)
		"dunes":
			for j in 4:
				b.box(base+Vector3(-side*j*1.11,0.44,0.08),Vector3(1.11,0.15,3.54),tint if j%2==0 else WHITE,Vector3(0.21,0,0))
		"glacier":
			for j in 3:
				b.piston(base+Vector3(j*side*0.63,0.67,0),0.49,2.24-j*0.45,Color("c4f4ff"),Vector3(0,0,-0.27*j*side),0.04)
		"orbital":
			b.piston(base+Vector3.UP*0.68,0.12,1.45,METAL)
			for j in 2:
				led.box(base+Vector3(0,0.91+j*0.48,0),Vector3(3.66,0.08,1.93),tint,Vector3(0.19,0,0))
		"canopy":
			for j in 3:
				var pos:=base+Vector3(-side*j*1.4,0,0)
				b.piston(pos+Vector3.UP*0.43,0.18,1.02,Color("6b513d"))
				b.dome(pos+Vector3.UP*(1.0+0.51*(j%2)),Vector3(1.26,1.15,1.28),Color("48863d").lerp(tint,0.21*j))
		"tempest":
			b.piston(base+Vector3.UP*1.19,0.18,2.37,METAL)
			for j in 4: led.piston(base+Vector3.UP*(1.44+0.33*j),0.72-0.1*j,0.07,tint)
		"abyss":
			b.dome(base,Vector3(1.64,1.59,1.56),Color("4081a1"))
			led.piston(base+Vector3.UP*0.26,1.68,0.09,tint)
			led.piston(base+Vector3.UP*0.76,1.51,0.09,tint)
		"caldera":
			for j in 3:
				var pos:=base+Vector3((j-1)*0.97,0.32+0.46*(j%2),0)
				b.piston(pos,0.57,2*pos.y,Color("402433"))
				led.piston(pos+Vector3.UP*pos.y,0.53,0.07,tint)

func _skyline() -> void:
	_lower_city()
	add_child(plant)
	plant.build(port)
	for i in range(-7,8):
		var h := float(12+posmod(i*7+int(port.index),17))
		for sign_x: int in [-1,1]:
			var p := Vector3(sign_x*float(56+(i%2)*3),0,8*i)
			if sign_x<0 and i in [-1,0,1,2]: p.x -= 19.0
			_facade(p,h,sign_x,posmod(7*i+sign_x*3+int(port.index),11))
		var v := Vector3(i*9,0,-117.0+4.0*sin(i))
		var tint := Color(port.color)
		match port.id:
			"foundry":
				_root.piston(v+Vector3.UP*h,4,h*2,INK,Vector3.ZERO,0.62)
				for j in 4: _lit.piston(v+Vector3.UP*(2*h-3-j),3.1,0.45,tint)
			"dunes":
				_root.dome(v-Vector3.UP*4,Vector3(18,h,17),Color("bf704b"))
				_root.box(v+Vector3.UP*h,Vector3(6,0.31,9),tint,Vector3(-0.2,0,0.4))
			"glacier":
				_root.piston(v+Vector3.UP*h*0.7,8,h*1.5,Color("a7dbff"),Vector3(0,0,i*0.08),0.05)
			"orbital":
				_root.box(v+Vector3.UP*h,Vector3(3,h*2,3),METAL)
				_lit.box(v+Vector3.UP*h*1.5,Vector3(11,0.66,4),tint)
			"canopy":
				_root.piston(v+Vector3.UP*h,3,h*2,Color("4e4633"))
				_root.dome(v+Vector3.UP*h*1.6,Vector3(14,11,14),Color("4a9752"))
			"tempest":
				_root.piston(v+Vector3.UP*h,1.2,h*2,METAL)
				_lit.dome(v+Vector3.UP*2*h,Vector3.ONE*2.3,tint)
			"abyss":
				for j in 4:
					_root.piston(v+Vector3(j*1.4,h*0.6,0),0.63,h*1.9,Color("349795"),Vector3(0,0,j*0.27-0.4),0.3)
					_lit.dome(v+Vector3(i*j,h+j,2*j),Vector3.ONE*(0.35+0.12*j),tint)
			"caldera":
				_root.piston(v+Vector3.UP*h*0.61,11,h*1.6,Color("432a34"),Vector3.ZERO,0.25)
				_lit.piston(v+Vector3.UP*h*1.414,2.8,1.6,tint)
	_lit.dome(Vector3(-24,28,-172),Vector3.ONE*21,Color(port.color).lightened(0.42))
	var skiff := Batch.new()
	add_child(_shuttle)
	skiff.box(Vector3.ZERO,Vector3(7,1.4,2.7),INK)
	skiff.box(Vector3(1.3,1,0),Vector3(2.7,0.74,1.78),METAL)
	skiff.box(Vector3(-3.92,0,0),Vector3(1,0.64,1.4),port.color)
	skiff.mount(_shuttle,"Navette",Batch.coating(true))

func _peddler() -> void:
	add_child(_merchant)
	var table := Batch.new()
	table.box(Vector3(0,0.73,0),Vector3(1.62,0.64,1.07),INK)
	table.box(Vector3(0,0.95,0),Vector3(1.65,0.08,1.12),GOLD)
	for i in 4: table.piston(Vector3(0.3*i-0.54,1.17,0),0.12,0.3,port.color)
	table.piston(Vector3(0,2.52,0),1.30,0.54,port.color,Vector3.ZERO,0.38)
	table.piston(Vector3(0,1.68,0),0.05,1.54,METAL)
	table.mount(_merchant,"Boutique",Batch.coating())
	var signal_ring := Batch.new()
	_ring(signal_ring,Vector2(0,1.65),TEAL)
	signal_ring.mount(_merchant,"Halte",Batch.coating(true))
	_sign(_merchant,"SOUVENIRS",Vector3(0,2.96,0),GOLD,0.008)
	citizens.append(_person(_merchant,Vector3(-1.1,0,0),4,port.color))
	_merchant.position.z = 23.2

func _grandstand() -> void:
	add_child(supporters)
	var seat := 0
	_root.box(Vector3(0,0.48,-25),Vector3(98,1.05,0.56),METAL)
	_lit.box(Vector3(0,1.03,-25),Vector3(98,0.12,0.58),port.color)
	for side: int in [-1,1]:
		obstacles.append(Rect2(7 if side==1 else -47,-23,40,6.6))
		for row in 3:
			_root.box(Vector3(side*27,0.32*row,-22+row*2.15),Vector3(40,0.71+0.60*row,2.13),INK)
			for k in 21:
				var p := Vector3(side*(8+k*1.84),0.355+0.62*row,-22+row*2.15)
				var tint: Color = [port.color,WHITE,TEAL,Color("ff7350")][posmod(row*17+k*13,4)]
				supporters.seat(seat,p,tint,side*0.24)
				seat += 1

func _target_bias() -> float:
	var tier := clampi(int(get_viewport().get_meta(&"weather_quality",1)),0,2)
	return (1-tier)*5.0

func race_crowd(t: float, driver: Vector3, eye: Vector3, dt: float) -> void:
	_detail_bias = move_toward(_detail_bias,_target_bias(),dt*10.0)
	if not _quiet: supporters.cheer(t,driver)
	for person in citizens:
		person.set_distance(person.global_position.distance_to(eye)+_detail_bias)
	for person in walkers:
		person.set_distance(person.global_position.distance_to(eye)+_detail_bias)

func advance(dt: float, at: Vector2,booked: bool) -> void:
	_time += dt
	_weather_frame(_time,Vector3(at.x,0,at.y),[])
	radiance.illuminate(dt,Vector3(at.x,0,at.y),0.0)
	if not _quiet and not booked and at.distance_to(Vector2(_merchant.position.x,23))>3.9: _travel += dt
	_merchant.position.x = 34.0*sin(0.064*_travel+0.32)
	positions[9] = Vector2(_merchant.position.x,24.85)
	_shuttle.position = Vector3(0 if _quiet else fposmod(_time*7,164)-82,16,-53)
	for k in houses.size():
		var p := Vector2(houses[k].position.x,houses[k].position.z)
		var behind := absf(at.x-p.x)<7.8 and at.y<p.y+0.6 and at.y>p.y-12.5
		houses[k].visible = not behind
	# Assemble the three racing rigs across frames when the user reaches the stands.
	if at.y< -6 and arena.racers.size()<3: arena.assemble()
	arena.visible = at.y< -5
	_detail_bias = move_toward(_detail_bias,_target_bias(),dt*10.0)
	if not _quiet: supporters.cheer(_time,Vector3(0,0,-200))
	for i in citizens.size():
		var person := citizens[i]
		var dist := person.global_position.distance_to(Vector3(at.x,0,at.y))
		person.set_distance(dist+_detail_bias)
		person.pose(Vector2.ZERO,0,_time+i,true)
	for j in walkers.size():
		var person := walkers[j]
		var t := j*0.96+(_time*0.065 if not _quiet else 0.0)
		var x := 43.0*sin(t)
		var z := float([-15,0,3,7,18,28][j])
		var prev := person.position.x
		var gap := 1.25*maxf(0,1-absf(at.x-x)/2.3)*maxf(0,1-absf(at.y-z)/1.21)
		person.position = Vector3(x,0,z+gap*signf(z+0.01-at.y))
		person.set_distance(at.distance_to(Vector2(x,person.position.z))+_detail_bias)
		person.pose(Vector2(x-prev,0),absf(x-prev),_time)

# Connect the raised plaza, sprint arena and skyline. Keep this backdrop
# below the sight line of both the spectator and chase cameras.
func _lower_city() -> void:
	var local_ink := INK.lerp(Color(local[5]),0.31)
	var trim := METAL.lerp(Color(port.color),0.21)
	var accent := Color(port.color)
	_root.box(Vector3(0,-5.1,8),Vector3(97,9.7,66),local_ink)
	_root.box(Vector3(0,-11.3,0),Vector3(440,3,440),local_ink.darkened(0.25))
	for s: int in [-1,1]:
		var z := 8+33*s
		_root.box(Vector3(0,-0.39,z),Vector3(98,0.73,1.08),METAL)
		_lit.box(Vector3(0,0.037,z),Vector3(98,0.057,0.14),accent)
		for j in 17:
			var x := (j-8)*6.0
			_root.box(Vector3(x,-3.3,z+s*0.68),Vector3(0.87,7.56,1.1),trim)
			_lit.box(Vector3(x,0.56,z+s*0.68),Vector3(0.9,0.14,1.12),GOLD if j%4==0 else WHITE)
		# Double-track supply line and illuminated cable trays.
		var rail := z+13*s
		_root.box(Vector3(0,-3.3,rail),Vector3(156,1.2,7.2),trim)
		for side: int in [-1,1]:
			_lit.box(Vector3(0,-2.62,rail+side*2.85),Vector3(156,0.12,0.16),accent)
			_root.piston(Vector3(0,-2.42,rail+side*1.65),0.25,156,INK,Vector3(0,0,PI*0.5))
		for j in 17:
			var x := (j-8)*8.55
			_root.box(Vector3(x,-6.8,rail),Vector3(1.45,7.7,6.6),INK)
			_root.box(Vector3(x,-2.64,rail),Vector3(0.24,0.3,4.87),local_ink)
			var above := float(posmod(j*11+int(port.index)+s*3,9))
			var factory := Vector3(x,0,rail+s*(19+posmod(j*7,4)*2))
			_root.box(factory+Vector3.UP*(above*0.5-5),Vector3(8.24,above+10,14),local_ink)
			_root.box(factory+Vector3.UP*(above+0.12),Vector3(8.51,0.31,14.4),trim)
			_root.piston(factory+Vector3(-1,above+0.95,0),1.85,1.65,METAL)
			_root.piston(factory+Vector3(-1,above+1.82,0),1.51,0.22,INK)
			for k in 3:
				_lit.box(factory+Vector3(0,above-1.6-k*2.57,-7.03*s),Vector3(6.7,0.32,0.12),accent if (j+k)%3 else WHITE)
		for j in 11:
			var x := (j-5)*12.8
			var block := Vector3(x,-5.2,z+5.0*s)
			_root.box(block,Vector3(12.37,7.2,6.16),local_ink)
			_root.box(block+Vector3.UP*3.48,Vector3(12.6,0.5,6.46),trim)
			for k in 3:
				var duct := block+Vector3(-3.7+k*2.25,4.02,0)
				_root.box(duct,Vector3(1.91,0.84,4.4),INK)
				_lit.box(duct+Vector3(0,0.44,1.58*s),Vector3(1.44,0.058,0.18),accent)
	# Support the full horizon row, including narrow chimneys and masts.
	_root.box(Vector3(0,-5.08,-117),Vector3(163,10.36,23),local_ink)
	_lit.box(Vector3(0,0.17,-106),Vector3(162,0.17,0.5),accent)

# Driving and film playback supply the same sampled clock, never wall time.
func road_weather(t: float, racers: Array[RacerVisual], focus: int) -> void:
	if focus < 0 or focus >= racers.size(): return
	_weather_frame(t,racers[focus].position,racers)

func _weather_frame(t: float, at: Vector3, racers: Array[RacerVisual]) -> void:
	plant.present(0.0 if _quiet or radiance.tier==0 else t)
	weather.present(t,at,racers,radiance.tier,radiance.night)


# Fold the housing, window strips, roof equipment and warning lights into
# the two existing static batches. The pattern is stable for the whole port.
func _facade(p: Vector3, h: float, side: int, code: int) -> void:
	var x := Vector3.LEFT*side
	var roof := p+Vector3.UP*(0.99*h)
	var tint := Color(port.color)
	var shell := INK.lerp(METAL,0.07+0.034*code)
	_root.box(p+Vector3.UP*0.49*h,Vector3(10,h,7.6),shell)
	_root.box(roof,Vector3(10.3,0.5,7.94),INK)
	for sign_z: int in [-1,1]:
		_root.box(p+x*5.07+Vector3(0,0.48*h,sign_z*3.48),Vector3(0.47,h,0.43),METAL.darkened(0.27))
	for floor_id in range(1,int(h*0.404)):
		var span := p+x*5.018+Vector3.UP*(floor_id*2.35)
		_root.box(span,Vector3(0.14,1.31,6.51),INK.darkened(0.58))
		var bays := 2+code%3
		var pitch := 6.4/bays
		for bay in bays:
			var pattern := posmod(code*5+floor_id*7+bay*(floor_id+3)+side,13)
			if pattern<4: continue
			var light := Color("ffdfa3") if pattern==4 else WHITE if pattern==7 else tint
			_lit.box(span+x*0.094+Vector3.BACK*((bay+0.5)*pitch-3.2),Vector3(0.075,0.8 if code%2==0 else 0.53,pitch-0.33),light.darkened(0.07+0.08*(pattern%6)))
		if floor_id%3==0: _root.box(span+Vector3.DOWN*0.83,Vector3(1.47,0.25,7.35),shell)
	if code%3==0:
		_root.piston(roof+Vector3.UP*2.1,1.99,4.2,METAL.darkened(0.35),Vector3.ZERO,0.72)
		_lit.piston(roof+Vector3.UP*3.9,1.58,0.16,tint)
	else:
		_root.box(roof+Vector3.UP*1.6,Vector3(6,3,4),shell.lightened(0.06))
		_root.piston(roof+Vector3.UP*4.68,0.105,5.63,METAL)
		_lit.piston(roof+Vector3.UP*7.52,0.21,0.48,Color("ff765c"))
		if code%2==0:
			_root.piston(roof+x*2.32+Vector3.UP*4.0,1.78,0.88,METAL,Vector3(0,0,side*0.78),0.18)
