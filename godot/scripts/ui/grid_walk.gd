extends Control

## Optional walk and formation lane. No timer, penalty or profile mutation here.
signal depart
signal closed
const Workshop := preload("res://scripts/world/start_garage.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Weekend := preload("res://scripts/data/race_weekend.gd")
const Teams := preload("res://scripts/data/league_teams.gd")
const Repair := preload("res://scripts/world/dock_repair.gd")
const CYAN := Color("87f5ed")
const GOLD := Color("ffce69")
const PALE := Color("c4d9e8")
const INK := Color("061422ee")
const PAD := Vector3(-3.1,.37,1.3)
enum Phase {LOCKER, WALK, BOARD, READY, DRIVE, GRID, INBOUND, BOX, TOUR}
var phase:=Phase.LOCKER
var config:Dictionary={}
var damage:Dictionary={}
var road_film:Dictionary={}
var garage:=Workshop.new()
var pilot:Pilot
var seat:=0
var _speed:=0.0
var _time:=0.0
var _autopilot:=false
var _ended:=false
var _fingers: Dictionary = {}
var _spin:=0.0
var _title: Label
var _hint: Label
var _detail: Label
var _action: Button
var _side:Control
var _arrows: Array[Button]=[]
var _large:=false
var _tour_line:Label
var _choice:=0
@onready var save:=get_node("/root/SaveSystem") as SaveSystemService

func _ready()->void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var profile:=save.profile
	theme=UI.create_theme(profile.settings)
	_large=bool(profile.settings.large_text)
	add_child(garage)
	if phase==Phase.TOUR:
		garage.build(profile,false)
		_tour()
		return
	var back:=phase==Phase.INBOUND
	garage.build(profile,true,config.roster[0].grid_slot,back)
	garage.mount_machine(profile,profile.selected_chassis,"",CYAN,damage)
	garage.hatch(1.0 if back else 0.0)
	garage.raise_gate(1.0 if back else 0.0)
	garage.lift.position=PAD
	garage.lift.visible=not back
	for i in 2: garage.technician(3.1 if i else -3.1,-.38,1+i,GOLD)
	if back:
		if road_film.has(profile.selected_chassis):
			garage.vehicle.impact_rig.residue.restore(road_film[profile.selected_chassis])
		else:
			road_film = {}
		garage.vehicle.position=garage.finish+garage.service
		garage.vehicle.rotation.y=PI
	else:
		_pilot(false)
	_panel(Rect2(56,44,1300,123))
	_title=_label("",Rect2(86,55,1238,55),35,CYAN)
	_detail=_label("",Rect2(86,111,1250,43),25,PALE)
	_button("Skip","Podium   ›" if back else "Passer   ›",Rect2(1546,55,307,98),_finish.bind(true))
	_panel(Rect2(56,886,1788,144))
	_hint=_label("",Rect2(86,894,1060,125),28,Color.WHITE)
	_action=_button("Action","",Rect2(1178,906,642,101),act)
	_action.grab_focus()
	var words := ["‹   Gauche","Droite   ›","Frein","Gaz"]
	for i in 4:
		var b:=_button("Drive%d"%i,words[i],Rect2([56,328,1316,1588][i],735,254,120),func()->void:pass)
		b.focus_mode=FOCUS_NONE
		_arrows.append(b)
	_refresh()
	_camera()

func _panel(rect:Rect2)->void:
	var surface:=ColorRect.new()
	surface.color=INK
	surface.position=rect.position
	surface.size=rect.size
	surface.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(surface)
	var edge:=ColorRect.new()
	edge.color=CYAN
	edge.size=Vector2(5,rect.size.y)
	surface.add_child(edge)

func _label(words:String,rect:Rect2,px:int,tint:Color,holder:Control=self)->Label:
	var label:=Label.new()
	holder.add_child(label)
	label.position=rect.position
	label.size=rect.size
	label.add_theme_font_size_override("font_size",px+(2 if _large else 0))
	label.add_theme_color_override("font_color",tint)
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter=MOUSE_FILTER_IGNORE
	label.text=words
	return label

func _button(id:String,words:String,rect:Rect2,callback:Callable)->Button:
	var b:=Button.new()
	b.name=id
	add_child(b)
	b.position=rect.position
	b.size=rect.size
	b.text=words
	b.add_theme_font_size_override("font_size",28 if _large else 26)
	b.add_theme_color_override("font_color",CYAN)
	b.pressed.connect(callback)
	return b

func _pilot(suited:bool)->void:
	var at:=Vector3(-7.8,0,3.8)
	if pilot:
		at=pilot.position
		pilot.queue_free()
	pilot=Pilot.new()
	garage.add_child(pilot)
	var p:=save.profile
	var style:=Style.for_chassis(p,p.selected_chassis)
	pilot.fit(style.pilot,style.suit if suited else (int(style.suit)+1)%4,Color(p.paints[p.selected_chassis]) if suited else PALE,garage.quiet)
	pilot.position=at
	pilot.rotation.y=-PI*.61

func _pedals(event:InputEvent)->void:
	var touch:=event as InputEventScreenTouch
	var drag:=event as InputEventScreenDrag
	if not touch and not drag:return
	var finger:=touch.index if touch else drag.index
	var at:=touch.position if touch else drag.position
	var active:=_fingers.has(finger)
	if drag and not active:return
	if not touch or (touch.pressed and not touch.canceled):
		for i in _arrows.size():
			if _arrows[i].get_global_rect().has_point(at):
				_fingers[finger]=i
				get_viewport().set_input_as_handled()
				return
	if active:
		_fingers.erase(finger)
		get_viewport().set_input_as_handled()

func _controls()->Vector2:
	var axis:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_A):axis.x=-1
	if Input.is_key_pressed(KEY_D):axis.x=1
	if Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_W):axis.y=-1
	if Input.is_key_pressed(KEY_S):axis.y=1
	if phase in [Phase.DRIVE,Phase.INBOUND]:
		for i in _arrows.size():
			var b:=_arrows[i]
			var held:=b.button_pressed or i in _fingers.values()
			b.modulate=GOLD if held else Color.WHITE
			if held:
				match i:
					0: axis.x=-1
					1: axis.x=1
					2: axis.y=1
					3:
						if axis.y<=0:axis.y=-1
	return axis

