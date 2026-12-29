extends Control

signal closed
signal salvage_requested
signal trial(item: Dictionary, scrap: bool)

const Ports := preload("res://scripts/data/dock_ports.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Readings := preload("res://scripts/ui/pit_readings.gd")

@onready var _save := get_node("/root/SaveSystem") as SaveSystemService
var _scrap := false
var _frame: Dictionary
var _offers: Array[Dictionary]
var _index := 0
var _correction := 0
var _inspecting := false
var _confirming := false
var _panel: PanelContainer
var _column: VBoxContainer
var _scale := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(_fit_panel)
	hide()


func _fit_panel() -> void:
	if not _panel or _panel.size.x <= 0 or _panel.size.y <= 0:
		return
	_panel.pivot_offset = Vector2(_panel.size.x, _panel.size.y * 0.5)
	_panel.scale = Vector2.ONE * minf(1.0, minf(size.x * 0.47 / _panel.size.x, size.y * 0.96 / _panel.size.y))


func open_shop(is_scrapyard: bool) -> void:
	_scrap = is_scrapyard
	_frame = GameDatabase.get_chassis(_save.profile.selected_chassis)
	_offers = _save.get_dock_offers(_scrap)
	theme = UI.create_theme(_save.profile.settings)
	_scale = 1.15 if Dictionary(_save.profile.settings).get("large_text", false) else 1.0
	show()
	var first := _offers.find_custom(func(item: Dictionary) -> bool: return not _save.is_module_owned(item.id))
	_select(maxi(0, first))


func _close() -> void:
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _confirming:
			_cancel()
		else:
			_close()
	elif not _confirming and event.is_pressed() and not event.is_echo():
		var pad := event as InputEventJoypadButton
		var key := event as InputEventKey
		var prev := (pad != null and pad.button_index == JOY_BUTTON_LEFT_SHOULDER) or (key != null and key.keycode == KEY_PAGEUP)
		var following := (pad != null and pad.button_index == JOY_BUTTON_RIGHT_SHOULDER) or (key != null and key.keycode == KEY_PAGEDOWN)
		if prev or following:
			get_viewport().set_input_as_handled()
			_select(_index + (-1 if prev else 1), prev)


func _trial() -> void:
	hide()
	trial.emit(_offers[_index].duplicate(true),_scrap)


func return_to_offer(scrap: bool, id: String) -> void:
	open_shop(scrap)
	var index := _offers.find_custom(func(item: Dictionary)->bool: return item.id==id)
	if index>=0: _select(index)


func _select(index: int, backwards := false) -> void:
	_index = posmod(index, _offers.size())
	_correction = 0
	_inspecting = false
	_confirming = false
	_render("", backwards)


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_column.add_child(row)
	return row


func _text(parent: Control, content: String, points: int, color: Color = UI.TEXT) -> Label:
	var label := Label.new()
	label.text = content
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", roundi(points * _scale))
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _action(parent: Control, id: String, title: String, handler: Callable, primary: bool = false) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = title.to_upper() if primary else title
	btn.accessibility_name = title
	var touch := DisplayServer.is_touchscreen_available() or get_window().size.x <= 1000
	btn.custom_minimum_size.y = (102 if primary else 92) if touch else (74 if primary else 66)
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	if primary:
		btn.theme_type_variation = &"PrimaryButton"
		btn.add_theme_font_override("font",UI.SPEED)
	btn.add_theme_font_size_override("font_size", roundi((29 if primary else 25) * _scale))
	btn.pressed.connect(handler)
	parent.add_child(btn)
	return btn


func _render(message: String = "", backwards := false) -> void:
	if _panel:
		remove_child(_panel)
		_panel.queue_free()
	_panel = PanelContainer.new()
	UI.instrument(_panel, UI.YELLOW if _scrap else UI.CYAN, bool(Dictionary(_save.profile.settings).get("high_contrast",false)), 30)
	add_child(_panel)
	_panel.anchor_left = 0.975
	_panel.anchor_right = 0.975
	_panel.offset_left = -800.0
	_panel.grow_horizontal = GROW_DIRECTION_BEGIN
	_panel.resized.connect(_fit_panel)
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.grow_vertical = GROW_DIRECTION_BOTH
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 12)
	_panel.add_child(_column)
	var item := _offers[_index]
	var owned := _save.is_module_owned(item.id)
	var current := GameDatabase.get_module_option(item.slot, _save.get_loadout(_frame.id)[item.slot])
	var cash := int(_save.profile.credits)
	var accent := UI.YELLOW if _scrap else UI.CYAN
	var title := _row()
	var port := Ports.get_port(_save.profile.port_id)
	var seller := "CASSE   /   " + String(port.breaker) if _scrap else "NEUF   /   " + String(port.vendor)
	var shop_name := _text(title, (seller + "   /   " + String(port.name)).to_upper(), 25, accent)
	shop_name.size_flags_stretch_ratio = 2.8
	var funds := _text(title, "%d CR" % cash, 29, UI.YELLOW)
	funds.add_theme_font_override("font", UI.SPEED)
	funds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var focus: Button
	if not _confirming:
		var nav := _row()
		var previous := _action(nav, "Previous", "‹   Précédent", _select.bind(_index - 1, true))
		_text(nav, "%02d   /   %02d" % [_index + 1, _offers.size()], 21, accent).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var following := _action(nav, "Next", "Suivant   ›", _select.bind(_index + 1))
		focus = previous if backwards else following
	var badge := "   −%d %%" % item.discount if item.discount and not _scrap else ""
	var heading := _text(_column, String(item.name).to_upper() + badge, 47)
	heading.add_theme_font_override("font", UI.SPEED)
	var homologation := "Prototype" if item.tier == 2 else "Préparé et Prototype"
	_text(_column, "%s   •   %s   •   %d unités" % [GameDatabase.get_module_slot(item.slot).name, homologation, item.power_draw], 23, accent)
	_text(_column, item.description, 24)
	if item.id != current.id:
		var rule := ColorRect.new()
		rule.custom_minimum_size.y = 2
		rule.color = Color(UI.MUTED,0.35)
		_column.add_child(rule)
		_text(_column, "%s    /    Écarts avec %s" % [_frame.name, current.name], 22, UI.CYAN)
		var gauge := Readings.new()
		gauge.name = "Comparison"
		_column.add_child(gauge)
		gauge.configure(item.stats,current.stats,_save.profile.settings)
	if _confirming:
		_text(_column, "Acheter pour %d CR ? Il restera %d CR.\nLa pièce ira au stock commun. Pose facultative." % [item.price, cash - int(item.price)], 23, UI.YELLOW)
		var actions := _row()
		focus = _action(actions, "Cancel", "Annuler", _cancel)
		_action(actions, "Pay", "Payer %d CR" % item.price, _pay, true)
	else:
		if owned:
			if item.id == current.id:
				_text(_column, "Pièce déjà montée sur ce châssis.", 22, UI.GREEN)
			else:
				_text(_column, "En stock • Pose gratuite, pièce déposée conservée.", 21, UI.GREEN)
				_action(_column, "Fit", "Monter sur " + _frame.name, _fit, true)
		else:
			var price := "%d CR" % item.price
			if _scrap:
				price += "    /    Neuf local %d CR    •    Gain %d CR" % [item.new_price, int(item.new_price)-int(item.price)]
			if _scrap or cash < int(item.price):
				_text(_column, price, 27, UI.YELLOW)
			if _scrap and not _inspecting:
				_action(_column, "Inspect", "Inspecter la pièce", _inspect, true)
			elif _scrap and item.drift + _correction != 0:
				var drift := int(item.drift) + _correction
				var gauges := _row()
				for mark in range(-3, 4):
					var tick := ColorRect.new()
					tick.size_flags_horizontal = SIZE_EXPAND_FILL
					tick.custom_minimum_size.y = 14
					tick.color = accent if mark == drift else (UI.GREEN if mark == 0 else Color("43515b"))
					gauges.add_child(tick)
				_text(_column, "Décalage %+d   •   Ramenez le capteur à zéro." % drift, 21, accent)
				var row := _row()
				var minus := _action(row, "Minus", "Reculer   −1", _adjust.bind(-1))
				var plus := _action(row, "Plus", "Avancer   +1", _adjust.bind(1))
				minus.disabled = drift <= -3
				plus.disabled = drift >= 3
				focus = minus if drift > 0 else plus
			else:
				if _scrap:
					_text(_column, "Capteur centré. Performances rétablies.", 20, UI.GREEN)
				if cash < int(item.price):
					_text(_column, "Il manque %d CR." % (int(item.price) - cash), 21, UI.ORANGE)
				else:
					var buy := _action(_column, "Buy", "Acheter   •   %d CR" % item.price, _ask, true)
					if _inspecting:
						focus = buy
		if _scrap:
			var remaining := 500 - int(_save.profile.stats.credits_earned) % 500
			_text(_column, "Prochain arrivage après %d CR de gains en course." % remaining, 21, UI.MUTED)
		if not message.is_empty():
			_text(_column, message, 20, UI.YELLOW).name = "Receipt"
		var bottom := _row()
		if item.id != current.id: _action(bottom, "Trial", "Essai sur piste", _trial)
		if _scrap: _action(bottom,"Wrecks","Épaves",func()->void: salvage_requested.emit())
		_action(bottom, "Leave", "Retour au hangar", _close)
	var buttons: Array[Control] = []
	for node: Node in _panel.find_children("*", "Button", true, false):
		if not (node as Button).disabled:
			buttons.append(node as Control)
	UI.connect_focus_chain(buttons)
	for button: Control in buttons:
		button.focus_neighbor_left = button.focus_previous
		button.focus_neighbor_right = button.focus_next
	focus.grab_focus()


func _inspect() -> void:
	_inspecting = true
	_render()


func _adjust(step: int) -> void:
	_correction += step
	_render()


func _ask() -> void:
	_confirming = true
	_render()


func _cancel() -> void:
	_confirming = false
	_render()


func _pay() -> void:
	if not _confirming:
		return
	_confirming = false
	var item := _offers[_index]
	if _save.buy_dock_module(_frame.id, item.id, _scrap, _correction):
		_render("Achat enregistré. %d CR débités." % item.price)
	else:
		_render("Achat refusé. Aucun débit. Vérifiez le solde et la sauvegarde.")


func _fit() -> void:
	var item := _offers[_index]
	if _frame.id == _save.profile.selected_chassis and _save.set_module(_frame.id, item.slot, item.id):
		_render("Montage enregistré. La classe de course détermine les pièces admises.")
	else:
		_render("Montage refusé. La configuration reste inchangée.")
