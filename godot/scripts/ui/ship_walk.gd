extends Control
signal closed
signal garage_requested(at: Vector2)
signal salvage_requested(at: Vector2)
signal weekend_requested
signal frontier_requested(at: Vector2)
const Interior := preload("res://scripts/world/ship_interior.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Team := preload("res://scripts/data/dock_team.gd")
const TeamUI := preload("res://scripts/ui/dock_team_panel.gd")
const Fleet := preload("res://scripts/data/ship_fleet.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Run := preload("res://scripts/race/paddock_run.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const Salvage := preload("res://scripts/data/salvage.gd")
const CYAN := Color("78ecff")
const GOLD := Color("ffdb54")
const DIM := Color("afcde5")
const INK := Color("081728fa")
const Changes := preload("res://scripts/world/race_changes.gd")
const TRACK_TIPS := {
	"foundry":"Garde les gaz sur le monte-charge. L’induction augmente avec la hauteur de la plateforme.",
	"dunes":"Le sable te freinera au premier tour. Quand la tempête dégage la piste et que le portique passe au vert, vise cette ligne.",
	"glacier":"Au premier passage, le pont tient encore. Décale-toi dès que tu vois les dalles tomber.",
	"orbital":"Le réacteur va alléger ton mécha. Anticipe la correction latérale pour profiter du gain de vitesse.",
	"canopy":"Si le portique vire au rouge, laisse la passerelle aux téméraires. Une dalle brisée peut entamer ton blindage.",
	"tempest":"Les bobines te repoussent vers l’axe. Laisse une marge si tu as un adversaire sur le côté.",
	"abyss":"Au deuxième tour, surveille les jets de purge. Ils peuvent te pousser vers le centre du peloton.",
	"caldera":"La coulée avance depuis le bord extérieur. Préserve une ligne de fuite pour éviter la surchauffe.",
}
const RIVAL_TIPS := {
	"rook":"Attaque à la relance. Rook défend sa corde quand on déboîte trop tôt.",
	"iris":"Garde une charge pour la dernière bifurcation. Iris attend souvent la sortie pour accélérer.",
	"vex":"Laisse Mara freiner tard, puis croise sa trajectoire quand elle élargit.",
}
var at := Vector2.ZERO
var deck: Interior
var pilot := Pilot.new()
var camera := Camera3D.new()
var route := PackedVector2Array()
var near := -1
var _grid := AStarGrid2D.new()
var _path_index := 0
var _target := -1
var _time := 0.0
var _quiet := false
var _large := false
var _high := false
var _flight := -1.0
var _changed := false
var _exterior := false
var _ship: Dictionary
var _salvage: Dictionary
var _display := ""
var _hud := Control.new()
var _sheet := Control.new()
var _line: Label
var _title: Label
var _hint: Label
var _button: Button
var _page := ""
var _bed := 0
var _worker := "noor"
var _tip := false
var _rival := "rook"
var _message := ""
var _pending := ""
var _focus: Button
@onready var _save := get_node("/root/SaveSystem") as SaveSystemService


func _ready() -> void:
	name = "ShipWalk"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme=UI.create_theme(_save.profile.settings)
	_quiet=bool(Dictionary(_save.profile.settings).get("reduced_motion",false))
	_large=bool(Dictionary(_save.profile.settings).get("large_text",false))
	add_child(camera)
	camera.current=true
	camera.far=190
	add_child(pilot)
	_dress()
	for layer: Control in [_hud,_sheet]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		layer.mouse_filter=MOUSE_FILTER_IGNORE
	_sheet.hide()
	_build()
	_hud_controls()
	_refresh()


func _dress() -> void:
	var id:=String(_save.profile.selected_chassis)
	var style:=Style.for_chassis(_save.profile,id)
	pilot.fit(style.pilot,style.suit,Color(String(Dictionary(_save.profile.paints).get(id,GameDatabase.get_chassis(id).paint))),_quiet)


func _build() -> void:
	if is_instance_valid(deck):
		remove_child(deck)
		deck.queue_free()
	_ship=Fleet.read(_save.profile.get("ship"))
	Fleet.arrive(_ship,_save.profile.port_id)
	_salvage=Salvage.read(_save.profile.get("salvage"))
	_display=""
	for id: String in _salvage.hulls:
		if _salvage.hulls[id].ready:
			_display=id
			if id==_ship.exhibit: break
	deck=Interior.new()
	add_child(deck)
	deck.build(_save,_quiet)
	_grid.clear()
	_grid.region=Rect2i(-76,-32,166,65)
	_grid.cell_size=Vector2(.5,.5)
	_grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for rect: Rect2 in deck.obstacles:
		var low:=Vector2i((rect.position*2).ceil())
		var high:=Vector2i((rect.end*2).floor())
		_grid.fill_solid_region(Rect2i(low,high-low+Vector2i.ONE))
	for x in range(-76,90):
		for z: int in [-32,31,32]:
			_grid.set_point_solid(Vector2i(x,z),true)
	for x in range(-76,90):
		if x*.5<deck.bounds.position.x or x*.5>=deck.bounds.end.x:
			_grid.fill_solid_region(Rect2i(x,-32,1,65))
	if not _walkable(at): at=Vector2.ZERO
	route.clear()
	_target = -1


func _walkable(p: Vector2) -> bool:
	if not deck.bounds.has_point(p): return false
	for obstacle: Rect2 in deck.obstacles:
		if obstacle.has_point(p): return false
	return true


func _cell(p: Vector2) -> Vector2i:
	var cell := Vector2i((p*2.0).round())
	var found:=cell
	var best:=INF
	for x in range(-7,8):
		for z in range(-7,8):
			var c:=cell+Vector2i(x,z)
			if not _grid.is_in_boundsv(c) or _grid.is_point_solid(c): continue
			var d:=Vector2(c).distance_squared_to(p*2.0)
			if d<best:
				best=d
				found=c
	return found


func _go(p: Vector2,dest: int = -1) -> void:
	var loc:=_cell(p)
	if not _grid.is_in_boundsv(loc) or _grid.is_point_solid(loc): return
	if _sheet.visible: _close()
	route=_grid.get_point_path(_cell(at),loc)
	_path_index=0
	_target=dest if not route.is_empty() else -1
	_message=""


func _drive(axis: Vector2,dt: float,run: bool) -> void:
	var old:=at
	if axis.length_squared()>.04:
		route.clear()
		_target = -1
		_message=""
		var movement:=axis.limit_length()*(7.4 if run else 4.5)*dt
		var steps:=maxi(1,ceili(movement.length()/.16))
		var delta:=movement/steps
		for i in steps:
			if _walkable(at+Vector2(delta.x,0)): at.x+=delta.x
			if _walkable(at+Vector2(0,delta.y)): at.y+=delta.y
	elif _path_index<route.size():
		var length:=dt*6.6
		while _path_index<route.size() and length>0.0:
			var next:=at.move_toward(route[_path_index],length)
			if not _walkable(next):
				route.clear()
				break
			length-=at.distance_to(next)
			at=next
			if at.distance_squared_to(route[_path_index])<.00001: _path_index+=1
			else: break
		if _path_index>=route.size():
			route.clear()
			_target = -1
	pilot.pose(at-old,at.distance_to(old),_time)


func _process(delta: float) -> void:
	var dt:=minf(delta,.12)
	_time+=dt
	if _flight>=0:
		_flight+=dt/4.0
		if not _changed and _flight>=.5:
			_changed=true
			deck.orbit.destination(_save.profile.port_id)
		if _flight>=1.0: _finish_flight()
	elif _hud.visible:
		var axis:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		var keys:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_W)))
		_drive(keys if keys!=Vector2.ZERO else axis,dt,Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("race_boost"))
		_refresh()
	if at.x>11 and at.y>1: deck.display(_display)
	deck.advance(dt,at,_exterior,_flight)


