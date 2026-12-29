extends Node3D

## The front of the pack triggers a shared change once it has cleared the site.
## Times and debris positions suffice for replay, including a seek before impact.
const Rig := preload("res://scripts/world/race_change_rig.gd")
const Cut := preload("res://scripts/world/shortcut.gd")
const Fork := preload("res://scripts/world/foundry_junction.gd")
const Lines := preload("res://scripts/world/track_lines.gd")
const APPROACH := 68.0
const SPAN := 40.0
const DELAY := 1.5
const MAX_DEBRIS := 6
# Each site occupies a measured free stretch outside the start, service lane,
# hazardous zones, fork, shortcut and induction line. Sign indicates the side.
const SITES := {
	"foundry": {"name":"MONTE-CHARGE", "at":[227,-240,204,-353]},
	"dunes": {"name":"PASSE DU SIROCCO", "at":[-310,250,-1180,955]},
	"glacier": {"name":"PONT DE GLACE", "at":[-265,260,-390,316]},
	"orbital": {"name":"RÉACTEUR", "at":[310,-219,502,-188]},
	"canopy": {"name":"PASSERELLE", "at":[-288,199,-1060,187]},
	"tempest": {"name":"BOBINES", "at":[318,-254,490,-909]},
	"abyss": {"name":"PURGE", "at":[-119,297,-1009,285]},
	"caldera": {"name":"COULÉE", "at":[337,-770,548,-284]},
}
var history: Array = []
var start := 0.0
var finish := 0.0
var side := 1.0
var _world := ""
var _length := 0.0
var _recorded := false
var _clock := -1.0
var _stages: Array[float] = []
var _debris: Array[Dictionary] = []
var _excluded: Array[Vector2] = []
var _pass: Vector2
var _fork_at:=0.0
var _hit := {}
var _rig := Rig.new()


static func enabled(config: Dictionary) -> bool:
	if not SITES.has(config.get("track_id","")): return false
	if config.has("tape_sun"): return config.has("track_changes") and valid(config.track_changes)
	if config.has("k17_id") or config.has("convoy") or config.has("outing"): return false
	if config.has("weekend"): return true
	return config.get("mode")=="quick" and config.get("drive_damage",false) and int(config.get("racer_count",8))>1


static func valid(rows: Variant) -> bool:
	if not rows is Array or (rows as Array).size()>2+MAX_DEBRIS: return false
	var last := 0.0
	var stages := 0
	var pieces := 0
	for row: Variant in rows:
		if not row is Array or (row as Array).size() not in [2,4]: return false
		for number: Variant in row:
			if typeof(number) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(number)): return false
		if row[0]<last or row[0]>1801.0: return false
		last = float(row[0])
		if (row as Array).size()==2:
			stages += 1
			if stages>2 or row[1]!=stages: return false
		else:
			pieces += 1
			if pieces>MAX_DEBRIS or row[1]!=0 or row[2]<80 or row[2]>1500 or absf(row[3])>0.67: return false
	return true


func install(track: Node3D, config: Dictionary, reduced := false) -> void:
	name = "RaceChanges"
	track.add_child(self)
	var spec: Dictionary = track.get_meta("spec")
	_world = spec.id
	_length = TrackFactory.track_length(track)
	var address := float(SITES[_world].at[int(spec.get("variant",0))])
	side = signf(address)
	start = absf(address)-SPAN*0.5
	finish = start+SPAN
	_excluded = [Vector2(0,84),Vector2(_length-36,_length),Vector2(start-12,finish+12)]
	var split := Fork.split_for(spec)
	_fork_at=split-(Fork.SPLIT-Fork.ENTRY)
	var fork: Dictionary = Fork.SECTORS.get(_world,{})
	_excluded.append(Vector2(split-(Fork.SPLIT-Fork.ENTRY)-6,split+float(fork.get("span",Fork.MERGE-Fork.SPLIT))+10))
	var line := (Lines.FINAL_OFFSET if _world=="caldera" else Lines.OFFSET)*_length
	_excluded.append(Vector2(line.x-5,line.w+5))
	var gate := Cut.briefing(_world,int(spec.get("variant",0)))
	var entry := float(gate.get("metres",float(gate.fraction)*_length))
	_pass = Vector2(entry-6,entry+float(gate.span)+6)
	_excluded.append(_pass)
	for zone: Dictionary in TrackHazardSystem.zones(spec,_length):
		_excluded.append(Vector2(zone.start_distance-4,zone.end_distance+4))
	add_child(_rig)
	_rig.build(track,_world,start,SPAN,side,reduced)
	_recorded = config.has("track_changes")
	if _recorded and valid(config.track_changes):
		history = Array(config.track_changes).duplicate(true)
		for row: Array in history:
			if (row as Array).size()==2: _stages.append(float(row[0]))
			elif _clear(row[2]): _scatter(track,row[0],row[2],row[3])
	if _world in ["foundry","orbital","glacier","canopy"]:
		track.set_meta("ride",_ride)
	present(0.0)


