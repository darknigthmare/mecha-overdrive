extends SceneTree
## Full crossings from both ends, magnetic separation, handoff and packed rewind.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const Guide := preload("res://scripts/race/frontier_guide.gd")
const Tape := preload("res://scripts/race/finish_tape.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
const STEP := 1.0/120.0
const FILE := "user://qa_sky.mor"
var failed := 0
var routes := 0
var capture := "--capture" in OS.get_cmdline_user_args()
var stats := {}


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)


func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.27).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),0.96)==OK,"Save QA frame")


func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://test_freesky.json"
	save._temp_path = "user://test_freesky.tmp"
	save._backup_path = "user://test_freesky.bak"
	save.profile = save._default_profile()
	save.profile.settings.tv_voice = false
	stats = Dictionary(save.profile.stats).duplicate(true)
	var funds: int = save.profile.credits

	var game := MechaOverdriveApp.new()
	game._register_input_defaults()
	game.free()
	_check(not save.cross_skyway("silex",-1) and not save.cross_skyway("nacre",4),"Invalid route")
	var clean:=save._sanitize_profile({"skyways":{"vesper":[0,0,"0",3,1.2,8,2,null]}})
	_check(clean.skyways.vesper==[0,3,2],"No invalid crossing")
	var n:=0
	for zone: String in Atlas.WORLDS:
		var region:=Course.new(Atlas.routes_for(zone)[0])
		_check(region.lanes.size()==4,zone+" four passages")
		for index in region.lanes.size():
			var first:=region.lanes[index]
			var chart:=Course.new(first.route)
			var lane:=chart.lanes[index]
			_check(chart.bypass==index and first.start==lane.start and first.end==lane.end,"Permanent lane "+lane.name)
			var center:=(lane.start+lane.end)*0.5
			_check(lane.rise(0.0)==0 and lane.rise(lane.length)==0 and absf(lane.rise(lane.length*0.5)-14.0)<0.001,"Tangent exits")
			var ground:=chart.pose(center,lane.forward.angle())
			var elevated:=chart.raised(center,lane.forward.angle(),index)
			_check(elevated.origin.y-ground.origin.y>14,"Cross section")
			for craft in GameDatabase.get_all_chassis():
				for side: int in [1,-1]:
					var state:=RacerState.new().configure({"chassis_id":craft.id,"is_player":true,"frontier":chart,"roam":true})
					var drive:=state.frontier
					var heading:=lane.forward*float(side)
					drive.yaw=heading.angle()
					drive.motion=drive.yaw
					drive.p=(lane.start if side==1 else lane.end)-heading*15.0
					var height:=0.0
					var bonus:=0.0
					for i in 1680:
						state.boost_energy=0.1
						state.step(STEP,{"throttle":1.0},{"race_active":true})
						height=maxf(height,drive.clearance())
						if drive.crossings:
							bonus=state.boost_energy
							break
					var ok:=drive.crossings==1 and drive.last_deck==index and drive.deck==-1 and drive.used_lanes==(1<<index) and height>=14.0 and absf(bonus-0.48)<0.002
					_check(ok,"%s %s %d at %s h %.2f bonus %.3f" % [lane.name,craft.id,side,drive.p,height,bonus])
					if side==1 and craft.id=="biped":
						var guide:=Guide.new(chart,true,save)
						guide.select(18+index)
						var data:=state.snapshot()
						guide.update(data,3.0)
						_check(index in guide.cleared and guide.skyway==index and index in data.skyways,"Journal")
						guide.cycle()
						_check(guide.skyway==(index+1)%4,"Next lane")
					routes+=1
					drive.deck=-1
					drive.p=lane.start+lane.forward*0.1
					drive._road_level(lane.start-lane.forward, state.vehicle_width,state)
					drive.p=lane.start-lane.forward*0.1
					drive._road_level(lane.start+lane.forward, state.vehicle_width,state)
					_check(drive.crossings==1 and drive.deck==-1,"U-turn gives no extra finish")
					drive.p=lane.start+lane.forward*0.1
					drive._road_level(lane.start-lane.forward,state.vehicle_width,state)
					drive.p=lane.end+lane.forward
					state.boost_energy=0.17
					drive._road_level(lane.end-lane.forward,state.vehicle_width,state)
					_check(drive.crossings==2 and is_equal_approx(state.boost_energy,0.17),"No repeated refill")
					drive.p=center-lane.right*21.0
					drive.yaw=lane.right.angle()
					drive.motion=drive.yaw
					for j in 145:
						state.step(STEP,{"throttle":1.0},{"race_active":true})
						if drive.p.distance_to(center)>19 and lane.across(drive.p)>0: break
					_check(drive.deck==-1 and lane.across(drive.p)>0 and drive.crossings==2,"Clear underpass")
			n+=1
			var loaded:=save.load_profile()
			_check((Atlas.SKY_PAINT in loaded.unlocked_paints)==(n>=16),"Aurore persists")
			_check((Atlas.CANOPY_PAINT in loaded.unlocked_paints)==(n==24),"Canopy at 24 crossings")
		print("SKY ",zone," ",routes," completed")
	_check(stats==save.profile.stats and funds==save.profile.credits,"No change to results or credits")
	# A gate beside (rather than beyond) an unrelated bridge used to
	# make AI oscillate mid-span until the recovery timer fired.
	var vault := Course.new("si_vault")
	var rival := RacerState.new().configure({"chassis_id":"tracked","frontier":vault,"grid_index":1})
	var road := vault.lanes[0]
	rival.frontier.p=road.start-road.forward*5.0
	rival.frontier.next=4
	rival.frontier.yaw=road.forward.angle()
	rival.frontier.motion=rival.frontier.yaw
	rival.speed=46.0
	var moving := Guide.new(vault,true,save)
	moving.select(18)
	var hint := rival.snapshot()
	moving.update(hint,1.0)
	_check(moving.target==road.end,"Aim up ramp")
	hint.heading+=PI
	moving.update(hint,1.1)
	_check(moving.target==road.station(hint.xz),"Line up before latching")
	for tick in 2200:
		var input := rival.frontier.controls(rival,[])
		if tick<30:
			input.steer=0.0
		rival.step(STEP,input,{"race_active":true})
		if rival.frontier.next>4:
			break
	_check(rival.frontier.crossings==1 and rival.frontier.next==5 and rival.frontier.resets==0,"Clear crossing and return to lateral gate")
	await _world(save)
	_check(routes==480,"Both ends, ten chassis, 24 lanes")
	print("SKYWAYS ",routes," full passes, turnback, ground, archive, takeover, ",failed," failures")
	quit(1 if failed>0 else 0)


