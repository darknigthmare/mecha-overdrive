extends Control
signal closed
signal salvage_requested

const Course := preload("res://scripts/world/town_course.gd")
const Tape := Course.Tape
const RATES := [1.0,0.5,0.25]
const Telemetry := preload("res://scripts/ui/town_telemetry.gd")
const CONTROLS := ["race_left","race_right","race_drift","race_brake","race_boost"]
const Square := preload("res://scripts/world/town_square.gd")
const Life := preload("res://scripts/data/town_life.gd")
const Arcade := preload("res://scripts/ui/town_arcade.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const DARK := Color("071727f5")
const Visor := preload("res://scripts/ui/visor_hud.gd")
const TEAL := Visor.ICE
const GOLD := Visor.AMBER
const STATUS := Color("b8cce1")
const RAD := 0.39

var _course: Course
var _film: Tape
var _rate := 0
var _scrub: HSlider
var _scrubbing := -1
var _play_button: Button
var _readout: Label
var _moment: Label
var _telemetry: Telemetry
var _held := {}
var _touches := {}
var _scars := Node3D.new()
var _street_beacons: Node3D
var _street_markers: Array[Vector2]
var _paused := false
var square := Square.new()
var at := Square.ENTRANCE+Vector2.UP*1.6
var pilot := Square.Pilot.new()
var camera := Camera3D.new()
var _grid := AStarGrid2D.new()
var _path := PackedVector2Array()
var _step := 0
var _target := -1
var _near := -1
var _hud := Control.new()
var _visor := Visor.new()
var _overlay := Control.new()
var _status: Label
var _banner: Label
var _balance: Label
var _prompt: Button
var _flag: Node3D
var _time := 0.0
var _high := false
var _shoulder := preload("res://scripts/visual/walk_camera.gd").new()
var _quiet := false
var _large := false
var _arcade: Arcade
var _watching := false
var _pick := -1
var _ticker: Label
var _follow := false
var _notice := ""
var _message := ""
var _action_count := 0
var _first: Button
var _id := ""
var _life: Dictionary
var _region: Array
@onready var _save := get_node("/root/SaveSystem") as SaveSystemService

func _ready() -> void:
	name = "Ville"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.create_theme(_save.profile.settings)
	_id = _save.profile.port_id
	_region = Life.CITIES[_id]
	var town := Life.read(_save.profile.get("town"))
	_life = Life.day(Dictionary(town.visits).get(_id))
	_quiet = bool(Dictionary(_save.profile.settings).get("reduced_motion",false))
	_large = bool(Dictionary(_save.profile.settings).get("large_text",false))
	add_child(square)
	square.build(Ports.get_port(_id),_quiet,_life.night)
	square._sun.shadow_enabled = bool(Dictionary(_save.profile.settings).get("dynamic_shadows",false))
	square._sun.directional_shadow_max_distance = 42
	square._sun.shadow_opacity = 0.66
	var route := Course.Race.new(square.port.index)
	_street_markers = route.stops
	_street_beacons = Course.survey(route,square)
	square.add_child(_scars)
	add_child(pilot)
	var craft := String(_save.profile.selected_chassis)
	var style := Style.for_chassis(_save.profile,craft)
	pilot.fit(style.pilot,style.suit,Color(_save.profile.paints[craft]),_quiet)
	_badge(town.equipped)
	add_child(camera)
	camera.current = true
	camera.far = 260
	_routes()
	for layer: Control in [_hud,_overlay]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		layer.mouse_filter = MOUSE_FILTER_IGNORE
	_overlay.hide()
	_visor.mount(_hud,_save.profile.settings,square.port.color)
	_banner = _label(_hud,"",Rect2(135,37,560,54),27,Visor.WHITE)
	_balance = _label(_hud,"",Rect2(135,85,550,43),24,TEAL)
	_btn(_hud,"Street","Circuit",Rect2(863,31,218,85),_street_menu,GOLD)
	_btn(_hud,"View","Vue",Rect2(1100,31,217,85),_elevate)
	_btn(_hud,"Map","Plan",Rect2(1332,31,240,85),_map,GOLD)
	_btn(_hud,"Hangar","Retour au hangar",Rect2(1588,31,296,85),closed.emit)
	_prompt = _btn(_hud,"Use","",Rect2(630,813,660,98),_enter,GOLD)
	_status = _label(_hud,"",Rect2(67,960,1780,82),25,Color.WHITE)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_refresh()

func _badge(id: String) -> void:
	if _flag:
		_flag.free()
		_flag = null
	if id=="" or not Life.CITIES.has(id): return
	var flag := Square.Batch.new()
	var tint: Color = Ports.PORTS[id].color
	flag.piston(Vector3(0.20,1.94,0.31),0.022,1.43,Color.WHITE)
	for j in 3:
		flag.box(Vector3(0.35+j*0.17,2.50,0.31),Vector3(0.17,0.28-j*0.065,0.045),GOLD if j==1 else tint)
	_flag = flag.mount(pilot,"Fanion",Square.Batch.coating(true))

func _routes() -> void:
	_grid.region = Rect2i(-95,-47,191,119)
	_grid.cell_size = Vector2(0.5,0.5)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for rect: Rect2 in square.obstacles:
		var padded := rect.grow(RAD+0.12)
		var lo := Vector2i((padded.position*2.0).ceil())
		var hi := Vector2i((padded.end*2.0).floor())
		_grid.fill_solid_region(Rect2i(lo,hi-lo+Vector2i.ONE))

func _cell(p: Vector2) -> Vector2i:
	var c := Vector2i((p*2.0).round()).clamp(_grid.region.position,_grid.region.end-Vector2i.ONE)
	if not _grid.is_point_solid(c): return c
	var best := INF
	var point := c
	for dx in range(-10,11):
		for dy in range(-16,17):
			var k := c+Vector2i(dx,dy)
			var cost := Vector2(k).distance_squared_to(p*2.0)
			if cost<best and _grid.is_in_boundsv(k) and not _grid.is_point_solid(k):
				point = k
				best = cost
	return point

func _walkable(p: Vector2) -> bool:
	if not Square.BOUNDS.grow(-RAD).has_point(p): return false
	for rect: Rect2 in square.obstacles:
		if rect.grow(RAD).has_point(p): return false
	return true

func _go(point: Vector2,index := -1) -> void:
	_hide()
	_path = _grid.get_point_path(_cell(at),_cell(point))
	_step = 0
	_target = index if not _path.is_empty() else -1

func _walk(axis: Vector2,dt: float,run: bool) -> void:
	var before := at
	if axis.length_squared()>0.05:
		_path.clear()
		_target = -1
		var delta := axis.limit_length()*dt*(8.1 if run else 5.2)
		var pieces := maxi(1,ceili(delta.length()/0.18))
		for j in pieces:
			var shift := delta/pieces
			if _walkable(at+Vector2(shift.x,0)): at.x+=shift.x
			if _walkable(at+Vector2(0,shift.y)): at.y+=shift.y
	elif _step<_path.size():
		var length := dt*7.2
		while _step<_path.size() and length>0.0:
			var next := at.move_toward(_path[_step],length)
			if not _walkable(next):
				_path.clear()
				break
			length -= next.distance_to(at)
			at = next
			if at.distance_squared_to(_path[_step])<0.00001: _step+=1
			else: break
		if _step>=_path.size():
			_path.clear()
			_target = -1
			pilot.rotation.y = 0
	pilot.pose(at-before,at.distance_to(before),_time)

func _process(delta: float) -> void:
	var dt := minf(0.12,delta)
	_time+=dt
	if _course:
		_run_street(dt)
		return
	if _watching:
		_watch(dt)
		return
	if _overlay.visible: return
	var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var keys := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z)))
	_walk(_shoulder.motion(keys if keys!=Vector2.ZERO else axis,dt),dt,Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("race_boost"))
	square.advance(dt,at,_target==9 or _near==9)
	_refresh()