func _refresh() -> void:
	pilot.position=Vector3(at.x,.048,at.y)
	var aim:=pilot.position+Vector3(0,.82,-1.7)
	var offset:=Vector3(0,7.96,9.21)
	if _high:
		aim=pilot.position
		offset=Vector3(0,18,3.6)
	elif not _quiet and at.y< -3:
		var depth:=smoothstep(3,8.5,-at.y)
		if absf(at.x)<16:
			aim=aim.lerp(pilot.position+Vector3(0,1.28,-2.62),depth)
			offset=offset.lerp(Vector3(0,4.24,8.52),depth)
		elif at.x>16:
			offset=offset.lerp(Vector3(0,8.87,10.6),depth)
	camera.position=aim+offset
	camera.look_at(aim)
	camera.fov=55
	near = -1
	for i in deck.stations.size():
		if at.distance_to(deck.stations[i])<2.1: near=i
	var section := "Coursive"
	if absf(at.y)>3.0:
		var room:=clampi(floori((at.x+32)/16),0,3)+(0 if at.y<0 else 4)
		section=Interior.ROOM[room]
		if at.x< -32 and at.y>3: section="Jardin"
	_title.text=String(Fleet.HULLS[_ship.model].name).to_upper()+"   /   "+section.to_upper()
	_line.text="%s   /   %d CR   /   %d places en hangar"%[Ports.PORTS[_save.profile.port_id].name,_save.profile.credits,Fleet.berths(_ship)]
	_button.visible=near>=0 and route.is_empty()
	if _button.visible: _button.text="E   /   "+String(Interior.ACTION[near])
	_hint.text="Flèches ou ZQSD pour marcher    /    Maj pour courir    /    Touchez le sol ou le plan pour avancer"
	if _message!="": _hint.text=_message
	if _target>=0: _hint.text="Vers %s    •    %d m    /    Direction pour reprendre la main"%[Interior.ROOM[_target],ceili(at.distance_to(deck.stations[_target]))]


