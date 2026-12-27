extends Control
## The pause atlas shows the current position. It changes the guidance
## target only, never the pose, the gate order or the race clock.
const Radar := preload("res://scripts/ui/frontier_map.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Art := preload("res://scripts/ui/league_art.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")

signal closed
signal selected(index: int)

var _map: Radar
var _source: Radar
var _entries: Array[Control] = []
var _copy: Label
var _photo: TextureRect
var _choice := 0
var _offset := 0
const FIRST_RAMP := 11
const FIRST_LANE := 17
const Mail := preload("res://scripts/race/frontier_mail.gd")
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
	var title := "JOURNAL DE BORD" if chart.free_mode else String(Atlas.ROUTES[chart.chart.id][1]).to_upper()
	_label(zone.to_upper()+"    /    "+title,Rect2(82,58,1670,92),54,UI.TEXT)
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
			_label(Atlas.ROUTES[chart.chart.id][2],Rect2(912,247,846,163),34,UI.TEXT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	_orders = _button("Mail","COURRIER    ›",Rect2(1494,67,342,80),_page.bind(Mail.FIRST))
	_cancel = _button("CancelMail","RENDRE LE COLIS",Rect2(914,912,550,89),_leave_order)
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


func open() -> void:
	show()
	if _source.free_mode:
		if _source.car.has("mail") or _source.car.has("receipt"):
			_page(Mail.FIRST)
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
	_orders.visible=offset!=Mail.FIRST
	_cancel.hide()
	_next.show()
	_receipt.hide()
	_map.show_delivery({})
	if offset==Mail.FIRST:
		_mail_page()
		return
	var starts := offset==6
	var flights := offset==FIRST_RAMP
	var high := offset==FIRST_LANE
	var crossed: Array = _source.car.get("skyways",[])
	var position_xz: Vector2 = _source.car.get("xz",_source.chart.route[0])
	var scores: Dictionary = _source.car.get("jump_records",{})
	var zone := _source.chart.zone
	_map.set_chart(_source.chart,true,_source.found)
	_map.car = _source.car
	_atlas_heading.text = "DÉPARTS    /    SÉLECTIONNER POUR GUIDAGE" if starts else "RELAIS   %d / 6     •     SÉLECTIONNER POUR GUIDAGE" % _source.found.size()
	if flights:
		_atlas_heading.text = "TREMPLINS   %d / 6    •    RECORD ET OBJECTIF" % Atlas.marks(zone,scores)
	if high:
		_atlas_heading.text = "VOIES HAUTES    %d / 4     •     SÉLECTIONNER POUR GUIDAGE" % crossed.size()
	_next.text = "VOIR LES RELAIS     ›" if high else "VOIES HAUTES     ›" if flights else "VOIR LES TREMPLINS     ›" if starts else "VOIR LES DÉPARTS     ›"
	for i in 6:
		var row := _entries[i] as Button
		row.visible = i<_source.chart.lanes.size() if high else not starts or i < _source.chart.starts.size()
		if not row.visible:
			continue
		var point := _point(i+offset)
		if high:
			var way := _source.chart.lanes[i]
			row.text = "%s     %s      /      %d m      •      à %d m" % ["OK" if i in crossed else "%02d"%(i+1),way.name,way.length,roundi(position_xz.distance_to(point))]
			row.add_theme_color_override("font_color",UI.GREEN if i in crossed else Radar.HIGH)
			continue
		if flights:
			var ramp: Array = Atlas.FLIGHTS[zone][i]
			var score := int(scores.get(str(i),0))
			var done := score>=int(ramp[2])
			row.text = "%s     %s     /     %d sur %d m     •     à %d m" % ["OK" if done else "%02d"%(i+1),ramp[1],score,ramp[2],roundi(position_xz.distance_to(point))]
			row.add_theme_color_override("font_color",UI.GREEN if done else Radar.VIOLET)
			continue
		var title: String = Atlas.ROUTES[_source.chart.starts.keys()[i]][1] if starts else _source.chart.world.sites[i][1]
		var prefix := ("RUÉE" if Atlas.rush(_source.chart.starts.keys()[i]) else "SPRINT") if starts else "VU" if i in _source.found else "SIGNAL"
		row.text = "%02d      %s        /        %s        •        %d m" % [i+1,prefix,title,roundi(position_xz.distance_to(point))]
		row.add_theme_color_override("font_color",UI.GREEN if starts or i in _source.found else UI.YELLOW)
	_copy.position.y = 585 if high else 665 if starts else 735
	var face := clampi(int(_source.car.get("ramp",0)),0,5) if flights else 0
	if high:
		face=clampi(int(_source.car.get("skyway",0)),0,3)
	_focus(face)
	UI.connect_focus_chain(_entries)
	_entries[face].grab_focus()


func _point(index: int) -> Vector2:
	if index<6:
		return _source.chart.world.sites[index][0]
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
	if not _source.free_mode:
		return
	if (_offset==6 and i==5) or (_offset==FIRST_LANE and i>=4):
		return
	if _offset==Mail.FIRST:
		if i<3 and not _source.car.has("mail"):
			_mail_card(i)
		return
	_choice = i+_offset
	_photo.visible = _offset==0 and i in _source.found
	_photo.texture = Art.transmission(_source.chart.zone,i) if _photo.visible else null
	_copy.position.x = 1190 if _photo.visible else 925
	_copy.size.x = 641 if _photo.visible else 900
	_map.destination = _point(_choice)
	_map.queue_redraw()
	if _offset==FIRST_LANE:
		_copy.text = "Entrez entre les deux projecteurs roses. Traversez dans un sens ou dans l’autre pour recharger 38 % du boost. Une traversée sous la voie ne compte pas.\n16 voies en exploration    /    Peinture Aurore"
	elif _offset==FIRST_RAMP:
		_copy.text = "Entrez à 87 km/h ou plus dans l’anneau violet. Atterrissez sans choc et loin des limites. Le boost allonge le vol.\n24 objectifs réussis en exploration    /    Peinture Pulsar"
	elif _offset==6:
		var id: String = _source.chart.starts.keys()[i]
		_copy.text = "%s\n%.2f km    /    %d balises. Cercle vert puis Départ ou %s." % [Atlas.ROUTES[id][2],Atlas.length_for(id)/1000.0,Array(Atlas.ROUTES[id][4]).size()-1,_item_hint]
		if Atlas.rush(id):
			_copy.text = "%s\nVisez le départ vert pour lancer la Ruée." % Atlas.ROUTES[id][2]
	else:
		_copy.text = _source.chart.world.sites[i][2] if i in _source.found else "Approchez à moins de 48 m pour récupérer la transmission et l’ajouter au journal."


func _set_target(i: int) -> void:
	if _offset==Mail.FIRST and i>=3:
		return
	selected.emit(i+_offset)
	hide()


func _leave_order() -> void:
	selected.emit(Mail.CANCEL)
	hide()


func _mail_page() -> void:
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