func _refresh() -> void:
	pilot.position = Vector3(at.x,0.06,at.y)
	camera.fov = 53.0
	var deep := 1.0-smoothstep(-20.0,-11.0,at.y)
	var aim := pilot.position + Vector3(0,0.84,-2.36-6.0*deep)
	camera.position = pilot.position + (Vector3(0,25.0,6.3) if _high else Vector3(0,8.35,10.12))
	camera.look_at(aim)
	if _shoulder.active:
		for house in square.houses: house.show()
		_shoulder.frame(camera,pilot.position,Square.BOUNDS,square.obstacles)
	_near = -1
	var closest := 2.45
	for i in square.positions.size():
		var d := at.distance_to(square.positions[i])
		if d<closest:
			closest = d
			_near = i
	var goal := -1
	if _near<0:
		for i in _street_markers.size():
			if _street_markers[i].distance_to(at)<2.05:
				_near = 11
				goal = i
				break
	_banner.text = "%s   /   %s" % [String(square.port.name).to_upper(),String(_region[0]).to_upper()]
	_balance.text = "%s    •    %d CR" % ["Nuit" if _life.night else "Jour",_save.profile.credits]
	_prompt.visible = _near>=0 and _path.is_empty()
	var contact := at
	if _prompt.visible:
		_prompt.text = "Circuit urbain" if _near==11 else String(Life.PLACES[_near])
		_prompt.accessibility_name = _prompt.text
		contact = _street_markers[goal] if _near==11 else square.positions[_near]
	_visor.guide(camera,pilot.position,_path,_step,_prompt,contact)
	if _target>=0: _status.text = "Vers %s    /    %d m    •    Direction pour reprendre la main" % [Life.PLACES[_target],ceili(at.distance_to(square.positions[_target]))]
	elif _near==11 and _prompt.visible:
		var notes := Course.Race.SCHEDULE[int(square.port.index)] as Array
		if goal<2:
			_status.text = "Recharge %s    /    %s en course    •    Ouvrez la grille pour courir" % ["de la galerie" if goal==0 else "du départ","Gauche" if notes[1+goal]<0 else "Droite"]
		else:
			_status.text = "Virage %d    /    %s    •    Restez à la corde, loin des stries orange." % [goal-1,notes[5]]
	elif _prompt.visible: _status.text = "Touchez la commande ambre ou validez pour interagir"
	elif _shoulder.active: _status.text = "Glissez ou utilisez J et L pour regarder autour de vous    •    Changez de vue pour sortir"
	else: _status.text = "Touchez le sol ou utilisez les flèches    •    Maj pour courir"

func _gui_input(event: InputEvent) -> void:
	if _overlay.visible: return
	if _shoulder.handle(event):
		accept_event()
		return
	var mouse := event as InputEventMouseButton
	if mouse and mouse.pressed!=_shoulder.active and mouse.button_index==MOUSE_BUTTON_LEFT:
		var pos: Vector2 = mouse.position
		var hit: Variant = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))
		if hit!=null: _go(Vector2(hit.x,hit.z))
		accept_event()

func _input(event: InputEvent) -> void:
	if _course:
		if _course.replaying: _film_event(event)
		else: _street_event(event)
		return
	var key := event as InputEventKey
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _overlay.visible: _hide()
		else: closed.emit()
		return
	if _overlay.visible:
		if _arcade and _arcade.game=="clock" and (event.is_action_pressed("ui_accept") or event.is_action_pressed("race_item")):
			_arcade.fire()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("race_item") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _prompt.visible: _enter()
		else: _map()
	elif event.is_action_pressed("race_camera"):
		_elevate()
		get_viewport().set_input_as_handled()
	elif (key and key.pressed and not key.echo and key.keycode==KEY_M) or event.is_action_pressed("ui_select") or event.is_action_pressed("race_map"):
		_map()
		get_viewport().set_input_as_handled()