func _input(event:InputEvent)->void:
	if is_queued_for_deletion() or _ended:return
	if phase in [Phase.DRIVE,Phase.INBOUND]:_pedals(event)
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish(false)
	elif event is InputEventKey:
		var key:=event as InputEventKey
		if not key.pressed or key.echo:return
		if phase==Phase.TOUR and key.keycode in [KEY_Q,KEY_D]:
			get_viewport().set_input_as_handled()
			_change(-1 if key.keycode==KEY_Q else 1)
		elif key.keycode==KEY_E:
			get_viewport().set_input_as_handled()
			act()

func _change(by:int)->void:
	seat=posmod(seat+by,Weekend.FIELD.size())
	_show_seat()

func _tour()->void:
	_panel(Rect2(48,38,1824,113))
	_title=_label("",Rect2(81,50,1400,82),37,CYAN)
	_panel(Rect2(1150,172,722,857))
	_side=Control.new()
	add_child(_side)
	_side.mouse_filter=MOUSE_FILTER_IGNORE
	_button("Close","‹   Championnat",Rect2(1510,55,333,80),_finish.bind(false))
	_button("Previous","‹   Box précédent",Rect2(48,923,313,107),_change.bind(-1))
	_button("Next","Box suivant   ›",Rect2(370,923,316,107),_change.bind(1)).grab_focus()
	_button("Inspect","Tourner la vue",Rect2(698,923,409,107),_orbit)
	_panel(Rect2(48,794,1058,104))
	_tour_line=_label("",Rect2(74,799,1006,90),26,GOLD)
	_show_seat()

func _orbit()->void:
	_choice=(_choice+1)%4
	_camera()

