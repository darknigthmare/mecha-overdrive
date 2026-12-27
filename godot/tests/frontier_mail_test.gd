extends SceneTree
const Mail := preload("res://scripts/race/frontier_mail.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const Menu := preload("res://scenes/main_menu.tscn")
var menu: MainMenuScreen
var launched: Dictionary
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
var failed := 0
var capture := "--capture" in OS.get_cmdline_user_args()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)


func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://territory218_mail.json"
	save._temp_path = "user://territory218_mail.tmp"
	save._backup_path = "user://territory218_mail.bak"
	save.profile = save._default_profile()

	var game := MechaOverdriveApp.new()
	game._register_input_defaults()
	game.free()
	var session := root.get_node("GameSession") as GameSessionService
	session.championship = {}
	save.profile.settings.large_text = true
	save.profile.settings.reduced_motion = true
	save.profile.settings.tv_voice = false

	_check(not session.configure({"mode":"quick","track_id":"kh_solar","mail":"oxygen","roam":true}).has("mail"),"Wrong planet")
	_check(not session.configure({"mode":"quick","track_id":"kh_solar","mail":"dawn"}).has("mail"),"Not in a race")
	_check(not session.configure({"mode":"quick","track_id":"kh_solar","mail":{},"roam":true}).has("mail"),"Not an ID")
	var clean:=save._sanitize_profile({"mail":{"dawn":"1","oxygen":true,"choir":-1,"lull":1.5,"names":2.0,"egg":2,"cable":3}})
	_check(clean.mail=={"names":2},"Only authored jobs and integral marks")
	var base:int=save.profile.credits
	_check(save.deliver_mail("vesper","dawn",true)<0 and base==save.profile.credits,"Ignore wrong zone")
	menu = Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
	await process_frame
	_press("Frontier")
	_press("Zone_kharis")
	await _snap("mail-route")
	_press("Mail")
	await _snap("mail")
	_press("Job_dawn")
	_check(not _button("Open") and menu._page=="categories","Solo only")
	menu._back()
	_check(menu._page=="mail" and root.gui_get_focus_owner()==_button("Job_dawn"),"Resume contract focus")
	_press("Job_dawn")
	_press("Craft_tracked")
	await _snap("mail-card")
	_press("Start")
	_check(launched.get("mail","")=="dawn" and launched.roam and launched.racer_count==1 and not launched.has("visit"),"Brief")
	menu.queue_free()
	await process_frame
	var race:=RaceController.new()
	root.add_child(race)
	race.start(launched)
	race.set_process(false)
	var job:=race._guide.mail
	var me:=race._player as RacerState
	_check(job.active() and job.leg==0 and race._tape==null,"Select a dispatch")
	await _snap("mail-pick")
	me.frontier.p=job.way[2]
	race._process(0.03)
	_check(job.leg==0 and job.elapsed==0.0,"No skipping, no cutoff before pickup")
	me.frontier.p=job.way[0]
	race._process(0.03)
	_check(job.loaded and job.leg==1 and job.elapsed>0,"Pickup")
	race._update_camera(2)
	race._update_feedback()
	_check(race._territory._cargo.visible,"Drone carrying cargo")
	await _snap("mail-live")
	race._hud.force_mobile_controls(true)
	race._update_feedback()
	await _snap("mail-touch")
	var anchor:=job.elapsed
	race._on_mobile_action_triggered(&"race_item")
	_check(race._paused and race._hud.journal.visible and race._hud.journal._offset==Mail.FIRST,"Mobile flight plan")
	await _snap("mail-plan")
	race._process(0.5)
	_check(job.elapsed==anchor,"Pause freezes delivery")
	race._hud.journal._cancel.pressed.emit()
	_check(not race._paused and not job.active() and save.profile.credits==base,"Return without reward")
	race._on_mobile_action_triggered(&"race_pause")
	race._hud.journal_button.pressed.emit()
	race._hud.journal._orders.pressed.emit()
	await _snap("mail-available")
	race._hud.journal._set_target(0)
	race._process(0.03)
	_check(job.loaded and not race._paused,"On-site contract")
	_check(race._try_reset_player(),"Reset")
	race._process(0.03)
	_check(job.leg==0 and not job.loaded and job.active(),"Reset never shortcuts a dispatch")
	race._hud.force_mobile_controls(false)
	for i in 3:
		me.frontier.p=job.way[i]
		if i==1:
			job.elapsed=job.job.seconds+0.01
		race._process(0.03)
	_check(not job.active() and not job.sealed and save.profile.credits==base+400 and save.profile.mail.dawn==1,"Missed bonus keeps base")
	_check(save.deliver_mail("kharis","dawn",false)==0,"No double base")
	_check(save.deliver_mail("kharis","dawn",true)==350,"Make up only the missing seal")
	_check(save.deliver_mail("kharis","dawn",true)==0,"No double bonus")
	for i: int in [1,2]:
		race._select_waypoint(Mail.FIRST+i)
		me.frontier.p=job.way[0]
		job.advance(me,0.01)
		me.frontier.hit=0.4 if i==1 else 0
		me.boosting=i==2
		job.advance(me,0.01)
		_check(not job.sealed,"Lost condition %d"%i)
		race._select_waypoint(Mail.CANCEL)
		me.boosting=false
		me.frontier.hit=0
	race._select_waypoint(Mail.FIRST+1)
	var before:=int(save.profile.credits)
	for i in 3:
		me.frontier.p=job.way[i]
		if i==2:
			save._temp_path="user://missing-dir-frontier/mail.tmp"
		race._process(0.02)
	_check(job.active() and job._pending and save.profile.credits==before,"Failed write holds unclaimed cargo")
	save._temp_path="user://territory218_mail.tmp"
	for i in 100:
		race._process(0.033)
	_check(not job.active() and save.profile.credits==before+750,"Retry once")
	await _snap("mail-success")
	race._navigate()
	_check(race._paused and race._hud.journal._receipt.text==job.job.end,"Read the correct hand-off")
	await _snap("mail-read")
	race.queue_free()
	await process_frame
	var complete:=0
	var jobs:={}
	var playtest:="--full" in OS.get_cmdline_user_args()
	var passes:=0
	for zone: String in Atlas.MAIL:
		var course:=Course.new(Atlas.routes_for(zone)[0])
		for index in 3:
			var order: Dictionary=Atlas.MAIL[zone][index]
			_check(not jobs.has(order.id) and Atlas.mail_distance(zone,order)>1100,"Distinct route "+order.id)
			jobs[order.id]=true
			for c in (GameDatabase.get_all_chassis() if playtest else [GameDatabase.get_chassis("biped")]):
				var delivered:=_drive(save,course,index,c.id)
				passes+=int(delivered)
			complete+=1
			var data:=save.load_profile()
			_check((Atlas.MAIL_PAINT in data.unlocked_paints)==(complete>=12),"All delivered")
			_check((Atlas.SEAL_PAINT in data.unlocked_paints)==(complete>=12),"All stamps")
			_check((Atlas.NECTAR_PAINT in data.unlocked_paints)==(complete==18),"Nectar")
			_check((Atlas.COBALT_PAINT in data.unlocked_paints)==(complete==18),"Cobalt")
		await process_frame
	_check(save.profile.credits==base+18*750 and save.profile.stats.wins==0,"One reward, no race victory")
	_check(Mail.total(save.profile.mail)==Vector2i(18,18) and passes==(180 if playtest else 18),"All complete")
	menu=Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	await process_frame
	_press("Frontier")
	_press("Zone_silex")
	_press("Mail")
	_button("Job_oxygen").grab_focus()
	await _snap("mail-sealed")
	menu.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	print("COURRIER | ",passes," deliveries including bonus, no race stats, one payment, recovery | ",failed," failures")
	quit(1 if failed>0 else 0)