func _elevate() -> void:
	_high = _shoulder.cycle(_high)
	(_hud.get_node("View") as Button).text = "Proche" if _shoulder.active else ("Haut" if _high else "Vue")
	square.advance(0.0,at,true)
	_refresh()

func _put(parent: Control,node: Control,r: Rect2) -> void:
	parent.add_child(node)
	node.position = r.position
	node.size = r.size

func _box(parent: Control,r: Rect2,tint := DARK) -> void:
	var box := ColorRect.new()
	box.color = tint
	box.mouse_filter = MOUSE_FILTER_IGNORE
	_put(parent,box,r)

func _label(parent: Control,words: String,r: Rect2,px: int,tint := Color.WHITE) -> Label:
	var line := Label.new()
	line.clip_text = true
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size",px+(3 if _large else 0))
	line.add_theme_color_override("font_color",tint)
	_put(parent,line,r)
	line.text = words
	return line

func _btn(parent: Control,id: String,words: String,r: Rect2,action: Callable,tint := Color.WHITE) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = words
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size",28 if _large else 26)
	btn.add_theme_color_override("font_color",tint)
	if parent==_hud: btn.focus_mode = Control.FOCUS_NONE
	if action.is_valid(): btn.pressed.connect(action)
	_put(parent,btn,r)
	_visor.skin(btn,_save.profile.settings,parent==_hud or id in CONTROLS or id in ["StreetView","PauseStreet"],tint)
	return btn

func _clear() -> void:
	_arcade = null
	_first = null
	_action_count = 0
	for child in _overlay.get_children():
		_overlay.remove_child(child)
		child.queue_free()

func _hide() -> void:
	_clear()
	_message = ""
	_notice = ""
	_overlay.hide()
	_hud.show()
	if _watching:
		_watching = false
		for racer in square.arena.racers: racer.set_process(false)
	_refresh()

func _sheet(title: String) -> void:
	_clear()
	_overlay.show()
	_hud.hide()
	_box(_overlay,Rect2(0,0,1920,1080),Color("04091692"))
	Visor.sheet(_overlay,Rect2(216,92,1488,896),_visor.contrast)
	_label(_overlay,title,Rect2(277,136,1084,76),39,TEAL)
	_btn(_overlay,"Close","‹   Retour",Rect2(1390,132,258,84),_hide)
	_box(_overlay,Rect2(276,251,1370,2),Color("3d586f"))

func _map() -> void:
	_sheet("%s    /    PLAN" % String(_region[0]).to_upper())
	var owned := 0
	for visit: Dictionary in Dictionary(Dictionary(_save.profile.get("town",{})).get("visits",{})).values():
		if visit.pennant: owned+=1
	_label(_overlay,"SOUVENIRS   %d / 8    •    %d CR    /    Touchez une adresse pour vous y rendre à pied." % [owned,_save.profile.credits],Rect2(280,268,1360,66),24,STATUS)
	for i in Life.PLACES.size():
		var p := square.positions[i]
		var point := Rect2(277+(i%3)*461,361+floori(i/3.0)*141,442,119)
		var text := "%s\n%d m" % [Life.PLACES[i],ceili(p.distance_to(at))]
		var button := _btn(_overlay,"Address%d"%i,text,point,_go.bind(p,i),GOLD if i in [3,8] else Color.WHITE)
		if i==0: button.grab_focus()
	_btn(_overlay,"Urban","Circuit urbain",Rect2(1199,784,442,119),_street_menu,GOLD)

func _enter() -> void:
	if _near<0: return
	if _near==11:
		_street_menu()
		return
	if _near==10:
		closed.emit()
		return
	_path.clear()
	_target = -1
	_place(_near)

func _option(id: String,title: String,cb: Callable,tint := Color.WHITE) -> void:
	var r := Rect2(277+(_action_count%2)*694,622+floori(_action_count/2.0)*108,675,94)
	var btn := _btn(_overlay,id,title,r,cb,tint)
	if not _first: _first = btn
	_action_count+=1

func _write(action: String,value := 0,place := 0) -> bool:
	var next := Life.change(_save.profile.get("town",{}),_id,_save.profile.credits,action,value,place)
	if next.is_empty():
		_notice = "Opération indisponible. Vérifiez le solde et les conditions du contrat."
		return false
	var previous := _save.profile.duplicate(true)
	_save.profile.town = next.town
	_save.profile.credits = next.credits
	if not _save._commit_profile(previous):
		_notice = "Sauvegarde impossible. La transaction a été annulée."
		return false
	_life = _save.profile.town.visits[_id]
	square.lighting(_life.night)
	_badge(_save.profile.town.equipped)
	return true

func _action(op: String,value: int,words: String) -> void:
	_notice = ""
	if _write(op,value): _notice = words
	_message = ""
	_place(_near)

func _say(words: String) -> void:
	_message = words
	_notice = ""
	_place(_near)

func _race_news() -> String:
	var story: Dictionary = _save.profile.get("weekend",{})
	var last: Dictionary = story.get("last",{})
	if last.is_empty(): return "Les journalistes attendent votre première arrivée du week-end."
	var id := String(last.get("track",""))
	var where := String(Ports.PORTS[id].name) if Ports.PORTS.has(id) else "la Ligue"
	var position_text := "Arrivée P%d" % last.place if int(last.get("place",0))>0 else "Abandon"
	return "%s    •    Départ P%d    /    %s    /    %d points au classement" % [where,last.get("qual",0),position_text,story.get("points",0)]

