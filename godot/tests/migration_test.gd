extends SceneTree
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
	print(label," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps=",Engine.get_frames_per_second())
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


const Survey:=preload("res://scripts/data/migration.gd")
const Art:=preload("res://scripts/ui/league_art.gd")
var launched:Dictionary
var save:SaveSystemService
var session:GameSessionService
var menu:MainMenuScreen


func _run() -> void:
	var app:=MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	save=root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	save._save_path="user://qa_wild.json"
	save._backup_path="user://qa_wild.bak"
	save._temp_path="user://qa_wild.tmp"
	save.profile.settings.dynamic_shadows=true
	save.profile.settings.large_text=true
	save.profile.settings.tv_voice=false
	session=root.get_node("GameSession") as GameSessionService
	var origin:Dictionary=save.profile.duplicate(true)
	var jpg:=Image.create(400,200,false,Image.FORMAT_RGBA8)
	jpg.fill(Color("cba906"))
	var encoded:=Survey.preview(jpg)
	var thumb:=Survey.picture(encoded)
	_check(thumb!=null and thumb.get_size()==Vector2(320,180),"Album size")
	_check(Survey.picture("abc")==null and Survey.picture("A".repeat(5))==null,"Reject bad lengths")
	_check(Survey.sanitise({"kharis":{"stars":8,"shot":encoded},"bad":{"stars":3,"shot":encoded}}).is_empty(),"Reject bad grades")
	_check(Survey.sanitise([]).is_empty() and Survey.sanitise({"nacre":2,"silex":null}).is_empty(),"Damaged notebook")
	_check(save.record_species("kharis",4,jpg)==-1 and save.record_species("void",1,jpg)==-1 and save.record_species("oree",1,null)==-1,"Reject invalid shots")
	save._temp_path="user://missing-photo-224/wild.tmp"
	_check(save.record_species("nacre",3,jpg)==-1 and save.profile==origin,"Failed write rolls back")
	save._temp_path="user://qa_wild.tmp"
	await _open()
	_press("Species4")
	await _snap("field-guide")
	_press("Observe")
	_press("Craft_tracked")
	await _snap("field-intro")
	_press("Start")
	_check(launched.get("observation")=="oree" and launched.roam,"Launch field guide")
	menu.queue_free()
	await process_frame
	for zone: String in Atlas.WORLDS:
		var texture:=Art.species(zone)
		_check(texture.atlas.get_size()==Vector2(1254,1254) and texture.region.end.x<=1254 and texture.region.end.y<=1254,"Atlas slice")
		var request:=session.configure({"mode":"quick","track_id":Atlas.routes_for(zone)[0],"category_chassis_id":"tracked","observation":zone,"roam":true})
		await _one(zone,launched if zone=="oree" else request,jpg)
	_check(Dictionary(save.profile.album).size()==6 and Survey.tally(save.profile.album)==18,"Complete album")
	_check(Survey.DYE in save.profile.unlocked_paints and Survey.IRIS in save.profile.unlocked_paints,"Dyes")
	_check(save.profile.stats.races==0 and save.profile.credits==origin.credits,"No income from photography")
	_check(session.configure({"mode":"quick","track_id":"or_seed","observation":"oree"}).get("observation")==null,"Do not leak into races")
	await _open()
	for i in 6:
		_press("Species%d"%i)
		var zone:String=Atlas.WORLDS.keys()[i]
		var cell:Dictionary=save.profile.album[zone]
		_check(Survey.picture(cell.shot)!=null,"Thumbnail reload "+zone)
		if i in [1,4]: await _snap(zone+"-notebook")
	_press("Back")
	_check(menu._page=="worlds" and root.gui_get_focus_owner()==menu.find_child("Species",true,false),"Focus restored")
	menu.queue_free()
	await process_frame
	_check(Dictionary(save.reset_profile().album).is_empty(),"Reset clears photos")
	await create_timer(0.35).timeout
	print("MIGRATIONS | six rigs, composition, 6 photos, 18 stars, current lighting, reload and rollback. ",failed," failures")
	quit(int(failed>0))


func _open() -> void:
	menu=(load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg:Dictionary)->void: launched=cfg)
	await process_frame
	for id: String in ["Play","Frontier","Species"]: _press(id)


func _press(id: String) -> void:
	var button:=menu.find_child(id,true,false) as Button
	_check(button!=null and not button.disabled,"Active button "+id)
	if button: button.pressed.emit()