func _show_seat()->void:
	for child in _side.get_children():
		_side.remove_child(child)
		child.queue_free()
	var w:Dictionary=save.profile.weekend
	var s:Dictionary=w.teams[seat]
	var owner:=GameDatabase.get_pilot(Weekend.FIELD[seat])
	var driver:=GameDatabase.get_pilot(s.driver)
	var craft:=Teams.vehicle(s,seat)
	var report:Dictionary={}
	if s.damage>0:
		report={"track":Dictionary(w.last).get("track",Weekend.VENUES[w.round]) if not Dictionary(w.last).is_empty() else Weekend.VENUES[w.round],
			"craft":craft,"left":0.0,"right":0.0,"hull":float(s.damage)*.01}
	var tint:=Color(String(owner.paint))
	garage.mount_machine(save.profile,craft,s.driver,tint,report)
	garage.vehicle.rotation.y=PI
	garage.fix(report)
	for i in 1+int(s.mechanics):
		garage.technician((3.45 if i%2 else -3.45),-1.6+float(i/2)*2.65,seat+i,tint)
	_title.text="BOX %02d   /   %s   ·   %s"%[seat+1,String(owner.team).to_upper(),Teams.SPONSORS[s.sponsor]]
	_label(driver.name,Rect2(1186,189,636,66),39,tint,_side)
	var listed:=String(GameDatabase.get_chassis(craft).name)
	var status:="Sous licence indépendante" if s.leased else "Machine de réserve" if s.spare else "Essai privé en cours" if s.test else "Machine titulaire"
	_label("%s    /    %s"%[listed,status],Rect2(1186,256,644,89),27,Color.WHITE,_side)
	_label("Budget    %d CR      /      %d pts pilote"%[s.funds,w.standings[s.driver]],Rect2(1186,347,650,55),27,GOLD,_side)
	_label("Partenaire    %s     •     Prototype niv. %d"%[Teams.SPONSORS[s.sponsor],s.upgrade],Rect2(1186,408,649,52),24,PALE,_side)
	var names:=PackedStringArray()
	for i in int(s.mechanics):
		names.append("%s   /   %s"%[Teams.ENGINEERS[(seat+i*2)%7],Teams.ROLES[i]])
	_label("ATELIER     /     %d RENFORTS"%s.mechanics,Rect2(1186,490,641,49),24,CYAN,_side)
	_label("\n".join(names) if not names.is_empty() else "Équipe locale de permanence",Rect2(1186,543,645,129),25,Color.WHITE,_side)
	var logbook:=PackedStringArray()
	for item:int in s.news:logbook.append(Teams.EVENTS[item])
	_label("JOURNAL DU BOX",Rect2(1186,697,638,48),24,CYAN,_side)
	_label("   ›   ".join(logbook),Rect2(1186,753,641,122),25,PALE,_side)
	var move:="Transfert   /   %s remplace %s."%[driver.name,Weekend.label(s.previous)] if s.previous!="" else "Frais et réparations déduits après chaque course."
	_label(move,Rect2(1186,895,648,102),24,GOLD,_side)
	_clock_reset()
	_tour_status()
	_camera()

func _clock_reset()->void:
	_time=0.0
	_spin=0.0

func _tour_status()->void:
	var s:Dictionary=save.profile.weekend.teams[seat]
	var last:="Aucune sortie" if Dictionary(save.profile.weekend.last).is_empty() else ("Abandon" if s.place==0 else "Dernier résultat du box   P%d"%s.place)
	var work:=garage.repair.status() if garage.repair else ("Essais de propulsion" if s.test else "Contrôle des fixations")
	_tour_line.text="%s    /    %s"%[last,work]

func _phase(next:Phase)->void:
	phase=next
	_fingers.clear()
	_time=0
	_autopilot=false
	_refresh()