func _place(index: int) -> void:
	_sheet(String(Life.PLACES[index]).to_upper()+"    /    "+String(square.port.name).to_upper())
	var public_id := String(_region[2])
	var star := GameDatabase.get_pilot(public_id)
	var story: Dictionary = _save.profile.get("weekend",{})
	var fame := int(story.get("fame",0))
	var title := ""
	var copy := ""
	var note := ""
	match index:
		0:
			title = "À la table de "+String(star.name)
			copy = "Le plat de l’escale, %s. %s" % [_region[1],_region[3]]
			note = "Remise du comptoir obtenue." if _life.table else "Le repas de bienvenue donne 15 CR de remise chez le marchand ambulant."
			if not _life.table: _option("Meal","Partager le repas",_action.bind("table",0,"Le marchand vous garde une remise de 15 CR."),GOLD)
			_option("Talk","Parler de la prochaine course",_say.bind(String(star.name)+"    /    "+[
				"J’ouvre la grille quand j’ai le champ libre. Si quelqu’un est devant, je garde la poussée pour sa sortie.",
				"Conserve de la vitesse avant les chevrons. Mon châssis glisse vite sur la bordure.",
				"Si je roule sur une seule chenille, je coupe le boost avant les stands."
			][square.arena.DRIVERS.find(public_id)]))
			_option("Report","Écouter le bulletin de la ligue",_say.bind(_race_news()))
		1:
			title = "Chambre avec vue sur les gradins"
			copy = "Il fait %s à %s. Votre chambre est offerte pendant la réunion. Passez la nuit ou attendez le soir pour voir le marché clandestin." % ["nuit" if _life.night else "jour",_region[0]]
			note = "L’heure reste propre à cette ville et ne fait avancer aucune compétition."
			_option("Rest","Dormir jusqu’à l’aube" if _life.night else "Attendre la nuit",_action.bind("rest",0,"Les lumières de la rue ont changé."),GOLD)
			_option("Market","Rejoindre le marché",_go.bind(square.positions[2],2))
		2:
			title = "L’arrière-boutique de "+String(square.port.breaker)
			if not _life.night:
				copy = "Les étals clandestins ouvrent après le coucher du soleil. Prenez une chambre à l’hôtel pour revenir à la nuit tombée."
				_option("Hotel","Rejoindre l’hôtel",_go.bind(square.positions[1],1),GOLD)
			else:
				copy = "Un lot de châssis a rejoint le quai. Demandez un transfert à la casse pour inspecter les épaves et les démonter."
				_option("Salvage","Consulter les épaves",salvage_requested.emit,GOLD)
			_option("Peddler","Trouver le marchand ambulant",_go.bind(square.positions[9],9))
			note = "La visite de la casse et les devis restent gratuits."
		3:
			title = "Arcade du circuit    /    "+String(GameDatabase.get_chassis(_save.profile.selected_chassis).name)
			copy = "Au feu vert, appuyez le plus vite possible. Au simulateur, dirigez votre châssis entre dix portes. Les chronos et scores sont propres à cette escale."
			note = "Réaction   %s    /    Simulateur   %d sur 10    •    Entrée gratuite" % [str(_life.reaction)+" ms" if _life.reaction else "aucun temps",_life.slalom]
			_option("Lights","Départ arrêté",_play.bind("clock"),GOLD)
			_option("Sim","Simulateur de slalom",_play.bind("gates"),TEAL)
			_option("Partners","Présenter les scores aux sponsors",_go.bind(square.positions[5],5))
		4:
			title = "Chez les habitants de "+String(_region[0])
			copy = "Les familles des équipes logent au-dessus des ateliers. "+String(_region[3])
			var press := ["Les voisins attendent un entretien avec la presse.","Les voisins discutent du travail de vos mécanos.","Les voisins veulent voir votre prochain duel."]
			note = press[int(_life.answer)]
			_option("Advice","Demander une adresse",_say.bind("Le vendeur de fanions fait des allers-retours sur le boulevard du hangar. La cantine et les supporters donnent chacun 15 CR de remise."))
			_option("Supporters","Aller au club des supporters",_go.bind(square.positions[7],7),GOLD)
			_option("Kitchen","Rejoindre la cantine",_go.bind(square.positions[0],0))
		5:
			var partner := String(story.get("sponsor",""))
			title = "Bourses locales    /    %d CR par escale" % Life.REWARD
			copy = "Choisissez un défi. Les scores déjà inscrits en ville sont valables. Une seule bourse par escale, sans effet sur le contrat du week-end."
			if _life.job>=0:
				title = String(Life.JOBS[_life.job])+"    /    "+("Bourse encaissée" if _life.paid else "Défi local")
				copy = Life.TASKS[_life.job]
				if _life.paid: _option("News","Retrouver les journalistes",_go.bind(square.positions[6],6),GOLD)
				elif Life.achieved(_life): _option("Pay","Encaisser %d CR" % Life.REWARD,_action.bind("claim",0,"Prime de 260 CR versée."),GOLD)
				else:
					var destination := 8 if _life.job==2 else 3
					_option("Go","Rejoindre les tribunes" if destination==8 else "Rejoindre l’arcade",_go.bind(square.positions[destination],destination),GOLD)
			if not _life.paid:
				for j in 3:
					if _life.job==j: continue
					var label := "%s    /    %s" % [Life.JOBS[j],["Slalom","Réaction","Tribunes"][j]]
					_option("Contract%d"%j,label,_action.bind("contract",j,"Défi choisi. Vous pouvez en changer avant le versement."),TEAL)
			note = "Partenaire du week-end    /    "+(partner if partner!="" else "indépendant")+"    •    Crédit    %d CR" % _save.profile.credits
		6:
			title = "L’entretien du soir    /    Notoriété %d" % fame
			copy = _race_news()+"\nQuel sera le titre de la une locale ?"
			note = ["Votre réponse sera relayée au club des supporters.","À la une    /    Les mécanos à l’honneur","À la une    /    Un duel annoncé"][int(_life.answer)]
			_option("Crew","Remercier les mécanos",_action.bind("interview",1,"Entretien enregistré dans le quartier."),GOLD)
			_option("Rival","Annoncer un duel",_action.bind("interview",2,"Entretien enregistré dans le quartier."),TEAL)
		7:
			title = "Club de "+String(star.name)
			copy = ["Vous n’avez pas encore parlé à la presse locale. Les fans veulent tout savoir sur le prochain départ.","On a lu votre une. Saluez les mécanos de notre part !","Le duel est dans tous les journaux. On sera là pour vous voir !"][int(_life.answer)]
			var last: Dictionary = story.get("last",{})
			if not last.is_empty():
				match int(last.get("place",0)):
					0: copy += " Courage après cet abandon, on vous attend sur la grille."
					1: copy += " Toute la tribune a fêté votre victoire !"
					2,3: copy += " On a vu les images du podium !"
					_: copy += " On sera en tribune au prochain départ."
			note = "Autographes signés. Remise de 15 CR active." if _life.fan else "Une séance d’autographes donne 15 CR de remise sur le fanion local."
			if not _life.fan: _option("Fans","Signer des autographes",_action.bind("fan",0,"Les supporters préviennent le marchand."),GOLD)
			_option("Press","Rencontrer les journalistes",_go.bind(square.positions[6],6))
			_option("Stand","Aller voir le sprint",_go.bind(square.positions[8],8))
		8:
			title = "Sprint des quartiers    /    Manche %d" % (int(_life.season)+1)
			copy = "Trois pilotes, quatre tours. Les moteurs changent à chaque manche. Le départ court donne l’avantage au premier virage. La pointe permet de remonter dans les lignes droites."
			note = "Favori trouvé sur cette escale." if _life.sprint else "Pronostic gratuit. Un succès valide l’objectif de Bastion."
			for i in 3:
				var entry := GameDatabase.get_pilot(square.arena.DRIVERS[i])
				var motor := square.arena.kit(i,square.port,_life.season)
				_option("Driver%d"%i,"%s    /    %s" % [entry.name,square.arena.MOTORS[motor]],_start_sprint.bind(i),Color(entry.paint).lightened(0.35))
			_option("Spectate","Regarder sans pronostic",_start_sprint.bind(-1))
			_option("Urban","Piloter en ville",_street_menu,GOLD)
		9:
			title = "Fanion    /    "+String(_region[4])
			var price := Life.PRICE-(15 if _life.table else 0)-(15 if _life.fan else 0)
			note = "Solde   %d CR    /    Remises   %d CR    •    Un modèle différent dans chaque ville." % [_save.profile.credits,Life.PRICE-price]
			if _life.pennant:
				copy = "Le fanion de %s est dans votre collection. Il reste sur votre combinaison pendant les visites en ville." % square.port.name
				_option("Equip","Retirer le fanion" if _save.profile.town.equipped==_id else "Arborer le fanion",_action.bind("wear",0,"Tenue mise à jour."),GOLD)
			else:
				copy = "Je porte le fanion sur l’épaule en ville. À la cantine et chez les supporters, on peut obtenir deux remises cumulables."
				if _message=="confirm":
					copy = "Confirmer l’achat du fanion pour %d CR ?" % price
					_option("Buy","Payer %d CR" % price,_action.bind("buy",0,"Fanion attaché à la combinaison."),GOLD)
					_option("Cancel","Annuler",_say.bind(""))
				else: _option("Order","Commander   /   %d CR" % price,_say.bind("confirm"),GOLD)
	if _message!="" and _message!="confirm": copy = _message
	_label(_overlay,title,Rect2(278,278,1367,72),31,GOLD)
	_label(_overlay,copy,Rect2(278,355,1350,148),28)
	_label(_overlay,note,Rect2(278,515,1350,82),24,STATUS)
	_label(_overlay,_notice,Rect2(278,850,1350,86),25,GOLD)
	if _first: _first.grab_focus()