func _gui_input(event: InputEvent) -> void:
	if not _hud.visible: return
	var mouse:=event as InputEventMouseButton
	if mouse and mouse.pressed and mouse.button_index==MOUSE_BUTTON_LEFT:
		var hit: Variant=Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(mouse.position),camera.project_ray_normal(mouse.position))
		if hit!=null: _go(Vector2(hit.x,hit.z))
		accept_event()


func _input(event: InputEvent) -> void:
	var key:=event as InputEventKey
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _flight>=0: _finish_flight()
		elif _sheet.visible: _close()
		else: closed.emit()
		return
	if not _hud.visible: return
	if event.is_action_pressed("race_item") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _button.visible: _interact()
		else: _map()
	elif event.is_action_pressed("race_camera"):
		_elevate()
		get_viewport().set_input_as_handled()
	elif (key and key.pressed and not key.echo and key.keycode==KEY_M) or event.is_action_pressed("ui_select"):
		_map()
		get_viewport().set_input_as_handled()


func _elevate() -> void:
	_high=not _high
	_refresh()


func _put(node: Control,rect: Rect2,parent: Control) -> void:
	node.position=rect.position
	node.size=rect.size
	parent.add_child(node)


func _block(rect: Rect2,col: Color,parent: Control=_sheet) -> void:
	var back:=ColorRect.new()
	back.color=col
	back.mouse_filter=MOUSE_FILTER_IGNORE
	_put(back,rect,parent)


func _text(words: String,rect: Rect2,px:=28,col:=Color.WHITE,parent: Control=_sheet) -> Label:
	var line:=Label.new()
	line.clip_text=true
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter=MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size",px+(2 if _large else 0))
	line.add_theme_color_override("font_color",col)
	_put(line,rect,parent)
	line.text=words
	return line


func _btn(id: String,words: String,rect: Rect2,action: Callable,col:=Color.WHITE,parent: Control=_sheet,px:=27) -> Button:
	var btn:=Button.new()
	btn.name=id
	btn.text=words
	btn.clip_text=true
	btn.add_theme_font_size_override("font_size",px+(2 if _large else 0))
	btn.add_theme_color_override("font_color",col)
	btn.pressed.connect(action)
	if parent==_hud: btn.focus_mode=Control.FOCUS_NONE
	_put(btn,rect,parent)
	if parent==_sheet and _focus==null: _focus=btn
	return btn


