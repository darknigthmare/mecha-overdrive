extends SceneTree
## Exercise the same controls as the menu with the most demanding font settings.
const Atlas:=preload("res://scripts/data/frontier_atlas.gd")
const Gates:=preload("res://scripts/data/frontier_gates.gd")
const Survey:=preload("res://scripts/data/migration.gd")
var menu:MainMenuScreen
var failure:={}
var pages:=0
var texts:=0

func _initialize() -> void:
	call_deferred("_run")


func _take(id:String) -> void:
	var link:=menu.find_child(id,true,false) as Button
	if not link or link.disabled:
		failure["missing "+id]=true
		return
	link.pressed.emit()


func _check() -> void:
	pages+=1
	for n:Node in menu._surface.find_children("*","Control",true,false):
		if not (n is Button or n is Label): continue
		var b:=n as Control
		if not b.is_visible_in_tree(): continue
		var label:=b as Label
		var button:=b as Button
		var words:=label.text if label else button.text
		if not words.strip_edges(): continue
		var font:=b.get_theme_font("font")
		var pixels:=b.get_theme_font_size("font_size")
		var available:=b.size.x
		var height:=b.size.y
		var wrap:=label and label.autowrap_mode!=TextServer.AUTOWRAP_OFF
		if button:
			var style:=b.get_theme_stylebox("normal")
			available-=style.get_minimum_size().x
			height-=style.get_minimum_size().y
		var box:=font.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,available if wrap else -1.0,pixels)
		if label and wrap: box.y=maxf(box.y,label.get_line_count()*label.get_line_height())
		texts+=1
		var name:=menu._page+" / "+words.replace("\n"," ").left(63)
		if box.x>available+1 and not wrap:
			failure[name]=[box.x,available,"largeur",pixels]
		if box.y>height+1:
			failure[name]=[box.y,height,"hauteur",pixels]
		if b.get_global_rect().end.y>1081 or b.get_global_rect().end.x>1921:
			failure[name]=["écran",b.get_global_rect().end]


func _run() -> void:
	var save:=root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	save.profile.settings.large_text=true
	save.profile.settings.high_contrast=true
	save.profile.settings.reduced_motion=true
	var state:Dictionary=save.profile
	menu=preload("res://scenes/main_menu.tscn").instantiate() as MainMenuScreen
	root.add_child(menu)
	await process_frame
	_check()
	for key:String in ["modes","home","worlds","contracts","history","masteries","controls","career","options"]:
		menu._show(key)
		_check()
	for team:String in menu.Season.TEAMS:
		menu._choose_partner(team)
		_check()
		for sponsor:String in menu.Season.SPONSORS:
			menu._choose_sponsor(sponsor)
			_check()
	for i in 4:
		menu._history_tab(i)
		_check()
	for mode:String in ["time_trial","quick","elimination"]:
		menu._choose_mode(mode)
		_check()
		menu._choose_craft("tracked")
		_check()
		for track:Dictionary in GameDatabase.TRACKS:
			menu._choose_track(track.id)
			_check()
			if mode!="elimination":
				for i in 4:
					menu._pick_layout(i)
					_check()
					menu._choose_track(track.id)
			await process_frame
	var image:=Image.create(320,180,false,Image.FORMAT_RGB8)
	var shot:=Survey.preview(image)
	for zone:String in Atlas.WORLDS:
		state.relays[zone]=[0,1,2,3,4,5]
		(state.passages as Array).append(zone+"/"+Gates.destination(zone,0))
		state.album[zone]={"stars":3,"shot":shot}
		for id:String in Atlas.routes_for(zone): state.rally_badges[id]=3
		state.escorts[zone]=21056
		for data:Dictionary in Atlas.MAIL[zone]: state.mail[data.id]=2
	await process_frame
	for i in 6:
		var zone:String=Gates.CIRCUIT[i]
		menu._show("worlds")
		_check()
		menu._plate_index(i)
		_check()
		menu._track_plate()
		_check()
		menu._choose_craft("octopod")
		_check()
		menu._show("worlds")
		menu._page_species(i)
		_check()
		menu._guide_species()
		menu._choose_craft("octopod")
		_check()
		menu._select_world(zone)
		_check()
		for id:String in Atlas.routes_for(zone):
			menu._confirm_route(id,false)
			menu._choose_craft("octopod")
			_check()
			if Atlas.rush(id) or Atlas.delta(id):
				menu._open_bearings()
				_check()
				menu._change_bearing(2)
				_check()
				menu._apply_order()
				_check()
			menu._select_world(zone)
		menu._confirm_route(menu._track,true)
		menu._choose_craft("octopod")
		_check()
		menu._select_world(zone)
		menu._take_escort()
		menu._choose_craft("octopod")
		_check()
		menu._select_world(zone)
		menu._open_book()
		for j in 3:
			menu._switch_plan(j)
			_check()
		menu._select_world(zone)
		for j in 6:
			menu._entry=j
			menu._show("archives")
			_check()
		for data:Dictionary in Atlas.MAIL[zone]:
			menu._select_world(zone)
			menu._show("mail","Job_"+data.id)
			_check()
			menu._take_dispatch(data.id)
			menu._choose_craft("octopod")
			_check()
		await process_frame
	for key:String in Atlas.RAIDS:
		var all:Array=[]
		for machine:Dictionary in GameDatabase.RACE_CATEGORIES:
			all.append(machine.chassis_id)
		state.raid_titles[key]=all
		menu._show("worlds")
		menu._raid=key
		menu._show("raids")
		_check()
		_take("Raid_"+key)
		_check()
		menu._choose_craft("octopod")
		_check()
		await process_frame
	menu.queue_free()
	await process_frame
	for key:String in failure: push_error(key+" "+str(failure[key]))
	print("READABILITY | ",pages," screens, ",texts," labels and actions. ",failure.size()," failures")
	quit(int(not failure.is_empty()))
