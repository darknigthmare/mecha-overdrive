extends SceneTree
## Browser invitations and race preparations use the same local screens.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const Book := preload("res://scripts/world/frontier_roadbook.gd")
const Menu := preload("res://scenes/main_menu.tscn")
const STEP := 1.0/120.0
var failures := 0
var capture := "--capture" in OS.get_cmdline_user_args()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)


func _snap(id: String) -> void:
	if not capture: return
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(id+".jpg"),0.97)==OK,"Save "+id)


var _launched := {}


func _open(value: String) -> MainMenuScreen:
	var menu := Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: _launched=cfg)
	_check(menu._atlas_link(value),"Link "+value)
	return menu


func _press(menu: MainMenuScreen, id: String) -> void:
	var action:=menu._surface.find_child(id,true,false) as Button
	_check(action and not action.disabled,"Missing "+id)
	if action and not action.disabled:
		action.grab_focus()
		action.pressed.emit()


func _run() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save:=root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	save.profile.settings.large_text=true
	save.profile.settings.tv_voice=false
	save.profile.settings.reduced_motion=true
	var session:=root.get_node("GameSession") as GameSessionService
	var prior:=save.profile.duplicate(true)
	var menu:=Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	for invalid: String in ["xx","OR-QMQM","OR-X1112","XX-IMQWVU","KA-IMQWVU","OR-IMQWVU.more","..",".race","race.a","race.foundry","race.or_delta.DBB","race.or_delta.OB","race.or_rush.ABCD.","race.or_hive.DACB","race.or_rush.AAAC","race.or_rush.ABCK","mail.oree.choir","raid.bad","free.oree.29","free.oree.22","free.oree.23","free.oree.24","free.oree.25","free.oree.-1","free.oree.6","free.oree.34","free.oree.3x","ship.oree.extra","guide.or","abc".repeat(17)]:
		_check(not menu._atlas_link(invalid) and menu._page=="home","Reject "+invalid)
	menu.free()
	for zone: String in Atlas.WORLDS:
		for path:String in Book.DEFAULTS[zone]:
			menu=_open(Book.code(zone,path.reverse()))
			_check(menu._page=="plan" and menu._draft()==path.reverse(),"Local editable draft")
			menu.free()
		for value:String in ["story","wild","ship","guide"]:
			menu=_open(value+"."+zone)
			_check(menu._zone==zone and menu._page=={"story":"memories","wild":"species","ship":"categories","guide":"routes"}[value],"Activity "+value)
			menu.free()
		for job:Dictionary in Atlas.MAIL[zone]:
			menu=_open("mail."+zone+"."+job.id)
			_check(menu._page=="categories" and menu._mail==job.id,"Mail "+zone)
			menu.free()
		for point:int in [0,5,12,17,18,21,26,28,30,33]:
			menu=_open("free."+zone+"."+str(point))
			_press(menu,"Craft_tracked")
			_check(menu._visit==point and menu._roam and not menu.waypoint_name(zone,point).is_empty(),"GPS "+zone)
			_press(menu,"Start")
			_check(_launched.get("visit")==point and _launched.get("roam")==true and _launched.get("racer_count")==1,"Solo mission")
			session.abort_race()
			menu._back()
			menu._back()
			_check(menu._page==("archives" if point<6 else "routes"),"Back from visit")
			menu.free()
		await process_frame
	for raid:String in Atlas.RAIDS:
		menu=_open("raid."+raid)
		_check(menu._raid==raid and menu._page=="raids" and session.raid.is_empty(),"Raid preview only")
		menu.free()
	_check(prior==save.profile,"No write on deep link or preview")
	var lines:=0
	var rushes:=0
	for id:String in Atlas.ROUTES:
		var course:=Course.new(id)
		if Atlas.delta(id):
			for mask in 8:
				var spec:=""
				for bit in 3: spec+="O" if mask&(1<<bit) else "B"
				var driver:=RacerState.new().configure({"is_player":true,"frontier":course})
				var flow:=driver.frontier
				flow.plan(spec)
				for index in range(1,course.route.size()):
					if course.forks.has(index):
						_check(bool(flow.choices&8)==bool(mask&Course.fork_bit(index)),"Correct HUD branch")
					flow.p=course.point(index,mask^7)
					flow._gate_step(driver,flow.p,STEP)
				_check(flow.choices==(mask^7) and flow.next==11,"Award actual path, not preset")
				lines+=1
		elif course.rush:
			for a in 4:
				for b in 4:
					for c in 4:
						for d in 4:
							var spec: String="ABCD"[a]+"ABCD"[b]+"ABCD"[c]+"ABCD"[d]
							if not Atlas.bearing_valid(id,spec): continue
							var driver:=RacerState.new().configure({"is_player":true,"frontier":course})
							var flow:=driver.frontier
							flow.plan(spec)
							for signal_id:int in [a+1,b+1,c+1,d+1,5]:
								_check(flow.hunt.target==signal_id,"Signal "+spec)
								var point:=course.route[signal_id]
								_check(flow.hunt.collect(point,point),"Accept "+spec)
							_check(flow.hunt.mask==15,"Full route "+spec)
							rushes+=1
		menu=_open("race."+id)
		_check(menu._page=="categories" and not menu._mixed and not menu._roam,"Invitation to single-category race")
		menu.free()
	_check(lines==48 and rushes==144,"Every route choice")
	for link:String in ["race.or_delta.OBO","race.io_rush.DCAB"]:
		menu=_open(link)
		_press(menu,"Craft_tracked")
		var delta:=link.contains("delta")
		var id:=link.get_slice(".",1)
		var preset:=link.get_slice(".",2)
		_check(menu._presets[id]==preset,"Preset arrived")
		var summary:=menu._surface.find_child("FrontierBrief",true,false) as Label
		_check(summary!=null and ("%.2f km sur ce tracé"%[Atlas.bearing_metres(id,preset)*0.001]) in summary.text,"Brief follows chosen path "+id)
		await _snap("invite-"+id)
		_press(menu,"Bearing")
		await _snap("order-"+id)
		if delta:
			_press(menu,"Fork1")
			_check(menu._draft_bearing=="OOO","Gold choice")
		else:
			_press(menu,"Shortest")
			var short:=Atlas.bearing_metres(id,menu._draft_bearing)
			_check(short<=Atlas.bearing_metres(id,preset)+0.01,"Shortest signal order")
			_press(menu,"SignalC")
			_check(menu._draft_bearing[0]=="C","Move C to front")
			_press(menu,"ReverseOrder")
			_check(menu._draft_bearing[-1]=="C","Reverse signal order")
		_press(menu,"Back")
		_check(menu._presets[id]==preset,"Back cancels draft")
		_press(menu,"Bearing")
		_press(menu,"AutoLine")
		_check(menu._draft_bearing=="","Back to auto")
		_press(menu,"Back")
		_press(menu,"Bearing")
		_press(menu,"ApplyLine")
		_press(menu,"Start")
		menu.free()
		_check(_launched.get("bearing")==preset and _launched.get("grid_policy")=="division","Confirmed grid")
		var race:=RaceController.new()
		root.add_child(race)
		race.start(_launched)
		race.set_process(false)
		var me:=race._player as RacerState
		_check(me.frontier._bearing==preset,"Request reached the player")
		for rival:RacerState in race._racers:
			if not rival.is_player: _check(rival.frontier._bearing=="","Do not force rival route")
		if delta:
			me.frontier.p=race._chart.route[1]
			me.frontier._gate_step(me,me.frontier.p,STEP)
			race._update_feedback()
			_check(race._guide.target==race._chart.forks[2],"Radar follows gold")
		else:
			_check(me.frontier.hunt.target==4,"D is the first signal")
			_check(me.frontier.hunt.cycle() and me.frontier.hunt.target==3,"Change mind mid-race")
		# Let the environment finish its first draw before releasing the sky.
		if capture:
			await process_frame
			await RenderingServer.frame_post_draw
			await _snap("order-grid-"+id)
		race.close_feedback()
		race.queue_free()
		await process_frame
		session.abort_race()
	for bad:Variant in [1,["BBB"],null,{"a":"b"},"ABC","BBB ","OOBO"]:
		var cfg:=session.configure({"track_id":"or_delta","bearing":bad})
		_check(not cfg.has("bearing"),"Invalid bearing must be discarded")
		session.abort_race()
	print("ATLAS NAV | ",lines," delta orders, ",rushes," rush orders, local drafts, links, feedback and retries. ",failures," failures.")
	await create_timer(0.25).timeout
	quit(int(failures>0))
