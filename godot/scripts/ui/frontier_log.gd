extends Control
## The pause atlas shows the current position. It changes the guidance
## target without moving the pilot. Only a separate, local confirmation
## at a transit port can request a region change.
const Survey := preload("res://scripts/data/migration.gd")
const Radar := preload("res://scripts/ui/frontier_map.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Art := preload("res://scripts/ui/league_art.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")

signal trail_changed(active: bool)
var _navigation: Button
const Wind := preload("res://scripts/data/wind_wells.gd")
var _weather: Button
signal closed
signal selected(index: int)

var _map: Radar
var _source: Radar
var _entries: Array[Control] = []
var _copy: Label
var _photo: TextureRect
var _choice := 0
var _offset := 0
const FIRST_RAMP := 12
const FIRST_LANE := 18
const Mail := preload("res://scripts/race/frontier_mail.gd")
const Escort := preload("res://scripts/race/frontier_escort.gd")
const Gates := preload("res://scripts/data/frontier_gates.gd")
var _portals: Button
var _freight: Button
var _orders: Button
var _cancel: Button
var _receipt: Label
var _atlas_heading: Label
var _next: Button
var _item_hint: String
var _race_note: Label
const Rush := preload("res://scripts/race/frontier_rush.gd")
var _offers := {}


func _label(words: String, where: Rect2, pixels: int, shade: Color) -> Label:
	var item := Label.new()
	item.text = words
	item.position = where.position
	item.size = where.size
	item.add_theme_font_size_override("font_size",pixels)
	item.add_theme_color_override("font_color",shade)
	item.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(item)
	return item


func _button(id: String, words: String, where: Rect2, callback: Callable) -> Button:
	var item := Button.new()
	item.text = words
	item.name = id
	item.add_theme_font_size_override("font_size",26)
	item.position = where.position
	item.size = where.size
	item.pressed.connect(callback)
	add_child(item)
	_entries.append(item)
	return item


func configure(chart: Radar, hint: String) -> void:
	_item_hint = hint
	name = "FieldJournal"
	_source = chart
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := TextureRect.new()
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.texture = Art.picture(&"tracks",chart.chart.id)
	backdrop.modulate = Color(0.095,0.135,0.18,1.0)
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map = Radar.new()
	_map.position = Vector2(82,185)
	_map.size = Vector2(756,756)
	add_child(_map)
	var zone: String = chart.chart.world.name
	var title := "" if chart.free_mode else String(Atlas.ROUTES[chart.chart.id][1]).to_upper()
	if chart.chart.special!="":
		title=preload("res://scripts/world/frontier_roadbook.gd").code(chart.chart.zone,chart.chart.special)
	_label(zone.to_upper() if chart.free_mode else zone.to_upper()+"    /    "+title,Rect2(82,58,1670,92),54,UI.TEXT)
	_map.draw_legend = true
	_atlas_heading = _label("RELAIS",Rect2(912,174,850,50),25,UI.YELLOW)
	if not chart.free_mode:
		if chart.chart.rush:
			_label("Distance restante selon le premier signal choisi",Rect2(912,247,904,66),31,UI.TEXT)
			for i in range(1,5):
				var signal_btn := _button("Path%d"%i,"",Rect2(914,333+(i-1)*88,876,77),selected.emit.bind(i))
				signal_btn.focus_entered.connect(_preview_order.bind(i))
				signal_btn.mouse_entered.connect(_preview_order.bind(i))
			_race_note = _label("",Rect2(912,704,913,165),27,UI.CYAN)
		else:
			var details:=String(Atlas.ROUTES[chart.chart.id][2]) if chart.chart.special=="" else "Départ en %s    •    Arrivée en %s\n%.2f km sur la ligne de référence."%[chart.chart.special[0],chart.chart.special[-1],chart.chart.length/1000.0]
			_label(details,Rect2(912,247,846,163),34,UI.TEXT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_race_note = _label("",Rect2(912,468,878,282),28,UI.CYAN)
		_race_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_next = _button("Back","RETOUR    ›",Rect2(914,886,795,100),closed.emit)
		hide()
		return
	for i in 6:
		var b := _button("Relay%d"%i,"",Rect2(914,239+i*80,922,69),_set_target.bind(i))
		b.focus_entered.connect(_focus.bind(i))
		b.mouse_entered.connect(_focus.bind(i))
		b.mouse_exited.connect(_focus_current)
	_next = _button("Starts","VOIR LES DÉPARTS     ›",Rect2(914,912,550,89),_toggle)
	_button("Back","RETOUR",Rect2(1483,912,353,89),closed.emit)
	_portals = _button("Transit","PORTES    ›",Rect2(910,67,242,80),_page.bind(Gates.FIRST))
	_freight = _button("Escort","ESCORTE    ›",Rect2(1178,67,290,80),show_freight)
	_orders = _button("Mail","COURRIER    ›",Rect2(1494,67,342,80),_page.bind(Mail.FIRST))
	_cancel = _button("CancelMail","RENDRE LE COLIS",Rect2(914,912,550,89),_leave_order)
	_navigation=_button("Trail","GUIDAGE",Rect2(613,66,274,81),_request_guidance)
	_weather=_button("Wind","MÉTÉO    ›",Rect2(378,66,214,81),_page.bind(Wind.FIRST))
	_weather.accessibility_description="Défis de vitesse dans les colonnes météo"
	_navigation.add_theme_font_size_override("font_size",24)
	_receipt = _label("",Rect2(925,480,899,200),31,UI.CYAN)
	_receipt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_cancel.hide()
	_receipt.hide()
	_photo = TextureRect.new()
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_photo.position = Vector2(921,729)
	_photo.size = Vector2(245,162)
	_photo.hide()
	_photo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_photo)
	_copy = _label("",Rect2(925,742,900,157),27,UI.TEXT)
	_copy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hide()


func _request_guidance() -> void:
	trail_changed.emit(not bool(_source.car.get("terrain_guide",true)))
	if _navigation.text!="NON ENREGISTRÉ":
		var previous:=_choice-_offset
		_page(_offset)
		if previous>=0 and previous<6 and _entries[previous].visible:
			_focus(previous)
		_navigation.grab_focus()


func set_guidance(enabled: bool, failed:=false) -> void:
	_navigation.text="NON ENREGISTRÉ" if failed else "GUIDAGE    /    "+("SOL" if enabled else "CAP")
	_navigation.tooltip_text="Contourner les obstacles et projeter les flèches" if not enabled else "Passer au cap direct, sans flèches au sol"
	_map.guided=enabled
	_map.queue_redraw()


func open() -> void:
	show()
	if _source.free_mode:
		if _source.car.has("escort") or _source.car.has("escorted"):
			show_freight()
			return
		if _source.car.has("mail") or _source.car.has("receipt"):
			_page(Mail.FIRST)
			return
		if _source.car.has("at_gate") or _source.car.get("portal",-1)>=0:
			_page(Gates.FIRST)
			return
		if _source.car.get("well",-1)>=0:
			_page(Wind.FIRST)
			return
		_page(FIRST_LANE if _source.car.get("skyway",-1)>=0 else FIRST_RAMP if _source.car.get("ramp",-1)>=0 else 0)
		return
	_map.set_chart(_source.chart,false,[])
	_map.update_state(_source.car,_source.rivals,[],_source.destination,"")
	var gate := int(_source.car.get("gate",1))
	var total := _source.chart.route.size()-1
	if _source.chart.rush:
		_atlas_heading.text = "RUÉE   /   SIGNAUX    %d SUR 4" % mini(4,gate-1)
		_plan_rush()
		return
	else:
		_atlas_heading.text = "SPRINT   /   BALISES    %d SUR %d" % [gate-1,total]
		_race_note.text = "La ligne bleue relie les balises dans l’ordre. Le cercle or indique votre prochaine balise.\n\nLes pointillés mènent aux condensateurs dorés et aux tremplins violets. Au-dessus de 87 km/h, visez le centre violet pour décoller et éviter les flaques."
		if _source.chart.special!="":
			_atlas_heading.text="SPÉCIALE    /    %d SUR %d BALISES"%[gate-1,total]
		if not _source.chart.forks.is_empty():
			_atlas_heading.text="DELTA    /    %d SUR %d BALISES"%[gate-1,total]
			var decision := ""
			for index: int in _source.chart.forks:
				var taken:=int(_source.car.get("choices",0)) & Radar.Course.fork_bit(index)
				var way := ("OR" if taken else "COURT") if gate>index else "OR   +%d m"%roundi(Atlas.detour(_source.chart.id,index))
				decision+="%02d     %s\n"%[index,way]
			_race_note.text="À chaque fourche, une seule porte suffit. Bleu pour couper, or pour recharger et refroidir le réacteur.\n\n"+decision
		if _source.chart.tide_leg>=0:
			var ford := _source.chart.fords[_source.chart.tide_leg]
			_race_note.text = "%s    /    MARÉE %s\n\nLa zone verte est rapide à marée basse. Quand elle vire au rouge, le courant freine le mécha. Suivez les points or sur la digue pour rester au sec et recharger le boost."%[ford.label.to_upper(),ford.forecast(float(_source.car.get("tide_clock",0.0)))]
	_next.grab_focus()


func _plan_rush() -> void:
	var mask := int(_source.car.get("rush_mask",0))
	var pos: Vector2 = _source.car.get("xz",_source.chart.route[0])
	_offers = Rush.options(_source.chart,pos,mask)
	var shortest := INF
	for entry: Dictionary in _offers.values():
		shortest = minf(shortest,float(entry.metres))
	var sequence: Array[Control] = []
	for index in range(1,5):
		var button := _entries[index-1] as Button
		var token := "ABCD"[index-1]
		button.disabled = not _offers.has(index)
		if button.disabled:
			button.text = "%s     /     SIGNAL VALIDÉ"%token
			continue
		var amount := float(_offers[index].metres)
		var diff := roundi(amount-shortest)
		var hint := "LE PLUS COURT" if diff<=0 else "+%d M"%diff
		button.text = "VIA   %s       /       %.2f km      •      %s"%[token,amount*0.001,hint]
		button.add_theme_color_override("font_color",UI.GREEN if diff<=0 else UI.TEXT)
		sequence.append(button)
	_map.itinerary.clear()
	sequence.append(_next)
	UI.connect_focus_chain(sequence)
	var selected_id := int(_source.car.get("rush_target",1))
	if _offers.has(selected_id):
		_preview_order(selected_id)
		_entries[selected_id-1].grab_focus()
	else:
		_race_note.text = "Les quatre signaux sont validés. Rejoignez le damier vert pour terminer la Ruée."
		_next.grab_focus()


func _preview_order(first: int) -> void:
	if not _offers.has(first):
		return
	var path := PackedStringArray()
	_map.itinerary.assign(_offers[first].order)
	for i in _map.itinerary:
		path.append("ARRIVÉE" if i==Rush.FINISH else "ABCD"[i-1])
	_map.car = _source.car.duplicate()
	_map.car["rush_target"] = first
	_map.destination = Radar.Course.VOID
	_map.queue_redraw()
	_race_note.text = "    ›    ".join(path)+"\nSélectionner pour guider et reprendre. Distances à vol d’oiseau. L’ordre reste libre."


func _toggle() -> void:
	_page(6 if _offset==0 else FIRST_RAMP if _offset==6 else FIRST_LANE if _offset==FIRST_RAMP else 0)


func _page(offset: int) -> void:
	_offset = offset
	_portals.visible=offset!=Gates.FIRST and not (_source.car.has("mail") or _source.car.has("receipt") or _source.car.has("escort") or _source.car.has("escorted"))
	_orders.visible=offset!=Mail.FIRST and not _source.car.has("escort")
	_freight.visible=offset!=Escort.FIRST and not _source.car.has("mail")
	_map.freight_page=offset==Escort.FIRST
	_map.weather_page=offset==Wind.FIRST
	_weather.visible=_portals.visible and offset!=Wind.FIRST or offset==Gates.FIRST
	_navigation.visible=offset!=Escort.FIRST
	set_guidance(_source.car.get("terrain_guide",true))
	_photo.position=Vector2(921,729)
	_photo.size=Vector2(245,162)
	_copy.size.y=157
	_copy.add_theme_font_size_override("font_size",27)
	_cancel.text="RENDRE LE COLIS"
	_cancel.hide()
	_next.show()
	_receipt.hide()
	_map.show_delivery({})
	if offset==Gates.FIRST:
		_transit()
		return
	if offset==Escort.FIRST:
		_freight_page()
		return
	if offset==Mail.FIRST:
		_mail_page()
		return
	var weather := offset==Wind.FIRST
	var starts := offset==6
	var flights := offset==FIRST_RAMP
	var high := offset==FIRST_LANE
	var crossed: Array = _source.car.get("skyways",[])
	var scores: Dictionary = _source.car.get("jump_records",{})
	var zone := _source.chart.zone
	_map.set_chart(_source.chart,true,_source.found)
	_map.car = _source.car
	_atlas_heading.text = "DÉPARTS    /    SÉLECTIONNER POUR GUIDAGE" if starts else "RELAIS   %d / 6     •     SÉLECTIONNER POUR GUIDAGE" % _source.found.size()
	if flights:
		_atlas_heading.text = "TREMPLINS   %d / 6    •    RECORD ET OBJECTIF" % Atlas.marks(zone,scores)
	if high:
		_atlas_heading.text = "VOIES HAUTES    %d / 4     •     SÉLECTIONNER POUR GUIDAGE" % crossed.size()
	var reports: Dictionary = _source.car.get("wind_scores",{})
	if weather:
		_atlas_heading.text = "MÉTÉO   /   %s    •    %d SUR 4"%[String(Wind.TYPES[zone]).to_upper(),reports.size()]
		_copy.size.y=264
	_next.text = "VOIR LES RELAIS     ›" if high or weather else "VOIES HAUTES     ›" if flights else "VOIR LES TREMPLINS     ›" if starts else "VOIR LES DÉPARTS     ›"
	for i in 6:
		var row := _entries[i] as Button
		row.visible = i<4 if weather else i<_source.chart.lanes.size() if high else not starts or i < _source.chart.starts.size()
		if not row.visible:
			continue
		var point := _point(i+offset)
		if weather:
			var speed:=int(reports.get(str(i),0))
			var record:="%d km/h"%speed if speed>0 else "—"
			var best:=speed>=Wind.gold(zone,i)
			row.text="%s     %s    /    %s    •    à %d m"%["OR" if best else "%02d"%(i+1),Wind.WELLS[zone][i][1],record,_metres(point)]
			row.add_theme_color_override("font_color",UI.YELLOW if best else UI.GREEN if speed else Wind.TINT)
			continue
		if high:
			var way := _source.chart.lanes[i]
			row.text = "%s     %s      /      %d m      •      à %d m" % ["OK" if i in crossed else "%02d"%(i+1),way.name,way.length,_metres(point)]
			row.add_theme_color_override("font_color",UI.GREEN if i in crossed else Radar.HIGH)
			continue
		if flights:
			var ramp: Array = Atlas.FLIGHTS[zone][i]
			var score := int(scores.get(str(i),0))
			var done := score>=int(ramp[2])
			row.text = "%s     %s     /     %d sur %d m     •     à %d m" % ["OK" if done else "%02d"%(i+1),ramp[1],score,ramp[2],_metres(point)]
			row.add_theme_color_override("font_color",UI.GREEN if done else Radar.VIOLET)
			continue
		var title: String = Atlas.ROUTES[_source.chart.starts.keys()[i]][1] if starts else _source.chart.world.sites[i][1]
		var prefix := ("RUÉE" if Atlas.rush(_source.chart.starts.keys()[i]) else "DELTA" if Atlas.delta(_source.chart.starts.keys()[i]) else "SPRINT") if starts else "VU" if i in _source.found else "SIGNAL"
		if not starts and i==Survey.SITES[zone][0]: prefix="FAUNE"
		row.text = "%02d      %s        /        %s        •        %d m" % [i+1,prefix,title,_metres(point)]
		row.add_theme_color_override("font_color",UI.GREEN if starts or i in _source.found else UI.YELLOW)
	_copy.position.y = 585 if high or weather else 735
	var face := clampi(int(_source.car.get("ramp",0)),0,5) if flights else 0
	if high:
		face=clampi(int(_source.car.get("skyway",0)),0,3)
	if weather:
		face=clampi(int(_source.car.get("well",0)),0,3)
	if offset==0 and _source.car.get("observing",false): face=Survey.SITES[zone][0]
	_focus(face)
	UI.connect_focus_chain(_entries)
	_entries[face].grab_focus()


func _metres(goal: Vector2) -> int:
	var p:Vector2=_source.car.get("xz",_source.chart.route[0])
	if not _map.guided: return roundi(p.distance_to(goal))
	if not _map._nav: _map._nav=Radar.Navigator.new(_source.chart)
	var route:=_map._nav.path(p,goal)
	return roundi(p.distance_to(goal) if route.is_empty() else Radar.Navigator.length_from(p,route))


func _point(index: int) -> Vector2:
	if index<6:
		return _source.chart.world.sites[index][0]
	if index>=Wind.FIRST:
		return Wind.point(_source.chart.zone,index-Wind.FIRST)
	if index>=FIRST_LANE:
		return _source.chart.lanes[index-FIRST_LANE].station(_source.car.xz)
	if index>=FIRST_RAMP:
		return Atlas.FLIGHTS[_source.chart.zone][index-FIRST_RAMP][0]
	return _source.chart.starts.values()[index-6]


func _focus_current() -> void:
	var idx := _entries.find(get_viewport().gui_get_focus_owner())
	if idx>=0 and idx<6:
		_focus(idx)


func _focus(i: int) -> void:
	if not _source.free_mode or _offset==Escort.FIRST:
		return
	if _offset in [FIRST_LANE,Wind.FIRST] and i>=4:
		return
	if _offset==Gates.FIRST:
		if i<4:
			_choice=_offset+i
			_port_card(i)
		return
	if _offset==Mail.FIRST:
		if i<3 and not _source.car.has("mail"):
			_mail_card(i)
		return
	_choice = i+_offset
	_copy.add_theme_font_size_override("font_size",27)
	_photo.visible = _offset==0 and i in _source.found
	_photo.texture = Art.transmission(_source.chart.zone,i) if _photo.visible else null
	_copy.position.x = 1190 if _photo.visible else 925
	_copy.size.x = 641 if _photo.visible else 900
	_map.destination = _point(_choice)
	_map.queue_redraw()
	if _offset==Wind.FIRST:
		_copy.text="Traversez le centre de la colonne à %d km/h ou plus. Franchissez le cercle de part en part pour gagner 38 %% de boost.\n\nOr à %d km/h     •     %s pour changer de cap.\n24 relevés pour Cuivre     •     24 ors pour Boréale"%[Wind.MINIMUM,Wind.gold(_source.chart.zone,i),_item_hint]
	elif _offset==FIRST_LANE:
		_copy.text = "Entrez entre les deux projecteurs roses. Traversez dans un sens ou dans l’autre pour recharger 38 % du boost. Une traversée sous la voie ne compte pas.\n16 voies pour Aurore    •    24 pour Canopée"
	elif _offset==FIRST_RAMP:
		_copy.text = "Entrez à 87 km/h ou plus dans l’anneau violet. Atterrissez sans choc et loin des limites. Le boost allonge le vol.\n24 objectifs pour Pulsar    •    36 pour Halo"
	elif _offset==6:
		var id: String = _source.chart.starts.keys()[i]
		_copy.text = "%s\n%.2f km    /    %d balises. Cercle vert puis Départ ou %s." % [Atlas.ROUTES[id][2],Atlas.length_for(id)/1000.0,Array(Atlas.ROUTES[id][4]).size()-1,_item_hint]
		if Atlas.delta(id):
			_copy.text = "%s\nTrois fourches. La voie dorée recharge le boost."%Atlas.ROUTES[id][2]
		if Atlas.rush(id):
			_copy.text = "%s\nVisez le départ vert pour lancer la Ruée." % Atlas.ROUTES[id][2]
	else:
		_copy.text = _source.chart.world.sites[i][2] if i in _source.found else "Approchez à moins de 48 m pour récupérer la transmission et l’ajouter au journal."
		var details:Array=Survey.SITES[_source.chart.zone]
		if i==details[0]:
			_copy.text+="\nPhoto    /    %s    •    %s"%[details[1],Survey.ADVICE[details[2]]]
			_copy.add_theme_font_size_override("font_size",23)


func _set_target(i: int) -> void:
	if _offset==Mail.FIRST and i>=3:
		return
	selected.emit(i+_offset)
	hide()


func _leave_order() -> void:
	selected.emit(Escort.CANCEL if _offset==Escort.FIRST else Mail.CANCEL)
	hide()


func _transit() -> void:
	var zone:=_source.chart.zone
	var stamps:Array=_source.car.get("passages",[])
	var near:=int(_source.car.get("at_gate",-1))
	_map.set_chart(_source.chart,true,_source.found)
	_map.car=_source.car
	_atlas_heading.text="TRANSIT    /    %d SUR 9 LIAISONS"%Gates.links(stamps)
	_next.text="VOIR LES RELAIS     ›"
	for i in 6:
		var row:=_entries[i] as Button
		row.visible=i<4
		if i>3: continue
		if i==3:
			var done:=Gates.missing(zone,_source.found,stamps)<0
			row.text="LA TREIZIÈME PLACE     /     "+("REFAIRE LE TRAJET" if done else "SUIVRE LE RÉCIT")
			row.add_theme_color_override("font_color",UI.YELLOW)
			continue
		var other:=Gates.destination(zone,i)
		var metres:=_metres(Gates.point(zone,i))
		var action:="FRANCHIR" if i==near else "GUIDER"
		var status:="LIAISON OUVERTE" if Gates.crossed(zone,i,stamps) else "À DÉCOUVRIR"
		row.text="%s     ›     %s     /     %s   •   %d m"%[action,String(Atlas.WORLDS[other].name).to_upper(),status,metres]
		row.add_theme_color_override("font_color",UI.GREEN if i==near else Gates.TINT)
	_copy.position=Vector2(1291,565)
	_copy.size=Vector2(541,324)
	_photo.position=Vector2(920,595)
	_photo.size=Vector2(342,231)
	_photo.show()
	var active:=clampi(int(_source.car.get("at_gate",_source.car.get("portal",0))),0,2)
	UI.connect_focus_chain(_entries)
	_entries[active].grab_focus()
	_port_card(active)


func _port_card(slot: int) -> void:
	var zone:=_source.chart.zone
	if slot==3:
		var goal:=Gates.missing(zone,_source.found,_source.car.get("passages",[]))
		var plate:Array=Gates.STORYLINE[zone]
		_map.destination=Gates.point(zone,0) if goal<0 or goal==Gates.FIRST else Vector2(_source.chart.world.sites[goal][0])
		_photo.texture=Art.chapter(zone)
		_copy.add_theme_font_size_override("font_size",24)
		_copy.text=plate[4] if goal<0 else "Retrouvez le relais « %s » puis empruntez la porte vers %s. Les deux indices sont conservés dans le journal."%[_source.chart.world.sites[plate[0]][1],Atlas.WORLDS[Gates.destination(zone,0)].name]
	else:
		var other:=Gates.destination(zone,slot)
		_map.destination=Gates.point(zone,slot)
		_copy.add_theme_font_size_override("font_size",25)
		_photo.texture=Art.picture(&"tracks",Atlas.routes_for(other)[0])
		var near:=int(_source.car.get("at_gate",-1))==slot
		_copy.text=String(Atlas.WORLDS[other].region)+"\n\n"+("Confirmez pour franchir la porte. La caméra, le réacteur et la distance sont conservés." if near else "Rejoignez le triangle cyan au sol. À moins de 36 m, choisissez Franchir pour changer de territoire.\n\n9 liaisons pour la peinture Stellaire.")
	_map.queue_redraw()


func show_freight() -> void:
	if _source.free_mode and not _source.car.has("mail"):
		_page(Escort.FIRST)


func _freight_page() -> void:
	var zone:=_source.chart.zone
	var job: Dictionary=Atlas.FREIGHT[zone]
	var active:=_source.car.has("escort")
	var record:=int(Dictionary(_source.car.get("freight_log",{})).get(zone,0))
	_map.set_chart(_source.chart,true,_source.found)
	_map.car=_source.car
	_map.destination=_source.destination if active else Radar.Course.VOID
	_atlas_heading.text="ESCORTE    /    "+String(job.name).to_upper()
	for i in 6:
		_entries[i].visible=i==0
	var task:=_entries[0] as Button
	task.text="REPRENDRE L’ESCORTE" if active else "REJOINDRE LE CONVOI    ›"
	task.add_theme_color_override("font_color",Escort.TINT)
	_photo.texture=Art.freighter(zone)
	_photo.position=Vector2(925,346)
	_photo.size=Vector2(398,262)
	_photo.show()
	_receipt.position=Vector2(1358,349)
	_receipt.size=Vector2(470,265)
	_receipt.add_theme_font_size_override("font_size",26)
	_receipt.text="%s\n\nOr    /    %d s\nRecord    /    %s"%[job.cargo,job.goal,"%.2f s"%(record*0.001) if record else "—"]
	_receipt.show()
	_copy.position=Vector2(925,644)
	_copy.size=Vector2(895,247)
	_copy.text="Tenez %d s dans chaque sillage orange. Gardez les gaz pour suivre le cargo, puis utilisez le boost pour passer au suivant. Le chrono part à la première liaison.\n\n6 escortes pour Safran    •    6 médailles d’or pour Lagune"%job.link
	_cancel.visible=active
	_cancel.text="QUITTER L’ESCORTE"
	_next.visible=not active
	_next.text="VOIR LES RELAIS     ›"
	UI.connect_focus_chain(_entries)
	task.grab_focus()


func _mail_page() -> void:
	_receipt.position=Vector2(925,480)
	_receipt.size=Vector2(899,200)
	_receipt.add_theme_font_size_override("font_size",31)
	var current := int(_source.car.get("mail",-1))
	var scores: Dictionary = _source.car.get("mail_log",{})
	var zone := _source.chart.zone
	var tally := Atlas.mail_progress(zone,scores)
	_map.set_chart(_source.chart,true,_source.found)
	_map.car=_source.car
	_atlas_heading.text="COURRIER DES DOUZE    /    %d SUR 3    •    %d SCEAUX"%[tally.x,tally.y]
	_photo.hide()
	_next.visible=current<0
	_next.text="VOIR LES RELAIS     ›"
	_cancel.visible=current>=0
	var face := maxi(current,0)
	for i in 6:
		var b:=_entries[i] as Button
		b.visible=i<3 and (current<0 or current==i)
		if not b.visible:
			continue
		var job: Dictionary=Atlas.MAIL[zone][i]
		if _source.car.get("receipt","")==job.id:
			face=i
		var status := ["À FAIRE","LIVRÉ","SCELLÉ"][int(scores.get(job.id,0))] as String
		if current==i:
			status="REPRENDRE"
		b.text="%s   /   %s     •     %s"%[job.client,job.name,status]
		b.add_theme_color_override("font_color",UI.GREEN if scores.has(job.id) else UI.TEXT)
	_mail_card(face)
	UI.connect_focus_chain(_entries)
	_entries[face].grab_focus()


func _mail_card(i: int) -> void:
	var zone := _source.chart.zone
	var job: Dictionary = Atlas.MAIL[zone][i]
	var current := int(_source.car.get("mail",-1))
	var step := int(_source.car.get("leg",0))
	var active := current==i
	var way:=Atlas.itinerary(zone,job)
	_choice=i+Mail.FIRST
	_map.show_delivery(job,step)
	_map.destination=way[step]
	var scores: Dictionary = _source.car.get("mail_log",{})
	var story: String=job.end if scores.has(job.id) and not active else job.brief
	_receipt.text=story
	_receipt.show()
	_copy.position=Vector2(925,673)
	_copy.size=Vector2(903,222)
	if active:
		var target := String(Atlas.WORLDS[zone].sites[job.sites[step]][1])
		_copy.text="Prochaine étape    /    %s\n%s\nRecentrer replace le colis au dépôt."%[target,Atlas.seal(job) if _source.car.sealed else "Sceau perdu. La livraison reste possible."]
	else:
		_copy.text="Dépôt    /    %s    •    %s\nSceau    /    %s\n400 CR la première fois    •    350 CR au premier sceau"%[Atlas.WORLDS[zone].sites[job.sites[0]][1],job.cargo,Atlas.seal(job)]
