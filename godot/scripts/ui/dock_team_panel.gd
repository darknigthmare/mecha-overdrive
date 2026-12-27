extends Control
signal closed

const Team := preload("res://scripts/data/dock_team.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Art := preload("res://scripts/ui/league_art.gd")
const Lines := preload("res://scripts/world/track_lines.gd")
const TABS := ["Effectif", "Ingénieure", "Vitrine", "Enseigne"]
const QUESTIONS := ["Mon mécha", "Le circuit local", "Les préparatifs"]
@onready var _save := get_node("/root/SaveSystem") as SaveSystemService
var _team: Dictionary
var _selected := "ines"
var _page := 0
var _question := 0
var _shelf := 0
var _confirm := false
var _message := ""
var _tint := UI.CYAN
var _large := false
var _buttons: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.create_theme(_save.profile.settings)
	_large = bool(Dictionary(_save.profile.settings).get("large_text",false))
	_shelf = maxi(0,Ports.PORTS.keys().find(_save.profile.port_id))
	_render()


func _put(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
	add_child(node)


func _block(rect: Rect2, tint: Color) -> void:
	var back := ColorRect.new()
	back.mouse_filter = MOUSE_FILTER_IGNORE
	back.color = tint
	_put(back,rect)


func _label(words: String, x: int, y: int, w: int, h: int, px: int, col := UI.TEXT) -> void:
	var line := Label.new()
	line.text = words
	line.clip_text = true
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("font_size",px+(3 if _large else 0))
	line.add_theme_color_override("font_color",col)
	_put(line,Rect2(x,y,w,h))


func _button(id: String, text: String, rect: Rect2, action: Callable, accent := UI.TEXT, px := 25) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = text
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size",px+(2 if _large else 0))
	btn.add_theme_color_override("font_color",accent)
	btn.pressed.connect(action)
	_put(btn,rect)
	_buttons.append(btn)
	return btn


func _render(focus := "") -> void:
	_buttons.clear()
	for node in get_children():
		remove_child(node)
		node.queue_free()
	_team = Team.read(_save.profile.team)
	_tint = Team.COLORS[_team.sign]
	_block(Rect2(0,0,1920,1080),Color("030918ad"))
	_block(Rect2(158,82,1604,916),Color("081725fa"))
	_block(Rect2(158,82,1604,6),_tint)
	_label("ÉCURIE    /    "+String(Team.SIGNS[_team.sign]).to_upper(),212,115,828,72,37,_tint)
	_label("%d CR" % _save.profile.credits,1134,115,278,72,28,UI.YELLOW)
	_button("Leave","‹   Retour à bord",Rect2(1422,115,289,72),closed.emit)
	for i in TABS.size():
		var tab := "Tab%d" % i
		var point := Rect2(211+i*379,217,363,75)
		_button(tab,TABS[i],point,_switch.bind(i),_tint if i==_page else UI.TEXT)
		if i==_page:
			_block(Rect2(point.position.x,299,363,4),_tint)
	_block(Rect2(821,335,2,543),Color("24405b"))
	match _page:
		0: _roster()
		1: _engineer()
		2: _trophies()
		3: _signs()
	_block(Rect2(211,895,1500,2),Color("26465d"))
	var hint := _message if _message!="" else Team.notice(_team)
	if hint=="": hint = "Les spécialistes de service travaillent dans la soute. Vos contrats de championnat restent indépendants."
	_label(hint,214,907,1500,75,22,UI.YELLOW if _message!="" else UI.MUTED)
	var enabled: Array[Control] = []
	for btn: Button in _buttons:
		if not btn.disabled: enabled.append(btn)
	UI.connect_focus_chain(enabled)
	var target := get_node_or_null(focus) as Button if focus!="" else null
	if not target or target.disabled: target = get_node("Tab%d" % _page) as Button
	target.grab_focus()


func _switch(page: int) -> void:
	_page = page
	_confirm = false
	_message = ""
	_render()


func _choose(id: String) -> void:
	_selected = id
	_confirm = false
	_message = ""
	_render("Member_"+id)


func _toggle_hire() -> void:
	_confirm = not _confirm
	_render("Cancel" if _confirm else "Hire")


func _act(action: String, id: String) -> void:
	_confirm = false
	_message = "Écriture impossible. Votre équipe et votre solde n’ont pas changé."
	if _save.manage_team(action,id):
		match action:
			"hire":
				_message = "Contrat signé. " + ("Le spécialiste rejoint la soute." if id in _save.profile.team.active else "Les deux postes sont occupés. Le spécialiste rejoint la réserve.")
			"assign": _message = "Affectation enregistrée. Retrouvez ce spécialiste dans la soute."
			"bench": _message = "Poste libéré. Le contrat et sa progression restent acquis."
			"claim": _message = "Prime versée   •   +%d CR" % Team.BONUS
			"display": _message = "Trophée installé à droite de la console de bord."
			"sign": _message = "Enseigne et couleurs appliquées dans votre navette."
	var focus := "Member_"+_selected if _page==0 else "Tab%d" % _page
	_render(focus)


func _roster() -> void:
	var staff: Dictionary = _team.staff
	var active: Array = _team.active
	_label("POSTES À BORD    /    %d SUR 2" % active.size(),213,325,590,55,24,_tint)
	for i in Team.CREW.size():
		var id := String(Team.CREW.keys()[i])
		var spec: Dictionary = Team.CREW[id]
		var status := "Disponible"
		if staff.has(id):
			status = "En service" if id in active else "Réserve"
			if staff[id].progress==spec.goal and not staff[id].paid: status = "Prime prête"
		var area := Rect2(212+(i%2)*298,395+floori(i/2.0)*157,279,139)
		var who := "%s\n%s\n%s" % [spec.name,spec.role,status]
		_button("Member_"+id,who,area,_choose.bind(id),_tint if id==_selected else UI.TEXT,22)
		if id==_selected: _block(Rect2(area.position.x,area.position.y,5,139),_tint)
	var spec: Dictionary = Team.CREW[_selected]
	var cost := Team.price(_team,_selected)
	var member: Dictionary = staff.get(_selected,{})
	var progress := int(member.get("progress",0))
	_label("%s    /    %s" % [spec.name,spec.role],871,325,839,67,33,_tint)
	_label(spec.advice,873,393,827,130,24)
	_label("MISSION    •    %d / %d    •    PRIME UNIQUE   %d CR" % [progress,spec.goal,Team.BONUS],873,524,830,59,22,UI.YELLOW)
	_label(spec.job,873,580,830,93,26)
	_block(Rect2(873,682,829,9),Color("315068"))
	if progress: _block(Rect2(873,682,829.0*progress/int(spec.goal),9),_tint)
	if member.is_empty():
		var available: bool = _save.profile.credits>=cost
		var note := "Le premier recrutement est offert." if cost==0 else "Versement unique. Affectations gratuites."
		if not available: note = "Il manque %d CR." % (cost-int(_save.profile.credits))
		if _confirm: note = "Confirmer le contrat ? Solde après signature   •   %d CR" % (int(_save.profile.credits)-cost)
		_label(note,873,704,829,67,22)
		if _confirm:
			_button("Cancel","Annuler",Rect2(872,789,344,80),_toggle_hire)
			_button("Sign","Signer   •   %d CR" % cost,Rect2(1230,789,475,80),_act.bind("hire",_selected),UI.YELLOW)
		else:
			_button("Hire","Recruter   •   %d CR" % cost,Rect2(873,789,830,80),_toggle_hire,UI.YELLOW).disabled = not available
	else:
		var onboard := _selected in active
		var blocked := not onboard and active.size()>=2
		var state := "Prime déjà reçue." if member.paid else "Seuls les titulaires progressent en course officielle."
		if blocked: state = "Libérez un poste en plaçant un titulaire en réserve."
		_label(state,873,704,829,67,22)
		_button("Rotate","Mettre en réserve" if onboard else "Affecter à bord",Rect2(873,789,404,80),_act.bind("bench" if onboard else "assign",_selected),_tint).disabled = blocked
		if progress==spec.goal and not member.paid:
			_button("Claim","Retirer %d CR" % Team.BONUS,Rect2(1291,789,412,80),_act.bind("claim",_selected),UI.YELLOW)


func _ask(index: int) -> void:
	_question = index
	_render("Ask%d" % index)


func _engineer() -> void:
	_label("NOOR    /    INGÉNIEURE",213,331,590,63,29,_tint)
	for i in QUESTIONS.size():
		_button("Ask%d" % i,QUESTIONS[i],Rect2(212,410+i*114,564,97),_ask.bind(i),_tint if _question==i else UI.TEXT)
	_label("Retrouvez Noor à l’établi du moteur, sur la droite en entrant dans la soute.",213,763,560,103,23,UI.MUTED)
	var craft := GameDatabase.get_chassis(_save.profile.selected_chassis)
	var track := GameDatabase.get_track(_save.profile.port_id)
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture = Art.picture(&"tracks",track.id) if _question==1 else Art.picture(&"chassis",craft.id)
	_put(image,Rect2(872,333,334,191))
	_label(track.name if _question==1 else craft.name,1230,333,474,112,30,_tint)
	_label("Difficulté   %d / 5" % track.difficulty if _question==1 else "Montage de l’atelier",1231,446,475,72,23,UI.MUTED)
	var answer := ""
	match _question:
		0:
			var slots := _save.get_loadout()
			var concerns := ["armor","handling","reactor"]
			var names := ["blindage","maniabilité","réacteur"]
			var min_score := 999
			var focus := 0
			for i in concerns.size():
				var score := 0
				for key: String in ["core","mobility","utility"]:
					var part := GameDatabase.get_module_option(key,slots[key])
					score += int(part.stats[concerns[i]])
				if score<min_score:
					focus = i
					min_score = score
			answer = "Les trois modules donnent %+d en %s. " % [min_score,names[focus]]
			answer += String(["Compare ton noyau au Cœur Bastion avant de défendre une place dans le peloton.","Compare tes appuis aux Appuis Adaptatifs. Freine avant la corde si tu dois corriger en sortie.","Essaie le Cœur Overdrive au banc et surveille le blindage avant de valider."][focus])
			if min_score>=0: answer = "Aucun malus cumulé sur le blindage, la maniabilité ou le réacteur. Teste le freinage et le boost au banc avant de modifier ce montage."
			var core := GameDatabase.get_module_option("core",slots.core)
			answer += "\n\nNoyau en place   •   %s\n%s" % [core.name,core.description]
		1:
			var port := Ports.get_port(track.id)
			answer = "Sur le tracé principal, vise %s. %s\n\nPasse voir %s au comptoir de neuf. %s." % [Lines.PROFILES[track.id].name,Lines.briefing(track.id),port.vendor,Ports.specialty(port)]
		2:
			var members: Array = _team.active
			if members.is_empty(): answer = "Deux établis sont libres. Choisis un premier spécialiste dans Effectif. Je prends son contrat en charge."
			for id: String in members:
				var spec: Dictionary = Team.CREW[id]
				answer += "%s   •   %s\n%s\n" % [spec.name,spec.role,spec.advice]
	_label(answer.strip_edges(),873,543,831,337,23)


func _shelves(index: int) -> void:
	_shelf = index
	_message = ""
	_render("Shelf%d" % index)


func _trophies() -> void:
	var stats: Dictionary = _save.profile.stats
	var awards: Dictionary = _team.awards
	_label("PALMARÈS    /    %d SUR 43" % awards.size(),212,330,595,60,27,_tint)
	for i in 11:
		var words := "Titres %d / 3" % (i-7)
		if i<8:
			var port: Dictionary = Ports.PORTS[Ports.PORTS.keys()[i]]
			words = port.name
		_button("Shelf%d" % i,words,Rect2(211+(i%2)*298,407+floori(i/2.0)*78,282,68),_shelves.bind(i),_tint if i==_shelf else UI.TEXT,23)
	_label("%d podiums    •    %d victoires    •    %d titres" % [stats.podiums,stats.wins,stats.championships],873,332,832,72,25,UI.YELLOW)
	_label("Exposé   /   "+Team.award_name(_team.display),873,410,831,83,24,_tint)
	var keys := Team.award_keys()
	for i in 4:
		var offset := 4*_shelf+i
		if offset>=keys.size(): break
		var key := keys[offset]
		var rank := int(awards.get(key,0))
		var status := String(Team.METALS[rank]) if rank>0 else "À gagner"
		var words := status+"     /     "+Team.award_name(key)
		var choice := _button("Award%d" % i,words,Rect2(872,506+i*93,831,80),_act.bind("display",key),Team.MEDALS[rank],22)
		choice.disabled = rank==0 or key==_team.display


func _signs() -> void:
	_label("NOM ET COULEURS",212,337,585,62,28,_tint)
	for i in Team.SIGNS.size():
		var key := String(Team.SIGNS.keys()[i])
		_button("Mark%d" % i,Team.SIGNS[key],Rect2(211,420+i*115,570,92),_act.bind("sign",key),Team.COLORS[key]).disabled = _team.sign==key
	_label(Team.SIGNS[_team.sign],873,347,829,91,42,_tint)
	_label("L’enseigne apparaît dans la cabine de votre navette. Les tenues et les outils portent les couleurs choisies. Vous pouvez les changer gratuitement.",874,464,819,205,27)
	_label("Le nom de l’écurie reste propre au Hangar 08. Il ne modifie ni les engagements de ligue ni les livrées des machines.",874,680,820,177,24,UI.MUTED)
