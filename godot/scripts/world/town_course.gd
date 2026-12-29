extends Node3D
## Temporary infrastructure in the *existing* neighbourhood. No second town
## scene is loaded and the visitor's walking position remains intact.
const Race := preload("res://scripts/race/town_race.gd")
const Tape := preload("res://scripts/race/street_tape.gd")
const Square := preload("res://scripts/world/town_square.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const Batch := Square.Batch
const INK := Color("102038")
const STRIPE := Color("ebe5cc")
const CHARGE := Color("ffcb51")
const CYAN := Color("5de6ff")

var tape: Tape
var replaying := false
var focus := 0
var _replay_marks: Array[MeshInstance3D] = []
var route: Race
var square: Square
var machines: Array[RacerVisual] = []
var bridge: MeshInstance3D
var sections: Array[MeshInstance3D] = []
var stages: Array[MeshInstance3D] = []
var audience: MeshInstance3D
var supporters := Square.Crowd.new(2*2*16)
var motors := AudioDirector.new()
var _crowd: Array[Vector3] = []
var _stall: Vector3
var _heading := Vector3.ZERO
var _quiet := false
var _out := 0.0
var _previous := -5.0
var _wide := false
var _aerial := false
var _scars: Node3D
var _mark_count := 0
var _locator: MeshInstance3D
var furniture := preload("res://scripts/world/street_furniture.gd").new()

static func survey(r: Race,parent: Node3D) -> Node3D:
	var b := Batch.new()
	for i in 2:
		var spot := r.stops[i]
		var base := Vector3(spot.x,0.091,spot.y)
		var heading := r.forward(r.plates[i])
		var across := r.right(r.plates[i])
		for j in 3:
			for side: int in [-1,1]:
				b.box(base+heading*(j-1)*0.81+across*0.56*side,Vector3(0.17,0.022,1.31),CHARGE,
					Vector3(0,-side*0.48,0))
		for edge: int in [-1,1]:
			b.box(base+across*edge*1.35,Vector3(3.2,0.024,0.09),CYAN)
	for i in 2:
		var spot := r.stops[i+2]
		for k in 18:
			var a := TAU*k/18.0
			b.box(Vector3(spot.x+cos(a),0.11,spot.y+sin(a)),Vector3(0.12,0.024,0.29),CYAN,Vector3(0,-a,0))
		for k in 24:
			var d := r._turns[i]+k*1.23-14.15
			b.box(r.point(d),Vector3(0.16,0.13,0.16),CYAN)
	for i in 16:
		b.box(Vector3(0,0.095,19.5+i*0.6),Vector3(0.48,0.024,0.6),STRIPE if i%2==0 else INK)
	return b.mount(parent,"RepèresUrbains",Batch.coating(true))

func build(town: Square,r: Race,profile: Dictionary,marks: Node3D,quiet: bool,film: Tape = null) -> void:
	square = town
	route = r
	replaying = film!=null
	tape = film if replaying else Tape.new()
	route.start(tape.kit if replaying else profile)
	if replaying:
		if tape.night!=square.radiance.night: square.lighting(tape.night)
		_scars = Node3D.new()
		add_child(_scars)
	else:
		_scars = marks
		tape.night = square.radiance.night
		tape.record(route,profile)
	_quiet = quiet
	_wide = quiet
	_stall = square._merchant.position
	square.arena.hide()
	for h in square.houses: h.show()
	for person in square.walkers:
		_crowd.append(person.position)
		person.show()
	for person in square.citizens: person.show()
	for i in 6:
		_section(i)
	add_child(furniture)
	furniture.install(route,square.port.color,_scars,quiet)
	_gallery()
	_grandstand()
	var player_ring := Batch.new()
	for i in 20:
		var theta := TAU*i/20.0
		player_ring.box(Vector3(sin(theta)*2.1,0.12,cos(theta)*2.1),Vector3(0.58,0.15,0.16),CYAN,Vector3(0,theta,0))
	_locator = player_ring.mount(self,"RepèrePilote",Batch.coating(true))
	motors.configure(profile.settings)
	motors.music_gain = 0.0
	add_child(motors)
	motors.set_motion(0,false,0)
	_marshal(1.0 if replaying else 0.0)
	if replaying:
		for i in route.field.size(): _assemble(tape.kit)
		for mark in tape.traces:
			_replay_marks.append(_line(mark.y,mark.z))

func _section(section: int) -> void:
	var road := Batch.new()
	var led := Batch.new()
	var part := route.length/6.0
	var width := Race.HALF_WIDTH
	for i in 28:
		var m := (section+float(i)/28.0)*part
		var d := part/28.0
		var p := route.point(m)
		var q := route.point(m+d)
		var v := q-p
		var yaw := atan2(-v.z,v.x)
		var rot := Vector3(0,yaw,asin(v.normalized().y))
		var center := (q+p)*0.5
		var side := route.right(m+d*0.5)
		var bank := (Basis.from_euler(rot)*Vector3.UP)
		road.box(center-bank*0.155,Vector3(d*1.53,0.31,2*width+0.38),Color("354157"),rot)
		for s: int in [-1,1]:
			var edge := center+side*s*width
			var danger := absf(route.bend(m))>0.5
			road.box(edge+bank*0.43,Vector3(d*1.47,0.87,0.32),INK,rot)
			var color := (CHARGE if i%4<2 else STRIPE) if danger else Color(square.port.color)
			led.box(edge+bank*0.89,Vector3(d*1.34,0.095,0.36),color,rot)
			if route.exposed(m,s)>0.42 and i%2==0:
				led.box(edge-side*s*0.92+bank*0.13,Vector3(0.27,0.045,1.43),Color("ff6a50"),rot)
			if i%4==0:
				led.box(edge+bank*0.27-side*s*0.19,Vector3(d*0.94,0.18,0.07),STRIPE,rot)
		if i%3==0: led.box(center+bank*0.13,Vector3(d,0.032,0.1),STRIPE,rot)
		if i%7==0 and center.y>3:
			road.piston(center-Vector3.UP*center.y*0.5,0.39,center.y,INK)
	if section==0:
		for i in 16:
			for j in 2:
				led.box(Vector3(j*0.58,0.208,19.5+i*0.6),Vector3(0.58,0.05,0.6),STRIPE if (i+j)%2==0 else INK)
	for i in 2:
		if floori(route.plates[i]/part)!=section: continue
		var p := route.point(route.plates[i],route.goals[i]*Race.PLATE)+Vector3.UP*0.15
		var f := route.forward(route.plates[i])
		var across := route.right(route.plates[i])
		for step in 3:
			for s: int in [-1,1]:
				led.box(p+f*(step-1)*0.92+across*s*0.62,Vector3(0.25,0.055,1.51),CHARGE,Vector3(0,-0.5*s,0))
	sections.append(road.mount(self,"Viaduc%d"%section,Batch.coating()))
	sections[sections.size()-1].material_override = square.radiance.pavement
	stages.append(led.mount(self,"Glissières%d"%section,Batch.coating(true)))
	Square.SceneLight.neon(stages[stages.size()-1])

func _gallery() -> void:
	var shop := Batch.new()
	var canopy := Batch.new()
	for i in 6:
		var x := 3.2*i-8
		for side: int in [-1,1]:
			var p := Vector3(x,3.8,0.8+side*5.91)
			shop.box(p,Vector3(0.35,7.6,0.47),INK)
			shop.box(p-Vector3(0,0.31,side*0.22),Vector3(0.15,5.6,0.12),Color(square.port.color))
			shop.box(p+Vector3(0,3.55,-side*0.94),Vector3(0.7,0.38,2.1),CHARGE)
		canopy.box(Vector3(x,7.67,0.8),Vector3(3.15,0.44,12.41),INK)
		canopy.box(Vector3(x,7.41,0.8),Vector3(0.29,0.14,10.64),CYAN)
		for j in 3:
			canopy.box(Vector3(x,9.12,-3.1+j*3.93),Vector3(3.15,2.52,3.86),Color("55677c"))
			canopy.box(Vector3(x,9.07,-3.1+j*3.93),Vector3(3.26,0.55,3.94),Color(square.port.color))
	stages.append(shop.mount(self,"Arches",Batch.coating(true)))
	bridge = canopy.mount(self,"Galerie",Batch.coating(true))

func _grandstand() -> void:
	var b := Batch.new()
	var seat := 0
	for s: int in [-1,1]:
		for row in 2:
			var p := Vector3(21*s,0.41+0.44*row,32+1.55*row)
			b.box(p,Vector3(19,0.81+0.88*row,1.52),INK)
			for k in 16:
				var pos := p+Vector3(1.12*k-8.4,0.405+0.44*row,0)
				var tint: Color = [square.port.color,STRIPE,CHARGE,CYAN][posmod(k*7+row,4)]
				supporters.seat(seat,pos,tint,s*0.19)
				seat += 1
	audience = b.mount(self,"TribunesSud",Batch.coating())
	audience.add_child(supporters)

func _marshal(t: float) -> void:
	var depart := smoothstep(0.0,0.35,t)
	square._merchant.position = _stall+Vector3(-_stall.x*0.87,0,9.0)*depart
	for i in square.walkers.size():
		var person := square.walkers[i]
		var p := _crowd[i]
		var dest := p
		dest.z = [-15.0,-5.7,7.0,7.0,17.1,30.23][i]
		var prev := person.position.z
		person.position = p.lerp(dest,depart)
		var dz := person.position.z-prev
		person.pose(Vector2(0,dz),absf(dz),route.elapsed+5.0+i)
	for i in stages.size():
		var start := 0.36+0.065*i
		var rise := smoothstep(start,start+0.24,t)
		var h := 11.0*(rise-1)
		stages[i].visible = rise>0
		stages[i].position.y = h
		if i<sections.size():
			sections[i].visible = rise>0
			sections[i].position.y = h
	audience.position.y = -4.0*(1-smoothstep(0.26,0.69,t))
	bridge.position.y = stages.back().position.y
	furniture.marshal(sections)

func _assemble(profile: Dictionary) -> void:
	var i := machines.size()
	var driver := route.field[i]
	var id := driver.chassis_id
	var paint := Color(profile.paints[id]) if i==0 else Color(GameDatabase.get_pilot(driver.pilot_id).paint)
	var gear: Dictionary = Dictionary(profile.loadouts[id]).duplicate() if i==0 else {}
	gear.locomotion_id = driver.locomotion_id
	gear.style = Style.for_chassis(profile,id) if i==0 else Style.rival(driver.pilot_id)
	var rig := MechaFactory.build(GameDatabase.get_chassis(id),paint,i==0,gear)
	add_child(rig)
	rig.scale *= minf(1.0,3.75/driver.vehicle_width)
	rig.set_camera_mode("tps")
	rig.set_accessibility(_quiet)
	rig.adaptive_pose = true
	rig.set_process(not _quiet and not replaying)
	rig.visible = false
	if replaying: rig.impact_rig.residue.load_track(tape.coats[i])
	machines.append(rig)

func _trace() -> void:
	if _mark_count>=16: return
	var player := route.field[0]
	tape.traces.append(Vector3(route.elapsed,player.distance,player.lane))
	_line(player.distance,player.lane)

func _line(d: float,lane: float) -> MeshInstance3D:
	# Ground marks survive removal of the temporary decks. Scuffs on the
	# elevated turns stay attached to the structure during the race.
	var floor_hit := route.point(d).y<0.24
	var at := route.point(d,3.15*lane)
	var dir := route.forward(d)
	var right := route.right(d)
	var line := Batch.new()
	for side: int in [-1,1]:
		line.box(at+right*0.83*side+Vector3.UP*0.16,Vector3(2.69,0.035,0.31),INK,Vector3(0,atan2(-dir.z,dir.x),asin(dir.y)))
	var mesh := line.mount(self,"Freinage%d"%_mark_count,Batch.coating(true))
	if floor_hit and not replaying:
		var scar := Batch.new()
		at.y = 0.078
		for i in 6:
			scar.box(at+right*(0.39*sin(i*7.0))+dir*(i-2.5)*0.48,Vector3(0.66,0.017,0.26+0.24*sin(i)),Color("282c39"),Vector3(0,i*0.34,0))
		scar.mount(_scars,"Impact",Batch.coating(true))
	_mark_count += 1
	return mesh

func _view(camera: Camera3D,dt: float) -> void:
	var player := route.field[focus]
	var arrived := focus!=0 and player.finished and route.elapsed-player.finish_time>1.0
	var p := route.point(player.distance,3.15*player.lane)
	var view := route.forward(player.distance+2)
	view.y = 0
	if _heading==Vector3.ZERO: _heading = view.normalized()
	_heading = _heading.slerp(view.normalized(),1-exp(-dt*9)).normalized()
	var wide := arrived or _wide or route.elapsed< -2.0 or _out>0.0
	_locator.visible = (wide or _aerial) and not arrived and route.elapsed>= -2.0 and _out<0.69
	if wide:
		camera.position = Vector3(0,48,31)
		camera.fov = 69.0
		camera.look_at(Vector3(0,0,12))
		bridge.visible = false
	elif _aerial:
		# North stays up, even as the focused pilot rounds a hairpin.
		camera.position = p+Vector3(0,19,7)
		camera.fov = 52.0
		camera.look_at(p+view*1.6)
		bridge.visible = false
	else:
		var high := maxf(p.y,route.point(player.distance-10).y)
		var next := route.point(player.distance+4.0,player.lane*1.3)
		camera.position = p-_heading*10.6
		camera.position.y = high+7.7
		camera.fov = 65.0
		camera.look_at(next+Vector3.UP*1.0)
		bridge.visible = (p.z>10 or absf(p.x)>10.0) and (camera.position.z>11 or absf(camera.position.x)>10.0)
	square.radiance.illuminate(dt,p,1.0 if player.boosting else 0.0,not wide,bridge.visible)
	square.race_crowd(route.elapsed+5.0,p,camera.global_position,dt)
	if not _quiet: supporters.cheer(route.elapsed+5.0,p)
	for i in machines.size():
		var actor := machines[i]
		var rider := route.field[i]
		var d := rider.distance
		if rider.finished: d += clampf(route.elapsed-rider.finish_time+_out,0,1.0)*10
		actor.visible = route.elapsed>= -2.0 and _out<0.69 and not (i>0 and rider.finished and route.elapsed-rider.finish_time>1.0)
		if not actor.visible: continue
		actor.position = route.point(d,3.15*rider.lane)+Vector3.UP*0.12
		actor.look_at(actor.position+route.forward(d))
		actor.footing.street(route.point,d,3.15*rider.lane)
		actor.set_support(rider.support.pose,0.0)
		if replaying:
			actor.impact_rig.residue.seek(route.elapsed)
		elif route.elapsed >= 0.0 and not rider.finished:
			var front := route.exposed(d, rider.lane)
			actor.impact_rig.residue.advance(dt, route.hazard, front, front if route.hazard == "rain" else 0.0,
				rider.speed / rider.top_speed, rider.heat, front if route.hazard == "sand" else 0.0,0.0,0.0,false,route.elapsed)
		actor.position += actor.transform.basis.y.normalized()*rider.support.pose.w
		if _quiet: actor.settle_feet()
		if i==focus: _locator.transform = Transform3D(actor.transform.basis.orthonormalized(),actor.position)
		actor.set_motion(rider.speed/rider.top_speed,rider.lane_velocity/1.65,rider.boosting,0.0,rider.brake_input)
		actor.set_module_inputs(rider._throttle_memory,rider.heat,rider.drift_active)
		if replaying and not _quiet:
			if dt>0.0: actor._process(dt)
			else: actor.settle_feet()
	square.road_weather(route.elapsed,machines,focus)

# No physics, input, rewards or AI are stepped during playback.
func seek(camera: Camera3D,seconds: float,dt := 0.0,rate := 1.0) -> void:
	var previous := route.elapsed
	tape.restore(route,seconds)
	if dt==0: _heading = Vector3.ZERO
	for i in _replay_marks.size():
		_replay_marks[i].visible = tape.traces[i].x<=route.elapsed+0.00001
	furniture.seek(tape.hits,route.elapsed+0.00001)
	var driver := route.field[focus]
	motors.set_motion(driver.speed/driver.top_speed,driver.boosting,0.0,sqrt(rate))
	if dt>0.0:
		for j in range(tape.moments.size()-1,-1,-1):
			var event := tape.moments[j]
			if event.x<=previous+0.00001: break
			if event.x<=route.elapsed+0.00001 and int(event.z)==focus:
				motors.play_event(["impact","impact","pickup","finish"][int(event.y)])
	_view(camera,dt)

func switch_view() -> void:
	if _quiet: return
	if replaying and _wide:
		_wide = false
		_aerial = true
	elif _aerial:
		_aerial = false
	else:
		_wide = not _wide

func advance(dt: float,input: Dictionary,profile: Dictionary,camera: Camera3D) -> bool:
	if replaying: return false
	if machines.size()<route.field.size(): _assemble(profile)
	var before := route.contacts
	var charges := route.charge_count
	route.advance(dt,input)
	var t := route.elapsed
	var driver := route.field[0]
	if t< -1.9: _marshal((5.0+t)/3.0)
	if _previous<0 and t>=0: motors.play_event("go")
	elif t<0 and ceili(t)!=ceili(_previous) and t>= -3: motors.play_event("count")
	if route.contacts>before:
		_trace()
		motors.play_event("impact")
	elif route.charge_count>charges: motors.play_event("pickup")
	if route.finish>=0.0 or t>=Race.LAP_LIMIT:
		if _out==0:
			motors.play_event("finish")
			_trace()
		_out += dt
		_marshal(1.0-clampf((_out-0.7)*0.56,0,1))
	_previous = t
	furniture.advance(t,_out)
	motors.set_motion(driver.speed/driver.top_speed if _out==0.0 else 0.0,driver.boosting and _out==0,0.0)
	_view(camera,dt)
	return _out>=2.6

func reopen() -> void:
	motors.close()
	_marshal(0)
	square.advance(0,Square.ENTRANCE,true)
	hide()
	queue_free()