# Digital control pulses at 7.5 Hz. Use only throttle, brake, steering and
# the visible target position plus local obstacle clearance.
func _drive(save: SaveSystemService, course: Course, index: int, craft: String) -> bool:
	var state:=RacerState.new().configure({"chassis_id":craft,"frontier":course,"is_player":true,"roam":true})
	var f:=state.frontier
	var context:={"elapsed":0.0,"grip":0.88,"race_active":true}
	var order:=Mail.new(course.zone,save)
	order.accept(index,0)
	var held:={"throttle":1,"steer":0,"brake":0}
	var start:=f.p
	var errors:=0
	const DT:=1.0/30
	for tick in 7800:
		context.elapsed+=DT
		if tick%4==0:
			var goal:=order.way[order.leg]
			var dir:=goal-f.p
			if f.deck>=0:
				dir=course.lanes[f.deck].forward*f.from_end
			var yaw:=angle_difference(f.yaw,dir.angle())
			if f.deck<0:
				yaw+=f._clear_angle(dir,state.vehicle_width+2.0,state.speed,start)
			var turn:=wrapf(yaw-f.turn*0.15,-PI,PI)
			held.steer=int(signf(turn)) if absf(turn)>0.105 else 0
			# Leave room for a tight change of direction at a hand-off.
			var easing := absf(turn)>0.54 or dir.length()<48+state.speed*1.2
			var limit := 22.0 if easing else 44.0 if order.job.seconds==0 else INF
			held.brake=int(state.speed>limit)
			held.throttle=int(held.brake==0 and absf(turn)<1.35)
		state.step(DT,held,context)
		order.advance(state,DT)
		if order.event=="pickup" or order.event=="signal":
			start=f.p
		errors+=int(f.hit>0)
		if not order.active():
			break
	var good:=not order.active() and order.sealed and f.resets==0
	print("MAIL,%s,%s,%s,%d,%.3f,%.2f,%d,%d"%[order.job.id,craft,order.sealed,errors,order.elapsed,f.travelled,f.crossings,order.leg])
	_check(good,"%s %s [%d] at %s in %.1f"%[order.job.id,craft,order.leg,f.p,order.elapsed])
	return good


func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button


func _press(id: String) -> void:
	var item := _button(id)
	_check(item != null and not item.disabled,"Available button "+id)
	if item:
		item.pressed.emit()
