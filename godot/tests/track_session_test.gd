extends SceneTree
## The actual race controller drives every entrant from the box through both
## crossings. Only the player's throttle and the two flag events are injected.
const W := preload("res://scripts/data/race_weekend.gd")
const Run := preload("res://scripts/race/paddock_run.gd")
const Clock := preload("res://scripts/race/track_session.gd")
const Pit := preload("res://scripts/race/pit_lane.gd")
var failures := 0
var report := {}

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		push_error(message)

func _test() -> void:
	preload("res://scripts/input/pilot_bindings.gd").install({})
	var save:=root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	var p:=save.profile
	for action: String in ["arrive","camp"]:
		_check(W.transact(p,action),"Preparation "+action)
	var observe:={"kind":"practice","observe":true,"track":"foundry","variant":0}
	var race:=RaceController.new()
	root.add_child(race)
	race.start(Run.configure(p,observe))
	race.set_process(false)
	race._running=true
	var clock:=race._session_clock
	_check(clock.observing and clock.release.size()==7 and not clock.visible("player",0),"Grandstand seats no eighth competitor")
	var lens:=clock.target(0).racer_id
	for i in 200: race._step_simulation(1.0/60)
	race.switch_camera_view()
	_check(clock.target(race._elapsed).racer_id!=lens,"Choose another driver")
	race._update_camera(0.1)
	race._update_feedback()
	_check(race._camera.position.is_finite(),"Grandstand view")
	_check(clock.done(301),"Timeout closes an incomplete session")
	var observed:={}
	clock.report(observed)
	_check(W.timed(p,observe,observed) and p.weekend.laps==0 and p.weekend.best==0,"No practice time for observer")
	race.close_feedback()
	race.queue_free()
	await process_frame
	for action: String in ["inspect","pass"]:
		_check(W.transact(p,action),"Check "+action)
	var stage:={"kind":"qualify","track":"foundry","variant":0}
	_check(not W.timed(p,stage,{"done":true,"elapsed":1.0}),"A player time alone cannot seed a grid")
	var cfg:=Run.configure(p,stage)
	_check(Array(cfg.roster).size()==8 and cfg.laps==2 and not cfg.items_enabled,"Seven active opponents")
	race=RaceController.new()
	root.add_child(race)
	race.race_finished.connect(func(r: Dictionary)->void: report=r.report)
	race.start(cfg)
	race.set_process(false)
	race._running=true
	race._briefing_remaining=0
	race._countdown=0
	race._mobile_control_strengths[&"race_accelerate"]=1.0
	clock=race._session_clock
	var pilot:=race._player as RacerState
	_check(is_equal_approx(pilot.distance,Pit.BOX) and clock.release.size()==8,"Staggered starts at the pit")
	_check(race._track.get_node_or_null("VoieDesStands")!=null,"Box installed")
	var red_time:=0.0
	var no_warmup_time:=false
	for tick in 7500:
		if tick==20:
			_check(pilot.distance>Pit.BOX and pilot.distance<Pit.EXIT and (race._racers[1] as RacerState).distance==Pit.BOX,"Staggered release")
		if tick==80:
			clock.incident(race._elapsed,pilot.distance,1.1)
			var input:={"boost":true,"brake":0.0,"throttle":1.0}
			clock.regulate(pilot,race._elapsed,input)
			_check(not input.boost and not clock.caution(race._elapsed,pilot.distance+200),"Local yellow flags")
			var hazard:=RacerState.new().configure({"racer_id":"marshal"})
			hazard.mark_dnf("destroyed")
			clock.sample(hazard,0,race._elapsed,0.02)
			clock.times.erase("marshal")
			red_time=race._elapsed
		if tick==135: _check(race._elapsed==red_time,"Red flag freezes every clock")
		race._step_simulation(1.0/30)
		if tick%24==0:
			race._update_racer_visuals(0.03)
			race._update_camera(0.03)
			race._update_feedback()
		if pilot.laps_completed==1 and not no_warmup_time:
			_check(clock.starts.has("player") and not clock.times.has("player"),"Warm-up excluded from flying lap")
			no_warmup_time=true
		if race._finished: break
	_check(no_warmup_time and race._finished and report.get("done")==true,"Two physical line crossings")
	if not report.is_empty():
		for sector: Dictionary in clock.splits:
			_check(sector.size()==8 and sector.player<report.elapsed,"Two timed sector splits for every pilot")
		print("Flying laps at ",race._elapsed," s • ",clock.times)
		_check(report.elapsed>0 and report.elapsed<race._elapsed and clock.starts.size()==8,"Start times recorded for all")
		for id: String in W.FIELD: _check(Dictionary(report.rivals).get(id,0)>0,"Measured lap "+id)
		_check(W.timed(p,stage,report),"Accept the complete classification")
		var w:=W.read(JSON.parse_string(JSON.stringify(p.weekend)))
		_check(w.qual_times==report.rivals and w.qual==clock.times.player and w.stage=="parade","Persistent times")
		var order:=W.table(w)
		var grid: Array=cfg.roster
		W.assign(w,grid)
		for r: Dictionary in grid: _check(order[r.grid_slot].id==r.racer_id,"Starting slot from observed time")
		var archived:=w.duplicate(true)
		archived.erase("qual_times")
		archived.erase("legacy")
		archived.qual=90000
		var migrated:=W.read(archived)
		_check(W.rank(migrated)==8 and migrated==W.read(migrated) and migrated.stage=="parade","Legacy grid retained")
		var old:=p.duplicate(true)
		old.weekend=migrated
		_check(W.transact(old,"retry_qual") and W.transact(old,"keep_qual") and W.rank(old.weekend)==8,"Keep the legacy grid after cancelling a retry")
		_check(W.transact(old,"retry_qual") and W.timed(old,stage,report) and Array(old.weekend.legacy).is_empty(),"Replace a legacy grid only after a new lap")
		_check(W.transact(p,"retry_qual"),"Another chance on the sealed setup")
		var bad:=report.duplicate(true)
		bad.rivals.rook=NAN
		_check(not W.timed(p,stage,bad),"Reject incomplete time sheet")
		var slow:=report.duplicate(true)
		slow.elapsed=report.elapsed+1.0
		slow.rivals.rook=0
		_check(W.timed(p,stage,slow) and p.weekend.qual==clock.times.player and p.weekend.qual_times.rook==clock.times.rook,"Best laps survive a slower attempt and retirement")
	race.close_feedback()
	race.queue_free()
	await process_frame
	await create_timer(0.40).timeout
	print("TRACK SESSION • ",failures," failures")
	quit(1 if failures else 0)
