extends Control
## Free sessions begin and end in the same part of the paddock. Only the
## challenge badges persist. A loan and the baseline are never garage edits.
signal launch(config: Dictionary)
signal review(stage: Dictionary)
signal shop(scrap: bool, part: String)
signal leave

const Run := preload("res://scripts/race/paddock_run.gd")
const Variants := preload("res://scripts/data/track_variants.gd")
const Team := preload("res://scripts/data/dock_team.gd")
const Chart := preload("res://scripts/ui/dock_recon.gd")
const CYAN := Color("78ecff")
const GOLD := Color("ffdb54")
const GREEN := Color("8af3b1")
const DIM := Color("acbfd6")
const PANEL := Color("122a40")
var state: Dictionary
var _save: SaveSystemService
var _notice: Label
var _large := false
var _paper: Control
var _button: Button

func open(save: SaveSystemService, data: Dictionary) -> void:
	_save = save
	_large = bool(Dictionary(save.profile.settings).get("large_text",false))
	state = data.duplicate(true)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_render()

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
	label.add_theme_font_size_override("font_size",px+(2 if _large else 0))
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
	btn.add_theme_color_override("font_color",tint)
	btn.pressed.connect(action)
	_put(btn,rect)
	return btn

func _render() -> void:
	if _paper:
		remove_child(_paper)
		_paper.queue_free()
	_paper = Control.new()
	add_child(_paper)
	_paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box(Rect2(0,0,1920,1080),Color("02081499"))
	_box(Rect2(200,88,1520,904),Color("081728fc"))
	_box(Rect2(200,88,1520,6),CYAN)
	_button = _btn("Close","‹   Retour",Rect2(1448,123,214,78),back)
	_notice = _label("",260,891,1400,72,23,GOLD)
	if state.has("error"): _notice.text = state.error
	if state.has("report"): _summary()
	elif state.kind=="rivals": _rivals()
	elif state.kind=="incident": _debrief()
	else: _sample()
	_button.grab_focus()

func back() -> void:
	if state.kind=="sample":
		shop.emit(state.scrap,state.part)
	elif state.has("report") and state.has("rival"):
		_invite()
	elif state.has("report") and state.kind=="incident":
		state.erase("report")
		_render()
	else:
		leave.emit()

func _heading(title: String, subtitle: String) -> void:
	_label(title,258,118,1170,81,39,CYAN)
	_label(subtitle,260,209,1390,75,27)
	_box(Rect2(260,300,1400,2),Color("39617e"))

func _run(stage: Dictionary) -> void:
	var config := Run.configure(_save.profile, stage)
	if config.is_empty():
		_notice.text = "Montage incompatible ou hors budget. Modifiez le plan ou le montage à l’atelier."
		return
	launch.emit(config)

func _rivals() -> void:
	var id := String(state.rival)
	var pilot := GameDatabase.get_pilot(id)
	var trust: Dictionary = _save.profile.paddock_rivals[id]
	var score := Array(trust.cleared).size()
	var track := Variants.spec(state.track,state.variant)
	_heading("INVITATIONS    /    "+String(pilot.name).to_upper(),"%s   •   %s   •   Confiance %d/4   •   %s" % [track.name,Variants.TITLES[int(state.variant)],score,GameDatabase.get_chassis(Run.MACHINES[id]).name])
	var names := ["duel","shadow","speed","rematch","loan"]
	for i in names.size():
		var kind: String = names[i]
		var unlocked := Run.unlocked(trust,kind)
		var stage := state.duplicate(true)
		stage.kind = kind
		var text: String = Run.GOALS[kind]
		if not unlocked:
			text = "Terminez une course avec un contact contre ce pilote." if kind=="rematch" else "Réussissez deux défis différents pour obtenir le prêt."
		var done: bool = kind in trust.cleared
		var y := 327+i*112
		_box(Rect2(260,y,1400,97),PANEL)
		_box(Rect2(260,y,6,97),GREEN if done else CYAN if unlocked else DIM)
		var title := String(Run.NAMES[kind])
		var b := _btn("Run"+str(i),title,Rect2(278,y+9,322,79),_run.bind(stage),GREEN if done else GOLD)
		b.disabled = not unlocked
		_label(text,631,y+2,840,93,24,Color.WHITE if unlocked else DIM)
		_label("Validé" if done else ("Prêt" if unlocked else "Bloqué"),1493,y,155,96,23,GREEN if done else DIM)
		if i==0: _button=b
	if _notice.text=="": _notice.text = "Les défis gardent votre progression entre les escales. Le prêt dure un tour. Aucune prime de championnat."

func _invite() -> void:
	state = {"kind":"rivals","rival":state.rival,"track":state.track,"variant":state.variant}
	_render()

func _variant() -> void:
	state.variant = posmod(int(state.variant)+1,4)
	state.erase("baseline")
	state.erase("report")
	_render()