func _refresh()->void:
	var slot:=int(config.roster[0].grid_slot)+1
	_detail.text="%s    /    %s    /    Position %d sur 8"%[GameDatabase.get_chassis(save.profile.selected_chassis).name,Weekend.track(save.profile.weekend).name,slot]
	for b in _arrows:b.visible=phase==Phase.DRIVE or phase==Phase.INBOUND
	match phase:
		Phase.LOCKER:
			_title.text="01   /   VESTIAIRES"
			var suit:=Style.for_chassis(save.profile,save.profile.selected_chassis)
			_hint.text="Combinaison %s prête. L’équipe attend près du mécha."%Style.CHOICES.suit[suit.suit]
			_action.text="Enfiler la combinaison"
		Phase.WALK:
			_title.text="02   /   REJOINDRE LA NACELLE"
			_hint.text="Marche avec les flèches ou ZQSD jusqu’à la plateforme jaune. E active le guidage."
			_action.text="Rejoindre le mécha"
		Phase.BOARD:
			_title.text="03   /   EMBARQUEMENT"
			_hint.text="Montée à bord. Contrôle du verrouillage de la verrière."
			_action.text="Accélérer l’embarquement"
		Phase.READY:
			_title.text="04   /   MISE EN ROUTE"
			_hint.text="Verrière verrouillée. Démarre les moteurs pour libérer les vérins."
			_action.text="Démarrer les moteurs"
		Phase.DRIVE,Phase.INBOUND:
			_title.text="05   /   VOIE DE SORTIE" if phase==Phase.DRIVE else "RETOUR AU PADDOCK"
			_action.text="Pilotage assisté" if not _autopilot else "Reprendre la main"
			_hint.text="Flèches ou ZQSD pour conduire. Place-toi dans le cadre jaune."
		Phase.GRID:
			_title.text="06   /   GRILLE    •    P%d"%slot
			_hint.text="Le commissaire a validé ta position. Les feux de départ prennent le relais."
			_action.text="Rejoindre la course"
		Phase.BOX:
			_title.text="07   /   CONTRÔLE À L’ARRIVÉE"
			_hint.text="Machine intacte. Aucune intervention nécessaire."
			if garage.repair: _hint.text=garage.repair.status()
			if garage.wash: _hint.text=garage.vehicle.impact_rig.residue.status()
			_action.text="Podium et presse"

func act()->void:
	if _ended:return
	match phase:
		Phase.LOCKER:
			_pilot(true)
			_phase(Phase.WALK)
		Phase.WALK: _autopilot=true
		Phase.BOARD: _time=3.0
		Phase.READY: _phase(Phase.DRIVE)
		Phase.DRIVE,Phase.INBOUND:
			_autopilot=not _autopilot
			_refresh()
		Phase.GRID,Phase.BOX: _finish(true)
		Phase.TOUR: _orbit()

func _finish(skip:bool)->void:
	if _ended:return
	_ended=true
	set_process(false)
	if skip and phase not in [Phase.TOUR,Phase.BOX,Phase.INBOUND]:depart.emit()
	else:closed.emit()

func _process(delta:float)->void:
	if _ended:return
	var dt:=minf(.15,delta)
	advance(dt,_controls())

func advance(dt:float,axis:Vector2)->void:
	_time+=dt
	garage.advance(dt)
	match phase:
		Phase.TOUR:
			_tour_status()
			if not garage.quiet:_spin=.12*sin(_time*.48)
			if save.profile.weekend.teams[seat].test:
				garage.vehicle.set_motion(.32,0,false,0)
		Phase.WALK:
			if axis.length_squared()>.08:_autopilot=false
			var prev:=pilot.position
			var next:=prev.move_toward(PAD,dt*4.8) if _autopilot else prev+Vector3(axis.x,0,axis.y)*dt*4.6
			next.x=clampf(next.x,-8.6,-2.95)
			next.z=clampf(next.z,.58,6.35)
			next.y=.34*smoothstep(-4.52,-3.85,next.x)
			pilot.position=next
			pilot.pose(Vector2(next.x-prev.x,next.z-prev.z),next.distance_to(prev),_time)
			if next.distance_to(PAD)<.58:_phase(Phase.BOARD)
		Phase.BOARD:_board()
		Phase.DRIVE,Phase.INBOUND:_drive(axis,dt)
		Phase.BOX:
			if garage.repair:_hint.text=garage.repair.status()+"    /    Le classement est enregistré."
			if not road_film.is_empty():
				var residue := garage.vehicle.impact_rig.residue
				if garage.wash and garage.wash.clean:
					road_film = {}
					_hint.text = "Carrosserie nettoyée. Le classement est enregistré."
				else:
					_hint.text = residue.status()
	_camera()