func _play(mode: String) -> void:
	_sheet("ARCADE    /    "+("DÉPART ARRÊTÉ" if mode=="clock" else "SIMULATEUR"))
	_arcade = Arcade.new()
	_put(_overlay,_arcade,Rect2(278,284,1360,420))
	_arcade.open(mode,square.port,_save.profile)
	_arcade.finished.connect(_score)
	if mode=="clock":
		_btn(_overlay,"Fire","Partir    /    E",Rect2(658,745,604,97),_arcade.fire,GOLD).grab_focus()
		_label(_overlay,"Au vert, touchez Partir. Un appui au rouge invalide le départ.",Rect2(278,864,1350,68),24,TEAL)
	else:
		for i in 2:
			var btn := _btn(_overlay,"Shift%d"%i,"‹   Gauche" if i==0 else "Droite   ›",Rect2(280+i*694,745,664,97),Callable(),GOLD)
			btn.button_down.connect(_arcade.turn.bind(-1.0 if i==0 else 1.0))
			btn.button_up.connect(_arcade.turn.bind(0.0))
		_label(_overlay,"Tenez les flèches ou touchez les commandes pour passer entre les balises rouges.",Rect2(278,864,1350,68),24,TEAL)

func _score(mode: String,n: int) -> void:
	if mode=="clock" and n==0:
		_notice = "Départ anticipé ou trop tardif. Observez le feu vert."
	elif _write(mode,n):
		_notice = "Réaction   %d ms" % n if mode=="clock" else "Slalom terminé   /   %d portes sur 10" % n
	_place(3)