func _one(zone:String,request:Dictionary,fallback:Image) -> void:
	var race:=RaceController.new()
	root.add_child(race)
	race.start(request)
	race.set_process(false)
	var me:=race._player as RacerState
	var flock:=race._territory.flight
	var start:=Survey.goal(zone)
	var first:=flock.adult
	var nn:=(flock.multimesh.mesh as ArrayMesh).surface_get_array_len(0)
	_check(nn>=2000 and flock.multimesh.instance_count==3,"Anatomy "+zone)
	race._territory.present(14.75,{})
	var sample:=flock.adult
	race._territory.present(32.75,{})
	race._territory.present(14.75,{})
	_check(sample==flock.adult and sample!=first,"Deterministic motion")
	race._territory.reduced=true
	race._territory.present(40.0,{})
	_check(flock.adult==first,"Reduced motion")
	race._territory.reduced=false
	_check(race._guide.watching and race._guide.target==start,"Shared observation point")
	me.frontier.p=start
	race._elapsed=14.75
	race._process(0.01)
	race._update_feedback()
	_check(race._guide.watching and race._hud.radar.car.get("in_sight",false),"Stay near after collecting story "+zone)
	race._on_mobile_action_triggered(&"race_pause")
	await process_frame
	race._hud.photo_button.pressed.emit()
	var view:=race._studio
	_check(view._near and view._observe_button!=null,"On-site option "+zone)
	var need:String=Survey.SITES[zone][2]
	view._phase="day" if need!="day" else "night"
	view._weather="clear"
	view._observe_button.pressed.emit()
	var cam:=race._camera
	_check(flock.stars(cam,view._phase,view._weather)==2,"Framed on wrong light "+zone)
	view._look(Vector2(PI,0))
	_check(flock.stars(cam,"day","clear")==0,"Behind camera "+zone)
	view._observe()
	if need=="front": view._weather="front"
	else: view._phase=need
	view.light_changed.emit(view._phase,view._weather)
	view._caption()
	view._meter()
	var live:=cam.global_transform
	_check(cam.global_position.distance_to(view._initial.origin)<=95.01,"Keep free camera envelope")
	_check(flock.stars(cam,view._phase,view._weather)==3,"Good composition "+zone)
	var before:=save.profile.duplicate(true)
	if zone=="kharis": await _snap("wild-camera")
	_check(save.profile==before,"Preview does not write")
	if capture:
		view.hide()
		await _snap(zone+"-wild")
		view.show()
		view._note.pressed.emit()
		await process_frame
		await process_frame
		_check(not view._busy and view._hint.text.contains("ajouté"),"Finished in-game photo "+zone)
	else:
		_check(save.record_species(zone,3,fallback)==1,"Save still "+zone)
	_check(Dictionary(save.load_profile().album).has(zone),"Photo persists")
	_check(save.record_species(zone,1,fallback)==0 and save.profile.album[zone].stars==3,"No downgrade")
	print("LENS,",zone,",",nn,",",cam.fov,",",flock.composition(cam))
	var good:=0
	for tick in 16:
		flock.present(tick*2.08)
		view._observe()
		if flock.stars(cam,view._phase,view._weather)==3: good+=1
	_check(good==16,"Presets along full flight "+zone+" "+str(good))
	cam.global_transform=live
	view._leave()
	_check(race._paused and race._studio==null,"Pause returns")
	race._hud._resume()
	race._guide.cycle()
	_check(not race._guide.watching,"Return to normal exploration")
	race._on_mobile_action_triggered(&"race_pause")
	race._hud.journal_button.pressed.emit()
	var book:=race._hud.journal
	var k:int=Survey.SITES[zone][0]
	book._entries[k].grab_focus()
	_check((book._entries[k] as Button).text.contains("FAUNE") and book._copy.text.contains(Survey.SITES[zone][1]), "Photo from journal")
	if zone=="oree": await _snap("wild-journal")
	book._set_target(k)
	_check(race._guide.watching and race._guide.target==start,"Reacquire the observation point")
	for id:String in race._chart.starts:
		me.frontier.p=race._chart.starts[id]
		race._update_feedback()
		_check(race._guide.launch==id and not race._hud.radar.car.has("observing"),"Start from field guide "+id)
	me.frontier.p=start
	race._update_feedback()
	_check(race._guide.launch.is_empty() and race._hud.radar.car.get("in_sight",false),"Return to the animal without leaving the zone")
	race.close_feedback()
	await create_timer(0.10).timeout
	race.queue_free()
	await process_frame
