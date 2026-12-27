extends VBoxContainer

## Both previews use the garage's original rig. Switching A/B changes only
## the candidate sent to the viewport, never the active garage draft.
signal chosen(index: int)
signal compare(saved: bool)
signal use_plan
signal write(title: String, rename_only: bool)
signal remove
const UI := preload("res://scripts/ui/ui_theme.gd")
const Workshop := preload("res://scripts/data/workshop_style.gd")
const METRICS := ["Vitesse", "Accélération", "Maniabilité", "Blindage", "Stabilité", "Réacteur"]
var slots: OptionButton
var title_edit: LineEdit
var _toggle: HBoxContainer
var _baseline: Button
var _candidate: Button
var _edit: Button
var _use: Button
var _rename: Button
var _remove: Button
var _write: Button
var _price: Label
var _details: Label
var _tip: Label
var _stats: GridContainer
var _entries: Array[Label] = []
var _colors: Array[ColorRect] = []
var _named := false
var _stored := false
var _editing := false
var _saved_title := ""


func _button(parent: Control, title: String, handler: Callable) -> Button:
	var btn := Button.new()
	btn.text = title
	btn.clip_text = true
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.pressed.connect(handler)
	parent.add_child(btn)
	return btn


func _note() -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = &"MutedLabel"
	add_child(label)
	return label


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	slots = OptionButton.new()
	slots.fit_to_longest_item = false
	slots.clip_text = true
	slots.accessibility_name = "Emplacement du plan"
	slots.item_selected.connect(chosen.emit)
	add_child(slots)
	_toggle = HBoxContainer.new()
	_toggle.add_theme_constant_override("separation", 10)
	add_child(_toggle)
	_baseline = _button(_toggle, "A   Atelier", switch_view.bind(false))
	_candidate = _button(_toggle, "B   Plan", switch_view.bind(true))
	for btn: Button in [_baseline, _candidate]:
		btn.toggle_mode = true
		var chip := ColorRect.new()
		chip.mouse_filter = MOUSE_FILTER_IGNORE
		chip.set_anchors_preset(PRESET_LEFT_WIDE)
		chip.offset_right = 9.0
		btn.add_child(chip)
		_colors.append(chip)
	_price = _note()
	_price.theme_type_variation = &"MetricLabel"
	_use = _button(self, "Charger dans l’atelier", use_plan.emit)
	_use.theme_type_variation = &"PrimaryButton"
	_edit = _button(self, "Gérer ce plan", edit_mode.bind(true))
	_stats = GridContainer.new()
	_stats.columns = 4
	_stats.add_theme_constant_override("h_separation", 10)
	_stats.add_theme_constant_override("v_separation", 6)
	add_child(_stats)
	for line in METRICS.size() + 1:
		for col in 4:
			var field := Label.new()
			field.size_flags_horizontal = SIZE_EXPAND_FILL
			field.size_flags_stretch_ratio = [2.4, 0.8, 0.8, 1.0][col]
			field.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if col == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			field.text = ["Indices", "A", "B", "Écart"][col] if line == 0 else (METRICS[line - 1] if col == 0 else "")
			field.add_theme_color_override("font_color", UI.CYAN if line == 0 else (UI.MUTED if col <= 1 else UI.TEXT))
			_stats.add_child(field)
			_entries.append(field)
	_details = _note()
	_tip = _note()
	title_edit = LineEdit.new()
	title_edit.placeholder_text = "Nom de la configuration"
	title_edit.accessibility_name = "Nom du plan"
	title_edit.max_length = SaveSystemService.PLAN_NAME_LIMIT
	title_edit.clear_button_enabled = true
	title_edit.select_all_on_focus = true
	title_edit.text_changed.connect(_validate)
	add_child(title_edit)
	_write = _button(self, "Mémoriser l’atelier", _request.bind(false))
	_write.theme_type_variation = &"PrimaryButton"
	_rename = _button(self, "Renommer le plan", _request.bind(true))
	_remove = _button(self, "Supprimer le plan", remove.emit)
	_remove.theme_type_variation = &"DangerButton"


func _request(rename_only: bool) -> void:
	write.emit(title_edit.text.strip_edges(), rename_only)


func _validate(value: String) -> void:
	_named = not value.strip_edges().is_empty()
	_write.disabled = not _named
	_rename.disabled = not _named or _saved_title == value.strip_edges()


func edit_mode(active: bool) -> void:
	_editing = active
	for item: Control in [_toggle, _price, _stats, _details, _use, _edit]:
		item.visible = not active
	for item: Control in [_tip, title_edit, _write]:
		item.visible = active
	_rename.visible = active and _stored
	_remove.visible = active and _stored
	if active:
		_tip.text = "Renommez B ou remplacez-le par la configuration A de l’atelier." if _stored else "Conservez le montage actuel, sa livrée et l’équipe. Aucun achat."
		_write.text = "Remplacer par l’atelier" if _stored else "Mémoriser l’atelier"
		switch_view(false)
		if _stored and is_visible_in_tree():
			title_edit.grab_focus()


func switch_view(saved: bool) -> void:
	_baseline.set_pressed_no_signal(not saved)
	_candidate.set_pressed_no_signal(saved)
	compare.emit(saved)


func present(plans: Dictionary, index: int, draft: Dictionary, a: Dictionary, b: Dictionary, cost: int, credits: int, keys: Array[String]) -> void:
	var plan: Dictionary = plans.get(str(index), {})
	_stored = not plan.is_empty()
	slots.clear()
	for i in SaveSystemService.PLAN_COUNT:
		var record: Dictionary = plans.get(str(i), {})
		slots.add_item("%02d    /    %s" % [i + 1, record.get("name", "Libre  ·  Nouveau plan")])
	slots.select(index)
	_saved_title = plan.get("name", "")
	title_edit.text = _saved_title if _stored else "Montage %02d" % (index + 1)
	_validate(title_edit.text)
	if _stored:
		_colors[0].color = Color(draft.paint)
		_colors[1].color = Color(plan.paint)
		_price.text = "Déjà acquis   /   0 CR" if cost == 0 else "%d CR   /   Solde %d CR" % [cost, credits]
		if cost < 0:
			_price.text = "Montage indisponible"
		_price.add_theme_color_override("font_color", UI.YELLOW if cost > credits or cost < 0 else UI.CYAN)
		_use.disabled = cost < 0
		for i in keys.size():
			var first := int(a[keys[i]])
			var second := int(b[keys[i]])
			var diff := second - first
			var start := (i + 1) * 4
			_entries[start + 1].text = str(first)
			_entries[start + 2].text = str(second)
			_entries[start + 3].text = "%+d" % diff if diff else "–"
			_entries[start + 3].add_theme_color_override("font_color", UI.GREEN if diff > 0 else (UI.ORANGE if diff < 0 else UI.MUTED))
		var parts := PackedStringArray()
		for key: String in ["core", "mobility", "utility"]:
			var part := GameDatabase.get_module_option(key, plan.loadout[key])
			parts.append(part.name)
		var drive := LocomotionCatalog.get_configuration(plan.locomotion_id)
		_details.text = "B    /    %s\n%s\n%s   ·   %s   ·   %s" % [
			drive.short_name, "  ·  ".join(parts), Workshop.CHOICES.finish[plan.style.finish],
			Workshop.CHOICES.livery[plan.style.livery], Workshop.CHOICES.pilot[plan.style.pilot]]
	edit_mode(not _stored)
	if _stored:
		switch_view(true)
