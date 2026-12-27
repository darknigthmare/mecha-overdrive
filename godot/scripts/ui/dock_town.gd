extends Control
signal closed
signal salvage_requested

const Square := preload("res://scripts/world/town_square.gd")
const Life := preload("res://scripts/data/town_life.gd")
const Arcade := preload("res://scripts/ui/town_arcade.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const DARK := Color("071727f5")
const TEAL := Color("8debff")
const GOLD := Color("ffda66")
const STATUS := Color("b8cce1")
const RAD := 0.39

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
var _overlay := Control.new()
var _status: Label
var _banner: Label
var _prompt: Button
var _flag: Node3D
var _time := 0.0
var _high := false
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
	_box(_hud,Rect2(34,30,812,101))
	_banner = _label(_hud,"",Rect2(62,33,766,94),29,TEAL)
	_btn(_hud,"View","V  /  Vue",Rect2(1100,31,217,85),_elevate)
	_btn(_hud,"Map","M  /  Plan",Rect2(1332,31,240,85),_map,GOLD)
	_btn(_hud,"Hangar","Retour au hangar",Rect2(1588,31,296,85),closed.emit)
	_prompt = _btn(_hud,"Use","",Rect2(630,813,660,98),_enter,GOLD)
	_box(_hud,Rect2(36,958,1848,90))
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
	_target = index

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
	if _watching:
		_watch(dt)
		return
	if _overlay.visible: return
	var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var keys := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z)))
	_walk(keys if keys!=Vector2.ZERO else axis,dt,Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("race_boost"))
	square.advance(dt,at,_target==9 or _near==9)
	_refresh()

func _refresh() -> void:
	pilot.position = Vector3(at.x,0.06,at.y)
	camera.fov = 53.0
	var deep := 1.0-smoothstep(-20.0,-11.0,at.y)
	var aim := pilot.position + Vector3(0,0.84,-2.36-6.0*deep)
	camera.position = pilot.position + (Vector3(0,25.0,6.3) if _high else Vector3(0,8.35,10.12))
	camera.look_at(aim)
	_near = -1
	var closest := 2.45
	for i in square.positions.size():
		var d := at.distance_to(square.positions[i])
		if d<closest:
			closest = d
			_near = i
	_banner.text = "%s    /    %s\n%s    •    %d CR" % [String(square.port.name).to_upper(),String(_region[0]).to_upper(),"Nuit" if _life.night else "Jour",_save.profile.credits]
	_prompt.visible = _near>=0 and _path.is_empty()
	if _prompt.visible: _prompt.text = "E    /    "+String(Life.PLACES[_near])
	if _target>=0: _status.text = "Vers %s    /    %d m    •    Direction pour reprendre la main" % [Life.PLACES[_target],ceili(at.distance_to(square.positions[_target]))]
	elif _prompt.visible: _status.text = "Touchez la commande ou appuyez sur E pour entrer.   /   M pour choisir une halte"
	else: _status.text = "M   /   Choisir une adresse    •    Touchez le sol ou utilisez les flèches    •    Maj pour courir"

func _gui_input(event: InputEvent) -> void:
	if _overlay.visible: return
	var mouse := event as InputEventMouseButton
	if mouse and mouse.pressed and mouse.button_index==MOUSE_BUTTON_LEFT:
		var pos: Vector2 = mouse.position
		var hit: Variant = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))
		if hit!=null: _go(Vector2(hit.x,hit.z))
		accept_event()

func _input(event: InputEvent) -> void:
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
	elif (key and key.pressed and not key.echo and key.keycode==KEY_M) or event.is_action_pressed("ui_select"):
		_map()
		get_viewport().set_input_as_handled()

func _elevate() -> void:
	_high = not _high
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
	_box(_overlay,Rect2(216,92,1488,896))
	_box(_overlay,Rect2(216,92,1488,6),square.port.color)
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
	_label(_overlay,"Flèches pour quitter le trajet",Rect2(1209,784,439,119),24,TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func _enter() -> void:
	if _near<0: return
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

func _write(action: String,value := 0) -> bool:
	var next := Life.change(_save.profile.get("town",{}),_id,_save.profile.credits,action,value)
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
	if ended:
		_watching = false
		for racer in race.racers: racer.set_process(false)
		_refresh()
		var result := race.finish[0]==_pick
		if _write("finish",1 if result else 0):
			_notice = "Bon pronostic !" if result else ("Course terminée." if _pick<0 else "Un autre pilote a gagné.")
		_message = "Arrivée    /    "+race.comment()
		_place(8)
