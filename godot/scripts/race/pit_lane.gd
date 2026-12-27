extends RefCounted

## One staffed, neutral service bay on the right of the timing line.
## A reservation costs real race time. The other seven drivers never pause.
const Worker := preload("res://scripts/world/dock_pilot.gd")
const Crew := preload("res://scripts/data/dock_team.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const LABELS := ["Stands", "Refroidir", "Propulseurs", "Intégrale"]
const RATES := [0.0,1.65,3.05,4.85]
const ENTRY := 7.0
const BOX := 42.0
const EXIT := 76.0
const ENTRY_TIME := 1.40
const EXIT_TIME := 1.55
const LINE := 0.78
var history: Array = []
var requested := 0
var active := {}
var last_lap := {}
var stops := 0
var seconds := 0.0
var _crew: Array = []
var _staff: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _gate: Node3D
var _quiet := false
var _notice := ""
var _until := 0.0

static func enabled(cfg: Dictionary) -> bool:
	if cfg.has("tape_sun"): return cfg.has("pit_log") and valid(cfg.pit_log)
	return cfg.get("mode")=="quick" and cfg.get("drive_damage",false) and int(cfg.get("laps",1))>=2 and not cfg.has("convoy") and not cfg.has("k17_id") and not cfg.has("outing")

static func valid(rows: Variant) -> bool:
	if not rows is Array or Array(rows).size()>80: return false
	var available_at := 0.0
	for row: Variant in rows:
		if not row is Dictionary or not Dictionary(row).get("pilot") is String: return false
		if String(row.pilot).is_empty() or String(row.pilot).length()>128: return false
		if Dictionary(row).has("crew"):
			if not row.crew is Array or Array(row.crew).size()>2: return false
			for id: Variant in row.crew:
				if not id is String or not Crew.CREW.has(id): return false
			if Array(row.crew).size()==2 and row.crew[0]==row.crew[1]: return false
		for k: String in ["at","duration","kind"]:
			if typeof(Dictionary(row).get(k)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(row[k])): return false
		if row.at<available_at or row.at>1802 or row.duration<0.85 or row.duration>6 or row.kind<1 or row.kind>3 or row.kind!=int(row.kind): return false
		available_at=float(row.at)+float(row.duration)+EXIT_TIME+ENTRY_TIME-0.001
	return true

func install(track: Node3D,cfg: Dictionary,profile: Dictionary,quiet: bool) -> void:
	_quiet=quiet
	history=cfg.get("pit_log",[])
	var team: Array=Dictionary(profile.get("team",{})).get("active",[])
	if not history.is_empty(): team=Dictionary(history[0]).get("crew",[])
	for id: Variant in team:
		if id is String and Crew.CREW.has(id) and id not in _crew and _crew.size()<2:
			_crew.append(id)
	var paint := Color("40f6c1")
	var base := Node3D.new()
	base.name="VoieDesStands"
	track.add_child(base)
	var surface := Batch.new()
	for i in range(10,76,3):
		var lane := lerpf(0.35,LINE,smoothstep(8.0,36.0,i)*(1.0-smoothstep(48.0,76.0,i)))
		var pose := TrackFactory.sample_pose(track,i,lane)
		for edge: int in [-1,1]:
			surface.box(pose*Vector3(2.55*edge,0.12,0),Vector3(0.17,0.045,1.42),paint,pose.basis.get_euler())
	surface.mount(base,"Guidage",Batch.coating(true))
	var box := Node3D.new()
	base.add_child(box)
	box.transform=TrackFactory.sample_pose(track,BOX,LINE)
	var equipment := Batch.new()
	for side: int in [-1,1]:
		equipment.box(Vector3(0,0.12,3.6*side),Vector3(5.1,0.025,0.23),paint)
		equipment.box(Vector3(3.55,3.25,4.1*side),Vector3(0.3,6.5,0.30),Color("27415c"))
		equipment.box(Vector3(1.0,6.45,4.1*side),Vector3(5.45,0.38,0.46),paint)
		equipment.box(Vector3(3.18,0.56,2.95*side),Vector3(0.78,1.15,0.82),Color("fcab38"))
	equipment.mount(box,"Service",Batch.coating(true))
	_gate=Node3D.new()
	box.add_child(_gate)
	var label := Label3D.new()
	label.text="P    /    STANDS"
	label.font_size=82
	label.pixel_size=0.0075
	label.position=Vector3(0.7,5.75,4.18)
	label.modulate=paint
	box.add_child(label)
	for j in 2:
		var worker := Worker.new()
		_gate.add_child(worker)
		var reserve: String = "ines" if j==0 or "lenn" in _crew else "lenn"
		var person: Dictionary = Crew.CREW[_crew[j]] if j<_crew.size() else Crew.CREW[reserve]
		worker.fit(person.species,person.suit,paint,_quiet)
		_staff.append(worker)
		var arm := Node3D.new()
		_gate.add_child(arm)
		var tool := Batch.new()
		tool.piston(Vector3.ZERO,0.31,1.36,Color("ffb448"))
		tool.piston(Vector3(0,-0.83,0),0.17,0.54,paint)
		tool.mount(arm,"Extracteur",Batch.coating(true))
		_arms.append(arm)
	_gate.hide()

func duration(kind: int,human := true) -> float:
	var t: float=RATES[kind]
	if human:
		for id: String in _crew:
			t-=0.12
			if id=="ines" and kind in [1,3]: t-=0.38
			if id=="orin" and kind in [2,3]: t-=0.55
			if id=="lenn" and kind==3: t-=0.62
	return maxf(0.85,t)

func cycle(driver: RacerState) -> void:
	if not busy(driver) and available(driver):
		requested=(requested+1)%4

func available(driver: RacerState) -> bool:
	return driver.distance < driver.track_length*(driver.total_laps-1)+ENTRY and not driver.finished and not driver.dnf

func busy(driver: RacerState) -> bool:
	return active.get("pilot")==driver.racer_id

func caption(driver: RacerState,now: float) -> String:
	if busy(driver):
		var remaining:=float(active.at)+float(active.duration)-now
		if now<active.at: return "Entrée aux stands"
		if remaining<=0: return "Sortie des stands"
		return "%s   %.1f s" % [LABELS[int(active.kind)],remaining]
	if now<_until: return _notice
	if not available(driver): return ""
	if requested==0: return "P   /   Stands"
	return "P   /   %s   %.1f s" % [LABELS[requested],duration(requested)]

func _choice(driver: RacerState) -> int:
	if driver.is_player: return requested
	var caution := 0.4+driver.ai_precision*0.25
	if driver.armor<driver.armor_max*caution: return 3
	if minf(driver.drive.power.x,driver.drive.power.y)<0.77: return 2
	if driver.heat>0.72+driver.ai_risk*0.15 and driver.boost_energy<0.35: return 1
	return 0

func advance(driver: RacerState,now: float,dt: float) -> bool:
	if not busy(driver):
		var turn:=floori(driver.distance/driver.track_length)
		if turn<=0 or turn>=driver.total_laps or turn==last_lap.get(driver.racer_id,0): return false
		var m:=driver.distance-turn*driver.track_length
		if m<ENTRY or m>ENTRY+3.0: return false
		last_lap[driver.racer_id]=turn
		var choice:=_choice(driver)
		if not choice: return false
		if not active.is_empty():
			if driver.is_player:
				_notice="Box occupé"
				_until=now+1.6
			return false
		active={"pilot":driver.racer_id,"at":now+ENTRY_TIME,"duration":duration(choice,driver.is_player),"kind":choice,
			"base":driver.distance-m,"entry":m,"lane":driver.lane,"speed":driver.speed,"fixed":false}
		var record := {"pilot":driver.racer_id,"at":active.at,"duration":active.duration,"kind":choice}
		if history.is_empty(): record["crew"]=_crew.duplicate()
		history.append(record)
		if driver.is_player: requested=0
	var age:=now-float(active.at)
	var exit_time:=age-float(active.duration)
	var kind:=int(active.kind)
	driver.lane_velocity=0.0
	driver.drafting=false
	driver.boosting=false
	driver.drift_active=false
	driver._shield_time=maxf(0.20,driver._shield_time-dt)
	driver._impact_velocity=0
	driver._stuck_time=0
	if age<0:
		# Interpolate from the actual crossing, even if a tick overshot ENTRY.
		# The tangent is capped to keep distance monotone until the full stop.
		var u:=clampf(1.0+age/ENTRY_TIME,0,1)
		var span:=BOX-float(active.entry)
		var v:=clampf(active.speed,0,3.0*span/ENTRY_TIME)
		driver.distance=active.base+active.entry+span*smoothstep(0,1,u)+v*ENTRY_TIME*u*(1-u)*(1-u)
		driver.lane=lerpf(active.lane,LINE,smoothstep(0.0,0.8,u))
		driver.speed=(1-u)*(6*u*span/ENTRY_TIME+v*(1-3*u))
		driver.brake_input=1
	elif exit_time<0:
		driver.distance=active.base+BOX
		driver.speed=0
		driver.lane=LINE
		driver.brake_input=1
		if kind!=2: driver.heat=move_toward(driver.heat,0,dt*1.1)
	else:
		if not active.fixed:
			active.fixed=true
			if kind!=2:
				driver.heat=0
				driver.boost_energy=1
				driver.drive.thermal=Vector2.ZERO
				driver.drive._refresh()
			if kind>=2: driver.drive.repair()
			if kind==3:
				driver.armor=driver.armor_max
				driver._emp_time=0
			if driver.is_player:
				stops+=1
				seconds+=float(active.duration)
		var u:=minf(1,exit_time/EXIT_TIME)
		var v:=minf(driver.top_speed*0.86,2.0*(EXIT-BOX)/EXIT_TIME)
		driver.distance=active.base+lerpf(BOX,EXIT,smoothstep(0,1,u))-v*EXIT_TIME*u*u*(1-u)
		driver.speed=u*(6*(1-u)*(EXIT-BOX)/EXIT_TIME+v*(3*u-2))
		driver.brake_input=0
		driver.lane=lerpf(LINE,0.26,smoothstep(0.4,1.0,u))
		if u>=1: active={}
	return true

func present(now: float) -> void:
	if not _gate: return
	var job: Dictionary={}
	for row: Dictionary in history:
		if now>=row.at-0.6 and now<=row.at+row.duration+0.48:
			job=row
			break
	_gate.visible=not job.is_empty()
	if job.is_empty(): return
	var t:=now-float(job.at)
	var effort:=smoothstep(-0.55,0.1,t)*(1-smoothstep(float(job.duration)-0.25,float(job.duration)+0.4,t))
	for j in 2:
		var side:=1.0 if j else -1.0
		var worker:=_staff[j] as Worker
		worker.position=Vector3(side*lerpf(3.2,2.15,effort),0.13,0.98)
		worker.rotation.y=-side*1.57
		worker.arms[0].rotation.x=-1.1+(0.0 if _quiet else sin(t*10)*0.28)
		worker.arms[1].rotation.x=-1.15
		_arms[j].position=Vector3(side*1.64,lerpf(5.5,3.0,effort),0)
		_arms[j].visible=int(job.kind)>1
