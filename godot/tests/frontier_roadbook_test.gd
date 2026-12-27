extends SceneTree
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Book := preload("res://scripts/world/frontier_roadbook.gd")
const Echo := preload("res://scripts/race/frontier_echo.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
const FILE := "user://autotest224_card.mor"
var race: RaceController
var me: RacerState
var result: Dictionary
var session: GameSessionService
const Course := preload("res://scripts/world/frontier_course.gd")
const CRAFT := ["biped","tripod","quadruped","hexapod","octopod","hover","tracked","monowheel","orb","centurion"]
const Menu := preload("res://scenes/main_menu.tscn")
var menu: MainMenuScreen
var launched: Dictionary
var capture := "--capture" in OS.get_cmdline_user_args()
var failed:=0
var save: SaveSystemService
func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.24).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed+=1
		push_error(message)


func _input_tick() -> void:
	var axes := me.frontier.controls(me,race._snapshots)
	race._on_mobile_control_changed(&"race_accelerate",axes.throttle)
	race._on_mobile_control_changed(&"race_brake",axes.brake)
	race._on_mobile_control_changed(&"race_right",maxf(0,axes.steer))
	race._on_mobile_control_changed(&"race_left",maxf(0,-axes.steer))
	race._on_mobile_control_changed(&"race_drift",float(axes.drift))
	race._on_mobile_control_changed(&"race_boost",float(axes.boost))


func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button


func _press(id: String) -> void:
	var item := _button(id)
	_check(item != null and not item.disabled,"Available button "+id)
	if item:
		item.pressed.emit()


func _finger(letter: String, action: String, finger: int=2) -> void:
	var pin:=_button("Pin_"+letter)
	var pos:=pin.get_global_transform_with_canvas()*(pin.size*0.5)
	if action=="move":
		var drag:=InputEventScreenDrag.new()
		drag.index=finger
		drag.position=pos
		root.push_input(drag,true)
	else:
		var tap:=InputEventScreenTouch.new()
		tap.index=finger
		tap.pressed=action=="start"
		tap.canceled=action=="cancel"
		tap.position=pos
		root.push_input(tap,true)


func _stroke() -> void:
	_finger("I","start")
	_finger("Y","move")
	_finger("M","move")
	_finger("Q","move",7)
	_check(menu._draft()=="IM","Drag skips locked pin and ignores second finger")
	_finger("M","cancel")
	_check(menu._draft()=="","Cancelled drag restores route")
	_finger("I","start")
	for letter:String in ["M","Q","W","V","U"]:
		_finger(letter,"move")
	_finger("U","end")
	_check(menu._draft()=="IMQWVU","Six gates in one touch")
	_finger("Q","start")
	_finger("W","move")
	_finger("W","end")
	_check(menu._draft()=="IMQW","Branch from existing pin")
	_finger("W","start")
	_finger("W","end")
	_check(menu._draft()=="IMQ","Tap to remove last point")
	_finger("Q","start")
	_finger("W","move")
	menu._map_editor.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(menu._draft()=="IMQ","Loss of focus reverts draft")
	_press("Clear")
	for k in 6:
		var pin:=_button("Pin_"+"IMQWVU"[k])
		var pos:=pin.get_global_transform_with_canvas()*(pin.size*0.5)
		if not k:
			_mouse(pos,true)
		var slide:=InputEventMouseMotion.new()
		slide.position=pos
		slide.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(slide,true)
		if k==5:
			_mouse(pos,false)
	_check(menu._draft()=="IMQWVU","Mouse trace mirrors touch")
	_press("Clear")


func _mouse(pos:Vector2,pressed:bool) -> void:
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=pos
	click.pressed=pressed
	root.push_input(click,true)


