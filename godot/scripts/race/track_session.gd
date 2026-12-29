extends RefCounted

## Each driver leaves the box once. Lap zero is their out-lap. Two physical
## crossings of the timing line are required to record a flying lap.
const Pit := preload("res://scripts/race/pit_lane.gd")
const GAP := 0.72
const WINDOW := 300.0
const YELLOW_TIME := 4.0
const RED_TIME := 3.0
var observing := false
var starts := {}
var splits := [{},{}]
var _split_info := ""
var _split_ref := ""
var _split_until := 0.0
var times := {}
var release := {}
var red := 0.0
var yellow_until := 0.0
var incident_at := 0.0
var _watch := 0
var _deadline := WINDOW
var _length := 0.0
var _rivals: Array[RacerState] = []
var _player: RacerState

func begin(grid: Array, spectator: bool) -> void:
	observing=spectator
	for racer: RacerState in grid:
		if racer.is_player:
			_player=racer
			_length=racer.track_length
			if observing:
				racer.mark_dnf("spectator")
				continue
		else:
			_rivals.append(racer)
		release[racer.racer_id]=release.size()*GAP
		racer.distance=Pit.BOX
		racer.lane=Pit.LINE
		racer.speed=0

func launching(id: String, now: float) -> bool:
	return now<float(release.get(id,0.0))+Pit.EXIT_TIME

func visible(id: String, now: float) -> bool:
	return release.has(id) and now>=release[id] and not times.has(id)

func depart(racer: RacerState, now: float) -> bool:
	var age:=now-float(release[racer.racer_id])
	if age>=Pit.EXIT_TIME: return false
	var u:=maxf(0,age/Pit.EXIT_TIME)
	racer.distance=lerpf(Pit.BOX,Pit.EXIT,u*u)
	racer.speed=2.0*u*(Pit.EXIT-Pit.BOX)/Pit.EXIT_TIME
	racer.lane=lerpf(Pit.LINE,0.26,smoothstep(0.35,1.0,u))
	return true

func incident(now: float, distance: float, damage: float) -> void:
	if damage<0.7 or now<yellow_until: return
	if damage>=1.95: red=RED_TIME
	yellow_until=now+YELLOW_TIME
	incident_at=fposmod(distance,_length)

func caution(now: float, distance: float) -> bool:
	if now>=yellow_until: return false
	var gap:=wrapf(incident_at-distance,-_length*0.5,_length*0.5)
	return gap>=-35 and gap<=115

func regulate(racer: RacerState, now: float, controls: Dictionary) -> void:
	if not caution(now,racer.distance): return
	controls.boost=false
	if racer.speed>30.0:
		controls.throttle=0.0
		controls.brake=maxf(0.5,controls.brake)

func paused(dt: float) -> bool:
	if red<=0: return false
	red=maxf(0,red-dt)
	return true

func _split(driver: RacerState, index: int, elapsed: float, now: float) -> void:
	var sector: Dictionary=splits[index]
	if sector.has(driver.racer_id): return
	var reference: RacerState
	if driver.is_player:
		for rival: RacerState in _rivals:
			if sector.has(rival.racer_id) and (not reference or sector[rival.racer_id]<sector[reference.racer_id]):
				reference=rival
		_split_until=now+2.25
		if reference:
			_split_info="S%d   %+.3f s"%[index+1,elapsed-float(sector[reference.racer_id])]
			_split_ref="VERT   /   ÉCART "+reference.racer_id.to_upper()
		else:
			_split_info="S%d   %.3f s"%[index+1,elapsed]
			_split_ref="VERT   /   INTERMÉDIAIRE"
	sector[driver.racer_id]=elapsed