func _board()->void:
	var cycle:=_time*3.0 if garage.quiet else _time
	var end:=garage.chair
	var ledge:=Vector3(PAD.x,end.y+.32,end.z)
	var step:=smoothstep(1.24,2.24,cycle)
	garage.lift.position=PAD.lerp(ledge,smoothstep(0,1.24,cycle))
	pilot.position=garage.lift.position.lerp(end-Vector3.UP*.95,step)
	pilot.rotation.y=-PI*.5*(1.0-step)
	pilot.pose(Vector2.ZERO,0,_time)
	for leg in pilot.thighs:leg.rotation.x=step*1.25
	for arm in pilot.arms:arm.rotation.x=step*1.05
	pilot.visible=cycle<2.1
	garage.lift.visible=cycle<2.17
	garage.hatch(smoothstep(2.0,2.96,cycle))
	if cycle>=3:_phase(Phase.READY)

func _drive(axis:Vector2,dt:float)->void:
	var back:=phase==Phase.INBOUND
	var f:=1.0 if back else smoothstep(0,1.2,_time)
	garage.raise_gate(f)
	for j in garage.crew.size():
		var worker:=garage.crew[j]
		worker.position.x=(-1 if j==0 else 1)*(3.1+f*2.15)
		worker.position.y=.32*(1.0-f)
	var craft:=garage.vehicle
	var target:=garage.service if back else garage.finish+garage.service
	if axis.length_squared()>.08 and _autopilot:
		_autopilot=false
		_refresh()
	var power:=1.0 if _autopilot else -axis.y
	var near:=absf(target.z-craft.position.z)
	var limit:=18.0 if near>10 else 6.0
	_speed=move_toward(_speed,limit*maxf(0,power) if f>.98 else 0.0,(24.0 if power<0 else 10.0)*dt)
	var x:=move_toward(craft.position.x,target.x,dt*4) if _autopilot else craft.position.x+axis.x*dt*5.25*(-1 if back else 1)
	var lane:=1.34 if craft.position.z> -14 else 5.2
	craft.position.x=clampf(x,-lane,lane)
	craft.position.z=move_toward(craft.position.z,target.z,_speed*dt)
	craft.position.y=target.y-.34*smoothstep(3.4,5.4,-craft.position.z)
	craft.set_motion(_speed/34.0,axis.x*.5,false,float(damage.get("hull",0.0)))
	var gap:=absf(craft.position.x-target.x)
	_hint.text="%d km/h    •    %.0f m    /    %s"%[roundi(_speed*3.6),near,"Centre le mécha dans le cadre jaune." if near<1 else "Direction et frein manuels." if not _autopilot else "Guidage actif. Une direction rend la main."]
	if near<.12 and gap<=.85:
		craft.position=target
		_speed=0
		craft.set_motion(0,0,false,float(damage.get("hull",0.0)))
		if back:
			garage.raise_gate(0.0)
			garage.fix(damage)
			garage.receive(not road_film.is_empty())
			if garage.repair and damage==save.profile.dock_repair:
				garage.repair.completed.connect(_repair_done)
		_phase(Phase.BOX if back else Phase.GRID)

func _repair_done()->void:
	if not save.finish_repairs(damage):
		_detail.text="Ordre de réparation conservé. Vérifie le garage au retour."

func _camera()->void:
	var eye:=Vector3(-7.8,5.5,9.3)
	var aim:=Vector3(-2,1.45,.25)
	if phase==Phase.TOUR:
		var angle:=_spin+_choice*PI*.5+.52
		eye=Vector3(sin(angle)*10.7,4.9,cos(angle)*10.7)
		aim=Vector3(0,1.73,0)+Vector3(cos(angle),0,-sin(angle))*3.48
		eye+=Vector3(cos(angle),0,-sin(angle))*3.48
	elif phase==Phase.LOCKER:
		eye=Vector3(-5.4,2.65,7.8)
		aim=Vector3(-7.4,1.37,3.4)
	elif phase==Phase.WALK:
		eye=Vector3(-5.6,6.2,10.0)
		aim=Vector3(-4.7,1.0,1.4)
	elif phase in [Phase.DRIVE,Phase.INBOUND,Phase.GRID]:
		aim=garage.vehicle.position+Vector3.UP*1.28
		eye=aim+Vector3(0,4.25,-8.9 if phase==Phase.INBOUND else 8.9)
		if phase==Phase.INBOUND and garage.vehicle.position.z> -20.0:eye=aim+Vector3(7.7,4.0,5.0)
	elif phase==Phase.BOX: aim=Vector3(0,1.2,0)
	garage.camera.position=eye
	garage.camera.look_at(aim)
