extends RefCounted

## One town visit, one four-machine race. Never retains the race, scene,
## driver objects or save. The first frame holds the starting grid at t=0.
const Race := preload("res://scripts/race/town_race.gd")
const STRIDE := 4*4
const MAX_FRAMES := int(Race.LAP_LIMIT/Race.STEP)+2
enum Moment { CONTACT, WALL, CHARGE, FINISH }
const LABELS := ["Contact","Glissière","Recharge","Arrivée"]
var frames := PackedVector4Array()
var moments := PackedVector3Array() # seconds, Moment, pilot
var traces := PackedVector3Array() # seconds, distance, lane
var hits: Array[Vector4] = []
var duration := 0.0
var result := ""
var night := false
var kit := {}
var coats: Array[PackedByteArray] = []
var _finish := PackedFloat64Array([-1,-1,-1,-1])
var _charges := PackedFloat64Array()
var _contacts := PackedFloat64Array()


func record(route: Race, profile: Dictionary) -> void:
	var id := String(profile.selected_chassis)
	kit.selected_chassis = id
	for key: String in ["paints","loadouts","styles","locomotions","upgrades"]:
		kit[key] = {id:Dictionary(profile.get(key,{})).get(id)}
	kit = kit.duplicate(true)
	_sample(route)
	route.sampled.connect(_sample)
	route.incident.connect(_incident)


func _incident(seconds: float, pilot: int, wall: bool) -> void:
	if pilot==0: _contacts.append(seconds)
	moments.append(Vector3(seconds,Moment.WALL if wall else Moment.CONTACT,pilot))


func _sample(route: Race) -> void:
	if frames.size()>=MAX_FRAMES*STRIDE: return
	# The last countdown tick may round to either side of zero.
	if route.elapsed<Race.STEP*0.5: frames.clear()
	duration = maxf(0,route.elapsed)
	if route.charge_count>_charges.size():
		_charges.append(duration)
		moments.append(Vector3(duration,Moment.CHARGE,0))
	for i in 4:
		var r := route.field[i]
		frames.append(Vector4(r.distance,r.lane,r.speed,r.lane_velocity))
		frames.append(r.support.pose)
		frames.append(Vector4(r.heat,r.boost_energy,float(r.boosting),route.order.find(i)))
		frames.append(Vector4(r._throttle_memory,r.brake_input,float(r.drift_active),r.lap))
		if r.finished and _finish[i]<0:
			_finish[i] = r.finish_time
			moments.append(Vector3(duration,Moment.FINISH,i))


func restore(route: Race, seconds: float) -> void:
	route.elapsed = clampf(seconds,0,duration)
	route.contacts = _contacts.bsearch(route.elapsed+0.00001,false)
	route.charge_count = _charges.bsearch(route.elapsed+0.00001,false)
	route.finish = duration if route.elapsed>=duration and _finish[0]>=0 else -1.0
	var f := route.elapsed/Race.STEP
	var last := frames.size()/STRIDE-1
	var a := mini(floori(f+0.00001),last)*STRIDE
	var b := mini(a+STRIDE,last*STRIDE)
	var weight := clampf(f-float(a)/STRIDE,0,1)
	for i in 4:
		var r := route.field[i]
		var pose := frames[a].lerp(frames[b],weight)
		r.distance = pose.x
		r.lane = pose.y
		r.speed = pose.z
		r.lane_velocity = pose.w
		r.support.pose = frames[a+1].lerp(frames[b+1],weight)
		var gauges := frames[a+2].lerp(frames[b+2],weight)
		r.heat = gauges.x
		r.boost_energy = gauges.y
		r.boosting = frames[a+2].z>0
		r.position = int(frames[a+2].w)+1
		route.order[r.position-1] = i
		r.finished = _finish[i]>=0 and route.elapsed+0.00001>=_finish[i]
		r.finish_time = _finish[i] if r.finished else 0.0
		var controls := frames[a+3].lerp(frames[b+3],weight)
		r._throttle_memory = controls.x
		r.brake_input = controls.y
		r.drift_active = frames[a+3].z>0
		r.lap = int(frames[a+3].w)
		r.laps_completed = Race.LAPS if r.finished else r.lap-1
		a += 4
		b += 4
