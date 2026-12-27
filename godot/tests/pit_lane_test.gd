extends SceneTree

const Pit := preload("res://scripts/race/pit_lane.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
const Routes := preload("res://scripts/data/track_variants.gd")
const STEP := RaceController.FIXED_STEP
var _fails := 0
var _replayed := false
var _routes := 0
var _services := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_fails += 1
		push_error(message)


func _run() -> void:
	var cfg := {"mode":"quick","drive_damage":true,"laps":3}
	_check(Pit.enabled(cfg) and Pit.enabled({"tape_sun":"cycle","pit_log":[]}),"Race and new tape enabled")
	for other: Dictionary in [{"laps":1},{"outing":{}},{"convoy":{}},{"k17_id":"k17"},{"mode":"time_trial"},{"drive_damage":false},{"tape_sun":"day"}]:
		_check(not Pit.enabled(cfg.merged(other,true)),"Bad mode "+str(other))
	var job := {"pilot":"player","kind":1,"duration":1.65,"at":2.0}
	_check(Pit.valid([job]),"Valid job")
	for other: Dictionary in [{"at":-0.1},{"pilot":""},{"duration":INF},{"duration":0.0},{"kind":2.5},{"kind":4},{"crew":["lenn","lenn"]},{"crew":["absent"]}]:
		_check(not Pit.valid([job.merged(other,true)]),"Malformed job "+str(other))
	_check(not Pit.valid([job,job]) and not Pit.valid(null),"Overlapping work")
	for track: Dictionary in GameDatabase.TRACKS:
		for variant in 4:
			_build(Routes.spec(track.id,variant))
	for kind in range(1,4):
		_service(kind,true)
		_service(kind,false)
	_occupied()
	await _film()
	_check(_replayed and _services==6 and _routes==32,"Complete coverage")
	print("PIT_LANE ", "PASS" if _fails==0 else "FAIL", " · ", _routes," layouts · ",_services," services")
	quit(0 if _fails==0 else 1)


func _build(spec: Dictionary) -> void:
	var track := TrackFactory.begin_track(spec)
	var pit := Pit.new()
	pit.install(track,{},{"team":{"active":["ines","orin"]}},true)
	_check(track.has_node("VoieDesStands") and pit._staff.size()==2 and pit._arms.size()==2,spec.name+" service bay")
	var pose := TrackFactory.sample_pose(track,Pit.BOX,Pit.LINE)
	_check((pit._gate.get_parent() as Node3D).transform.is_equal_approx(pose),spec.name+" lane alignment")
	_check(is_equal_approx(pit.duration(1),1.03) and is_equal_approx(pit.duration(2),2.26) and is_equal_approx(pit.duration(3),3.68),"Specialists")
	_check(is_equal_approx(pit.duration(3,false),4.85),"Neutral cost for AI")
	track.free()
	_routes += 1


func _driver(human: bool) -> RacerState:
	var unit := RacerState.new()
	unit.configure({"racer_id":"player" if human else "ai","is_player":human,"chassis_id":"biped","track_length":900,"total_laps":3,"drive_damage":true})
	unit.speed=36
	unit.distance=Pit.ENTRY+0.21
	unit.lane=-0.31
	return unit


func _service(kind: int,human: bool) -> void:
	var label: String = ("Player " if human else "AI ")+Pit.LABELS[kind]
	var pit := Pit.new()
	var unit := _driver(human)
	if human:
		for i in kind: pit.cycle(unit)
		_check(Pit.LABELS[kind] in pit.caption(unit,0),label+" request")
	_check(not pit.advance(unit,0,STEP),label+" no first lap pit")
	unit.distance += unit.track_length
	unit.heat=0.93
	unit.boost_energy=0.17
	unit.armor *= 0.32 if kind==3 else 0.92
	var armor := unit.armor
	unit.drive.strike(0.86 if human or kind>=2 else 0.08,-1.0)
	var wear := unit.drive.wear
	var last := unit.distance
	var first := -1.0
	var repaired := -1.0
	var elapsed := 0.0
	for tick in 1200:
		elapsed=tick*STEP
		if not pit.advance(unit,elapsed,STEP): break
		_check(unit.distance>=last-0.00001 and unit.speed>=-0.001,label+" monotone entry and exit")
		last=unit.distance
		if tick==0:
			_check(pit.busy(unit) and pit.active.kind==kind,label+" accepted")
			if human:
				pit.cycle(unit)
				_check(pit.requested==0,label+" locked")
		if unit.speed<0.00001 and first<0:
			first=elapsed
			_check(is_equal_approx(unit.distance,unit.track_length+Pit.BOX) and is_equal_approx(unit.lane,Pit.LINE),label+" stationary")
		if pit.active.get("fixed",false) and repaired<0: repaired=elapsed
		if not pit.busy(unit): break
	_check(absf(first-Pit.ENTRY_TIME)<=STEP+0.001,label+" arrival time")
	_check(absf(repaired-first-Pit.RATES[kind])<=2*STEP,label+" service time")
	_check(absf(elapsed-Pit.ENTRY_TIME-Pit.RATES[kind]-Pit.EXIT_TIME)<=STEP+0.001,label+" exit time")
	_check(is_equal_approx(unit.distance,unit.track_length+Pit.EXIT) and unit.speed>0,label+" back on track")
	_check(unit.drive.wear==(wear if kind==1 else Vector2.ZERO),label+" drives")
	_check(is_equal_approx(unit.armor,unit.armor_max if kind==3 else armor),label+" hull")
	_check(is_equal_approx(unit.heat,0.93 if kind==2 else 0) and is_equal_approx(unit.boost_energy,0.17 if kind==2 else 1),label+" heat and boost")
	_check(pit.history.size()==1 and pit.stops==int(human) and is_equal_approx(pit.seconds,Pit.RATES[kind] if human else 0.0),label+" result")
	unit.distance=unit.track_length+Pit.ENTRY
	_check(not pit.advance(unit,elapsed+0.1,STEP),label+" no repeat")
	_services += 1


func _occupied() -> void:
	var pit := Pit.new()
	var player := _driver(true)
	var ai := _driver(false)
	player.distance += player.track_length
	ai.distance += ai.track_length
	_check(not pit.advance(ai,0,STEP),"Healthy AI continues racing")
	ai.distance += ai.track_length
	ai.drive.strike(0.96,1.0)
	_check(pit.advance(ai,1,STEP),"AI occupies bay")
	for j in 4: pit.cycle(player)
	_check(pit.requested==0,"Cancel with fourth press")
	pit.cycle(player)
	_check(not pit.advance(player,1.1,STEP) and pit.caption(player,1.1)=="Box occupé" and pit.requested==1,"Offer next lap")
	pit.advance(ai,10.0,STEP)
	player.distance+=player.track_length
	_check(pit.advance(player,11.0,STEP) and pit.busy(player),"Player admitted next lap")
	pit.advance(player,21.0,STEP)
	_check(not pit.available(player) and Pit.valid(pit.history),"No pit after last entry")


func _film() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	save.profile["team"]={"active":["orin","lenn"],"staff":{"orin":{},"lenn":{}}}
	var race := RaceController.new()
	root.add_child(race)
	race.start({"track_id":"foundry","mode":"quick","drive_damage":true,"racer_count":2,"laps":3,"category_chassis_id":"biped"})
	race.set_process(false)
	race._running=true
	var pilot := race._player as RacerState
	var opponent := race._racers[1] as RacerState
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_P
	race._unhandled_input(key)
	race._hud.pit_requested.emit()
	race._hud.pit_requested.emit()
	_check(race._pits.requested==3,"Keyboard and cockpit request")
	pilot.drive.strike(0.8,-1)
	pilot.armor *= 0.50
	pilot.speed=39.0
	pilot.distance=race._track_length+Pit.ENTRY+0.25
	opponent.distance=90.0
	race._refresh_snapshots_from_racers()
	pilot.item="shield"
	race._mobile_item_pending=true
	race._step_simulation(STEP)
	_check(pilot.item=="shield" and not race._mobile_item_pending,"No items in the service lane")
	for i in ceili(7.5/STEP)-1: race._step_simulation(STEP)
	var pit := race._pits
	_check(pit.stops==1 and is_equal_approx(pit.seconds,3.44) and opponent.distance>160,"No global pause")
	_check(pilot.drive.wear==Vector2.ZERO and pilot.armor>pilot.armor_max*0.98,"Complete service")
	var path := "user://test_pit_lane.mor"
	var tape := race._tape
	_check((tape.config.pit_log as Array).size()==1 and Archive.write(tape,path),"Save service")
	var saved := Archive.read(path)
	_check(saved!=null,"Read service")
	tape.config.pit_log=[{"pilot":"x","at":1,"duration":0,"kind":1}]
	_check(not Archive.write(tape,path),"Reject corrupt service")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	race._audio._player.stop()
	race.queue_free()
	await process_frame
	if not saved: return
	save.profile=save._default_profile()
	var restored := RaceController.new()
	root.add_child(restored)
	restored.start(saved.config)
	restored.open_recording(saved,Callable())
	restored._seek_replay(2.4,0,0.0)
	_check(restored._pits._gate.visible and restored._pits._arms[0].visible and restored._pits._crew==["orin","lenn"],"Crew and tools restored")
	var at: Dictionary = saved.at(2.4).player
	_check(absf(at.distance-restored._track_length-Pit.BOX)<0.12 and at.speed==0,"Recorded full stop")
	restored._seek_replay(7.0,0,0.0)
	_check(not restored._pits._gate.visible,"Crew leaves")
	restored._seek_replay(2.4,0,0.0)
	_check(restored._pits._gate.visible,"Rewind service")
	restored._seek_replay(0.0,0,0.0)
	_check(not restored._pits._gate.visible,"Rewind before entry")
	restored._audio._player.stop()
	restored.queue_free()
	await process_frame
	# Discard the long load frame before waiting for the audio mixer.
	await process_frame
	await create_timer(0.25, true, false, true).timeout
	_replayed=true
