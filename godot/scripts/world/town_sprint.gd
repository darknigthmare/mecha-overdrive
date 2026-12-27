extends "res://scripts/world/dock_trials.gd"
## Exhibition races are their own simulation. No GameSession, league result,
## official film, or race inventory is borrowed when the visitor spectates.

const LAPS := 4
const STEP := 1.0/60.0
const LANES := [-4.3,0.0,4.3]
var field: Array[RacerState] = []
var finish: Array[int] = []
var standings: Array[int] = [0,1,2]
var stamps := PackedFloat32Array([0,0,0])
var curves: Array[Curve3D] = []
var elapsed := 0.0
var _acc := 0.0
const MOTORS := ["Départ court","Pointe","Polyvalent"]
const TOP := [53.0,61.5,56.0]
const THRUST := [36.0,18.0,25.0]

func kit(i: int, port: Dictionary, season: int) -> int:
	return posmod(i+int(port.index)+season,3)


func open(port: Dictionary) -> void:
	build(port,true)
	position = Vector3(-75,0,0)
	name = "Sprint"
	for j in 3:
		var curve := Curve3D.new()
		curve.bake_interval = 0.4
		for i in STEPS+1:
			curve.add_point(_point(i*TAU/STEPS, LANES[j]))
		curves.append(curve)
	var flags := Batch.new()
	for i in 12:
		for j in 2:
			flags.box(_point(0,-6.05+1.10*i)+Vector3(j*1.07,0.05,0), Vector3(1.05,0.03,1.08),Color.WHITE if (i+j)%2==0 else Color("132437"))
	flags.mount(self,"Damier",Batch.coating(true))

func assemble() -> void:
	if racers.size()<3:
		advance(0,Vector2(75,0))
		var actor := racers.back() as RacerVisual
		actor.set_process(false)
	for i in racers.size():
		if field.is_empty(): _place(i,0.0)

func start(port: Dictionary, season: int, reduced: bool) -> void:
	while racers.size()<3: assemble()
	field.clear()
	finish.clear()
	standings.assign([0,1,2])
	_acc = 0.0
	elapsed = -2.0
	for i in 3:
		stamps[i] = 0
		var rider := RacerState.new()
		# A staggered grid and independent timing loops give each pilot one
		# surveyed lap distance. Lanes stay separated in the public arena.
		rider.configure({"racer_id":DRIVERS[i],"pilot_id":DRIVERS[i],"chassis_id":MACHINES[i],
			"track_length":curves[1].get_baked_length(),"total_laps":LAPS,"track_width":36.0,
			"seed":String(port.id).hash()+season*733+i*43,"grid_index":0,"is_player":false})
		field.append(rider)
		# The local crew rotates a short gearbox and a top-speed kit.
		var motor:=kit(i,port,season)
		rider.top_speed = TOP[motor]
		rider.acceleration = THRUST[motor]
		racers[i].set_accessibility(reduced)
		racers[i].set_process(not reduced)
		racers[i].visible = true
		_place(i,0.0)

func _place(i: int, f: float) -> void:
	var c := curves[i]
	var p := c.sample_baked(fposmod(f,1.0)*c.get_baked_length())
	var next := c.sample_baked(fposmod(f+0.012,1.0)*c.get_baked_length())
	racers[i].position = p
	racers[i].rotation.y = atan2(p.x-next.x,p.z-next.z)

func tick(dt: float) -> bool:
	if field.size()!=3: return false
	_acc += dt
	while _acc>=STEP and finish.size()<3:
		_acc -= STEP
		elapsed += STEP
		if elapsed<=0: continue
		for i in 3:
			var driver := field[i]
			if driver.finished: continue
			var turn := driver.distance/driver.track_length*TAU
			var ctx := {"elapsed":elapsed,"race_active":true,"position":1+standings.find(i),
				"curvature":0.08+0.72*pow(sin(turn),4),"curvature_ahead":0.08+0.72*pow(sin(turn+0.5),4),
				"line_target":0.0,"speed_multiplier":0.74}
			driver.step(STEP,driver.ai_controls(ctx),ctx)
			if driver.finished:
				finish.append(i)
				stamps[i] = elapsed
		standings.sort_custom(_ahead)
	for i in 3:
		var rider := field[i]
		var f := rider.distance/rider.track_length
		if rider.finished: f += minf(elapsed-stamps[i],0.7)*0.11
		_place(i,f)
		racers[i].set_motion(rider.speed/rider.top_speed if not rider.finished else 0.0,rider.heat,rider.boosting,0.0)
	return finish.size()==3

func _ahead(a: int,b: int) -> bool:
	if field[a].finished and field[b].finished: return finish.find(a)<finish.find(b)
	return field[a].distance>field[b].distance

func comment() -> String:
	if elapsed<0: return "DÉPART DANS %d" % ceili(-elapsed)
	var leader := field[standings[0]]
	var order: PackedStringArray = []
	for i in standings:
		var label := String(GameDatabase.get_pilot(DRIVERS[i]).callsign)
		if field[i].finished: label += " %.2f s" % stamps[i]
		order.append(label)
	return "TOUR %d/%d    •    %.1f s    /    %s" % [leader.lap,LAPS,elapsed,"    ›    ".join(order)]
