extends SceneTree
const Menu := preload("res://scenes/main_menu.tscn")
const Entry := preload("res://scripts/ui/stand_entry.gd")
const Preview := preload("res://scripts/ui/stand_route.gd")
var menu: MainMenuScreen
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		push_error(message)

func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button

func _links() -> void:
	var all: Array[Control]=[]
	for child in menu._surface.get_children():
		var b:=child as Entry
		if not b: continue
		_check(b.accessibility_name!="" and b.accessibility_description!="","Nom et fonction au lecteur d’écran")
		_check(Rect2(0,0,1920,1080).encloses(b.get_rect()),"Zone visible "+b.name)
		for other in all:
			_check(not other.get_rect().intersects(b.get_rect()),"Commandes séparées "+b.name+" / "+other.name)
		all.append(b)
		_check(b.get_node_or_null(b.focus_next)!=null and b.get_node_or_null(b.focus_previous)!=null,"Navigation clavier "+b.name)

func _exercise() -> void:
	var save:=root.get_node("SaveSystem") as SaveSystemService
	var session:=root.get_node("GameSession") as GameSessionService
	var old:=save.profile
	var original:=session.championship
	save.profile=save._default_profile()
	save.profile.pilot_name="PILOTE DE L’ATELIER"
	save.profile.credits=47894
	save.profile.settings={"reduced_motion":true,"large_text":true,"high_contrast":true,"master_volume":0.0}
	session.championship={}
	menu=Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	await process_frame
	_check(menu._panel.credits=="47894 CR" and menu._panel.pilot==save.profile.pilot_name,"Identité et compte du pilote")
	_check(not menu._panel.is_processing() and menu._relay._gain==0.0,"Confort et silence")
	_check(menu._viewer==null and _button("Play").has_focus(),"Aucun décor 3D caché au lancement")
	_links()
	menu.has_recording=true
	session.championship={"active":true,"championship_id":"command_cup","name":"Coupe Bipède","tracks":["foundry","glacier"],"difficulty":"ace","round_index":1}
	menu.refresh()
	_links()
	_check(_button("GrandPrixButton")!=null and _button("NexusTV")!=null,"Reprise et archive")
	_check(_button("GrandPrixButton").text.begins_with("REPRENDRE"),"Libellé de la reprise")
	_button("Play").grab_focus()
	var accept:=InputEventJoypadButton.new()
	accept.button_index=JOY_BUTTON_A
	if accept.is_action(&"ui_accept"):
		_button("Play").pressed.emit()
	else:
		accept.pressed=true
		menu._unhandled_input(accept)
		_check(menu._page=="home","Appui sans relâchement")
		accept.pressed=false
		menu._unhandled_input(accept)
		_check(menu._page=="modes","Validation à la manette")
	var track:=menu.find_child("RaceLine",true,false) as Preview
	for mode: String in menu.MODES:
		_button("Mode_"+mode).grab_focus()
		_check(track.id==menu.MODES[mode][2] and track.distance>0 and not track.is_processing(),"Aperçu du format "+mode)
		_check(track.points.size()==257 and track.profile.size()==257,"Plan et profil altimétrique")
		_check(track.points[0].distance_to(track.points[-1])<2.0,"Tracé fermé")
	menu._back()
	var joy:=InputEventJoypadButton.new()
	joy.pressed=true
	joy.button_index=JOY_BUTTON_Y
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_I
	var n:=0
	for frame in GameDatabase.CHASSIS:
		save.profile.selected_chassis=frame.id
		var copy:=save.profile.duplicate(true)
		menu._input(joy if n%2==0 else key)
		var stage:=menu._viewer
		if not stage:
			_check(false,"Ouverture de la cabine")
			break
		_links()
		_check(stage.pilot.visible and not stage.holder.visible and stage.view.own_world_3d,"Combinaison isolée")
		_button("FaceView").grab_focus()
		_check(stage.current==1 and stage._quiet,"Portrait fixe")
		_button("ChassisView").grab_focus()
		_check(stage.current==2 and stage.holder.visible and not stage.pilot.visible and stage._span>0,"Inspection "+frame.id)
		if n==0:
			var stick:=InputEventJoypadMotion.new()
			stick.axis=JOY_AXIS_RIGHT_Y
			stick.axis_value=0.1
			stage._input(stick)
			_check(stage._stick.is_zero_approx(),"Zone morte du stick")
			stick.axis_value=-1.0
			stage._input(stick)
			_check(is_equal_approx(stage._stick.y,-1.0),"Zoom au stick")
			var tap:=InputEventScreenTouch.new()
			tap.pressed=true
			tap.position=Vector2(1200,480)
			stage._gui_input(tap)
			tap.index=1
			tap.position.x=1340
			stage._gui_input(tap)
			var stretch:=InputEventScreenDrag.new()
			stretch.index=1
			stretch.position=Vector2(1450,480)
			stage._gui_input(stretch)
			_check(is_equal_approx(stage.zoom,0.72),"Pincement avec butée")
			tap.pressed=false
			stage._gui_input(tap)
			tap.index=0
			stage._gui_input(tap)
			_check(stage._fingers.is_empty() and not stage._dragging,"Fin du geste")
			stage.select(2)
		var first:=stage.pivot.rotation.y
		_button("Right").pressed.emit()
		_check(not is_equal_approx(first,stage.pivot.rotation.y),"Rotation droite")
		_button("Left").pressed.emit()
		_check(is_equal_approx(first,stage.pivot.rotation.y),"Rotation réversible")
		menu._input(key)
		_check(menu._viewer==null and _button("InspectRig").has_focus(),"Retour direct")
		_check(save.profile==copy,"Inspection sans modification de la sauvegarde")
		await process_frame
		_check(not is_instance_valid(stage),"Libération de la cabine")
		n+=1
	menu.free()
	save.profile=old
	session.championship=original
	print("STAND ",n," chassis, 4 previews, ",failures," failures")
	quit(1 if failures else 0)
