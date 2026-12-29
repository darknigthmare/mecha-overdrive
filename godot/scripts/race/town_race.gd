extends RefCounted

signal sampled(race: RefCounted)
signal incident(seconds: float, pilot: int, wall: bool)
signal wall_contact(distance: float, side: int, time: float, seed_value: int)

## All four pilots use the same fixed-step chassis model. The two hairpins
## follow the setbacks of the houses, on decks above their actual roofs.
const Square := preload("res://scripts/world/town_square.gd")
const STEP := 1.0/60
const LAPS := 3
const HALF_WIDTH := 5.35
const START := Vector2(0,24)
const RADIUS := 11.6
const PLATE := 2.45
const LAP_LIMIT := 150.0
# Local route name, gallery and finish chutes, asymmetry of the eastern
# and western bends, then the weather affecting the exposed roof edges.
const SCHEDULE := [
	["La coulée des forges",1,-1,Vector2(1.9,-2.3),"vent","Vapeur des fours"],
	["La passe des voiles",-1,1,Vector2(-1.0,2.1),"sand","Sable sur les rampes"],
	["Le vitrage bleu",1,1,Vector2(-2.2,-1.7),"ice","Givre sur les toits"],
	["Les tours jumelles",-1,-1,Vector2(1.7,1.7),"gravity","Pesanteur variable"],
	["La passerelle des lianes",-1,1,Vector2(3.0,1.1),"spores","Pollen chaud"],
	["La ligne des paratonnerres",1,-1,Vector2(-0.9,-2.5),"crosswind","Rafales latérales"],
	["La levée des écluses",-1,-1,Vector2(-2.0,3.8),"rain","Tôles mouillées"],
	["Les hauts d’obsidienne",1,1,Vector2(2.2,-2.7),"eruption","Évents volcaniques"],
]
var condition: String
var hazard: String
var name: String
var curve := Curve3D.new()
var length: float
var plates: Array[float] = []
var goals: Array[int] = []
var stops: Array[Vector2] = []
var field: Array[RacerState] = []
var order: Array[int] = [0,1,2,3]
var elapsed := -5.0
var finish := -1.0
var charge_count := 0
var contacts := 0
var cue := ""
var cue_left := 0.0
var _carry := 0.0
var _hit := PackedFloat32Array([-1,-1,-1,-1])
var _index: int
var _turns := PackedFloat32Array()

func _init(index: int) -> void:
	_index = index
	var kit: Array = SCHEDULE[index]
	name = kit[0]
	hazard = kit[4]
	condition = kit[5]
	var bend_widths: Vector2 = kit[3]
	goals.assign([kit[1],kit[2]])
	var setbacks: Vector4 = Square.STREETS[index]
	var orientation := 1.0 if index%2==0 else -1.0
	var east := setbacks.w + 3.3 - RADIUS
	var west := setbacks.y + 3.8 - RADIUS
	curve.bake_interval = 0.23
	# Both straights meet the pavement where the player can walk the line.
	# Arc length includes elevation, so uphill and downhill timing agree.
	for k in 2:
		var side := orientation if k==0 else -orientation
		var straight := east if side>0 else west
		var end := straight+RADIUS*PI*0.5
		var up := 1.0 if k==0 else -1.0
		for j in range(0,121 if k==1 else 120):
			var d := float(j)/120.0*end*2
			var a := clampf((d-straight)/RADIUS,0.0,PI)
			var bulge := bend_widths.x if side>0.0 else bend_widths.y
			var x := minf(minf(d,2*end-d),straight)+(RADIUS+bulge)*sin(a)
			var z := 12.4+up*RADIUS*cos(a)
			var h := smoothstep(straight-12.0,straight+8.0,end-absf(end-d))
			curve.add_point(Vector3(side*x,0.135+h*(8.1+0.19*index),z))
		_turns.append(curve.get_closest_offset(curve.get_point_position(120*k+60)))
	length = curve.get_baked_length()
	plates.assign([curve.get_closest_offset(curve.get_point_position(120)),length])
	for i in 2:
		plates[i] -= 6.0
		var p := point(plates[i],goals[i]*PLATE)
		stops.append(Vector2(p.x,p.z))
	# Pavement in front of both buildings is open to pedestrians even when
	# the public cannot yet walk on the temporary upper deck.
	for apex in _turns:
		var p := point(apex)
		stops.append(Vector2(p.x,18.5))

func point(d: float,lateral := 0.0) -> Vector3:
	var t := fposmod(d,length)
	var p := curve.sample_baked(t)
	if lateral==0.0: return p
	return p+right(d)*lateral

func forward(d: float) -> Vector3:
	return (point(d+0.55)-point(d-0.55)).normalized()

func right(d: float) -> Vector3:
	var v := forward(d)
	return Vector3(-v.z,0,v.x).normalized()

func bend(d: float) -> float:
	var t := fposmod(d,length)
	var gap := minf(absf(t-_turns[0]),absf(t-_turns[1]))
	return (1.0 if _index%2==0 else -1.0)*(1.0-smoothstep(14.0,23.0,gap))

func exposed(d: float,lane: float) -> float:
	return absf(bend(d))*smoothstep(-0.35,0.65,lane*signf(bend(d)))

