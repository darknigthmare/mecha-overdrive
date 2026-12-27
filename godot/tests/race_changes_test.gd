extends SceneTree

const Changes := preload("res://scripts/world/race_changes.gd")
const Variants := preload("res://scripts/data/track_variants.gd")
const Chart := preload("res://scripts/ui/dock_recon.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
var failures := 0
var count := 0
var _reviewed := false


func _initialize() -> void:
	_exercise.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _exercise() -> void:
	_check(Changes.enabled({"track_id":"foundry","mode":"quick","drive_damage":true}),"Quick race")
	_check(Changes.enabled({"track_id":"glacier","weekend":{}}),"Weekend race")
	_check(Changes.enabled({"track_id":"abyss","tape_sun":"cycle","track_changes":[]}),"New tape")
	for reject: Dictionary in [{"outing":{}},{"convoy":{}},{"k17_id":"k17"},{"mode":"time_trial"},{"drive_damage":false},{"tape_sun":"day"},{"racer_count":1}]:
		_check(not Changes.enabled({"track_id":"dunes","mode":"quick","drive_damage":true}.merged(reject,true)),"Old tape / private / exhibition "+str(reject))
	for bad: Variant in [null,[null],{},[[1,INF]],[[NAN,1]],[[2,1],[1,2]],[[0,2]],[[0,1.5]],[[0,0,81.0,1.0]],[[1,0,42.0,0]],[[1,1],[3,2],[4,3]]]:
		_check(not Changes.valid(bad),"Invalid tape "+str(bad))
	var chart := Chart.new()
	for base: Dictionary in GameDatabase.TRACKS:
		for variant in 4:
			var spec := Variants.spec(base.id,variant)
			chart.survey(spec,false)
			_world(spec,chart)
	chart.free()
	_check(count==32,"32 sectors exercised")
	await _film()
	_check(_reviewed,"Replay complete")
	print("RACE_CHANGES ", "PASS" if failures==0 else "FAIL", " · ",count," routes")
	quit(0 if failures==0 else 1)


func _world(spec: Dictionary, chart: Chart) -> void:
	var label := String(spec.name)
	var track := TrackFactory.begin_track(spec)
	var changes := Changes.new()
	changes.install(track,{},spec.variant==3)
	var before := changes.start
	var after := changes.finish
	var center := (before+after)*0.5
	_check(before>80 and after<chart.length-36,label+" pit clearance")
	for sector in chart.sectors:
		_check(before>sector.end or after<sector.start,label+" clearance "+sector.kind)
	for zone in chart._hazards:
		_check(before>zone.end_distance or after<zone.start_distance,label+" hazard")
	var unit := RacerState.new()
	unit.configure({"racer_id":"pilot","chassis_id":"biped","track_length":chart.length,"drive_damage":true})
	unit.speed = 43
	unit.lane = changes.side*0.52
	unit.distance = before-25
	var approach := {}
	changes.prepare(approach,unit.snapshot(),1)
	_check(approach.has("junction_target") and changes.notice(unit.snapshot(),1)!="",label+" warning and AI")
	var plane := TrackFactory.sample_pose(track,center,-unit.lane)
	var initial := TrackFactory.sample_pose(track,center,unit.lane)
	unit.distance = center
	var first := {}
	changes.prepare(first,unit.snapshot(),1.5)
	unit.distance = after+5
	changes.prepare({},unit.snapshot(),2)
	changes.prepare({},unit.snapshot(),3)
	_check(changes.history.size()==1 and changes.phase(3)==0 and changes.phase(5)==1,label+" leader / grace period")
	unit.distance += chart.length
	changes.prepare({},unit.snapshot(),15)
	_check(changes.history.size()==2 and changes.phase(18)==2,label+" stage 2")
	changes.present(18)
	var late := TrackFactory.sample_pose(track,center,unit.lane)
	var vehicle := TrackFactory.sample_pose(track,center,-unit.lane)
	_check(vehicle.is_equal_approx(plane),label+" level alternative")
	if spec.id in ["foundry","orbital"]:
		_check(absf(initial.origin.y-late.origin.y)>0.2,label+" elevation")
	if spec.id in ["glacier","canopy"]:
		_check(initial.origin.y>late.origin.y+2.35,label+" bridge collapse")
	var late_approach := {}
	unit.distance = chart.length+before-25
	changes.prepare(late_approach,unit.snapshot(),18)
	unit.lane=0
	var advice := unit.ai_controls(late_approach)
	_check(float(advice.steer)*float(late_approach.junction_target)>0,label+" AI steering")
	unit.lane=changes.side*0.52
	if spec.id in ["dunes","canopy","glacier"]:
		_check(signf(approach.junction_target)!=signf(late_approach.junction_target),label+" AI reroute")
	unit.distance = chart.length+center
	var final := {}
	changes.prepare(final,unit.snapshot(),18)
	if spec.id=="dunes":
		_check(first.hazard=="sand" and final.speed_multiplier>1.0 and final.induction>0,label+" sand opens")
	elif spec.id=="caldera":
		_check(not first.has("hazard") and final.hazard=="lava",label+" inward flow")
	else:
		_check(first!=final,label+" changed rules")
	var health := unit.armor
	unit.step(0.01,{"throttle":1.0},final)
	if spec.id in ["caldera","canopy","glacier"]:
		_check(unit.armor<health,label+" damage")
	if spec.id in ["tempest","abyss"]:
		_check(unit.lane_velocity*changes.side<0,label+" force towards center")
	unit.lane *= -1
	var safe := {}
	changes.prepare(safe,unit.snapshot(),18)
	_check(not safe.has("hazard") and not safe.has("road_hit") and not safe.has("induction"),label+" safe lane")
	var rival := RacerState.new()
	rival.distance = unit.distance
	changes.contact(unit,rival,19.0,1.1)
	_check(changes.history.size()==2,label+" no debris near active site")
	var debris_at := 100.0
	while debris_at<chart.length and not changes._clear(debris_at): debris_at+=1
	_check(debris_at<chart.length,label+" space for debris")
	unit.distance = debris_at
	rival.distance = debris_at+chart.length
	unit.lane = 0.1
	rival.lane = -0.1
	changes.contact(unit,rival,19.2,0.2)
	changes.contact(unit,rival,19.3,1.0)
	changes.contact(unit,rival,19.4,1.0)
	_check(changes.history.size()==3 and absf(changes.history[2][2]-debris_at)<0.01 and Changes.valid(changes.history),label+" one heavy contact")
	var settling := {}
	changes.prepare(settling,unit.snapshot(),19.8)
	_check(not settling.has("road_hit"),label+" debris settling")
	unit.distance=debris_at-18.0
	var detour := {}
	changes.prepare(detour,unit.snapshot(),20.3)
	_check("DÉBRIS" in changes.notice(unit.snapshot(),20.3),label+" debris warning")
	if not (unit.distance>=changes._pass.x and unit.distance<=changes._pass.y):
		_check(absf(detour.junction_target)>0.4,label+" avoid debris")
	unit.distance=debris_at
	var impact := {}
	changes.prepare(impact,unit.snapshot(),21.0)
	_check(impact.has("road_hit") and impact.hazard=="debris",label+" debris mechanics")
	var cooldown := {}
	changes.prepare(cooldown,unit.snapshot(),21.01)
	_check(not cooldown.has("road_hit"),label+" one strike per lap")
	unit.distance += chart.length
	var again := {}
	changes.prepare(again,unit.snapshot(),31.0)
	_check(again.has("road_hit"),label+" persistent wreck")
	changes.present(32.0)
	var mesh := changes._debris[0].mesh as MeshInstance3D
	_check(mesh.visible,label+" visible wreck")
	changes.present(0.0)
	_check(not mesh.visible and TrackFactory.sample_pose(track,center,changes.side*0.52).is_equal_approx(initial),label+" rewind")
	_check(changes._rig.get_child_count()<20,label+" draw budget")
	track.free()
	count += 1


func _film() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	var race := RaceController.new()
	root.add_child(race)
	race.start({"track_id":"glacier","mode":"quick","variant":1,"drive_damage":true,"racer_count":2,"laps":3,"category_chassis_id":"biped"})
	race.set_process(false)
	race._running = true
	var player := race._player as RacerState
	var opponent := race._racers[1] as RacerState
	var change := race._changes
	player.distance = 100
	opponent.distance = 100
	race._changes.contact(player,opponent,0.0,1)
	player.distance = change.finish+6
	race._refresh_snapshots_from_racers()
	for i in 375: race._step_simulation(RaceController.FIXED_STEP)
	var tape := race._tape
	var path := "user://test_race_changes.mor"
	_check((tape.config.track_changes as Array).size()>=2 and Archive.write(tape,path),"Film serialized")
	var saved := Archive.read(path)
	_check(saved!=null and (saved.config.track_changes as Array).size()>=2,"Film read")
	tape.config.track_changes = [[5,0,42,0]]
	_check(not Archive.write(tape,path),"Invalid film rejected")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	race._audio._player.stop()
	race.queue_free()
	await process_frame
	if not saved: return
	var restored := RaceController.new()
	root.add_child(restored)
	restored.start(saved.config)
	restored.open_recording(saved,Callable())
	restored._seek_replay(3.0,0,0.0)
	_check(restored._changes._rig.lift<0.05,"Film collapsed")
	restored._seek_replay(0.0,0,0.0)
	_check(restored._changes._rig.lift>2.0,"Film initial")
	restored._audio._player.stop()
	restored.queue_free()
	await process_frame
	# Discard the long load frame before waiting for the audio mixer.
	await process_frame
	await create_timer(0.25, true, false, true).timeout
	_reviewed = true
