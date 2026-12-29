extends VBoxContainer

## Uses the current machine and the same drive model as a race, without career transactions.
signal layout_changed

const DriveCondition := preload("res://scripts/race/drive_condition.gd")
const FAULT_ACTIONS := ["Choc gauche", "Choc droit", "Plein gaz", "Relâcher", "Croisière", "Réparer"]
enum Fault { LEFT, RIGHT, PUSH, COAST, CRUISE, REPAIR }
const SLOTS := ["core", "mobility", "utility"]
const METERS := ["core", "mobility", "utility", "left", "right"]
const TITLES := ["Noyau", "Mobilité", "Utilitaire", "Poussée gauche", "Poussée droite"]
const COMMANDS := ["Boost", "Freinage", "Dérive G", "Dérive D", "Chaleur", "Bouclier", "Choc G", "Choc D", "IEM", "Gaz"]
const CAPTIONS := ["Surcharge des propulseurs", "Freinage progressif", "Dérive à gauche", "Dérive à droite",
	"Montée en température", "Activation du bouclier", "Impact à gauche", "Impact à droite",
	"Impulsion électromagnétique", "Montée en régime"]
const SEQUENCE := [9, 0, 2, 3, 1, 4, 5, 6, 7, 8]
const DURATION := 2.4

var _preview: GaragePreview
var _visual: RacerVisual
@onready var _parts := OptionButton.new()
@onready var _fault_toggle := Button.new()
@onready var _module_row := HBoxContainer.new()
@onready var _fault_controls := GridContainer.new()
@onready var _fault_readings := GridContainer.new()
var _condition := DriveCondition.new()
var _regime := Fault.CRUISE
var _compact := false
var _buttons: Array[Button] = []
var _gauges: Array[ProgressBar] = []
var _thrust_labels: Array[Label] = []
@onready var _help := Label.new()
var _sequence := -1
var _command := -1
var _elapsed := 0.0


func _ready() -> void:
	set_process(false)
	process_priority = 1
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 10)
	add_child(toolbar)
	_parts.name = "InspectPart"
	_parts.size_flags_horizontal = SIZE_EXPAND_FILL
	_parts.accessibility_name = "Pièce à observer"
	_parts.fit_to_longest_item = false
	_parts.clip_text = true
	_parts.item_selected.connect(_inspect)
	toolbar.add_child(_parts)
	_fault_toggle.pressed.connect(_toggle_fault)
	toolbar.add_child(_fault_toggle)

	var meters: HBoxContainer
	for i in METERS.size():
		if i == 0 or i == 3:
			meters = _module_row if i == 0 else HBoxContainer.new()
			meters.add_theme_constant_override("separation", 18)
			add_child(meters)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 3)
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		meters.add_child(column)
		var label := Label.new()
		label.text = TITLES[i]
		label.theme_type_variation = &"MutedLabel"
		column.add_child(label)
		if i >= 3:
			_thrust_labels.append(label)
			label.clip_text = true
		var gauge := ProgressBar.new()
		gauge.accessibility_name = TITLES[i]
		gauge.custom_minimum_size.y = 12.0
		gauge.show_percentage = false
		for layer: String in ["background", "fill"]:
			var skin := StyleBoxFlat.new()
			skin.bg_color = Color("3c464a") if layer == "background" else Color("9ee8ef" if i < 3 else "ffac46")
			gauge.add_theme_stylebox_override(layer, skin)
		column.add_child(gauge)
		_gauges.append(gauge)

	var controls := GridContainer.new()
	controls.name = "Controls"
	controls.columns = 3
	controls.add_theme_constant_override("h_separation", 10)
	controls.add_theme_constant_override("v_separation", 10)
	add_child(controls)
	for index: int in [-2, -1, 8, 9, 1, 0, 2, 3, 4, 6, 7, 5]:
		var button := Button.new()
		button.text = "Cycle auto" if index == -2 else ("Arrêt" if index == -1 else String(COMMANDS[index]))
		button.set_meta(&"command", index)
		button.name = "Cycle" if index == -2 else ("Stop" if index == -1 else "Test%d" % index)
		button.accessibility_name = CAPTIONS[index] if index >= 0 else button.text
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(_select.bind(index))
		controls.add_child(button)
		_buttons.append(button)
	for grid: GridContainer in [_fault_readings, _fault_controls]:
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 10)
		add_child(grid)
	for i in 4:
		var reading := Label.new()
		reading.size_flags_horizontal = SIZE_EXPAND_FILL
		reading.clip_text = true
		_fault_readings.add_child(reading)
	for action in FAULT_ACTIONS.size():
		var button := Button.new()
		button.text = FAULT_ACTIONS[action]
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(_fault_action.bind(action))
		_fault_controls.add_child(button)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.theme_type_variation = &"MutedLabel"
	add_child(_help)
	_show_fault(false)