func _start_sprint(index: int) -> void:
	_clear()
	_pick = index
	_watching = true
	_follow = false
	square.arena.visible = true
	square.arena.start(square.port,_life.season,_quiet)
	_box(_overlay,Rect2(35,32,1441,94))
	_ticker = _label(_overlay,"",Rect2(59,34,1395,90),27,TEAL)
	var leave := _btn(_overlay,"Exit","Quitter la tribune",Rect2(1491,32,394,94),_hide)
	if _quiet: leave.grab_focus()
	if not _quiet: _btn(_overlay,"Follow","Changer de vue",Rect2(1470,935,411,97),_view,GOLD).grab_focus()
	_watch(0)

func _view() -> void:
	_follow = not _follow

func _watch(dt: float) -> void:
	var race := square.arena
	var ended := race.tick(dt)
	_ticker.text = race.comment()
	var leader := race.racers[race.standings[0]]
	var aim := Vector3(0,-2.0,-52)
	camera.position = Vector3(0,30,-13)
	camera.fov = 68
	if _follow:
		aim = leader.global_position+Vector3.UP*2
		camera.position = Vector3(0,13,-24)
		camera.fov = 52
	camera.look_at(aim)
	square.race_crowd(_time,leader.global_position,camera.global_position,dt)
	if ended:
		_watching = false
		for racer in race.racers: racer.set_process(false)
		_refresh()
		var result := race.finish[0]==_pick
		if _write("finish",1 if result else 0):
			_notice = "Bon pronostic !" if result else ("Course terminée." if _pick<0 else "Un autre pilote a gagné.")
		_message = "Arrivée    /    "+race.comment()
		_place(8)

func _street_menu(summary := "") -> void:
	_sheet("CIRCUIT URBAIN    /    "+String(_region[0]).to_upper())
	_path.clear()
	_target = -1
	var line := Course.Race.new(square.port.index)
	var radar := Telemetry.new()
	_put(_overlay,radar,Rect2(278,305,581,412))
	radar.setup(square,line,false,_large)
	_label(_overlay,line.name,Rect2(900,289,731,65),33,GOLD)
	var best := "%.3f s    /    P%d" % [_life.street_ms*0.001,_life.street_place] if _life.street_ms>0 else "Aucun temps"
	_label(_overlay,"%d m par tour    •    3 tours    •    4 pilotes\nMeilleurs résultats    %s" % [roundi(line.length),best],Rect2(900,364,731,92),25,TEAL)
	var message := line.condition+". Sur les toits, évitez les stries orange. Les chevrons jaunes rechargent le boost."
	if summary!="": message = summary
	_label(_overlay,message,Rect2(900,461,730,129),26)
	_label(_overlay,"Accélération auto. Dirigez-vous avec les flèches ou les touches de course. Frein, dérapage et boost restent actifs.",Rect2(900,595,730,132),23,STATUS)
	_btn(_overlay,"StreetStart","Prendre le départ",Rect2(277,759,442,97),_launch_street,GOLD).grab_focus()
	for i in 4:
		var title := String(["Galerie","Départ","Virage 1","Virage 2"][i])
		_btn(_overlay,"Scout%d"%i,title,Rect2(735+227*i,759,215,97),_go.bind(line.stops[i]),TEAL)
	var info := "Repérage à pied    /    Rejoignez une recharge jaune ou le pied d’un virage sur les toits."
	var area := Rect2(279,865,1360,80)
	if _film:
		_btn(_overlay,"StreetReplay","Revoir la course",Rect2(277,869,442,97),_open_film,GOLD)
		area = Rect2(742,862,900,110)
	_label(_overlay,_notice if _notice!="" else info,area,24,GOLD if _notice!="" else STATUS)

func _launch_street() -> void:
	_clear()
	_film = null
	_notice = ""
	_message = ""
	_paused = false
	_street_beacons.hide()
	pilot.hide()
	for mark in _scars.get_children(): mark.queue_free()
	_course = Course.new()
	square.add_child(_course)
	_course.build(square,Course.Race.new(square.port.index),_save.profile,_scars,_quiet)
	_drive_panel()
	_run_street(0)

func _drive_panel() -> void:
	_clear()
	_held.clear()
	_touches.clear()
	_telemetry = Telemetry.new()
	_telemetry.camera = camera
	_telemetry.high = _visor.contrast
	_put(_overlay,_telemetry,Rect2(0,0,1920,1080))
	_telemetry.setup(square,_course.route,true,_large)
	_btn(_overlay,"PauseStreet","Pause",Rect2(1674,29,203,113),_pause_street).focus_mode = FOCUS_NONE
	if not _quiet: _btn(_overlay,"StreetView","Vue",Rect2(1443,29,203,113),_course.switch_view).focus_mode=FOCUS_NONE
	for i in 5:
		var id := String(CONTROLS[i])
		var box := Rect2([39,310,1074,1344,1614][i],894,255,140)
		var btn := _btn(_overlay,id,["‹   Gauche","Droite   ›","Dérapage","Frein","Boost"][i],box,Callable(),GOLD if i==4 else Color.WHITE)
		btn.focus_mode = FOCUS_NONE
		btn.button_down.connect(_hold.bind(id,true))
		btn.button_up.connect(_hold.bind(id,false))

func _hold(id: String,pressed: bool) -> void:
	_held[id] = pressed

func _strength(id: String) -> float:
	if _held.get(id,false) or id in _touches.values(): return 1.0
	return Input.get_action_strength(id)