func sample(racer: RacerState, before: float, now: float, dt: float, multiplier:=1.0) -> void:
	var id:=racer.racer_id
	if racer.dnf:
		if racer.reason=="destroyed":
			red=RED_TIME
			yellow_until=0.0
		times[id]=0
		return
	if before<_length and racer.distance>=_length and not starts.has(id):
		starts[id]=now-dt*(racer.distance-_length)/(racer.distance-before)
	if starts.has(id):
		for index in 2:
			var gate:=_length*(1.0+float(index+1)/3.0)
			if before<gate and racer.distance>=gate:
				var crossing:=now-dt*(racer.distance-gate)/(racer.distance-before)
				_split(racer,index,crossing-float(starts[id]),now)
	if racer.finished:
		# RacerState clamps distance to the line on the final tick.
		var speed:=maxf(0.001,racer.speed*multiplier)
		var finish:=now-dt+clampf((2.0*_length-before)/speed,0.0,dt)
		times[id]=maxi(1,roundi((finish-float(starts[id]))*1000.0)) if starts.has(id) else 0
		if racer.is_player:
			_deadline=minf(WINDOW,now+45.0)

func done(now: float) -> bool:
	if red>0: return false
	if _player.dnf and not observing: return true
	if now>=_deadline:
		for racer: RacerState in _rivals:
			if not racer.finished and not racer.dnf:
				racer.mark_dnf("timeout")
				times[racer.racer_id]=0
		if not _player.finished and not observing: _player.mark_dnf("timeout")
		return true
	return times.size()==release.size()

func watching() -> bool:
	return observing or _player.finished

func target(now: float, cycle:=false) -> RacerState:
	if not watching() or _rivals.is_empty(): return _player
	if cycle: _watch=(_watch+1)%_rivals.size()
	for i in _rivals.size():
		var guest:=_rivals[_watch]
		if visible(guest.racer_id,now): return guest
		_watch=(_watch+1)%_rivals.size()
	return _player

func stand_camera(camera: Camera3D, track: Node3D, now: float, quiet: bool) -> void:
	var driver:=target(now)
	var d:=driver.distance
	var section:=floori(d/56.0)
	var pos:=TrackFactory.sample_pose(track, d-16.0 if quiet else section*56.0+28.0, -0.84 if quiet or section%2==0 else 0.84)
	var focus:=TrackFactory.sample_pose(track,d,driver.lane)
	camera.position=pos.origin+Vector3.UP*9.5
	camera.look_at(focus.origin+Vector3.UP*1.65)
	camera.fov=65.0

func instruments(now: float, data: Dictionary) -> void:
	var driver:=target(now)
	var id:=driver.racer_id
	var launched:=starts.has(id)
	data.elapsed=now-float(starts.get(id,now))
	data.run_status="Tour lancé" if launched else ("Sortie des stands" if launching(id,now) else "Tour de chauffe")
	data.session_flag="VERT    /    CHRONO" if launched else "VERT    /    PISTE LIBRE"
	if now<_split_until:
		data.session_flag=_split_ref
		data.run_status=_split_info
	if watching():
		data.camera_view="tps"
		data.run_status=driver.display_name
		data.session_flag="TRIBUNE   /   VUE › PILOTE"
	if red>0:
		data.session_flag="ROUGE    /    ARRÊT"
		data.run_status="Rouge   •   %d s"%ceili(red)
		data.warning="DRAPEAU ROUGE   /   DÉGAGEMENT DE LA PISTE"
	elif now<yellow_until:
		data.session_flag="JAUNE    /    SECTEUR %d"%(1+floori(3*incident_at/_length))
		if caution(now,driver.distance):
			data.run_status="Jaune   •   Freine"
			data.warning="DRAPEAU JAUNE   /   BOOST COUPÉ"
	elif times.size()>0 and watching() and not observing:
		data.session_flag="TRIBUNE   /   %d SUR 8"%times.size()

func report(card: Dictionary) -> void:
	var rivals: Dictionary=times.duplicate()
	rivals.erase("player")
	card.rivals=rivals
	card.elapsed=float(times.get("player",0))*0.001
	card.done=rivals.size()==_rivals.size() and (observing or card.elapsed>0)
	card.success=card.done
	if observing: card.notice="Séance observée. Retrouve les chronos des sept concurrents dans le classement."