func _run() -> void:
	save=root.get_node("SaveSystem") as SaveSystemService
	save._save_path="user://autotest224_card.json"
	save._temp_path="user://autotest224_card.tmp"
	save._backup_path="user://autotest224_card.bak"
	save.profile=save._default_profile()
	var app:=MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	session=root.get_node("GameSession") as GameSessionService
	session.championship={}
	save.profile.settings.large_text=true
	save.profile.settings.dynamic_shadows=true
	save.profile.settings.tv_voice=false
	var total:=0
	for zone: String in Book.DEFAULTS:
		var count:=0
		for links: PackedInt32Array in Book.graph(zone):
			count+=links.size()
		total+=roundi(count*0.5)
		for path: String in Book.DEFAULTS[zone]:
			_check(Book.approved(zone,path) and Book.approved(zone,path.reverse()),zone+path+" and reverse")
			_check(Book.parse(zone,Book.code(zone,path).to_lower())==path,"Share code "+path)
			var cfg:=session.configure({"track_id":Book.base(zone),"special":path,"mode":"time_trial"})
			_check(cfg.get("racer_count")==1 and cfg.laps==1 and not cfg.items_enabled and not cfg.has("trial_target"),"Solo card "+path)
			var mixed:=session.configure({"track_id":Book.base(zone),"special":path,"grid_policy":"mixed"})
			_check(mixed.get("racer_count")==8 and mixed.laps==1 and not mixed.items_enabled and mixed.record_key!=cfg.record_key,"Open "+path)
			var course:=Book.layout(zone,path)
			_check(course.route.size()==path.length() and absf(course.length-Book.metres(zone,path))<0.05 and course.pads.size()==path.length() and course.prefix.size()==path.length(),"Length, gates and pads")
	_check(total>380,"Connected territories")
	print("ROADBOOK ",total," links")
	var path: String=Book.DEFAULTS.oree[0]
	var request:={"track_id":Book.base("oree"),"special":path,"mode":"time_trial"}
	for bad: Variant in ["","IMQ","QMQM","ABXY","X2345","XXXX","Q","!MUT","IMQWVUZ","OI-IMQWVU",null,327,{},["Y"],"ABCDEFGHIJKLMNOPQRS"]:
		_check(not Book.approved("oree",bad) and session.configure(request.merged({"special":bad},true)).is_empty(),"Reject bad code")
	for bad: Dictionary in [{"track_id":"foundry"},{"track_id":"or_rush"},{"mode":"grand_prix"},{"mode":"elimination"},{"mode":"quick","roam":true},{"visit":1},{"chapter":"oree"},{"crossing":{"from":"nacre"}},{"variant":3},{"k17_id":"x"},{"grid_policy":"mixed"},{"convoy_id":"x"},{"weekend":1}]:
		_check(session.configure(request.merged(bad,true)).is_empty(),"Reject combination "+str(bad))
	_check(Book.clean_book({"ionex":"XYZ","oree2":path,"bad":17,"ione1":true})=={"oree2":path},"Corrupt save")
	_check(Book.clean_times({"x":"abc","oree/IMQWVU/orb/fake/chrono/normal":45})=={},"Corrupt time")
	_check(not save.save_card("oree",3,path) and not save.save_card("bad",0,path),"No foreign card")
	menu=Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched=cfg)
	await process_frame
	_press("Frontier")
	_press("Zone_oree")
	await _snap("planner-link")
	_press("PlannerLink")
	_check(menu._page=="plan" and menu._draft()==path and menu._map_editor.get_child_count()==25,"First model")
	await _snap("planner-start")
	_press("Slot2")
	await _snap("planner-long")
	_press("Clear")
	_check(_button("SpecialSolo").disabled and _button("SpecialPack").disabled and _button("SaveCard").disabled,"No empty route")
	_stroke()
	_press("Pin_I")
	_press("Pin_Y")
	_check(menu._draft()=="I","No cross-map jumps")
	_press("Pin_M")
	_press("Pin_Q")
	_button("Pin_W").grab_focus()
	_check(_button("SpecialSolo").disabled,"Need four points")
	await _snap("planner-edit")
	_press("Pin_W")
	_press("Pin_V")
	_press("Pin_U")
	_press("UndoPoint")
	_check(menu._draft()=="IMQWV","Undo")
	_press("Pin_Q")
	_check(menu._draft()=="IMQ","Branch")
	_press("Slot1")
	_press("Slot2")
	_check(menu._draft()=="IMQ","Draft survives changing card")
	menu._code_edit.text="NA-VRMHIO"
	_press("Import")
	_check(menu._draft()=="IMQ","Reject another planet")
	menu._code_edit.text=" or-imqwvu "
	_press("Import")
	_press("Reverse")
	path=path.reverse()
	_check(menu._draft()==path and not _button("SaveCard").disabled,"Inversion")
	save._temp_path="user://missing-card-dir/blocked"
	_press("SaveCard")
	_check(Book.slot(save.profile,"oree",2)!=path and menu._draft()==path,"Retry failed save")
	save._temp_path="user://autotest224_card.tmp"
	_press("SaveCard")
	_check(Book.slot(save.load_profile(),"oree",2)==path,"Reload card")
	menu._back()
	_check(root.gui_get_focus_owner()==_button("PlannerLink"),"Return to link")
	_press("PlannerLink")
	_press("SpecialPack")
	_press("Craft_orb")
	_press("Start")
	_check(launched.get("special")==path and launched.racer_count==8 and launched.grid_policy=="division","Category grid")
	menu._back()
	_press("Open")
	_press("Start")
	_check(launched.special==path and launched.racer_count==8 and launched.grid_policy=="mixed","Mixed only by selection")
	menu._back()
	menu._back()
	_press("SpecialSolo")
	_check(not _button("Open"),"No open button in time trial")
	_press("Craft_tracked")
	await _snap("planner-brief")
	_press("Start")
	_check(launched.special==path and launched.mode=="time_trial" and launched.racer_count==1 and launched.book_slot==2,"Selected time trial")
	menu.queue_free()
	await process_frame
	await _timed(path)
	_check(not result.is_empty(),"Full test completed")
	await _return_to_grid(path)
	print("ROADBOOK completed ",failed," failures")
	quit(1 if failed>0 else 0)


