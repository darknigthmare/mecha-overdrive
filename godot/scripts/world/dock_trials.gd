extends Node3D
## Closed practice loop outside the district. The same ellipse drives road,
## guardrails and vehicle transforms. It never advances an official race.
const Paint := preload("res://scripts/visual/dock_paint.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const MACHINES := ["biped","hover","tracked"]
const Styles := preload("res://scripts/data/workshop_style.gd")
const DRIVERS := ["rook","iris","vex"]
const RADIUS := 35.0
const STEPS := 96
var racers: Array[RacerVisual] = []
var _time := 0.0
var _quiet := false
var _depth := 20.0

func _point(angle: float, lane: float) -> Vector3:
	return Vector3(75+(RADIUS+lane)*sin(angle),-3.45,-34-_depth+(_depth+lane)*cos(angle))

func build(port: Dictionary, quiet: bool) -> void:
	name = "AnneauEssais"
	_quiet = quiet
	_depth = 18.0+float(port.index)*1.3
	var road := Batch.new()
	var neon := Batch.new()
	for i in STEPS:
		var theta := TAU*i/STEPS
		var next := TAU*(i+1)/STEPS
		var a := _point(theta,0)
		var b := _point(next,0)
		var yaw := Vector3(0,atan2(a.z-b.z,b.x-a.x),0)
		road.box((a+b)*0.5-Vector3.UP*0.26,Vector3(a.distance_to(b)+0.91,0.48,14.4),Color("2b3846"),yaw)
		for lane: float in [-6.9,6.9]:
			a = _point(theta,lane)
			b = _point(next,lane)
			yaw.y = atan2(a.z-b.z,b.x-a.x)
			var length := a.distance_to(b)
			var center := (a+b)*0.5
			road.box(center,Vector3(length+0.07,0.59,0.47),Color("61758d"),yaw)
			neon.box(center+Vector3.UP*0.33,Vector3(length*0.93,0.08,0.32),port.color,yaw)
		if i%2==0:
			neon.box(_point(theta,0),Vector3(1.35,0.025,0.16),Color("ffc554"),yaw)
		if i%8==0:
			road.piston(_point(theta,0)-Vector3.UP*6,1.3,11.5,Color("25384d"))
	Paint.finish(road.mount(self,"Ruban",Batch.coating()),"track",port.color)
	neon.mount(self,"Balises",Batch.coating(true))

func advance(delta: float, player: Vector2) -> void:
	visible = player.x>54.0 and player.y<14.0
	if not visible:
		for machine: RacerVisual in racers: machine.set_process(false)
		return
	# Spread assembly across frames as the pilot climbs the access ramp.
	if racers.size()<DRIVERS.size():
		var idx := racers.size()
		var pilot := GameDatabase.get_pilot(DRIVERS[idx])
		var actor := MechaFactory.build(GameDatabase.get_chassis(MACHINES[idx]), Color(pilot.paint), false, {"style":Styles.rival(DRIVERS[idx])})
		add_child(actor)
		actor.set_accessibility(_quiet)
		actor.set_camera_mode("tps")
		actor.adaptive_pose = true
		var callsign := Label3D.new()
		callsign.text = pilot.callsign
		callsign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		callsign.font_size = 56
		callsign.pixel_size = 0.016
		callsign.outline_size = 12
		callsign.visibility_range_end = 42
		callsign.modulate = Color(pilot.paint).lightened(0.39)
		callsign.position.y = 5.25
		actor.add_child(callsign)
		racers.append(actor)
	if not _quiet: _time += delta
	for i in racers.size():
		var actor := racers[i]
		var lane := (i-1)*3.95
		var theta := (i-1)*0.29 if _quiet else (1-i)*1.76+_time*(0.78+0.082*i)
		var p := _point(theta,lane)
		var direction := _point(theta+0.012,lane)-p
		actor.position = p
		actor.rotation.y = atan2(-direction.x,-direction.z)
		# A racer passing behind the far rail remains visible from the terrace.
		actor.visible = absf(p.x-player.x)<44.0
		actor.set_process(actor.visible and p.z>-57.0 and not _quiet)
		if actor.visible:
			var boost := not _quiet and cos(theta)>0.88 and i==2
			actor.set_motion(0.0 if _quiet else 0.74+0.11*cos(theta),0.22,boost,0)