func _clear(offset: float) -> bool:
	if offset>=_length: return false
	for band in _excluded:
		if offset>=band.x and offset<=band.y: return false
	return true


func contact(first: RacerState, second: RacerState, time: float, damage: float) -> void:
	if _recorded or damage<0.56 or _debris.size()>=MAX_DEBRIS: return
	if not _debris.is_empty() and time-float(_debris[-1].time)<1.3: return
	# Racers can be side by side despite being one lap apart.
	var gap := wrapf(second.distance-first.distance,-_length*0.5,_length*0.5)
	var offset := fposmod(first.distance+gap*0.5,_length)
	if not _clear(offset): return
	var lane := clampf((first.lane+second.lane)*0.5,-0.67,0.67)
	history.append([time,0,offset,lane])
	_scatter(get_parent() as Node3D,time,offset,lane)


func _scatter(track: Node3D, time: float, offset: float, lane: float) -> void:
	_excluded.append(Vector2(offset-24,offset+24))
	_debris.append({"time":time,"at":offset,"lane":lane,"pose":TrackFactory.sample_pose(track,offset,lane)})
	_rig.add_scrap(_debris[-1])


func phase(time: float) -> float:
	var value := 0.0
	for stamp in _stages:
		var age := time-stamp-DELAY
		value += smoothstep(0.0,1.15,age)
	return value


func _bonus(stage: float) -> bool:
	match _world:
		"foundry","orbital": return true
		"glacier","canopy": return stage<0.2
		"dunes": return stage>=0.85
	return false


func _lift(time: float, stage: float) -> float:
	match _world:
		"foundry": return 0.35+(0.75+stage*0.8)*(0.5-0.5*cos(time*2.15))
		"orbital": return (0.65+stage*0.86)*(0.83+0.17*cos(time*3.0))
		"glacier","canopy": return 2.45*(1.0-clampf(stage*1.35,0,1))
	return 0.0


func _ride(pose: Transform3D, offset: float, lane: float) -> Transform3D:
	if offset<=start or offset>=finish or lane*side<=0.0: return pose
	var u := (offset-start)/SPAN
	var amplitude := _rig.lift*smoothstep(0,0.24,lane*side)
	pose.origin.y += amplitude*0.5*(1.0-cos(TAU*u))
	pose.basis = pose.basis.rotated(pose.basis.x.normalized(),atan(amplitude*PI*sin(TAU*u)/SPAN))
	return pose


func _avoid(context: Dictionary, lane: float, offset: float) -> void:
	# Leave the fork's actual divider and a pilot already committed to the
	# shortcut in control. AI still honours traffic when aiming for this lane.
	if offset>=_pass.x and offset<=_pass.y: return
	if context.has("median") or context.has("shutter") or context.has("charge_distance"): return
	context.junction_target = lane


func _strike(context: Dictionary, state: Dictionary, key: int, force: float, shove: float) -> void:
	var stamp := floori(float(state.distance)/_length)*10+key
	var previous: Dictionary = _hit.get(state.racer_id,{})
	if previous.has(stamp): return
	previous[stamp] = true
	_hit[state.racer_id] = previous
	context.road_hit = Vector2(force,shove)
	context.loose_debris = key>0