func _hud_controls() -> void:
	_block(Rect2(36,32,782,115),INK,_hud)
	_block(Rect2(36,32,6,115),CYAN,_hud)
	_title=_text("",Rect2(62,41,732,50),31,CYAN,_hud)
	_line=_text("",Rect2(62,93,730,40),24,DIM,_hud)
	_btn("View","V   /   Vue",Rect2(998,36,207,82),_elevate,Color.WHITE,_hud)
	_btn("Map","M   /   Plan",Rect2(1222,36,256,82),_map,GOLD,_hud)
	_btn("Exit","Débarquer",Rect2(1495,36,380,82),closed.emit,Color.WHITE,_hud)
	_button=_btn("Use","",Rect2(597,829,726,94),_interact,GOLD,_hud)
	_block(Rect2(36,967,1848,78),INK,_hud)
	_hint=_text("",Rect2(61,967,1798,78),26,Color.WHITE,_hud)
	_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER


func _clear() -> void:
	for child in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	_focus=null
	_hud.hide()
	_sheet.show()


func _close() -> void:
	if _page=="team": _build()
	_page=""
	_pending=""
	_exterior=false
	_clear()
	_sheet.hide()
	_hud.show()
	_refresh()


func _header(title: String,sub: String) -> void:
	_clear()
	_block(Rect2(0,0,1920,1080),Color("03091889"))
	_block(Rect2(180,97,1560,891),INK)
	_block(Rect2(180,97,1560,6),Fleet.PAINTS[_ship.paint].color)
	_text(title,Rect2(242,140,1100,74),39,CYAN)
	_text(sub,Rect2(242,225,1430,82),26,DIM)
	_block(Rect2(242,324,1437,3),Color("305172"))
	_btn("Back","‹   Retour à bord",Rect2(1358,133,322,83),_close)
	_focus=null


func _map() -> void:
	_page="plan"
	_header("PLAN    /    "+String(Fleet.HULLS[_ship.model].name).to_upper(),"Sélectionnez une pièce. Le pilote suivra le chemin jusqu’au cercle doré.")
	for i in 8:
		var x:=240+(i%4)*364
		var y:=362 if i<4 else 656
		var title:="%02d    /    %d m\n%s"%[i+1,ceili(at.distance_to(deck.stations[i])),Interior.ROOM[i]]
		_btn("Room%d"%i,title,Rect2(x,y,347,171),_go.bind(deck.stations[i],i),GOLD if i==near else CYAN)
	_text("COURSIVE    /    08",Rect2(245,547,1430,90),24,DIM).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_text("Depuis le cockpit, rejoignez une escale, les Terres libres ou le championnat. L’atelier et la soute ouvrent le chantier de restauration.",Rect2(242,854,1427,93),24)
	_focus.grab_focus()


func _interact() -> void:
	if near<0: return
	_tip=false
	route.clear()
	_target = -1
	_message=""
	_pending=""
	_show_room(["bench","nav","orbit","bay","cabin","crew","rivals","hold"][near])


func _show_room(page: String) -> void:
	_page=page
	_pending=""
	_message=""
	_draw_page()


func _draw_page() -> void:
	match _page:
		"bench": _bench()
		"nav": _navigation()
		"orbit": _view_orbit()
		"bay": _berths()
		"cabin": _cabin()
		"crew": _mess()
		"rivals": _tactical()
		"hold": _manifest()
		"fleet": _fleet()
		"team":
			_clear()
			var panel:=TeamUI.new()
			if near==4: panel._page=2
			_sheet.add_child(panel)
			panel.closed.connect(_close)
			return
	if _message!="": _text(_message,Rect2(243,899,1429,66),23,GOLD)
	if _focus and _focus.disabled:
		for item in _sheet.get_children():
			if item is Button and item.name!="Back" and not (item as Button).disabled:
				_focus=item as Button
				break
	if _focus and not _focus.disabled: _focus.grab_focus()
	elif _sheet.has_node("Back"): (_sheet.get_node("Back") as Button).grab_focus()


func _act(action: String,id: String) -> void:
	var cost:=Fleet.price(_ship,action,id)
	if cost>0 and _pending!=id:
		_pending=id
		_message="Validez une seconde fois pour payer %d CR. Solde après achat    •    %d CR"%[cost,int(_save.profile.credits)-cost]
	elif _save.manage_ship(action,id):
		_pending=""
		_message="Modification enregistrée."
		if action=="talk":
			_tip=false
			_ship=Fleet.read(_save.profile.ship)
			_message="Nouvelle étape partagée avec l’équipage."
		else:
			_build()
		if action=="exhibit":
			_message="Exposition mise à jour. Revenez dans la soute pour voir votre machine."
		_bed=mini(_bed,Fleet.berths(_ship)-1)
	else:
		_pending=""
		_message="Enregistrement impossible. Les crédits et les équipements sont conservés."
	_draw_page()