func _timed(path: String) -> void:
	var before:=save.profile.duplicate(true)
	var id:=String(launched.record_key)
	var held:=session.championship.duplicate(true)
	race=RaceController.new()
	root.add_child(race)
	race.start(launched)
	race.set_process(false)
	me=race._player as RacerState
	_check(race._chart.special==path and race._echo is Echo and race._racers.size()==1,"Solo controller")
	if not race._echo:
		race.queue_free()
		return
	race.race_finished.connect(func(board: Dictionary) -> void: result=board)
	await _snap("planner-grid")
	for i in 200:
		race._process(1.0/30.0)
		if race._running: break
	for frame in 5900:
		_input_tick()
		race._process(1.0/30.0)
		if frame==100:
			await _snap("planner-drive")
			var action:=InputEventAction.new()
			action.action=&"race_map"
			action.pressed=true
			race._hud._unhandled_input(action)
			var ticks:=race._echo.elapsed_ticks
			race._process(0.10)
			_check(race._paused and ticks==race._echo.elapsed_ticks,"Pause clock")
			await _snap("planner-map")
			race._hud._unhandled_input(action)
		if race._finished: break
		if frame%120==0:
			await process_frame
	_check(me.finished and not me.dnf and me.frontier.next==path.length(),"Finished point to point")
	var run:=race._echo.finish()
	print("DRIVE ",me.finish_time,"s ",me.frontier.travelled,"m ",me.frontier.resets," resets, ",run.get("ticks")," ticks")
	_check(Echo.valid_run(run,id),"Valid ghost")
	_check(Archive.write(race._tape,FILE),"Save custom recording")
	var tape:=Archive.read(FILE)
	_check(tape!=null and tape.config.special==path,"Reload custom recording")
	if tape:
		tape.config.special="ZZZZ"
		_check(not Archive.write(tape,FILE),"Reject modified code")
		tape.config.special=path
		tape.samples[19]=path.length()+1
		_check(Archive.write(tape,FILE) and Archive.read(FILE)==null,"Reject gates beyond route")
	await create_timer(1.78).timeout
	_check(result.get("finished",false) and result.get("special")==path and result.reward==0 and not result.has("badges") and result.get("ghost_saved",false),"Special persisted")
	if result.is_empty():
		race.queue_free()
		return
	var board:=(load("res://scenes/results.tscn") as PackedScene).instantiate() as ResultsScreen
	race.park_for_results()
	root.add_child(board)
	board.present(result)
	await _snap("planner-results")
	board.queue_free()
	race.queue_free()
	await process_frame
	save.load_profile()
	_check(Book.best(save.profile,id)==result.elapsed or absf(Book.best(save.profile,id)-float(result.elapsed))<0.0001,"Restored exact time")
	_check(session.championship==held,"No campaign standings")
	for key: String in before:
		if key not in ["special_times","special_ghosts"]:
			_check(save.profile[key]==before[key],"No change to "+key)
	if not Dictionary(save.profile.special_ghosts).has(id):
		_check(false,"Missing ghost")
		return
	var data: Dictionary=save.profile.special_ghosts[id]
	var damaged:=data.duplicate(true)
	damaged.samples="abcd"
	_check(not Echo.valid_run(damaged,id),"Drop corrupt frames")
	damaged=data.duplicate(true)
	damaged.splits[0]=damaged.ticks
	_check(not Echo.valid_run(damaged,id),"Drop corrupt checkpoints")
	_check(Echo.clean_runs({id:data},{id:1.0}).is_empty(),"Drop orphan time")
	menu=Menu.instantiate() as MainMenuScreen
	menu.return_course=launched
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched=cfg)
	_check(menu._page=="plan" and menu._draft()==path and menu._book_slot==2,"Return to the same custom slot")
	_press("SpecialSolo")
	_press("Craft_tracked")
	_check(_button("Ghost")!=null,"Previous ghost selectable")
	_press("Ghost")
	_check(not menu._show_ghost,"Hide ghost")
	_press("Ghost")
	await _snap("planner-record")
	_press("Start")
	menu.queue_free()
	await process_frame
	race=RaceController.new()
	root.add_child(race)
	race.start(launched)
	race.set_process(false)
	me=race._player as RacerState
	_check(race._echo.display_reference and race._echo.visual!=null,"Real ghost after reload")
	var visible:=false
	for frame in 620:
		if race._elapsed>0.38:
			_input_tick()
		race._process(1.0/30.0)
		if race._echo.visual and race._echo.visual.visible and race._elapsed>3.0 and not visible:
			visible=true
			_check(race._echo.visual.transform.is_finite(),"Playback transform")
			await _snap("planner-ghost")
		if race._echo.splits.size()>=2: break
	_check(visible and race._echo.splits.size()>=1 and race._echo.sector_label().contains("+"),"Ghost delta after delayed launch")
	_check(session.abort_race().reward==0,"No compensation when leaving")
	race.queue_free()
	await process_frame
	_check(Book.best(save.load_profile(),id)>1.0,"Record after abort")