func _sample() -> void:
	var track := Variants.spec(state.track,state.variant)
	var item := GameDatabase.get_module_option(state.slot,state.part)
	var current := GameDatabase.get_module_option(state.slot,_save.get_loadout()[state.slot])
	_heading("ESSAI AVANT ACHAT    /    "+String(track.name).to_upper(),"A   "+String(current.name)+"      /      B   "+String(item.name)+"      •      Prêt sans frais")
	_label("Secteur de mesure",260,320,750,70,30,CYAN)
	_btn("Layout","Tracé   /   "+String(Variants.TITLES[int(state.variant)])+"   ›",Rect2(1140,323,520,75),_variant,GOLD)
	var chart := Chart.new()
	chart.survey(track,_large)
	for i in chart.sectors.size():
		var sector := chart.sectors[i]
		var x := 260+i*473
		_box(Rect2(x,419,454,281),PANEL)
		_label("0%d    /    %s" % [i+1,sector.kind],x+21,440,409,48,22,CYAN)
		_label(sector.title,x+21,489,409,93,30)
		var begin := maxf(0.0,float(sector.start)-112.0)
		var end := float(sector.end)+70.0
		_label("%d m   •   départ lancé" % roundi(end-begin),x+21,601,406,54,24,DIM)
		var stage := state.duplicate(true)
		stage.merge({"start":begin,"end":end,"section":sector.title,"pass_b":false},true)
		var b := _btn("Sector"+str(i),"Départ A   ›",Rect2(x,721,454,99),_run.bind(stage),GOLD)
		if i==0: _button=b
	chart.free()
	_notice.text = "Pilotez les deux passages. Seule la pièce change. Comparez le chrono, la maniabilité, la chauffe et le blindage."

func _inspect(delta: int, size: int) -> void:
	state.event = posmod(int(state.get("event",0))+delta,size)
	_render()

func _cycle_plan(ids: Array[int]) -> void:
	state.plan = ids[posmod(ids.find(int(state.get("plan",-1)))+1,ids.size())]
	_render()