func start(profile: Dictionary) -> void:
	var craft := String(profile.selected_chassis)
	var driver := RacerState.new()
	driver.configure({"is_player":true, "racer_id":"player", "chassis_id":craft,
		"display_name":"Vous","distance":-6.0,"lane":0.65,"track_length":length,"total_laps":LAPS,
		"locomotion_id":profile.locomotions[craft],"upgrades":profile.upgrades[craft],
		"module_stats":GameDatabase.calculate_module_totals(profile.loadouts[craft])})
	field.append(driver)
	for i in 3:
		var id := String(Square.Sprint.DRIVERS[i])
		var rival := RacerState.new()
		rival.configure({"is_player":false,"racer_id":id,"pilot_id":id,"display_name":GameDatabase.get_pilot(id).callsign,
			"chassis_id":Square.Sprint.MACHINES[i],"seed":131*_index+61*i,"track_length":length,"total_laps":LAPS,
			"distance":-6.0 if i==2 else 0.0,"lane":0.65 if i==1 else -0.65})
		field.append(rival)
	for rider in field:
		# Street class gearing limits the machines in the 96 m neighbourhood.
		rider.top_speed = 20.6+(rider.top_speed-RacerState.BASE_TOP_SPEED)*0.07
		rider.acceleration = 12.0+(rider.acceleration-RacerState.BASE_ACCELERATION)*0.23
		rider.lane_limit = 1.0
		rider.offroad_lane = 0.85

func next_plate(d: float) -> int:
	var p := fposmod(d,length)
	if p<plates[0] or p>=plates[1]: return 0
	return 1

func offset(d: float,i: int) -> float:
	return fposmod(plates[i]-d,length)

func _bot(i: int,r: RacerState,turn: float) -> Dictionary:
	var gate := next_plate(r.distance)
	var gap := offset(r.distance,gate)
	var target := -turn*0.41+0.22*(i-2)
	if gap<26.0+i*1.35:
		target = goals[gate]*0.77
	for other in field:
		var ahead := other.distance-r.distance
		if ahead>0 and ahead<7 and not other.finished and absf(other.lane-target)<0.68:
			target = -0.71 if other.lane>0 else 0.71
	if elapsed<0.72: target = 0.65 if i==2 else -0.65
	var input := r.ai_controls({"elapsed":elapsed,"curvature":turn,"curvature_ahead":bend(r.distance+6.0),"line_target":target})
	input.boost = absf(turn)<0.12 and r.boost_energy>0.31 and r.heat<0.7
	input.brake = 0.32 if absf(turn)>0.65 and r.speed>r.top_speed*(0.78+i*0.018) else 0.0
	input.throttle = 0.9 if input.brake==0.0 else 0.08
	input.drift = i==1 and absf(turn)>0.68
	return input

func _impact(i: int,push: float,wall := false) -> void:
	if elapsed<_hit[i]: return
	_hit[i] = elapsed+0.64
	var r := field[i]
	r.speed *= 0.68
	r.lane_velocity = push
	incident.emit(elapsed,i,wall)
	if wall:
		wall_contact.emit(r.distance,int(signf(r.lane)),elapsed,roundi(elapsed/STEP)*4+i)
	if i==0:
		contacts += 1
		cue = "Contact    /    Recentrez le mécha"
		cue_left = 0.85

func _step(input: Dictionary) -> void:
	cue_left = maxf(0,cue_left-STEP)
	for i in field.size():
		var r := field[i]
		if r.finished: continue
		var turn := bend(r.distance)
		var gate := next_plate(r.distance)
		var gap := offset(r.distance,gate)
		var before := r.distance
		var controls := input if i==0 else _bot(i,r,turn)
		var drag := absf(turn)*smoothstep(0.61,1.08,r.speed/r.top_speed)
		var speed_factor := 1.0-drag*(0.12 if controls.get("drift",false) else 0.27)-0.07*turn*r.lane
		var weather := exposed(before,r.lane)
		var grip := 1.0-weather*(0.39 if hazard=="ice" else 0.1)
		r.step(STEP,controls,{"elapsed":elapsed,"race_active":true,"speed_multiplier":speed_factor*(1.0-0.09*weather),
			"grip":grip,"curvature":turn,"hazard":hazard,"hazard_intensity":weather})
		if absf(r.lane)>0.995 and r.speed>9.0: _impact(i,-signf(r.lane)*0.82,true)
		if gap<r.distance-before and before>=0 and r.lane*goals[gate]>0.31:
			r.boost_energy = minf(1.0,r.boost_energy+0.23)
			r.heat = maxf(0,r.heat-0.18)
			if i==0:
				charge_count += 1
				cue = "Recharge    +23 %"
				cue_left = 0.93
	for i in field.size():
		var a := field[i]
		if a.finished: continue
		for j in range(i+1,field.size()):
			var b := field[j]
			if b.finished: continue
			var gap := absf(wrapf(a.distance-b.distance,-length*0.5,length*0.5))
			if gap>=3.55 or absf(a.lane-b.lane)>=1.15: continue
			var side := 1.0 if a.lane>=b.lane else -1.0
			var mid := clampf((a.lane+b.lane)*0.5,-0.41,0.41)
			a.lane = mid+0.58*side
			b.lane = mid-0.58*side
			_impact(i,0.66*side)
			_impact(j,-0.66*side)
	order.sort_custom(_ahead)
	if field[0].finished: finish = elapsed
	sampled.emit(self)

func _ahead(i: int,j: int) -> bool:
	var a := field[i]
	var b := field[j]
	if a.finished and b.finished: return a.finish_time<b.finish_time
	return a.distance>b.distance

func advance(dt: float,input: Dictionary) -> void:
	_carry += dt
	while _carry>=STEP and finish<0 and elapsed<LAP_LIMIT:
		_carry -= STEP
		elapsed += STEP
		if elapsed>=0: _step(input)