func _bench() -> void:
	var craft:=String(_save.profile.selected_chassis)
	var chassis:=GameDatabase.get_chassis(craft)
	var kit:=_save.get_loadout(craft)
	_header("ATELIER    /    "+String(chassis.name).to_upper(),chassis.ability_description)
	for i in 3:
		var slot:=String(["core","mobility","utility"][i])
		var item:=GameDatabase.get_module_option(slot,kit[slot])
		var y:=364+i*98
		_block(Rect2(242,y,1436,85),Color("17344c"))
		_text(GameDatabase.get_module_slot(slot).name,Rect2(264,y,347,85),25,CYAN)
		_text(item.name,Rect2(640,y,632,85),27)
		_text("%d unités"%int(item.power_draw),Rect2(1320,y,329,85),25,GOLD)
	_text("L’atelier du châssis conserve vos plans. Le chantier permet de remettre les épaves en état.",Rect2(242,657,1428,87),25,DIM)
	_btn("Garage","Régler mon mécha",Rect2(242,777,696,95),garage_requested.emit.bind(at),CYAN)
	_btn("Salvage","Restaurer une épave",Rect2(963,777,711,95),salvage_requested.emit.bind(at),GOLD)


func _navigation() -> void:
	_header("COCKPIT    /    TABLE DE NAVIGATION","Sélectionnez une escale pour y voyager gratuitement. À l’arrivée, restez à bord ou débarquez au quai.")
	for i in Ports.PORTS.size():
		var id:=String(Ports.PORTS.keys()[i])
		var port:=Ports.get_port(id)
		var here: bool = id==_save.profile.port_id
		var text:=("•   " if here else "")+String(port.name)+"\n"+String(port.site)
		var b:=_btn("Port%d"%i,text,Rect2(242+(i%4)*363,362+floori(i/4.0)*156,346,139),_travel.bind(id),GOLD if here else port.color)
		b.disabled=here
	_text("Votre escale   /   "+String(Ports.PORTS[_save.profile.port_id].name)+"    •    "+Ports.specialty(Ports.get_port(_save.profile.port_id)),Rect2(242,672,1430,80),25,DIM)
	_btn("Weekend","Week-end de compétition",Rect2(242,773,492,98),weekend_requested.emit,GOLD)
	_btn("Expedition","Terres libres",Rect2(750,773,453,98),frontier_requested.emit.bind(at),CYAN)
	_btn("Disembark","Débarquer ici",Rect2(1219,773,459,98),closed.emit,Color.WHITE)


func _travel(id: String) -> void:
	if id==_save.profile.port_id or id not in Ports.PORTS or _flight>=0: return
	if not _save.choose_port(id):
		_message="Voyage annulé. Enregistrement de l’escale impossible."
		_draw_page()
		return
	_flight=0.0
	_changed=false
	_view_orbit()
	if _quiet: _finish_flight()


func _view_orbit() -> void:
	_clear()
	_exterior=true
	camera.position=Vector3(-1,4.0,-25)
	camera.look_at(Vector3(-2,0,-43))
	camera.fov=52
	deck.orbit.advance(0,true,_flight)
	var flying:=_flight>=0
	var destination:=String(Ports.PORTS[_save.profile.port_id].name)
	_block(Rect2(38,42,820,128),INK)
	_text(("CAP SUR " if flying else "ORBITE    /    ")+destination.to_upper(),Rect2(64,53,741,53),36,CYAN)
	_text(String(Fleet.HULLS[_ship.model].name)+"   •   "+String(Fleet.PAINTS[_ship.paint].name),Rect2(64,110,740,52),25)
	_btn("Back","Arriver" if flying else "‹   Retour à bord",Rect2(1510,43,361,87),_finish_flight if flying else _close,GOLD)
	if not flying:
		_btn("Shipyard","Chantier naval",Rect2(44,919,400,104),_shipyard,CYAN)
		_text(Fleet.HULLS[_ship.model].shape,Rect2(480,918,1220,106),27,DIM)
	_focus.grab_focus()