func _street_event(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("race_pause"):
		_pause_street()
		get_viewport().set_input_as_handled()
		return
	if _paused: return
	if event.is_action_pressed("race_camera"):
		_course.switch_view()
		get_viewport().set_input_as_handled()
		return
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if not touch and not drag: return
	var idx := touch.index if touch else drag.index
	var p := touch.position if touch else drag.position
	var active := _touches.has(idx)
	if not active and not touch: return
	_touches.erase(idx)
	if not touch or touch.pressed:
		for id: String in CONTROLS:
			var btn := _overlay.get_node(NodePath(id)) as Button
			if btn.get_global_rect().has_point(p):
				_touches[idx] = id
				active = true
				break
	if active: get_viewport().set_input_as_handled()

func _run_street(dt: float) -> void:
	if _paused: return
	if _course.replaying:
		var step := dt*float(RATES[_rate])
		_show_frame(_course.route.elapsed+step,step)
		return
	var brake := _strength("race_brake")
	var input := {"steer":_strength("race_right")-_strength("race_left"),"brake":brake,
		"throttle":1.0-brake,"boost":_strength("race_boost")>0.5,"drift":_strength("race_drift")>0.5}
	for id: String in CONTROLS:
		var button := _overlay.get_node(NodePath(id)) as Button
		button.modulate = GOLD if _strength(id)>0.1 else Color.WHITE
	if _course.advance(dt,input,_save.profile,camera):
		_end_street()
		return
	_telemetry.queue_redraw()

func _pause_street() -> void:
	_paused = not _paused
	_course.motors.suspend(_paused)
	for rig in _course.machines: rig.set_process(not _paused and not _quiet)
	if not _paused:
		_drive_panel()
		return
	_clear()
	Visor.sheet(_overlay,Rect2(470,350,980,369),_visor.contrast)
	_label(_overlay,"CIRCUIT URBAIN    /    PAUSE",Rect2(530,393,860,85),34,TEAL)
	_btn(_overlay,"Resume","Reprendre",Rect2(530,548,410,111),_pause_street,GOLD).grab_focus()
	_btn(_overlay,"QuitStreet","Rouvrir les rues",Rect2(973,548,413,111),_end_street)

func _end_street() -> void:
	if not _course: return
	if _course.replaying:
		_reopen_street(_film.result)
		return
	var r := _course.route
	var summary := "Course interrompue. Le quartier est rouvert."
	if r.finish>=0:
		var place := 1+r.order.find(0)
		var ms := clampi(roundi(r.finish*1000),1,150000)
		_write("street",ms,place)
		summary = "Arrivée P%d    /    %.3f s\nRecharges   %d sur 6    •    Contacts   %d" % [place,ms*0.001,r.charge_count,r.contacts]
	elif r.elapsed>=Course.Race.LAP_LIMIT: summary = "Temps écoulé. Le quartier est rouvert."
	if r.finish>=0 and _course.tape.duration>0.0:
		_film = _course.tape
		_film.result = summary
		_film.hits = _course.furniture.hits.duplicate()
		for actor in _course.machines:
			_film.coats.append(actor.impact_rig.residue.finish_track(r.finish))
	_reopen_street(summary)

func _reopen_street(summary: String) -> void:
	if _course.replaying and square.radiance.night!=_life.night: square.lighting(_life.night)
	_course.reopen()
	_course = null
	_held.clear()
	_touches.clear()
	_scrubbing = -1
	_scars.show()
	_paused = false
	_street_beacons.show()
	pilot.show()
	square.advance(0,at,true)
	_refresh()
	_street_menu(summary)

func _open_film() -> void:
	if not _film or _course: return
	_clear()
	_paused = false
	_rate = 0
	_street_beacons.hide()
	_scars.hide()
	pilot.hide()
	_course = Course.new()
	square.add_child(_course)
	_course.build(square,Course.Race.new(square.port.index),_save.profile,_scars,_quiet,_film)
	Visor.sheet(_overlay,Rect2(40,28,1014,124),_visor.contrast)
	_readout = _label(_overlay,"",Rect2(67,35,975,56),28,TEAL)
	_moment = _label(_overlay,"",Rect2(67,88,977,54),24,GOLD)
	_btn(_overlay,"FilmFollow","Pilote suivant",Rect2(1072,30,286,114),_follow_next)
	if not _quiet: _btn(_overlay,"FilmAngle","Vue   /   Suivi",Rect2(1370,30,262,114),_film_view)
	_btn(_overlay,"FilmBack","Résultats",Rect2(1644,30,236,114),_end_street,GOLD)
	Visor.sheet(_overlay,Rect2(40,831,1840,212),_visor.contrast)
	if _quiet:
		_label(_overlay,"REDIFFUSION",Rect2(70,838,220,75),24,STATUS)
	else:
		var tv := _btn(_overlay,"FilmTV","T   /   TV",Rect2(66,839,224,73),_film_tv,TEAL)
		tv.accessibility_name = "Activer ou quitter les caméras de bord de piste"
	_scrub = HSlider.new()
	_scrub.name = "FilmPosition"
	_scrub.accessibility_name = "Position de la rediffusion"
	_scrub.max_value = _film.duration
	_scrub.step = 0.0
	_scrub.scrollable = false
	_scrub.value_changed.connect(_jump)
	_scrub.draw.connect(_draw_events)
	for state: String in ["slider","grabber_area","grabber_area_highlight"]:
		var rail := StyleBoxFlat.new()
		rail.bg_color = TEAL if state!="slider" else Color("374c63")
		rail.content_margin_bottom = 6
		rail.content_margin_top = 6
		_scrub.add_theme_stylebox_override(state,rail)
	_put(_overlay,_scrub,Rect2(307,836,1536,80))
	_play_button = _btn(_overlay,"FilmPlay","Pause",Rect2(66,921,262,101),_play_film,GOLD)
	_play_button.grab_focus()
	_btn(_overlay,"FilmRate","Vitesse ×1",Rect2(340,921,241,101),_rate_film,TEAL)
	_btn(_overlay,"FilmRewind","−5 s",Rect2(593,921,195,101),_skip.bind(-5.0))
	_btn(_overlay,"FilmForward","+5 s",Rect2(800,921,195,101),_skip.bind(5.0))
	_btn(_overlay,"FilmPrevious","Temps fort précédent",Rect2(1007,921,422,101),_highlight.bind(-1))
	_btn(_overlay,"FilmNext","Temps fort suivant",Rect2(1441,921,413,101),_highlight.bind(1))
	_show_frame(0.0)

func _draw_events() -> void:
	for event in _film.moments:
		var x := lerpf(8,_scrub.size.x-8,event.x/_film.duration)
		var color: Color = [Color("ff9069"),Color("ff9069"),GOLD,Color.WHITE][int(event.y)]
		_scrub.draw_line(Vector2(x,14),Vector2(x,29),color,4.0)

func _show_frame(time: float,step := 0.0) -> void:
	_course.seek(camera,time,step,RATES[_rate])
	if _course.television:
		var tv := _overlay.get_node("FilmTV") as Button
		tv.text = "TV   /   %02d"%(_course.director.station+1)
		tv.add_theme_color_override("font_color",GOLD)
	var r := _course.route
	var i := _course.focus
	var rider := r.field[i]
	if r.elapsed>=_film.duration: _paused = true
	_update_play()
	_scrub.set_value_no_signal(r.elapsed)
	_readout.text = "P%d    %s    /    Tour %d sur 3    •    %d km/h    •    Boost %d %%" % [
		r.order.find(i)+1,rider.display_name,rider.lap,roundi(rider.speed*3.6),roundi(rider.boost_energy*100)]
	var cue := r.name
	if i==0: cue = "Contacts  %d      •      Recharges  %d / 6" % [r.contacts,r.charge_count]
	for j in range(_film.moments.size()-1,-1,-1):
		var event := _film.moments[j]
		if event.x>r.elapsed+0.00001: continue
		if event.x<r.elapsed-1.5: break
		cue = "%s   /   %s" % [Tape.LABELS[int(event.y)],r.field[int(event.z)].display_name]
		if int(event.z)==i: break
	_moment.text = "%06.2f s   /   %06.2f s       •       %s" % [r.elapsed,_film.duration,cue]

func _jump(seconds: float) -> void:
	_paused = true
	_show_frame(seconds)

func _skip(seconds: float) -> void:
	_jump(_course.route.elapsed+seconds)

func _update_play() -> void:
	if _course.motors.suspended!=_paused: _course.motors.suspend(_paused)
	_play_button.text = "Revoir" if _course.route.elapsed>=_film.duration else ("Lecture" if _paused else "Pause")

func _play_film() -> void:
	_paused = not _paused
	if _course.route.elapsed>=_film.duration: _show_frame(0.0)
	else: _update_play()

func _rate_film() -> void:
	_rate = (_rate+1)%RATES.size()
	(_overlay.get_node("FilmRate") as Button).text = ["Vitesse ×1","Vitesse ×0,5","Vitesse ×0,25"][_rate]

func _highlight(direction: int) -> void:
	var events := _film.moments
	var target := 0 if direction>0 else events.size()-1
	for k in events.size():
		var j := k if direction>0 else events.size()-1-k
		if (events[j].x-_course.route.elapsed)*direction>0.001:
			target = j
			break
	_course.focus = int(events[target].z)
	_jump(_film.duration if absf(events[target].x-_film.duration)<0.00001 else events[target].x)

func _follow_next() -> void:
	_course.focus = (_course.focus+1)%_course.machines.size()
	_show_frame(_course.route.elapsed)

func _film_tv() -> void:
	if _quiet: return
	_course.television = not _course.television
	_film_angle()

func _film_view() -> void:
	if _quiet: return
	_course.switch_view()
	_film_angle()

func _film_angle() -> void:
	var tv := _overlay.get_node("FilmTV") as Button
	tv.text = "T   /   TV"
	tv.add_theme_color_override("font_color",TEAL)
	var title := "Plan" if _course._wide else ("Drone" if _course._aerial else "Suivi")
	(_overlay.get_node("FilmAngle") as Button).text = ("Retour vue" if _course.television else "Vue   /   "+title)
	_show_frame(_course.route.elapsed)

func _film_event(event: InputEvent) -> void:
	var key := event as InputEventKey
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if event.is_action_pressed("ui_cancel"): _end_street()
	elif event.is_action_pressed("race_pause"): _play_film()
	elif event.is_action_pressed("race_camera"): _film_view()
	elif touch or drag:
		var pos := touch.position if touch else drag.position
		var finger := touch.index if touch else drag.index
		var area := _scrub.get_global_rect()
		if touch and touch.pressed and area.has_point(pos) and _scrubbing<0: _scrubbing = finger
		if finger!=_scrubbing: return
		if touch and not touch.pressed: _scrubbing = -1
		else: _jump(_film.duration*inverse_lerp(area.position.x,area.end.x,pos.x))
	elif key and key.pressed and not key.echo:
		match key.keycode:
			KEY_SPACE: _play_film()
			KEY_LEFT: _skip(-5)
			KEY_RIGHT: _skip(5)
			KEY_T: _film_tv()
			KEY_P: _follow_next()
			KEY_R: _rate_film()
			KEY_PAGEUP: _highlight(-1)
			KEY_PAGEDOWN: _highlight(1)
			_: return
	else: return
	get_viewport().set_input_as_handled()