func _return_to_grid(path: String) -> void:
	var profile:=save.profile.duplicate(true)
	var cfg:=session.configure({"mode":"quick","track_id":Book.base("oree"),"special":path,"book_slot":1,"grid_policy":"mixed","category_chassis_id":"hover"})
	var raw:={"finished":true,"gate":path.length(),"laps_completed":1,"elapsed":53.721,"position":1}
	var id:=String(cfg.record_key)
	var unfinished:=session.complete_race(raw.merged({"gate":path.length()-1},true))
	_check(not unfinished.record_valid and not unfinished.new_record and profile==save.profile,"Missing waypoint")
	var retry:=session.configure(cfg)
	_check(retry.record_key==id and retry.grid_policy=="mixed" and retry.session_id!=cfg.session_id,"Retry preserves the special and Open policy")
	var dnf:=session.complete_race(raw.merged({"dnf":true},true))
	_check(dnf.reward==0 and not dnf.record_valid and profile==save.profile,"No DNF award")
	cfg=session.configure(cfg)
	save._temp_path="user://missing-card-test/blocked.tmp"
	var refused:=session.complete_race(raw)
	_check(refused.save_failed and session.has_pending_persistence() and not refused.new_record and profile==save.profile,"No partial save")
	save._temp_path="user://autotest224_card.tmp"
	var board:=session.retry_result_persistence()
	_check(board.new_record and board.persisted and board.reward==0 and not board.has("badges") and not session.has_pending_persistence(),"Persist once after retry")
	_check(session.retry_result_persistence()==board and absf(Book.best(save.load_profile(),id)-53.721)<0.001,"Reload special after recovery")
	for k:String in profile:
		if k!="special_times":
			_check(profile[k]==save.profile[k],"Only the pack time changed "+k)
	for corrupt:Dictionary in [{"laps_completed":0},{"mode":"elimination"},{"gates":99},{"dnf":true},{"eliminated":true}]:
		_check(not save.record_race_result(board.merged(corrupt,true)),"Reject malformed result "+str(corrupt))
	var app:=MechaOverdriveApp.new()
	save.profile.settings.season_intro_arc_2_seen=true
	root.add_child(app)
	app._last_config=cfg.duplicate(true)
	app._retry_last_race()
	_check(app._race._chart.special==path and app._race._racers.size()==8 and app._race._config.grid_policy=="mixed","Real results rematch")
	_check(app._race._config.record_key==id and app._race._config.book_slot==1,"Slot retained")
	app._race.close_feedback()
	app.queue_free()
	await process_frame
	await create_timer(0.35).timeout