func _finish_flight() -> void:
	if _flight<0: return
	_flight = -1
	_changed=false
	_build()
	at=deck.stations[1]
	_message="Arrivée à "+String(Ports.PORTS[_save.profile.port_id].name)+". Débarquez pour rejoindre le paddock."
	_close()


func _shipyard() -> void:
	_exterior=false
	_refresh()
	_show_room("fleet")


func _fleet() -> void:
	_header("CHANTIER NAVAL    /    %d CR"%int(_save.profile.credits),"Le parc conserve toutes les coques acquises. Les extensions suivent votre flotte. Les livrées sont gratuites.")
	for i in Fleet.HULLS.size():
		var id:=String(Fleet.HULLS.keys()[i])
		var hull: Dictionary=Fleet.HULLS[id]
		var owned: bool=id in _ship.owned
		var cost:=Fleet.price(_ship,"model",id)
		var tag:="En service" if id==_ship.model else ("Choisir" if owned else ("Payer " if _pending==id else "")+str(cost)+" CR")
		var x:=242+i*486
		var title:="%s   /   %d places\n%s"%[hull.name,int(hull.berths)+int("gallery" in _ship.kits),tag]
		var b:=_btn("Model%d"%i,title,Rect2(x,344,463,114),_act.bind("model",id),GOLD if _pending==id else CYAN)
		b.disabled=id==_ship.model or int(_save.profile.credits)<cost
		_text(hull.shape,Rect2(x+8,461,450,69),22,DIM)
	for i in Fleet.EXTENSIONS.size():
		var id:=String(Fleet.EXTENSIONS.keys()[i])
		var kit: Dictionary=Fleet.EXTENSIONS[id]
		var y:=539+i*99
		var tag:="Installé" if id in _ship.kits else ("Payer " if _pending==id else "")+str(kit.price)+" CR"
		var b:=_btn("Kit%d"%i,String(kit.name)+"    /    "+tag,Rect2(242,y,647,87),_act.bind("kit",id),GOLD if _pending==id else Color.WHITE,_sheet,24)
		b.disabled=id in _ship.kits or int(_save.profile.credits)<int(kit.price)
		_text(kit.detail,Rect2(915,y,754,84),23,DIM)
	for i in Fleet.PAINTS.size():
		var id:=String(Fleet.PAINTS.keys()[i])
		var paint: Dictionary=Fleet.PAINTS[id]
		_btn("Paint%d"%i,paint.name,Rect2(242+i*270,777,257,95),_act.bind("paint",id),paint.color).disabled=id==_ship.paint
	_btn("Preview","Voir en orbite",Rect2(1327,777,350,95),_show_room.bind("orbit"),GOLD)
	if _pending!="":
		for item: Node in _sheet.get_children():
			if item is Button and (item as Button).text.contains("Payer"): _focus=item as Button


func _dock_slot(i: int) -> void:
	_bed=i
	_message=""
	_draw_page()


func _pick_chassis(id: String) -> void:
	if not _save.select_chassis(id):
		_message="La sélection n’a pas pu être enregistrée."
		_draw_page()
		return
	pilot.queue_free()
	pilot=Pilot.new()
	add_child(pilot)
	_dress()
	_build()
	_message="Châssis sélectionné pour la prochaine sortie."
	_close()


func _inspect_slot() -> void:
	_close()
	_go(Vector2(20.25+_bed*4,-9.6))