func start(preview: GaragePreview, slot: String) -> void:
	_preview = preview
	_visual = _preview.current_visual()
	_parts.clear()
	_parts.add_item("Vue d’ensemble")
	var mounted: Dictionary = _visual.get_meta("module_loadout", {})
	for i in SLOTS.size():
		var part := GameDatabase.get_module_option(SLOTS[i], String(mounted.get(SLOTS[i], "")))
		_parts.add_item("%s   /   %s" % [TITLES[i], part.get("name", "")])
	_inspect(SLOTS.find(slot) + 1)
	_select(-1)
	set_process(true)


func fit_controls(compact: bool) -> void:
	_compact = compact
	_help.visible = not compact or _fault_controls.visible
	if compact:
		for button in _buttons:
			button.custom_minimum_size.y = minf(90.0, button.custom_minimum_size.y)
		for button: Button in _fault_controls.get_children():
			button.custom_minimum_size.y = minf(90.0, button.custom_minimum_size.y)


func stop() -> void:
	set_process(false)
	_sequence = -1
	_command = -1
	if is_instance_valid(_visual):
		_leave_fault()
		_visual.set_module_inputs(0.12, 0.0, false)
		_visual.set_motion(0.12, 0.0, false, 0.0, 0.0)
		_preview.leave_bench()
	_visual = null
	_preview = null


func _inspect(index: int) -> void:
	_parts.select(index)
	_preview.inspect_module("" if index == 0 else SLOTS[index - 1])


func _select(index: int) -> void:
	_leave_fault()
	_sequence = 0 if index == -2 else -1
	_activate(SEQUENCE[0] if _sequence == 0 else index)


func _activate(index: int) -> void:
	_command = index
	_elapsed = 0.0
	# A collision is a single impulse in the direction opposite to the hit.
	if _command == 6 or _command == 7:
		_visual.notify_impact(1.0, 1.0 if _command == 6 else -1.0)
	for button in _buttons:
		var id := int(button.get_meta(&"command"))
		var active := id == _command or (id == -2 and _sequence >= 0)
		button.theme_type_variation = &"PrimaryButton" if active else &""
	_help.text = "Choisissez une pièce pour l’isoler ou lancez le cycle automatique."
	if _command >= 0:
		var caption := "Essai manuel" if _sequence < 0 else "Cycle   %02d / %02d" % [_sequence + 1, SEQUENCE.size()]
		_help.text = "%s   ·   %s" % [caption, CAPTIONS[_command]]
	_drive()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(_visual):
		return
	_elapsed += delta
	if _fault_controls.visible:
		_advance_fault(delta)
	elif _sequence >= 0 and _elapsed >= DURATION:
		_sequence = (_sequence + 1) % SEQUENCE.size()
		_activate(SEQUENCE[_sequence])
	elif _command in [6, 7] and _sequence < 0 and _elapsed >= 1.1:
		_select(-1)
	else:
		_drive()
	var levels := _visual.module_telemetry()
	for i in METERS.size():
		var level := float(levels.get(METERS[i], 0.0))
		if _fault_controls.visible and i >= 3:
			# Show available power even when the driver releases the throttle.
			level = _condition.power[i - 3]
		_gauges[i].value = roundf(level * 100.0)
		if i >= 3:
			var hit := float(levels.get("hit_" + String(METERS[i]), 0.0))
			_gauges[i].self_modulate = Color.WHITE.lerp(Color("ff3424"), minf(1.0, hit * 4.0))
			var metric := "Puissance" if _fault_controls.visible else "Poussée"
			_thrust_labels[i - 3].text = "%s %s    %d %%" % [metric, "G" if i == 3 else "D", int(_gauges[i].value)]
	_preview.track_inspection(delta)


func _toggle_fault() -> void:
	if _fault_controls.visible:
		_select(-1)
	else:
		_sequence = -1
		_command = -1
		_inspect(0)
		_show_fault(true)
		_fault_action(Fault.CRUISE)
	layout_changed.emit()