func _debrief() -> void:
	var logbook: Dictionary = _save.profile.debrief
	var events: Array = logbook.events
	var index := clampi(int(state.get("event",0)),0,events.size()-1)
	var hit: Dictionary = events[index]
	var track := Variants.spec(logbook.track,logbook.variant)
	var cause: Array = Run.CAUSES[hit.cause]
	var guest := "  •  "+String(GameDatabase.get_pilot(hit.other).name) if hit.other!="" else ""
	var offset := fposmod(float(hit.distance),float(logbook.length))
	var lap := 1+floori(float(hit.distance)/float(logbook.length))
	_heading("DÉBRIEF    /    "+String(track.name).to_upper(),"%s    •    Tour %d    •    %d m    •    %.2f s%s" % [GameDatabase.get_chassis(logbook.craft).name,lap,roundi(offset),hit.at,guest])
	_btn("PrevHit","‹",Rect2(260,330,89,87),_inspect.bind(-1,events.size())).disabled = events.size()<2
	_btn("NextHit","›",Rect2(1571,330,89,87),_inspect.bind(1,events.size())).disabled = events.size()<2
	var side := "Flanc gauche" if hit.side<0 else ("Flanc droit" if hit.side>0 else "Coque")
	_label("%02d / %02d    •    %s%s    /    %s" % [index+1,events.size(),cause[0],guest,side],374,325,1175,97,32,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_box(Rect2(260,428,1400,180),PANEL)
	_label("Au contact    /    %d km/h    •    Chaleur %d %%    •    Voie %s" % [roundi(float(hit.speed)*3.6),roundi(float(hit.heat)*100),"gauche" if hit.lane< -0.15 else ("droite" if hit.lane>0.15 else "centrale")],285,430,1320,51,25,CYAN)
	_label("Blindage restant   %d %%    •    Usure de la propulsion    G   %d %%    /    D   %d %%" % [roundi(hit.armor*100),roundi(hit.left*100),roundi(hit.right*100)],285,478,1320,50,24,GOLD)
	_label(cause[1],285,530,1330,72,25)
	var craft := String(_save.profile.selected_chassis)
	var plans: Dictionary = Dictionary(_save.profile.plans).get(craft,{})
	var ids: Array[int] = [-1]
	for i in 6:
		if plans.has(str(i)): ids.append(i)
	var plan := str(state.get("plan",-1))
	var nameplate := String(plans[plan].name) if plans.has(plan) else "Montage actif"
	_label("Entraînement    /    "+String(GameDatabase.get_chassis(craft).name),260,633,818,72,26,DIM)
	_btn("SwitchPlan",nameplate+"   ›",Rect2(1072,620,588,91),_cycle_plan.bind(ids),CYAN).disabled=ids.size()<2
	var stage := state.duplicate(true)
	stage.merge({"start":fposmod(offset-148.0,logbook.length),"section":cause[0],"variant":int(logbook.variant),"track":logbook.track,"event":index},true)
	stage["end"] = float(stage.start)+246.0
	_button = _btn("Review","Revoir à vitesse ×0,5",Rect2(260,757,667,108),review.emit.bind(stage),CYAN)
	_btn("Practice","Reprendre 148 m avant le choc",Rect2(945,757,715,108),_run.bind(stage),GOLD)
	if _notice.text=="":
		var note := Team.notice(_save.profile.team)
		_notice.text = note if note!="" else "Essai solo sans classement. Choisissez un plan enregistré à l’atelier pour tester une autre configuration."

func _summary() -> void:
	var report: Dictionary = state.report
	var trial: bool = state.kind=="sample"
	var paired: bool = trial and state.pass_b and state.has("baseline") and report.done
	var title := "PASSAGE TERMINÉ" if report.done else "PASSAGE INTERROMPU"
	if state.has("rival") or state.kind=="incident": title = "OBJECTIF ATTEINT" if report.success else "OBJECTIF MANQUÉ"
	if paired: title = "COMPARAISON    /    A ET B"
	var track := Variants.spec(state.track,state.variant)
	var suffix := String(state.get("section",Run.NAMES[state.kind]))
	if state.has("rival"): suffix = String(GameDatabase.get_pilot(state.rival).name)+"   •   "+String(Run.NAMES[state.kind])
	_heading(title,track.name+"    /    "+suffix)
	var labels := ["Temps","Pointe","Maniabilité (indice)","Chauffe maxi","Blindage final","Boost restant"]
	var keys := ["elapsed","speed","handling","heat","armor","boost"]
	var baseline: Dictionary = state.get("baseline",{})
	_label("MESURES",278,311,420,70,22,DIM)
	_label("A   /   Actuel" if paired else "Passage",743,311,302,70,23,CYAN)
	if paired:
		_label("B   /   Prêt",1044,311,330,70,23,GOLD)
		_label("Écart B - A",1350,311,294,70,23,DIM)
	for i in keys.size():
		var y := 378+i*53
		var k: String = keys[i]
		if i%2==0: _box(Rect2(260,y,1400,51),PANEL)
		_label(labels[i],278,y,428,51,24)
		_label(_measure(k,baseline[k] if paired else report[k]),743,y,300,51,26,CYAN)
		if paired:
			_label(_measure(k,report[k]),1044,y,281,51,26,GOLD)
			var diff := float(report[k])-float(baseline[k])
			_label(_measure(k,diff,true),1350,y,280,51,24,GREEN if diff*(1 if k in ["armor","boost","speed","handling"] else -1)>0 else DIM)
	var retry := state.duplicate(true)
	retry.erase("report")
	retry.erase("error")
	_button = _btn("Repeat","Recommencer",Rect2(260,773,382,95),_run.bind(retry))
	if trial:
		var loan := String(GameDatabase.get_module_option(state.slot,state.part).name)
		var control := "Temps hors piste   %.2f s" % report.shoulder
		if paired: control = "Temps hors piste   A   %.2f s    /    B   %.2f s" % [baseline.shoulder,report.shoulder]
		_label(loan+"    •    "+control,266,699,1390,63,24,GOLD)
		if not state.pass_b and report.done:
			var next := retry.duplicate(true)
			next["pass_b"] = true
			next["baseline"] = report
			_button = _btn("PassB","B   /   Avec la pièce",Rect2(662,773,509,95),_run.bind(next),GOLD)
		else:
			_btn("Select","Changer de secteur",Rect2(662,773,509,95),_sample_again,CYAN)
		_btn("Offer","Retour au vendeur",Rect2(1192,773,468,95),back,CYAN)
		if _notice.text=="": _notice.text = "Crédits et équipement inchangés. Confirmez tout achat directement au comptoir."
	elif state.has("rival"):
		var trust: Dictionary = _save.profile.paddock_rivals[state.rival]
		_label(_goal_result(report),269,698,1350,68,24,GOLD)
		_btn("Return","Invitations",Rect2(662,773,555,95),_invite,CYAN)
		if _notice.text=="": _notice.text = "Confiance %d/4   •   %s" % [Array(trust.cleared).size(),"Prêt disponible" if Run.unlocked(trust,"loan") else "Réussissez deux défis différents pour emprunter la machine."]
	else:
		_btn("Return","Débrief" if state.kind=="incident" else "Retour au quai",Rect2(662,773,555,95),back,CYAN)
		_notice.text = "Incidents relevés   •   %d     /     Aucun effet sur les records et l’équipement." % int(report.hits)

func _measure(k: String, value: float, signed := false) -> String:
	var prefix := "+" if signed and value>0 else ""
	if k=="elapsed": return prefix+"%.3f s" % value
	if k=="handling": return prefix+"%.1f" % (value*100.0)
	if k=="speed": return prefix+"%.1f km/h" % value
	return prefix+("%.1f pts" if signed else "%.1f %%") % (value*100.0)

func _goal_result(report: Dictionary) -> String:
	match state.kind:
		"speed": return "Pointe tenue %.2f s sur 1 s demandée" % report.streak
		"shadow": return "Aspiration %.2f s sur 1,5 s demandée" % report.wake
		"loan": return "Fin du prêt. Votre mécha est de retour au quai."
	return "Place %d/2    •    %s" % [report.position,"Contact enregistré" if report.contact else "Sans contact"]

func _sample_again() -> void:
	for key: String in ["report","baseline","pass_b","error"]: state.erase(key)
	_render()
