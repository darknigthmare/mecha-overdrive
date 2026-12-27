extends RefCounted
## Low freight never counts as a competitor. Three ships, radar, induction
## trail and interception marker all sample the same arc length and race clock.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const FIRST := 25
const CANCEL := -3
const TINT := Color("ff9950")
const REAR := 91.0
const WIDTH := 27.0
const FLIGHT := 16.0
const STEPS := 16
var zone: String
var job: Dictionary
var line := Curve2D.new()
var length: float
var stations := PackedVector2Array()
var ships := PackedVector2Array()
var bearings := PackedVector2Array()
var flow := 0.0
var active := false
var stage := 0
var charge := 0.0
var aligned := false
var pace := 0.0
var gap := 0.0
var elapsed := 0.0
var notice := 0.0
var message := ""
var event := ""
var _lost := 0.0
var _resets := 0
var _save: SaveSystemService
var _retry := 0.0


func _init(id: String, save: SaveSystemService = null) -> void:
	zone = id
	job = Atlas.FREIGHT[id]
	_save = save
	var points: Array = job.line
	line.bake_interval = 3.0
	# Rounded corners stay inside the surveyed corridor. The last curve
	# meets the first with the same tangent across the loop boundary.
	for i in points.size():
		var p: Vector2 = points[i]
		var prev: Vector2 = points[i-1]
		var next: Vector2 = points[(i+1)%points.size()]
		var radius := minf(100.0,0.40*minf(p.distance_to(prev),p.distance_to(next)))
		var a := p + p.direction_to(prev)*radius
		var b := p + p.direction_to(next)*radius
		for k in STEPS+1:
			var t := float(k)/STEPS
			line.add_point(a.lerp(p,t).lerp(p.lerp(b,t),t))
	line.add_point(line.get_point_position(0))
	length = line.get_baked_length()
	for i in 156:
		stations.append(sample(length*i/156.0))
	stations.append(stations[0])
	ships.resize(3)
	bearings.resize(3)
	move(0.0)


func sample(s: float) -> Vector2:
	return line.sample_baked(fposmod(s,length))


func offset(index: int) -> float:
	return flow+index*float(job.spacing)


func move(seconds: float) -> void:
	# Smooth engine surge is absolute time, including in reduced motion.
	# Avoid integrating position in a render callback. A paused photo or
	# an expedition resumed after a sprint must keep the original convoy.
	flow = 136.0 + job.pace*seconds + 9.0*sin(0.32*seconds)
	pace = job.pace + 2.88*cos(0.32*seconds)
	for i in 3:
		var s := offset(i)
		ships[i] = sample(s)
		bearings[i] = sample(s-5).direction_to(sample(s+5))


func accept(resets: int) -> void:
	if active:
		return
	active=true
	_resets=resets
	stage=0
	elapsed=0.0
	_lost=0.0
	charge=0.0
	aligned=false
	message="Rejoignez le sillage orange du dernier cargo"
	notice=3.0


func cancel() -> void:
	active=false
	aligned=false
	notice=0.0
	message=""
	event=""


func target(p: Vector2) -> Vector2:
	var i:=mini(stage,2)
	var delay:=clampf((p.distance_to(ships[i])-100.0)/49.0,0.0,17.0)
	return sample(offset(i)-38.0+delay*float(job.pace))


func _finish() -> void:
	var msec := roundi(elapsed*1000)
	var gain := _save.record_escort(zone,msec) if _save else -1
	if gain<0:
		_retry=2.5
		message="Escorte en attente   •   Nouvel essai dans 3 s"
		notice=3.0
		return
	active=false
	aligned=false
	event="finish"
	message=("Or" if msec<=job.goal*1000 else "Escorte réussie")+"    /    %.2f s"%elapsed
	message+="    •    +%d CR"%gain if gain>0 else "    •    Déjà récompensé"
	notice=6.0


func assist(pilot: RacerState, controls: Dictionary) -> void:
	# Within the beam a held accelerator paces the vessel. Never accelerate
	# for the player, steer, or override manual brake and boost commands.
	if not aligned or controls.get("boost",false) or controls.get("brake",0)>0.0 or controls.get("throttle",0)<0.1:
		return
	var f:=pilot.frontier
	var desired := pace + clampf((gap-46.0)*0.43,-8.0,13.0)
	var extra := f.ground_speed-desired
	if extra>0.0:
		controls.throttle=0.0
		controls.brake=clampf(extra/10.0,0.0,0.88)


func advance(pilot: RacerState, seconds: float, dt: float) -> void:
	move(seconds)
	event=""
	notice=maxf(0,notice-dt)
	if not active:
		return
	if stage>=3:
		_retry-=dt
		if _retry<=0:
			_finish()
		return
	var f:=pilot.frontier
	if _resets!=f.resets:
		_resets=f.resets
		aligned=false
		charge=0.0
		message="Recalage    /    Reprenez le cargo %d"%[stage+1]
		notice=2.5
	var lead := ships[stage]-f.p
	gap=bearings[stage].dot(lead)
	var across := absf(bearings[stage].cross(lead))
	aligned = gap>=4 and gap<=REAR and across<=WIDTH and f.deck<0 and f.lift<0.25 and f.hit<=0.0 and f.ground_speed>=9.0 and not f.reversing and Vector2.from_angle(f.motion).dot(bearings[stage])>0.52
	if aligned or elapsed>0.0:
		elapsed+=dt
	if not aligned:
		_lost+=dt
		if _lost>2.0:
			charge=maxf(0.0,charge-dt*0.52)
		return
	_lost=0.0
	pilot.boost_energy=minf(1.0,pilot.boost_energy+dt*0.21)
	charge+=dt
	if charge+0.000001<job.link:
		return
	stage+=1
	aligned=false
	charge=0.0
	if stage<3:
		pilot.boost_energy=1.0
		event="capacitor"
		message="Liaison établie   •   Boost vers le cargo %d"%[stage+1]
		notice=3.4
	else:
		_finish()


func describe(state: Dictionary, show_offer: bool) -> void:
	state["fleet"]=ships
	state["freight_line"]=stations
	state["freight_way"]=bearings
	state["freight_log"]=_save.profile.get("escorts",{}) if _save else {}
	if active:
		state["escort"]=stage
		state["charging"]=aligned
		state["escort_time"]=elapsed
		state["link"]=charge/float(job.link)
		state["formation"]=roundi(pace*3.6)
		state["launch"]=""
		state["trip_label"]="ENREGISTREMENT" if stage==3 else "LIAISON    /    %d %%"%roundi(state.link*100) if aligned else "CARGO %d    /    SILLAGE"%[stage+1]
	elif notice>0.0:
		state["escorted"]=true
		state["trip_label"]=String(job.name).to_upper()
		state["launch"]=""
	elif show_offer and (state.xz as Vector2).distance_squared_to(ships[0])<155.0*155.0:
		state["freight_offer"]=true
	if notice>0 and not state.edge:
		state["warning"]=message