func _show_fault(enabled: bool) -> void:
	_module_row.visible = not enabled
	($Controls as GridContainer).visible = not enabled
	_fault_readings.visible = enabled
	_fault_controls.visible = enabled
	_gauges[3].accessibility_name = "Puissance disponible à gauche" if enabled else TITLES[3]
	_gauges[4].accessibility_name = "Puissance disponible à droite" if enabled else TITLES[4]
	_help.visible = enabled or not _compact
	_fault_toggle.text = "Essais" if enabled else "Pannes"
	_fault_toggle.accessibility_name = "Revenir aux essais" if enabled else "Simuler une panne moteur"


func _leave_fault() -> void:
	if _fault_controls.visible:
		_condition = DriveCondition.new()
		_visual.set_drive_condition(Vector2.ZERO, Vector2.ZERO)
		_show_fault(false)


func _fault_action(action: int) -> void:
	match action:
		Fault.LEFT, Fault.RIGHT:
			var side := -1.0 if action == Fault.LEFT else 1.0
			_condition.strike(1.0, side)
			_visual.notify_impact(1.0, -side)
		Fault.REPAIR:
			_condition.repair()
			_regime = Fault.CRUISE
		Fault.PUSH, Fault.COAST, Fault.CRUISE:
			_regime = action
	for i in _fault_controls.get_child_count():
		var button := _fault_controls.get_child(i) as Button
		button.theme_type_variation = &"PrimaryButton" if i == _regime else &""
	_advance_fault(0.0)


func _advance_fault(delta: float) -> void:
	var boosting := _regime == Fault.PUSH
	var throttle := 1.0 if boosting else (0.0 if _regime == Fault.COAST else 0.62)
	var speed := 1.0 if boosting else (0.12 if _regime == Fault.COAST else 0.65)
	_condition.advance(delta, throttle, 0.0, 0.0, boosting, speed)
	var thermal := _condition.thermal
	_visual.set_drive_condition(_condition.wear, thermal, _condition.confirmation > 0.0)
	_visual.set_module_inputs(throttle, maxf(thermal.x, thermal.y), false)
	_visual.set_motion(speed, 0.0, boosting, 0.0, 0.0)
	if _regime == Fault.COAST:
		_help.text = "Récupération en cours…" if _condition.wear != Vector2.ZERO else "Moteurs rétablis. Reprenez les gaz."
	elif maxf(thermal.x, thermal.y) > 0.8:
		_help.text = "Relâchez les gaz pour refroidir."
	elif _condition.wear == Vector2.ZERO:
		_help.text = "Simulez un choc à gauche ou à droite."
	else:
		_help.text = "Surveillez le seuil de 80 %." if boosting else "Passez à plein gaz pour tester la chauffe."
	for i in 4:
		var reading := _fault_readings.get_child(i) as Label
		var side := i % 2
		var value := thermal[side] if i < 2 else _condition.wear[side]
		var title := "Chaleur" if i < 2 else "Usure"
		if i < 2 and value > 0.8:
			title = "Surchauffe"
		reading.text = "%s %s    %d %%" % [title, "G" if side == 0 else "D", roundi(value * 100.0)]
		reading.theme_type_variation = &"WarningLabel" if value > 0.8 else &""


func _drive() -> void:
	var turn := -0.92 if _command == 2 else (0.92 if _command == 3 else 0.0)
	var braking := _command == 1
	var throttle := 1.0 if _command == 0 else (0.0 if braking or _command < 0 else 0.64)
	var heat := 0.0 if _command < 0 else (0.98 if _command == 4 else throttle * 0.48)
	var speed := 0.12 if _command < 0 else (1.18 if _command == 0 else 0.70)
	if braking:
		speed = lerpf(0.94, 0.03, smoothstep(0.0, 1.1, _elapsed))
	elif _command == 9:
		throttle = smoothstep(0.0, 1.3, _elapsed)
		speed = lerpf(0.12, 0.94, throttle)
		heat = throttle * 0.36
	_visual.set_module_inputs(throttle, heat, turn != 0.0, 1.0 if _command == 5 else 0.0, 1.0 if _command == 8 else 0.0)
	_visual.set_motion(speed, turn, _command == 0, 0.0, 1.0 if braking else 0.0)