func _world(save: SaveSystemService) -> void:
	var session:=root.get_node("GameSession") as GameSessionService
	for zone: String in Atlas.WORLDS:
		if not capture and zone!="kharis":
			continue
		var id:=Atlas.routes_for(zone)[0]
		var race:=RaceController.new()
		root.add_child(race)
		var cfg:=session.configure({"mode":"quick","track_id":id,"category_chassis_id":"tracked","racer_count":2,"roam":false})
		race.start(cfg)
		race.set_process(false)
		race._countdown=0
		race._briefing_remaining=0
		race._running=true
		race._hud.hide_race_briefing()
		race._apply_player_camera_mode()
		var me:=race._player as RacerState
		var rival:=race._racers[1] as RacerState
		var chart:=race._chart
		var lane:=chart.lanes[chart.bypass]
		var drive:=me.frontier
		drive.p=lane.start-lane.forward*58.0
		drive.yaw=lane.forward.angle()
		drive.motion=drive.yaw
		drive.next=lane.leg
		me.distance=chart.prefix[drive.next-1]
		race._on_mobile_control_changed(&"race_accelerate",1)
		var peak:=0.0
		var clock:=-1.0
		var boarded:=false
		for i in 480:
			race._process(1.0/30.0)
			if i==0:
				race._update_camera(2.0)
				await _snap(zone+"-approach")
			var length:=lane.along(drive.p)
			if length>25 and not boarded:
				boarded=true
				await _snap(zone+"-climb")
			if drive.clearance()>peak:
				peak=drive.clearance()
				clock=race._elapsed
			if length>=lane.length*0.5:
				clock=race._elapsed
				break
		_check(drive.deck==chart.bypass and peak>14.0,"In game crossing "+zone)
		rival.frontier.p=drive.p
		rival.frontier.deck=-1
		race._frontier_contacts(STEP)
		_check(drive.p==rival.frontier.p,"Two levels at same XZ")
		race._update_racer_visuals(0.0)
		await _snap(zone+"-sky")
		race._set_camera_mode("fps",false)
		race._update_camera(2.0)
		race._update_feedback()
		await _snap(zone+"-sky-fps")
		race._set_camera_mode("tps",false)
		_check(Archive.write(race._tape,FILE),"Write packed height channel")
		var recovered:=Archive.read(FILE)
		_check(recovered!=null,"Read packed ribbon")
		if recovered:
			var snap: Dictionary=recovered.at(clock).player
			_check(snap.deck==chart.bypass and snap.drive_heat==Vector2.ZERO and (snap.xz as Vector2).distance_to(drive.p)<11.0,"Playback near apex")
			_check(race._pose(snap).origin.y>=chart.height(snap.xz)+13.8,"Height after rewind")
		var transfer:={}
		race.retry_requested.connect(func(request: Dictionary) -> void: transfer.merge(request))
		race._on_hud_pause(true)
		race.explore_here()
		_check(transfer.get("arrival_deck")==chart.bypass,"Keep chosen deck in transfer")
		race.queue_free()
		await process_frame
		var solo:=RaceController.new()
		root.add_child(solo)
		solo.start(transfer)
		solo.set_process(false)
		var pilot:=solo._player as RacerState
		_check(pilot.frontier.deck==chart.bypass and pilot.frontier.clearance()>=14,"Preserve deck")
		_check(pilot.reset_to_checkpoint(0.0) and pilot.frontier.deck==-1,"Clear on reset")
		var center:=(lane.start+lane.end)*0.5
		pilot.frontier.p=center-lane.right*43
		pilot.frontier.yaw=lane.right.angle()
		pilot.frontier.motion=pilot.frontier.yaw
		solo._update_racer_visuals(0)
		solo._update_camera(2.0)
		solo._update_feedback()
		await _snap(zone+"-below")
		solo._on_hud_pause(true)
		solo._hud.show_pause(true)
		solo._hud.journal_button.pressed.emit()
		var logbook:=solo._hud.journal
		for j in 3:
			logbook._next.pressed.emit()
		_check(logbook._offset==logbook.FIRST_LANE and logbook._entries[3].visible and not logbook._entries[4].visible,"Four roads in journal")
		await _snap(zone+"-lanes")
		(logbook._entries[0] as Button).pressed.emit()
		_check(solo._guide.skyway==0 and not solo._paused and not logbook.visible,"Select and return")
		_check(save.profile.stats.wins==0,"No fake win on transfer")
		solo.queue_free()
		await process_frame
	await create_timer(0.3).timeout