func _berths() -> void:
	var places:=Fleet.berths(_ship)
	var current:=String(_ship.lineup[_bed])
	var chassis:=GameDatabase.get_chassis(current)
	_header("HANGAR    /    %d EMPLACEMENTS"%places,"Choisissez une place puis un châssis. Si un autre emplacement le contient déjà, les deux machines sont échangées.")
	for i in places:
		var w:=floori(1452.0/places)
		var tag:="%02d\n%s"%[i+1,GameDatabase.get_chassis(_ship.lineup[i]).name]
		_btn("Berth%d"%i,tag,Rect2(242+i*w,355,w-14,110),_dock_slot.bind(i),GOLD if i==_bed else DIM,_sheet,24)
	var machines:=GameDatabase.get_all_chassis()
	for i in machines.size():
		var id:=String(machines[i].id)
		var x:=242+(i%5)*291
		_btn("Machine%d"%i,machines[i].name,Rect2(x,496+floori(i/5.0)*91,274,79),_act.bind("berth",str(_bed)+"/"+id),CYAN if id!=current else GOLD,_sheet,23).disabled=id==current
	_text("%s   /   %s    •    Mécha actif    /    %s"%[chassis.name,chassis.ability,GameDatabase.get_chassis(_save.profile.selected_chassis).name],Rect2(242,677,1435,80),25,DIM)
	_btn("Inspect","Voir de près",Rect2(242,773,460,98),_inspect_slot,CYAN)
	_btn("Select","Choisir pour la course",Rect2(717,773,486,98),_pick_chassis.bind(current),GOLD).disabled=current==_save.profile.selected_chassis
	_btn("Shipyard","Chantier naval",Rect2(1218,773,461,98),_show_room.bind("fleet"))


func _cabin() -> void:
	_header("CABINE    /    "+String(_save.profile.pilot_name).to_upper(),"Les couleurs de la cabine sont indépendantes de la coque. Chaque escale visitée débloque une planète miniature.")
	for i in Fleet.CABINS.size():
		var id:=String(Fleet.CABINS.keys()[i])
		var decor: Dictionary=Fleet.CABINS[id]
		_btn("Decor%d"%i,decor.name,Rect2(242+i*486,358,463,93),_act.bind("decor",id),decor.color).disabled=id==_ship.decor
	_text("SOUVENIRS DE VOYAGE    /    %d SUR 8"%Array(_ship.visited).size(),Rect2(242,471,1430,72),24,CYAN)
	for i in Ports.PORTS.size():
		var id:=String(Ports.PORTS.keys()[i])
		var port:=Ports.get_port(id)
		var b:=_btn("Globe%d"%i,("•   " if id==_ship.souvenir else "")+str(port.name),Rect2(242+(i%4)*363,546+floori(i/4.0)*91,346,81),_act.bind("souvenir",id),port.color)
		b.disabled=id not in _ship.visited or id==_ship.souvenir
	_text("Vitrine    /    "+Team.award_name(_save.profile.team.display),Rect2(242,738,851,110),24,DIM)
	_btn("Team","Choisir une coupe",Rect2(1131,757,541,94),_show_room.bind("team"),GOLD)


func _conversation(id: String) -> void:
	_worker=id
	_tip=false
	_message=""
	_draw_page()


func _tip_toggle() -> void:
	_tip=not _tip
	_message=""
	_draw_page()


func _mess() -> void:
	var port:=String(_save.profile.port_id)
	var roster:=["noor"]+Array(_save.profile.team.active)
	if _worker not in roster: _worker="noor"
	_header("ÉQUIPAGE    /    SALON COMMUN","Partagez une étape dans chaque escale avec les spécialistes en service. Les souvenirs de voyage restent acquis en réserve.")
	for i in roster.size():
		var id:=String(roster[i])
		var nameplate:="Noor   /   Ingénieure" if id=="noor" else "%s   /   %s"%[Team.CREW[id].name,Team.CREW[id].role]
		_btn("Crew%d"%i,nameplate,Rect2(242+i*486,352,463,92),_conversation.bind(id),GOLD if id==_worker else CYAN,_sheet,23)
	var memories: Array=Dictionary(_ship.crew_log).get(_worker,[])
	var rank:="Collègues" if memories.size()<3 else ("Habitués" if memories.size()<6 else "Complices")
	var shared: bool=port in memories
	_text("%s    /    %d escales partagées sur 8"%[rank,memories.size()],Rect2(242,479,1430,68),30,CYAN)
	var advice: String
	var show_track:=_tip or (_worker=="noor" and not shared)
	if show_track:
		var marker:=int(Changes.SITES[port].at[0])
		advice="Sur le tracé principal, repère le portique à %d m sur la %s. "%[absi(marker),"gauche" if marker<0 else "droite"]+TRACK_TIPS[port]
	elif _worker=="noor":
		advice="Pour l’atelier, passe chez %s. %s. %s tient la casse."%[Ports.PORTS[port].vendor,Ports.specialty(Ports.get_port(port)),Ports.PORTS[port].breaker]
	else:
		advice=Team.CREW[_worker].advice
	_text("« "+advice+" »",Rect2(242,555,1425,163),29)
	_btn("Talk","Étape déjà partagée" if shared else "Partager cette étape",Rect2(242,767,534,104),_act.bind("talk",_worker+"/"+port),GOLD).disabled=shared
	_btn("Tip",("Adresses locales" if _worker=="noor" else "Conseil métier") if _tip else "Repère en piste",Rect2(793,767,417,104),_tip_toggle).disabled=_worker=="noor" and not shared
	_btn("Team","Gérer l’écurie",Rect2(1227,767,452,104),_show_room.bind("team"),CYAN)


