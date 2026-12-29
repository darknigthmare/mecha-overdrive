extends Control
## Career and restoration use the same local desk and the same atomic wallet.
signal closed
signal garage
signal launch(config: Dictionary)
signal stables
const Team := preload("res://scripts/data/dock_team.gd")
const Pit := preload("res://scripts/race/pit_lane.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Salvage := preload("res://scripts/data/salvage.gd")
const Weekend := preload("res://scripts/data/race_weekend.gd")
const Run := preload("res://scripts/race/paddock_run.gd")
const Factory := preload("res://scripts/mecha/mecha_factory.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Orbit := preload("res://scripts/world/ship_orbit.gd")
const Fleet := preload("res://scripts/data/ship_fleet.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Styles := preload("res://scripts/data/workshop_style.gd")
const CYAN := UI.CYAN
const GOLD := UI.YELLOW
const GREEN := UI.GREEN
const DIM := UI.MUTED
var page := "salvage"
var notice := ""
var _paper: Control
var _large := false
var _quiet := false
var _serial := ""
var _confirm := ""
var _order := 0
var _ranking := false
var _timing := false
var _clock := 0.0
var _orbit: Orbit
var _spin: Node3D
var _hands: Array[Pilot]=[]
var _people: Array[Pilot]=[]
var _flight := false
var _stage: Node3D
var _camera: Camera3D
@onready var _save := get_node("/root/SaveSystem") as SaveSystemService

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme=UI.create_theme(_save.profile.settings)
	_large=bool(Dictionary(_save.profile.settings).get("large_text",false))
	_quiet=bool(Dictionary(_save.profile.settings).get("reduced_motion",false))
	_serial=_save.profile.port_id
	_render()

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel") or is_queued_for_deletion(): return
	get_viewport().set_input_as_handled()
	if _confirm!="": _ask("")
	elif _ranking: _toggle()
	else: closed.emit()

func _process(dt: float) -> void:
	_clock+=dt
	if _orbit: _orbit.advance(dt,true,_clock/2.2 if _flight and _clock<2.2 else -1.0)
	if _quiet: return
	if not _hands.is_empty():
		_spin.position.y=0.52*pow(maxf(0,1.0-_clock*0.43),2)
		for j in 2:
			var hand:=_hands[j]
			var dir:=1 if j==0 else -1
			hand.position.x=-dir*(2.3+maxf(0,1.8-0.8*_clock))
			hand.pose(Vector2(dir,0),dt*0.8 if _clock<2.25 else 0,_clock+j,_clock>=2.25)
	elif _spin: _spin.rotation.y+=dt*0.32
	for i in _people.size():
		var person:=_people[i]
		if person.arms.is_empty():
			person.pose(Vector2.ZERO,0,_clock+i,sin(_clock*2.0+i)>0.0)
			continue
		person.pose(Vector2.ZERO,0,_clock+i)
		person.arms[0].rotation.x=2.36+0.32*sin(_clock*4+i)
		person.body.position.y=absf(sin(_clock*3+i))*(0.1 if i==0 else 0.03)

func _put(node: Control, rect: Rect2) -> void:
	_paper.add_child(node)
	node.position = rect.position
	node.size = rect.size

func _box(rect: Rect2, color: Color) -> void:
	var box := ColorRect.new()
	box.color = color
	box.mouse_filter = MOUSE_FILTER_IGNORE
	_put(box,rect)

func _label(words: String, x: int, y: int, w: int, h: int, px: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.clip_text = true
	if px>=39: label.add_theme_font_override("font",UI.SPEED)
	label.add_theme_font_size_override("font_size",px+(3 if _large else 0))
	label.add_theme_color_override("font_color",color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	_put(label,Rect2(x,y,w,h))
	label.text = words
	return label

func _btn(id: String, title: String, rect: Rect2, action: Callable, tint := Color.WHITE) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = title
	btn.add_theme_font_size_override("font_size",26 if _large else 25)
	if tint == GOLD and id not in ["Sell","Confirm"]:
		btn.theme_type_variation = &"PrimaryButton"
		btn.add_theme_font_override("font",UI.SPEED)
	elif id in ["Sell","Confirm"]:
		btn.theme_type_variation = &"DangerButton"
	else:
		btn.add_theme_color_override("font_color",tint)
	btn.pressed.connect(action)
	_put(btn,rect)
	return btn

func _render() -> void:
	_people.clear()
	_hands.clear()
	_spin=null
	_orbit=null
	_clock=0.0
	if _paper:
		remove_child(_paper)
		_paper.queue_free()
	_paper=Control.new()
	add_child(_paper)
	_paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box(Rect2(0,0,1920,1080),UI.BACKGROUND)
	_box(Rect2(72,150,1776,2),Color(DIM,0.42))
	_box(Rect2(72,148,114,5),GOLD)
	for rect: Rect2 in [Rect2(72,188,802,722),Rect2(904,188,944,722)]:
		var panel := PanelContainer.new()
		panel.mouse_filter = MOUSE_FILTER_IGNORE
		_put(panel,rect)
		UI.instrument(panel,CYAN if page=="weekend" else GOLD,bool(Dictionary(_save.profile.settings).get("high_contrast",false)))
	_label("CHAMPIONNAT    /    GRAND TOUR" if page=="weekend" else "CASSE    /    SÉRIES D’ORIGINE",72,39,1035,88,44)
	_label("%d CR"%_save.profile.credits,1130,42,242,80,31,GOLD)
	var back:=_btn("Close","‹   Retour",Rect2(1616,45,232,78),func()->void: closed.emit())
	_btn("Garage","Garage",Rect2(1360,45,238,78),func()->void: garage.emit(),CYAN)
	_preview()
	if page=="weekend": _meeting()
	else: _yard()
	_label(notice,76,937,1768,101,28,GOLD)
	back.grab_focus()

func _preview() -> void:
	var holder:=SubViewportContainer.new()
	holder.stretch=true
	holder.mouse_filter=MOUSE_FILTER_IGNORE
	_put(holder,Rect2(72,188,802,505))
	var view:=SubViewport.new()
	view.size=Vector2i(802,505)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	holder.add_child(view)
	_stage=Node3D.new()
	view.add_child(_stage)
	_camera=Camera3D.new()
	_stage.add_child(_camera)
	_camera.position=Vector3(0,3.8,8.6)
	_camera.look_at(Vector3(0,1.42,0))
	_camera.fov=36
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("141b20")
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=3.8
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d9e3e5")
	env.ambient_light_energy=0.83
	_camera.environment=env
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-49,-36,0)
	sun.light_color=Color("ffede0")
	sun.light_energy=1.6
	_stage.add_child(sun)

func _machine(id: String,edition: String,progress: int) -> void:
	_camera.position=Vector3(0,4.8,10.6)
	_camera.look_at(Vector3(0,1.9,0))
	_camera.fov=39
	var chassis:=GameDatabase.get_chassis(id)
	var kit:=_save.get_loadout(id)
	var paint:=Color(String(Dictionary(_save.profile.paints).get(id,chassis.paint)))
	kit.style=Styles.for_chassis(_save.profile,id)
	kit.locomotion_id=_save.get_locomotion(id)
	if edition!="":
		kit.style=Styles.with_driver(Salvage.series(edition),kit.style)
		paint=Color(Salvage.SITES[edition][2])
	_spin=Node3D.new()
	_stage.add_child(_spin)
	var craft:=Factory.build(chassis,paint.lerp(Color("824a30"),(5-progress)*0.13),false,kit)
	_spin.add_child(craft)
	craft.set_accessibility(_quiet)
	craft.set_camera_mode("tps")
	craft.set_motion(0,0,false,(5-progress)*0.18)
	_spin.rotation.y=PI-0.58
	var stand:=Batch.new()
	stand.piston(Vector3(0,-0.2,0),3.12,0.27,Color("3e637d"))
	stand.piston(Vector3(0,-0.067,0),3.02,0.04,Color("142f48"))
	for j in 5: stand.box(Vector3((j-2)*0.59,-0.036,2.38),Vector3(0.47,0.04,0.22),GREEN if j<progress else Color("84443d"))
	stand.mount(_stage,"Atelier",Batch.coating(true))

func _yard() -> void:
	var store: Dictionary=_save.profile.salvage
	var spec: Array=Salvage.SITES[_serial]
	var port:=Ports.get_port(_serial)
	var hull: Dictionary=Dictionary(store.hulls).get(_serial,{})
	var retired: bool=_serial in store.retired
	var scan: bool=_serial in store.seen
	var revealed: bool=not hull.is_empty() or scan
	_machine(spec[1],_serial,int(hull.get("progress",0)))
	_box(Rect2(87,205,410,60),Color(UI.BACKGROUND,0.90))
	_label("SÉRIE %02d    /    %s"%[port.index+91,String(port.name).to_upper()],99,206,734,60,25,port.color)
	_label(spec[0] if revealed else "Plaque à identifier",101,700,745,80,40)
	_btn("Prev","‹",Rect2(99,797,102,83),_shift.bind(-1))
	_label("Stock et escales     %02d / 08"%[port.index+1],220,795,514,83,27,DIM).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_btn("Next","›",Rect2(745,797,102,83),_shift.bind(1))
	_label("Numéro retiré" if retired else ("Restauration   •   %d / 5"%hull.progress if not hull.is_empty() else "Expertise   /   "+String(port.breaker)),940,204,865,77,39,CYAN)
	_label(spec[4]+"\n"+Salvage.identify(_serial) if revealed else "Le diagnostic révèle les cinq pièces, leur état et les performances de la série.",942,283,864,96,26,DIM)
	for j in 5:
		var y:=393+j*77
		var stage:=int(hull.stages[j]) if not hull.is_empty() else 0
		var usable:=Salvage.salvageable(_serial,j)
		var count:=int(store.parts[Salvage.PARTS[j]])
		var status: String=Salvage.RARE[j] if usable else "Irrécupérable"
		if stage==1: status="En réserve" if count else "À commander"
		if stage==2: status="Restauré"
		_box(Rect2(939,y,866,2),Color(DIM,0.26))
		_label(Salvage.PARTS[j],957,y,269,71,24)
		_label(status if revealed else "?",1229,y,243,71,23,GREEN if stage==2 else DIM)
		_label("×%d"%count,1450,y,64,71,23,GOLD)
		if hull.is_empty() or stage==2: continue
		var title: String="Extraire" if usable else "Déposer"
		if stage==1: title="Monter" if count else "Poser   ·   %d CR"%Salvage.FEE[j]
		_btn("Part%d"%j,title,Rect2(1510,y,295,71),_act.bind("remove" if stage==0 else "fit",j),CYAN)
	if retired:
		_label("Ce numéro a quitté ta collection.",945,785,853,101,28,GOLD)
	elif hull.is_empty():
		if _serial!=_save.profile.port_id:
			_label("Rejoins %s pour visiter cette casse."%port.name,945,785,853,101,28,GOLD)
		else:
			_btn("Buy" if scan else "Scan","Acheter l’épave    •    %d CR"%spec[3] if scan else "Inspecter l’épave",Rect2(939,795,866,84),_act.bind("buy" if scan else "scan",0),GOLD)
	elif _confirm!="":
		_btn("Cancel","Annuler",Rect2(939,795,321,84),_ask.bind(""))
		_btn("Confirm","Confirmer définitivement",Rect2(1277,795,528,84),_act.bind(_confirm,0),GOLD)
	elif hull.ready:
		var active:=Salvage.selected(_save.profile)==_serial
		_btn("Equip","Revenir au modèle de base" if active else "Piloter cette série",Rect2(939,795,455,84),_act.bind("stock" if active else "race",0),GREEN)
		_btn("Sell","Vendre    •    %d CR"%Salvage.proceeds(_serial),Rect2(1409,795,396,84),_ask.bind("sell"),GOLD)
	else:
		_btn("Strip","Démonter l’épave pour les pièces",Rect2(939,795,866,84),_ask.bind("strip"),GOLD)
	if notice=="": notice="Après dépose, la pose utilise d’abord le stock partagé. Le prix indiqué inclut la pièce manquante."

func _shift(step: int) -> void:
	_serial=Salvage.SITES.keys()[posmod(Salvage.SITES.keys().find(_serial)+step,8)]
	_ask("")

func _ask(action: String) -> void:
	_confirm=action
	notice="Ce numéro sera définitivement retiré de ta collection." if action!="" else ""
	_render()

func _act(action: String,choice:=0) -> void:
	_confirm=""
	notice=""
	_flight=false
	if not _save.port_action(page,action,_serial,choice):
		notice="Opération refusée. Vérifie ton solde, le montage et la sauvegarde."
	else:
		_order=0
		_flight=action in ["travel","arrive","again"]
		match action:
			"race": notice="Série engagée en course rapide et en championnat. Elle reste dans la soute."
			"strip": notice="Pièces récupérées dans la soute commune."
			"fit": notice="Pièce installée. Les cinq voyants verts autorisent le départ."
			"buy": notice="Épave rangée à bord. Tu peux reprendre les travaux depuis la soute."
			"camp": notice="Box installé. Tu peux rouler ou passer directement au contrôle."
			"pass": notice="Montage scellé jusqu’à la course. Toute modification impose un nouveau contrôle."
	_render()

func _toggle_clocks() -> void:
	_timing=not _timing
	_render()

func _toggle() -> void:
	_timing=false
	_ranking=not _ranking
	notice=""
	_flight=false
	_render()

func _show_pilot(step: int) -> void:
	_order=posmod(_order+step,8)
	_render()

func _podium(ids: Array) -> void:
	var stand:=Batch.new()
	for i in ids.size():
		var id: String=ids[i]
		var x:=0.0 if i==0 else (-2.21 if i==1 else 2.21)
		var height:=1.0-0.31*i
		var tint:=Color(String(GameDatabase.get_pilot(Weekend.FIELD[Weekend.Teams.find(_save.profile.weekend,id)]).paint)) if id!="player" else CYAN
		stand.box(Vector3(x,height*0.5,0),Vector3(2.12,height,1.76),Color("2b485e"))
		stand.box(Vector3(x,height,0),Vector3(2.12,0.12,1.8),GOLD if i==0 else tint)
		for j in i+1: stand.box(Vector3(x+0.22*(j-i*0.5),height*0.5,0.895),Vector3(0.13,0.23,0.035),tint)
		var person:=Pilot.new()
		_stage.add_child(person)
		var style:=Styles.for_chassis(_save.profile,_save.profile.selected_chassis) if id=="player" else Styles.rival(id)
		person.fit(style.pilot,style.suit,tint,_quiet)
		person.position=Vector3(x,height+0.08,0)
		person.rotation.y=PI-x*0.16
		_people.append(person)
	stand.mount(_stage,"Podium",Batch.coating(true))

func _lap(ms: int) -> String:
	return "%.3f s"%(ms*0.001) if ms>0 else "—"

func _session(mode := "") -> void:
	var w: Dictionary=_save.profile.weekend
	var cfg: Dictionary={}
	if w.stage=="race":
		var request:=Weekend.race_config(w,_save.profile)
		if not request.is_empty(): cfg=(get_node("/root/GameSession") as GameSessionService).configure(request)
	elif w.stage in ["practice","qualify"]:
		cfg=Run.configure(_save.profile,{"kind":w.stage,"observe":mode=="stand","track":Weekend.VENUES[w.round],"variant":Weekend.FORMATS[w.round]})
	if cfg.is_empty():
		notice="Montage incompatible. Ouvre le garage et vérifie tes modules."
		_render()
		return
	if mode=="immersive":
		cfg=cfg.duplicate(true)
		cfg.immersive=true
	launch.emit(cfg)

func _meeting() -> void:
	var p:=_save.profile
	var w: Dictionary=p.weekend
	var track:=Weekend.track(w)
	var port:=Ports.get_port(track.id)
	var title: String=Weekend.TITLES[Weekend.STEPS.find(w.stage)]
	var order:=Weekend.table(w)
	var before: bool=w.stage in ["arrival","travel","final"]
	var sub: String=track.name
	var caption: String="%s    •    %s    •    Difficulté %d/5"%[port.name,track.tags[2],track.difficulty]
	if before:
		_orbit=Orbit.new()
		_stage.add_child(_orbit)
		_orbit.install(p.ship,track.id,_quiet)
		_camera.position=Vector3(-1,4.0,-25)
		_camera.look_at(Vector3(-2,0,-43))
		_camera.fov=52
		_orbit.advance(0,true,-1)
		caption="%s    /    %s"%[port.name,Fleet.HULLS[p.ship.model].name]
	elif w.stage=="press":
		_podium(w.last.podium)
		sub="Podium de "+String(port.name)
		caption=""
		for j in Array(w.last.podium).size(): caption+="%d. %s    "%[j+1,Weekend.label(w.last.podium[j])]
		if caption=="": caption="Aucun pilote classé"
	elif w.stage=="parade":
		var who:=String(order[_order].id)
		_podium([who])
		sub="%02d    /    %s"%[_order+1,Weekend.label(who)]
		caption="Temps de qualification   •   "+(_lap(order[_order].ms) if order[_order].ms else "Sans chrono")
	else:
		var edition:=Salvage.selected(p)
		_machine(p.selected_chassis,edition,5)
		caption="%s    •    %s"%[port.name,GameDatabase.get_chassis(p.selected_chassis).name if edition=="" else Salvage.SITES[edition][0]]
	_box(Rect2(87,204,486,60),Color(UI.BACKGROUND,0.90))
	_label("SAISON %02d    /    ESCALE %02d SUR 08"%[w.year,w.round+1],102,203,737,64,26,port.color)
	_label(sub,100,696,753,81,35)
	_label(caption,100,766,760,58,24,DIM)
	_label("Réputation %d     •     Respect %d     •     Titres %d"%[w.fame,w.respect,w.titles],100,828,760,65,25,GOLD)
	var practice: bool=Dictionary(w.qual_times).is_empty() and Array(w.legacy).is_empty()
	if _ranking and (not Dictionary(w.practice_times).is_empty() or not practice):
		_btn("Clocks","Général" if _timing else "Chronos",Rect2(1305,212,214,74),_toggle_clocks,GOLD)
	else:
		_btn("Stables","Écuries",Rect2(1305,212,214,74),stables.emit,GOLD)
	_btn("Table","Reprendre" if _ranking else "Classement",Rect2(1541,212,267,74),_toggle,CYAN)
	var heading: String="Général" if _ranking else title
	if _timing: heading="Essais libres" if practice else "Qualifications"
	_label(heading,939,205,355,82,32,CYAN)
	if w.stage in ["camp","practice","inspect"]:
		for j in 2:
			var crew: Array=p.team.active
			var person: Dictionary=Team.CREW[crew[j]] if j<crew.size() else {"species":j,"suit":2}
			var hand:=Pilot.new()
			_stage.add_child(hand)
			hand.fit(person.species,person.suit,port.color,_quiet)
			hand.position=Vector3(-2.3 if j==0 else 2.3,0,0.8)
			hand.rotation.y=-PI*0.5 if j==0 else PI*0.5
			_hands.append(hand)
	if _ranking:
		var ranking:=Weekend.table(w,not _timing,_timing and practice)
		for i in ranking.size():
			var row: Dictionary=ranking[i]
			_box(Rect2(942,308+i*72,860,2),Color(DIM,0.27))
			_label("%02d     %s"%[i+1,Weekend.label(row.id)],964,308+i*72,408,66,28,GOLD if row.id=="player" else Color.WHITE)
			var ms:=int(w.best if row.id=="player" else Dictionary(w.practice_times).get(row.id,0)) if practice else int(row.ms)
			_label(_lap(ms),1378,308+i*72,206,66,26,GOLD)
			var right: String="%d pts"%row.points
			if _timing:
				right="—"
				if ms>0 and ranking[0].ms>0: right="1er" if i==0 else "+%.3f s"%((ms-int(ranking[0].ms))*0.001)
			_label(right,1605,308+i*72,192,66,27,CYAN)
		notice=("Meilleurs essais libres" if practice else "Meilleures qualifications")+" en ambre, tiret sans chrono. Barème de 25, 18, 15, 12, 10, 8, 6 et 4 points. Départage au chrono de qualification."
		if _timing:
			notice="Écart au meilleur temps de la séance en bleu. Le tiret indique un tour manquant ou abandonné."
			if not Array(w.legacy).is_empty(): notice="Ordre de départ conservé depuis la précédente version. Seul ton tour avait été enregistré."
		return
	if w.stage in ["qualify","parade","race"] and Weekend.seal(p)!=w.seal:
		_label("Le montage a changé. Reprends les essais et repasse le contrôle avant de te qualifier.",941,320,853,269,32)
		_btn("Reset","Revenir aux essais",Rect2(940,772,867,95),_act.bind("reset"),GOLD)
		return
	match w.stage:
		"arrival":
			_label("Choisis un sponsor pour cette manche. La prime dépend du résultat et de ta réputation.",940,311,856,132,28)
			for i in 3:
				_btn("Sponsor%d"%i,Weekend.DEALS[i]+"   /   "+Weekend.TERMS[i],Rect2(940,463+138*i,864,113),_act.bind("arrive",i),GOLD)
		"camp":
			_label("Emplacement réservé à %s. Décharge le mécha, installe le banc et prépare ton box pour les essais."%port.name,940,316,858,158,30)
			var pit:=Pit.new()
			pit._crew=Array(p.team.active)
			var staff:=PackedStringArray()
			for tech: String in pit._crew: staff.append(Team.CREW[tech].name)
			_label("Sponsor   •   %s     /     %s"%[w.sponsor,Weekend.TERMS[Weekend.DEALS.find(w.sponsor)]],940,487,858,80,24,GOLD)
			_label("%s\nRefroidir %.2f s    /    Propulsion %.2f s    /    Intégrale %.2f s"%["Équipe locale" if staff.is_empty() else " et ".join(staff),pit.duration(1),pit.duration(2),pit.duration(3)],940,575,860,148,25,CYAN)
			_btn("Camp","Installer l’équipe au paddock",Rect2(940,752,864,112),_act.bind("camp"),GREEN)
		"practice":
			_label("Sors du box avec sept rivaux, chauffe le mécha et lance ton tour. En tribune, change de pilote avec la commande de vue.",940,324,862,152,29)
			_label("Tours terminés   %d     /     Meilleur temps   %s"%[w.laps,"%.3f s"%(w.best*0.001) if w.best else "—"],940,488,862,95,28,GOLD)
			_btn("Practice","Prendre la piste",Rect2(940,635,421,101),_session,CYAN)
			_btn("Stand","Tribune",Rect2(1382,635,422,101),_session.bind("stand"),GOLD)
			_btn("Inspect","Passer au contrôle technique",Rect2(940,758,864,101),_act.bind("inspect"),GREEN)
		"inspect":
			var check:=Weekend.inspection(p)
			_label("%s    /    Puissance %d sur %d"%[check.name,check.power,check.limit],940,332,872,99,29,GOLD)
			var report: String="Modules et locomotion homologués. Le montage sera figé jusqu’à la course." if check.ok else "Montage non conforme. Vérifie la puissance et les pièces équipées au garage."
			_label(report,940,453,865,163,29)
			_btn("Reset","Revenir aux essais",Rect2(940,742,398,111),_act.bind("reset"))
			_btn("Pass","Sceller le montage",Rect2(1351,742,453,111),_act.bind("pass"),GREEN).disabled=not check.ok
		"qualify":
			_label("Départ échelonné avec sept concurrents. Le chrono commence au passage sur la ligne après la chauffe. Le meilleur tour lancé de chacun détermine la grille.",940,315,864,181,28)
			var reference:=Weekend.table(w,false,true)[0] if not w.qual else order[0]
			var title_time: String="Meilleur essai" if not w.qual else "Pole provisoire"
			_label("%s   •   %s   /   %s"%[title_time,Weekend.label(reference.id),_lap(reference.ms)] if reference.ms else "Aucun temps enregistré. La piste est ouverte.",940,506,864,100,27,GOLD)
			if w.qual>0:
				_btn("KeepQual","Conserver la grille  •  P%d"%Weekend.rank(w),Rect2(940,614,864,100),_act.bind("keep_qual"),CYAN)
			else:
				_label("Jaune, boost coupé dans la zone. Rouge, chrono suspendu pendant le dégagement.",940,614,864,100,24,CYAN)
			_btn("Reset","Revenir aux essais",Rect2(940,742,398,111),_act.bind("reset"))
			_btn("Qualify","Lancer la qualification",Rect2(1351,742,453,111),_session,GREEN)
		"parade":
			var id:=String(order[_order].id)
			var pilot:=GameDatabase.get_pilot(id) if id!="player" else {}
			var team:=GameDatabase.get_pilot(Weekend.FIELD[Weekend.Teams.find(w,id)]) if id!="player" else {}
			var machine:=GameDatabase.get_chassis(p.selected_chassis if id=="player" else Weekend.ride(w,id))
			_label("%s    /    %s"%[w.sponsor if id=="player" else team.team,machine.name],940,312,864,95,30,GOLD)
			_label("Ton chrono fixe ta position de départ. Le sponsor suit cette manche depuis les stands." if id=="player" else pilot.bio,940,418,864,175,27)
			_btn("Earlier","‹   Précédent",Rect2(940,625,421,90),_show_pilot.bind(-1))
			_btn("Later","Suivant   ›",Rect2(1382,625,421,90),_show_pilot.bind(1))
			_btn("RetryQual","Nouvelle tentative",Rect2(940,754,421,105),_act.bind("retry_qual"),GOLD)
			_btn("Parade","Grille   •   P%d"%Weekend.rank(w),Rect2(1382,754,422,105),_act.bind("parade"),GREEN)
		"race":
			_label("P%d sur 8     /     %d tours     /     %s"%[Weekend.rank(w),Weekend.race_config(w,p).laps,w.sponsor],940,314,862,109,33,GOLD)
			_label("Touche P ou bouton des stands pour réserver le service au passage suivant. Les rivaux continuent de rouler pendant l’arrêt.",940,455,853,165,29)
			_btn("Immersive","Vestiaires et grille",Rect2(940,631,864,91),_session.bind("immersive"),CYAN)
			_btn("Reset","Annuler le chrono",Rect2(940,742,398,111),_act.bind("reset"))
			_btn("Race","Départ",Rect2(1351,742,453,111),_session,GREEN)
		"press":
			var last: Dictionary=w.last
			_label("P%d  ›  %s      +%d pts    /    Sponsor +%d CR"%[last.qual,"P%d"%last.place if last.place else "Abandon",last.award,last.sponsor],940,307,866,82,29,GOLD)
			_label("Stands    %d arrêt(s)   •   %.2f s    /    Ta réaction ?"%[last.stops,last.time*0.001],940,389,866,74,26)
			for i in 3:
				_btn("Press%d"%i,Weekend.PRESS[i]+"    •    "+["Réputation +2","Respect +1 et réputation +1","Pari sur la prochaine course"][i],Rect2(940,482+131*i,864,108),_act.bind("press",i),CYAN).disabled=i==2 and w.round==7
			notice="Annoncer une victoire rapporte 7 de réputation si tu gagnes la prochaine manche. Sinon, tu en perds 2." if w.round<7 else "C’est la dernière conférence de presse de la saison."
		"travel","final":
			var last: Dictionary=w.last
			var final: bool=w.stage=="final"
			_label("Général    •    P%d sur 8    /    %d points"%[Weekend.rank(w,true),w.points],940,337,865,91,32,GOLD)
			_label("En une    /    %s\n%s"%[last.interview,"Victoire annoncée. Le paddock attend la suite." if w.promise else ("L’équipe te félicite pour le titre !" if final and Weekend.rank(w,true)==1 else "Les équipes préparent le prochain départ.")],940,456,855,184,29)
			_btn("Travel","Nouvelle saison" if final else "Décoller vers "+String(Ports.PORTS[Weekend.VENUES[w.round+1]].name),Rect2(940,742,864,111),_act.bind("again" if final else "travel"),GREEN)
	if notice=="" and not Array(w.legacy).is_empty(): notice="Grille de la version précédente conservée. Une nouvelle qualification la remplace par des tours lancés."
	if notice=="": notice="Grand Tour    •    %d points   /   %s    •    Progression sauvegardée après chaque étape."%[w.points,w.sponsor if w.sponsor!="" else "Sponsor libre"]