func prepare(context: Dictionary, state: Dictionary, time: float) -> void:
	if _recorded: return
	var distance := float(state.distance)
	if _stages.size()<2 and distance>=_stages.size()*_length+finish+4.0:
		_stages.append(time)
		history.append([time,_stages.size()])
	var offset := fposmod(distance,_length)
	var lane := float(state.lane)
	var player := bool(state.is_player)
	if offset>=start-APPROACH and offset<finish:
		var stage := phase(time)
		if not player and not context.has("junction_target"):
			var eta := maxf(0,start-offset)/maxf(22,float(state.speed))
			var toward := _bonus(phase(time+eta))
			var target := side*(0.47 if toward else -0.39)
			# A short acceleration ramp cannot justify missing the charging
			# lane immediately beyond it. Keep the line open until fork guidance.
			var short_run: bool=finish<=_fork_at and _fork_at-finish<15.0 and offset<_fork_at-Fork.APPROACH
			if not toward or (not short_run and state.ai_trait!="defensive"):
				_avoid(context,target,offset)
		if offset>=start and lane*side>_edge(stage):
			_affect(context,state,stage,time)
	# If multiple wrecks are visible ahead, steer around the nearest one.
	var nearest := 48.0
	for i in _debris.size():
		var piece := _debris[i]
		var ahead := float(piece.at)-offset
		if ahead< -3 or ahead>nearest or time-float(piece.time)<0.85: continue
		var separation := absf(lane-float(piece.lane))
		var limit := (float(state.vehicle_width)*0.5+1.6)/(float(state.track_width)*TrackSafety.LANE_SCALE)
		var clear_side := -1.0 if piece.lane>=0 else 1.0
		if ahead<=3 and separation<=limit:
			context.hazard = "debris"
			context.hazard_intensity = 0.86
			_strike(context,state,i+1,3.8,clear_side*0.37)
		if not player and separation<=limit+0.17:
			nearest = ahead
			_avoid(context,clear_side*0.48,offset)


func _edge(stage: float) -> float:
	return 0.64-stage*0.28 if _world=="caldera" else 0.20


func _affect(context: Dictionary, state: Dictionary, stage: float, time: float) -> void:
	var bonus := _bonus(stage)
	context.speed_multiplier = float(context.get("speed_multiplier",1.0))
	var severity := 0.35+0.325*stage
	if bonus:
		context.induction = maxf(context.get("induction",0.0),0.08+stage*0.05)
	match _world:
		"foundry":
			context.speed_multiplier *= 1.0+_lift(time,stage)*0.055
		"orbital":
			context.hazard = "gravity"
			context.grip = float(context.get("grip",1.0))*(1.0-severity*0.32)
			context.speed_multiplier *= 1.0+severity*0.20
		"dunes":
			if bonus: context.speed_multiplier *= 1.0+severity*0.27
			else:
				context.hazard = "sand"
				severity = 0.88
				context.speed_multiplier *= 0.80
		"glacier","canopy":
			if not bonus:
				context.hazard = "debris"
				_strike(context,state,0,4.0+stage,-side*0.47)
				context.speed_multiplier *= 1.0-0.35*severity
		"tempest","abyss":
			context.hazard = "crosswind" if _world=="tempest" else "current"
			context.road_current = -side*severity*(1.9 if _world=="tempest" else 1.35)
			context.speed_multiplier *= 1.0-0.18*severity
		"caldera":
			context.hazard = "lava"
			context.speed_multiplier *= 1.0-0.14*severity
	context.hazard_intensity = severity


func forecast(state: Dictionary, time: float, specialist: bool) -> String:
	var meters := fposmod(start-float(state.distance),_length)
	if meters<=APPROACH or meters>(220.0 if specialist else 145.0): return ""
	if float(state.distance)+meters>=_length*int(state.total_laps): return ""
	var soon:=phase(time+meters/maxf(22,float(state.speed)))
	var way:=side if _bonus(soon) else -side
	var route:="à gauche" if way<0 else "à droite"
	var site:=String(SITES[_world].name).to_lower().capitalize()
	if specialist: return "%s dans %d m. Passe %s."%[site,ceili(meters),route]
	return "%s en approche. Vise la voie %s."%[site,route]

func notice(state: Dictionary, time: float) -> String:
	var offset := fposmod(float(state.distance),_length)
	for piece in _debris:
		var gap := float(piece.at)-offset
		if time>=float(piece.time) and gap>=0.0 and gap<54.0 and absf(float(state.lane)-float(piece.lane))<0.45:
			return "DÉBRIS %d M   /   %s" % [ceili(gap),"GAUCHE" if piece.lane>=0 else "DROITE"]
	if offset<start-APPROACH or offset>=finish: return ""
	var soon := phase(time+maxf(0,start-offset)/maxf(22,float(state.speed)))
	var bonus := _bonus(soon)
	var way := side if bonus else -side
	return "%s   /   %s %s" % [SITES[_world].name,"GAIN" if bonus else "VERS","GAUCHE" if way<0 else "DROITE"]


func present(time: float) -> void:
	if time==_clock: return
	_clock = time
	var stage := phase(time)
	var signal_on := false
	for stamp in _stages:
		if time>=stamp and time<stamp+DELAY+1.15: signal_on = true
	_rig.animate(time,stage,_lift(time,stage),_edge(stage),_bonus(stage),signal_on)