func _study(id: String) -> void:
	_rival=id
	_draw_page()


func _tactical() -> void:
	var visits: Dictionary=_save.profile.dock_visit
	var positions: Dictionary=visits.get("positions",{})
	var pilot_info:=GameDatabase.get_pilot(_rival)
	var chassis:=GameDatabase.get_chassis(Run.MACHINES[_rival])
	var trust: Dictionary=_save.profile.paddock_rivals[_rival]
	_header("SALLE TACTIQUE    /    FICHES PILOTES","Les statistiques décrivent les châssis de série. Les places sont celles du dernier classement enregistré à cette escale.")
	for i in Run.RIVALS.size():
		var id:=String(Run.RIVALS[i])
		var other:=GameDatabase.get_pilot(id)
		_btn("Study%d"%i,("•   " if id==_rival else "")+str(other.name),Rect2(242+i*486,365,466,89),_study.bind(id),Color(other.paint))
	_text("%s    /    %s    /    Confiance %d sur 4"%[pilot_info.team,chassis.name,Array(trust.cleared).size()],Rect2(242,474,1428,62),27,GOLD)
	var place:="Sans résultat local"
	if positions.has(_rival): place="Dernière place   •   %d"%int(positions[_rival])
	var challenge:="Prêt disponible" if Run.unlocked(trust,"loan") else "Prêt verrouillé"
	if Run.unlocked(trust,"rematch"): challenge+="    •    Revanche disponible"
	_text(place+"    /    "+challenge,Rect2(242,553,1429,58),24,DIM)
	var yours:=GameDatabase.get_chassis(_save.profile.selected_chassis)
	for i in 3:
		var k:=String(["speed","handling","armor"][i])
		var value:=int(chassis.stats[k])
		var x:=242+i*485
		_text("%s    %d    /    Vous   %d"%[["Pointe","Maniabilité","Blindage"][i],value,yours.stats[k]],Rect2(x,634,465,65),24)
		_block(Rect2(x,707,439,12),Color("2b3c58"))
		_block(Rect2(x,707,4.39*value,12),Color(pilot_info.paint))
	_text(RIVAL_TIPS[_rival],Rect2(242,759,1426,112),29,CYAN)


func _manifest() -> void:
	_header("SOUTE    /    COLLECTION","Choisissez une machine restaurée à exposer. Les carcasses en chantier restent accessibles au banc de restauration.")
	var keys:=Dictionary(_salvage.hulls).keys()
	for i in keys.size():
		var id:=String(keys[i])
		var row: Dictionary=_salvage.hulls[id]
		var status:="Exposée" if id==_display else ("Exposer" if row.ready else "Chantier %d/5"%row.progress)
		var b:=_btn("Hull%d"%i,String(row.title)+"    /    "+status,Rect2(242+(i%2)*728,351+floori(i/2.0)*92,708,82),_act.bind("exhibit",id),GOLD if row.ready else DIM,_sheet,24)
		b.disabled=not row.ready or id==_display
	if keys.is_empty():
		_text("Aucune épave à bord. Partez à la casse pour inspecter les carcasses de ce monde.",Rect2(242,381,1383,185),33)
	var cargo:=PackedStringArray()
	for id: String in _salvage.parts: cargo.append("%s   %d"%[id,_salvage.parts[id]])
	_text("    /    ".join(cargo),Rect2(242,717,1430,78),24,CYAN)
	_btn("Salvage","Ouvrir le chantier de restauration",Rect2(242,803,1435,85),salvage_requested.emit.bind(at),GOLD)
