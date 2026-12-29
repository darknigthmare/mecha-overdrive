extends Control
class_name GarageScreen

signal back_requested

const ThemeFactory = preload("res://scripts/ui/ui_theme.gd")
const Readings := preload("res://scripts/ui/pit_readings.gd")
@onready var _readings := Readings.new()
const Instruments := preload("res://scripts/ui/garage_instruments.gd")
const GarageBench := preload("res://scripts/ui/garage_bench.gd")
const STAT_IDS: Array[String] = ["speed", "acceleration", "handling", "armor", "stability", "reactor"]
const PRESETS: Dictionary = {
	"balanced": {"core": "core_balanced", "mobility": "mobility_vector", "utility": "utility_coolant"},
	"speed": {"core": "core_overdrive", "mobility": "mobility_sprint", "utility": "utility_scanner"},
	"control": {"core": "core_balanced", "mobility": "mobility_adaptive", "utility": "utility_scanner"},
	"armor": {"core": "core_bastion", "mobility": "mobility_adaptive", "utility": "utility_aegis"},
}

@onready var credits_value: Label = %CreditsValue
@onready var division_filter: OptionButton = %DivisionFilter
@onready var chassis_list: ItemList = %ChassisList
@onready var chassis_category: Label = %ChassisCategory
@onready var chassis_name: Label = %ChassisName
@onready var chassis_subtitle: Label = %ChassisSubtitle
@onready var chassis_description: Label = %ChassisDescription
@onready var ability_name: Label = %AbilityName
@onready var ability_description: Label = %AbilityDescription
@onready var selected_badge: Label = %SelectedBadge
@onready var paint_option: OptionButton = %PaintOption
@onready var paint_preview: ColorRect = %PaintPreview
@onready var locomotion_option: OptionButton = %LocomotionOption
@onready var locomotion_detail: Label = %LocomotionDetail
@onready var core_option: OptionButton = %CoreOption
@onready var mobility_option: OptionButton = %MobilityOption
@onready var utility_option: OptionButton = %UtilityOption
@onready var module_detail: Label = %ModuleDetail
@onready var module_summary: Label = %ModuleSummary
@onready var purchase_summary: Label = %PurchaseSummary
@onready var apply_button: Button = %ApplyButton
@onready var cancel_button: Button = %CancelButton
@onready var select_button: Button = %SelectButton
@onready var back_button: Button = %BackButton
@onready var status_message: Label = %StatusMessage
@onready var garage_preview: GaragePreview = %GaragePreview
@onready var preset_balanced: Button = %PresetBalanced
@onready var preset_speed: Button = %PresetSpeed
@onready var preset_control: Button = %PresetControl
@onready var preset_armor: Button = %PresetArmor

@onready var speed_bar: ProgressBar = %SpeedBar
@onready var acceleration_bar: ProgressBar = %AccelerationBar
@onready var handling_bar: ProgressBar = %HandlingBar
@onready var armor_bar: ProgressBar = %ArmorBar
@onready var stability_bar: ProgressBar = %StabilityBar
@onready var reactor_bar: ProgressBar = %ReactorBar
@onready var speed_value: Label = %SpeedValue
@onready var acceleration_value: Label = %AccelerationValue
@onready var handling_value: Label = %HandlingValue
@onready var armor_value: Label = %ArmorValue
@onready var stability_value: Label = %StabilityValue
@onready var reactor_value: Label = %ReactorValue

@onready var engine_level: Label = %EngineLevel
@onready var servos_level: Label = %ServosLevel
@onready var reactor_level: Label = %ReactorLevel
@onready var armor_level: Label = %ArmorLevel
@onready var engine_button: Button = %EngineButton
@onready var servos_button: Button = %ServosButton
@onready var reactor_button: Button = %ReactorButton
@onready var armor_button: Button = %ArmorButton

var _all_entries: Array[Dictionary] = []
var _entries: Array[Dictionary] = []
var _current_id := ""
var _profile: Dictionary = {}
var _drafts: Dictionary = {}
const Workshop := preload("res://scripts/data/workshop_style.gd")
const Mixer := preload("res://scripts/audio/audio_director.gd")
const STYLE_SECTIONS := ["Livrée", "Effets", "Pièces", "Équipe"]
const STYLE_KEYS := [["livery", "finish", "accent", "decal", "sponsor", "placement", "size"], ["vfx", "sfx"], ["hull", "core", "mobility", "utility"], ["pilot", "suit", "crew", "workwear"]]
const STYLE_CAPTIONS := ["Motif", "Finition", "Accent", "Autocollant", "Sponsor", "Placement", "Format", "Sillage", "Moteur", "Coque", "Réacteur", "Mobilité", "Auxiliaire", "Pilote", "Combinaison", "Mécanos", "Uniforme"]
var _draft_style: Dictionary = {}
var _style_options: Dictionary = {}
var _style_tabs: Array[Button] = []
var _section := 0
var _audition: AudioDirector
var _listen: Button
var _draft_paint := "#5EE7FF"
var _draft_loadout: Dictionary = {}
var _draft_locomotion_id := ""
var _focused_slot := "core"
var _syncing := false


const DRAWERS := {
	"fleet": "Flotte", "drive": "Locomotion", "modules": "Modules", "paint": "Atelier",
	"upgrades": "Évolutions", "specs": "Fiche", "camera": "Caméra", "bench": "Banc d’essai",
}
@onready var bench: GarageBench = %Bench
@onready var drawer: PanelContainer = %Drawer
@onready var pages: VBoxContainer = %Pages
@onready var actions: GridContainer = %Actions
@onready var details_button: Button = %DetailsButton
@onready var sheet_scroll: ScrollContainer = %SheetScroll
@onready var confirm: ConfirmationDialog = %Confirm
@onready var drive_family: OptionButton = %DriveFamily
@onready var drive_mount: OptionButton = %DriveMount
@onready var toast: PanelContainer = %Toast
var _drawer_id := ""
var _detail_open := false
var _drawer_transition: Tween
var _before_details: Control
var _toast_timer: Timer
var _pending_action: Callable
var _swatches: Array[Button] = []
var _palette: Array = []
var _spin_enabled := true


const PlanPanel := preload("res://scripts/ui/garage_plans.gd")
var _plans: PlanPanel
var _plan_slots := {}
var _comparing := false
@onready var plans_button: Button = %PlansButton


func _setup_plans() -> void:
	_plans = PlanPanel.new()
	_plans.name = "Plans"
	pages.add_child(_plans)
	_plans.chosen.connect(_view_plan)
	_plans.compare.connect(_compare_plan)
	_plans.use_plan.connect(_load_plan)
	_plans.write.connect(_request_write)
	_plans.remove.connect(_request_remove)
	plans_button.pressed.connect(_toggle_drawer.bind("plans"))


func _current_plan_set() -> Dictionary:
	var plans: Dictionary = _profile.get("plans", {})
	return plans.get(_current_id, {})


func _plan() -> Dictionary:
	return _current_plan_set().get(str(_plan_slots.get(_current_id, 0)), {})


func _view_plan(index: int) -> void:
	_plan_slots[_current_id] = index
	var current := _draft()
	var saved := _plan()
	var cost := -1
	var stats := {}
	if not saved.is_empty():
		var save := _save_system() as SaveSystemService
		cost = save.get_garage_cost(_current_id, saved.loadout, saved.locomotion_id)
		stats = _calculate_stats(saved.loadout, saved.locomotion_id)
	_plans.present(_current_plan_set(), index, current, _calculate_stats(_draft_loadout, _draft_locomotion_id), stats, cost, int(_profile.credits), STAT_IDS)
	sheet_scroll.scroll_vertical = 0
	_configure_focus()


func _compare_plan(saved: bool) -> void:
	if _drawer_id != "plans":
		return
	_comparing = saved and not _plan().is_empty()
	_update_preview()
	selected_badge.text = "B   /   PLAN" if _comparing else "A   /   ATELIER"
	_configure_focus()


func _request_write(title: String, rename_only: bool) -> void:
	var record := _plan().duplicate(true) if rename_only else _draft()
	if record.is_empty() or title.is_empty():
		return
	record["name"] = title
	if not rename_only and not _plan().is_empty():
		_ask("Remplacer le plan", "Remplacer « %s » par la configuration de l’atelier ? Le montage équipé reste inchangé." % _plan().name, "Remplacer", _write_plan.bind(record))
	else:
		_write_plan(record)


func _write_plan(record: Dictionary) -> void:
	var save := _save_system() as SaveSystemService
	var index := int(_plan_slots[_current_id])
	if save.save_plan(_current_id, index, record):
		_notify("Plan %02d mémorisé   /   %s" % [index + 1, record.name])
		_plans.slots.grab_focus()
	else:
		_show_error("Enregistrement du plan impossible. Atelier conservé.")


func _request_remove() -> void:
	if not _plan().is_empty():
		_ask("Supprimer le plan", "Supprimer « %s » ? Les pièces achetées et le montage actif restent disponibles." % _plan().name, "Supprimer", _delete_plan)


func _delete_plan() -> void:
	var save := _save_system() as SaveSystemService
	if save.delete_plan(_current_id, int(_plan_slots[_current_id])):
		_notify("Plan supprimé. Montage actif conservé.")
		_plans.slots.grab_focus()


func _load_plan() -> void:
	if _plan().is_empty():
		return
	if _is_draft_dirty():
		_ask("Changer de montage", "Remplacer le brouillon de l’atelier par « %s » ? Aucune pièce ne sera achetée." % _plan().name, "Charger", _use_plan)
	else:
		_use_plan()


func _use_plan() -> void:
	var plan := _plan().duplicate(true)
	plan.erase("name")
	_drafts[_current_id] = plan
	_draft_loadout.clear()
	_show_chassis(chassis_list.get_selected_items()[0])
	_open_section(0)
	open_drawer("paint")
	_notify("Plan chargé dans l’atelier. Vérifiez le montage avant de valider.")


func _draft() -> Dictionary:
	return {
		"style": _draft_style.duplicate(),
		"paint": _draft_paint,
		"loadout": _draft_loadout.duplicate(true),
		"locomotion_id": _draft_locomotion_id,
	}


const INK_SECTIONS := [[], ["livery", "finish", "accent"], ["decal", "sponsor"], ["placement", "size"]]
var _ink_group := 0
var _ink_tabs: HBoxContainer
var _digits: HBoxContainer
var _tens: OptionButton
var _ones: OptionButton
var _number_visible: Button
var _guide: Label
var _inspect: Button


func _setup_ink() -> void:
	_ink_tabs = HBoxContainer.new()
	_ink_tabs.add_theme_constant_override("separation", 10)
	%Paint.add_child(_ink_tabs)
	%Paint.move_child(_ink_tabs, 1)
	for title: String in ["Teinte", "Finition", "Marques", "Pose"]:
		var button := Button.new()
		button.text = title
		button.clip_text = true
		button.toggle_mode = true
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.pressed.connect(_open_ink.bind(_ink_tabs.get_child_count()))
		_ink_tabs.add_child(button)
	_digits = HBoxContainer.new()
	_digits.add_theme_constant_override("separation", 10)
	%Paint.add_child(_digits)
	_number_visible = Button.new()
	_number_visible.text = "Numéro"
	_number_visible.toggle_mode = true
	_number_visible.size_flags_horizontal = SIZE_EXPAND_FILL
	_number_visible.toggled.connect(_toggle_number)
	_digits.add_child(_number_visible)
	_tens = _digit("Dizaines")
	_ones = _digit("Unités")
	_guide = Label.new()
	_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide.theme_type_variation = &"MutedLabel"
	%Paint.add_child(_guide)
	_inspect = Button.new()
	_inspect.text = "Voir le flanc"
	_inspect.toggle_mode = true
	_inspect.toggled.connect(_inspect_side)
	(%DrawerTop as HBoxContainer).add_child(_inspect)
	(%DrawerTop as HBoxContainer).move_child(_inspect, 1)


func _digit(caption: String) -> OptionButton:
	var option := OptionButton.new()
	option.accessibility_name = caption
	option.size_flags_horizontal = SIZE_EXPAND_FILL
	option.size_flags_stretch_ratio = 0.63
	for i in 10:
		option.add_item(str(i))
	option.item_selected.connect(_number_selected)
	_digits.add_child(option)
	return option


func _toggle_number(enabled: bool) -> void:
	_choose_style(1 + _tens.selected * 10 + _ones.selected if enabled else 0, "number")


func _number_selected(_index: int) -> void:
	_toggle_number(true)


func _inspect_side(enabled: bool) -> void:
	_inspect.text = "Vue libre" if enabled else "Voir le flanc"
	garage_preview.inspect_livery(enabled)


func _open_ink(group: int) -> void:
	_ink_group = group
	_ink_tabs.visible = _section == 0
	for i in _ink_tabs.get_child_count():
		(_ink_tabs.get_child(i) as Button).set_pressed_no_signal(i == group)
	(%PaintRow as Control).visible = _section == 0 and group == 0
	(%Swatches as Control).visible = _section == 0 and group == 0
	for key: String in STYLE_KEYS[0]:
		((_style_options[key] as OptionButton).get_parent() as Control).visible = _section == 0 and key in INK_SECTIONS[group]
	_digits.visible = _section == 0 and group == 2
	_guide.visible = _section == 0 and group >= 2
	_guide.text = "Le logo est décoratif. Votre contrat de carrière reste inchangé." if group == 2 else "Le placement et le format règlent le marquage latéral. Choisissez un emblème, un numéro ou un sponsor dans Marques."
	var can_inspect := _drawer_id == "plans" or (_drawer_id == "paint" and _section == 0)
	_inspect.visible = can_inspect
	if not can_inspect and _inspect.button_pressed:
		_inspect.button_pressed = false
	if _section == 0 and group >= 2 and _drawer_id == "paint":
		_inspect.button_pressed = true
	sheet_scroll.scroll_vertical = 0
	if _drawer_id == "paint":
		_configure_focus()


func _setup_styles() -> void:
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	%Paint.add_child(tabs)
	%Paint.move_child(tabs, 0)
	(%FinishTitle as Label).hide()
	(%FinishHint as Label).hide()
	for index in STYLE_SECTIONS.size():
		var tab := Button.new()
		tab.text = STYLE_SECTIONS[index]
		tab.clip_text = true
		tab.toggle_mode = true
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.size_flags_stretch_ratio = 1.08 if index == 3 else 1.0
		tab.pressed.connect(_open_section.bind(index))
		tabs.add_child(tab)
		_style_tabs.append(tab)
		for key: String in STYLE_KEYS[index]:
			var row := HBoxContainer.new()
			row.name = key.capitalize()
			row.add_theme_constant_override("separation", 12)
			var label := Label.new()
			label.text = STYLE_CAPTIONS[_style_options.size()]
			label.size_flags_horizontal = SIZE_EXPAND_FILL
			label.theme_type_variation = &"MutedLabel"
			var menu := OptionButton.new()
			menu.fit_to_longest_item = false
			menu.clip_text = true
			menu.size_flags_horizontal = SIZE_EXPAND_FILL
			menu.size_flags_stretch_ratio = 1.65
			menu.accessibility_name = label.text
			for title: String in Workshop.CHOICES[key]:
				menu.add_item(title)
			if key == "decal" or key == "sponsor":
				var ink := preload("res://assets/textures/livery_ink.svg").get_image()
				for symbol in range(1, menu.item_count):
					var tile := symbol + 9 if key == "decal" else 16 + 4 * symbol
					var span := 1 if key == "decal" else 4
					var icon := ink.get_region(Rect2i(tile % 8 * 128, floori(tile / 8.0) * 128, 128 * span, 128))
					icon.resize(28 * span, 28, Image.INTERPOLATE_LANCZOS)
					menu.set_item_icon(symbol, ImageTexture.create_from_image(icon))
			if key == "accent":
				for swatch in Workshop.ACCENTS.size():
					var chip := GradientTexture2D.new()
					chip.width = 32
					chip.height = 24
					chip.gradient = Gradient.new()
					chip.gradient.colors = PackedColorArray([Workshop.ACCENTS[swatch], Workshop.ACCENTS[swatch]])
					menu.set_item_icon(swatch, chip)
			menu.item_selected.connect(_choose_style.bind(key))
			_style_options[key] = menu
			row.add_child(label)
			row.add_child(menu)
			%Paint.add_child(row)
	_listen = Button.new()
	_listen.text = "Écouter le moteur"
	_listen.pressed.connect(_play_engine)
	%Paint.add_child(_listen)
	_setup_ink()
	_open_section(0)


func _open_section(index: int) -> void:
	_section = index
	for i in STYLE_SECTIONS.size():
		_style_tabs[i].set_pressed_no_signal(i == index)
		for key: String in STYLE_KEYS[i]:
			((_style_options[key] as OptionButton).get_parent() as Control).visible = i == index
	_open_ink(_ink_group)
	_listen.visible = index == 1
	sheet_scroll.scroll_vertical = 0
	if _drawer_id == "paint":
		_style_tabs[index].grab_focus()
		garage_preview.show_team(index == 3)
		_configure_focus()


func _choose_style(index: int, key: String) -> void:
	_draft_style[key] = index
	_store_current_draft()
	_refresh_configuration()
	if key == "sfx":
		_play_engine()
	elif key == "vfx":
		garage_preview.show_exhaust()


func _play_engine() -> void:
	if is_instance_valid(_audition):
		_audition.free()
	_audition = Mixer.new()
	_audition.configure(_settings())
	_audition.engine_voice = _draft_style.sfx
	_audition.chassis_tone = Mixer.chassis_pitch(_current_id)
	_audition.music_gain = 0
	_audition.audition = true
	add_child(_audition)
	if _audition.muted or _audition.master_gain * _audition.engine_gain == 0.0:
		_notify("Le moteur est coupé dans les réglages audio.")


func _setup_sheet() -> void:
	var strong := bool(_settings().get("high_contrast",false))
	Instruments.gradient(%Header,true,strong)
	Instruments.gradient(%Dock,false,strong)
	ThemeFactory.instrument(drawer,ThemeFactory.YELLOW,strong,18)
	ThemeFactory.instrument(toast,ThemeFactory.CYAN,strong,18)
	_readings.name = "Performance"
	add_child(_readings)
	move_child(_readings,toast.get_index())
	_setup_styles()
	_setup_plans()
	bench.layout_changed.connect(_configure_focus)
	for key: String in DRAWERS:
		var tab := actions.get_node(key.capitalize() + "Tab") as Button
		tab.pressed.connect(_toggle_drawer.bind(key))
		Instruments.decorate(tab, key)
		tab.theme_type_variation = &"DockTab"
	Instruments.decorate(back_button, "back")
	Instruments.decorate(%CloseDrawer, "close")
	(%CloseDrawer as Button).pressed.connect(_back)
	details_button.pressed.connect(open_details)
	confirm.confirmed.connect(_confirmed)
	confirm.canceled.connect(_dismiss)
	confirm.get_cancel_button().text = "Annuler"
	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.wait_time = 3.2
	add_child(_toast_timer)
	_toast_timer.timeout.connect(toast.hide)
	toast.hide()
	# One viewport and one set of camera actions. The overlay lives inside
	# the camera sheet so it can never cover the middle of the stage.
	var camera_controls := garage_preview.get_node("Stack/Overlay") as MarginContainer
	camera_controls.reparent(%Camera, false)
	camera_controls.show()
	var spin := %SpinToggle as Button
	spin.pressed.connect(_toggle_rotation)
	for choice: Dictionary in LocomotionCatalog.get_drive_options():
		drive_family.add_item(String(choice.name))
		drive_family.set_item_metadata(drive_family.item_count - 1, choice.id)
	for mount: Dictionary in LocomotionCatalog.get_mount_options():
		drive_mount.add_item(String(mount.name))
		drive_mount.set_item_metadata(drive_mount.item_count - 1, mount.id)
	drive_family.item_selected.connect(_drive_changed)
	drive_mount.item_selected.connect(_drive_changed)
	for index in _palette.size():
		var tile := Button.new()
		var color := Color(String(_palette[index]))
		tile.size_flags_horizontal = SIZE_EXPAND_FILL
		tile.tooltip_text = paint_option.get_item_text(index)
		tile.accessibility_name = tile.tooltip_text
		for state: String in ["normal", "hover", "pressed"]:
			var paint_box := StyleBoxFlat.new()
			paint_box.bg_color = color if state == "normal" else color.lightened(0.20)
			paint_box.border_color = Color.WHITE if state != "normal" else Color.WHITE.darkened(0.4)
			paint_box.set_border_width_all(2)
			paint_box.skew = Vector2(-0.06,0)
			tile.add_theme_stylebox_override(state, paint_box)
		tile.pressed.connect(_on_paint_selected.bind(index))
		%Swatches.add_child(tile)
		_swatches.append(tile)
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	if not is_inside_tree() or not is_instance_valid(drawer):
		return
	var portrait := size.x < size.y
	var ratio := clampf(minf(size.x / 1920.0, size.y / 1080.0), 0.6, 1.0)
	var narrow := size.x < 1400.0 or portrait
	var compact := DisplayServer.is_touchscreen_available() or get_window().size.x <= 1000
	var large := bool(_settings().get("large_text", false))
	if not theme.has_meta(&"instruments"):
		Instruments.apply(theme, bool(_settings().get("high_contrast", false)))
		theme.set_meta(&"instruments", true)
	var unit := ratio * (1.18 if large else 1.0) * (1.1 if compact else 1.0)
	var height := maxf(52.0, (94.0 if compact else 76.0) * ratio)
	var font := roundi(25.0 * unit)
	for kind: StringName in [&"Label", &"Button", &"OptionButton", &"ItemList", &"PopupMenu", &"MutedLabel", &"WarningLabel"]:
		theme.set_font_size(&"font_size", kind, font)
	theme.set_font_size(&"font_size", &"EyebrowLabel", roundi(22.0 * unit))
	theme.set_font_size(&"font_size", &"TitleLabel", roundi(41.0 * unit))
	theme.set_font_size(&"font_size", &"MetricLabel", roundi(27.0 * unit))
	theme.set_color(&"font_focus_color", &"PrimaryButton", Color("111923"))
	theme.set_constant(&"v_separation", &"ItemList", int(height * 0.28))
	theme.set_constant(&"v_separation", &"PopupMenu", int(height * 0.38))
	# Keep long catalogue labels in the scrollable inspector on smaller displays.
	for node: Node in find_children("*", "Button", true, false):
		var button := node as Button
		button.custom_minimum_size.y = height
		if button in _style_tabs or button.get_parent() == _ink_tabs or button in [apply_button, cancel_button]:
			if compact and button not in [apply_button, cancel_button]:
				button.custom_minimum_size.y = maxf(52.0, height * 0.81)
			button.add_theme_font_size_override(&"font_size", roundi(21 * unit))
		if button.get_parent() == actions:
			button.add_theme_font_size_override(&"font_size", roundi((23 if compact or narrow else 27) * unit))
			button.add_theme_constant_override(&"icon_max_width", roundi(28 * ratio))
			button.add_theme_constant_override(&"h_separation", roundi(11 * ratio))
		if button is OptionButton:
			(button as OptionButton).get_popup().max_size = Vector2i(int(size.x * 0.9), int(size.y * 0.65))
	actions.columns = 4 if narrow else DRAWERS.size()
	bench.fit_controls(compact)
	_plans.title_edit.custom_minimum_size.y = height
	_plans.title_edit.add_theme_font_size_override(&"font_size", font)
	for choice: Button in [confirm.get_cancel_button(), confirm.get_ok_button()]:
		choice.custom_minimum_size = Vector2(180.0 * unit, height)
	var bar_height := maxf(height, 82.0 * unit) + 36.0
	var foot_height := height * (2 if narrow else 1) + (44 if narrow else 36)
	_readings.visible = not drawer.visible and not portrait and size.x >= 1250
	var read_height := 222 if large else 194
	_readings.size = Vector2(682 if large else 616,read_height)
	_readings.position = Vector2(34,size.y-foot_height-read_height-26)
	(%Header as Control).offset_bottom = bar_height
	(%Dock as Control).offset_top = -foot_height
	selected_badge.visible = not portrait and size.x > 900.0
	var sheet_width := minf(size.x - 40.0, maxf(size.x * 0.33, 632.0 * unit))
	drawer.offset_left = -sheet_width - 20.0 if not portrait else -size.x + 20.0
	drawer.offset_top = size.y * 0.49 if portrait else bar_height + 18.0
	drawer.offset_bottom = -foot_height - 18.0
	toast.offset_left = 22.0
	toast.offset_right = maxf(300.0, minf(size.x - 36.0, size.x - sheet_width - 70.0)) if not portrait else size.x - 20.0
	toast.offset_top = -foot_height - 100.0 if not portrait else -size.y * 0.64
	toast.offset_bottom = -foot_height - 20.0 if not portrait else -size.y * 0.54
	var inset := Vector2.ZERO
	if drawer.visible:
		inset = Vector2(0, 0.44) if portrait else Vector2((sheet_width + 40.0) / maxf(size.x, 1.0), 0.0)
	garage_preview.call(&"set_stage_inset", inset)


func _toggle_rotation() -> void:
	_spin_enabled = not _spin_enabled
	garage_preview.set("auto_rotation_speed", 0.14 if _spin_enabled else 0.0)
	(%SpinToggle as Button).text = "Suspendre la rotation" if _spin_enabled else "Activer la rotation"


func _toggle_drawer(key: String) -> void:
	if key == _drawer_id:
		close_drawer()
	else:
		open_drawer(key)


func open_drawer(key: String) -> void:
	if key != "plans" and not DRAWERS.has(key):
		return
	var last_page := _drawer_id
	if last_page == "bench":
		bench.stop()
	_leave_plans()
	_drawer_id = key
	_open_ink(_ink_group)
	if key == "plans":
		garage_preview.auto_rotation_speed = 0.0
		_view_plan(int(_plan_slots.get(_current_id, 0)))
	garage_preview.show_team(key == "paint" and _section == 3)
	_detail_open = false
	_show_page(key)
	drawer.show()
	_layout()
	if key == "bench":
		bench.start(garage_preview as GaragePreview, _focused_slot if last_page == "modules" else "")
	_configure_focus()
	# follow_focus can still see the previous sheet's bounds on the first frame.
	# Start each page at its header, then let navigation scroll normally.
	sheet_scroll.set_deferred(&"scroll_vertical", 0)
	if _drawer_transition != null:
		_drawer_transition.kill()
	drawer.modulate = Color.WHITE
	var duration := ThemeFactory.motion_duration(_settings(), 0.15)
	if duration > 0.0:
		_drawer_transition = create_tween().set_parallel()
		_drawer_transition.tween_property(drawer, "modulate:a", 1.0, duration).from(0.0)
		_drawer_transition.tween_property(drawer, "offset_right", -20.0, duration).from(-4.0)


func _show_page(key: String) -> void:
	(%Transaction as Control).visible = _is_draft_dirty() and _drawer_id not in ["upgrades", "camera", "fleet", "bench", "plans"]
	if key == "fleet":
		_refresh_roster()
		chassis_list.call_deferred("ensure_current_is_visible")
	for page: Node in pages.get_children():
		(page as Control).visible = page.name == StringName(key.capitalize())
	(%DrawerTitle as Label).text = "DÉTAILS" if _detail_open else String(DRAWERS.get(_drawer_id, "Plans")).to_upper()
	(%CloseDrawer as Button).text = "Retour" if _detail_open else "Fermer"
	details_button.visible = not _detail_open and key not in ["camera", "upgrades", "bench", "paint", "plans"]
	details_button.text = "Fiche technique" if key != "specs" else "Montage et constructeur"
	for name_id: String in DRAWERS:
		var button := actions.get_node(name_id.capitalize() + "Tab") as Button
		button.theme_type_variation = &"PrimaryButton" if name_id == _drawer_id else &"DockTab"
		button.add_theme_color_override(&"icon_normal_color", Color("111923") if name_id == _drawer_id else ThemeFactory.CYAN)
		button.add_theme_color_override(&"icon_hover_color", Color("111923") if name_id == _drawer_id else Color.WHITE)
	sheet_scroll.scroll_vertical = 0


func open_details() -> void:
	if not drawer.visible or _detail_open or _drawer_id in ["bench", "plans", "paint", "camera", "upgrades"]:
		return
	_before_details = get_viewport().gui_get_focus_owner()
	_detail_open = true
	var chassis := GameDatabase.get_chassis(_current_id)
	var part := LocomotionCatalog.get_configuration(_draft_locomotion_id) if _drawer_id == "drive" else GameDatabase.get_module_option(_focused_slot, String(_draft_loadout.get(_focused_slot, "")))
	if _drawer_id not in ["modules", "drive"]:
		part = chassis
	(%PartName as Label).text = String(part.get("name", "")).to_upper()
	(%PartDescription as Label).text = String(part.get("description", part.get("ability_description", "")))
	var story := %PartStory as Label
	story.text = String(part.get("lore", ""))
	story.visible = not story.text.is_empty() and story.text != (%PartDescription as Label).text
	(%PartData as Label).text = String(part.get("manufacturer", "Nexus Works"))
	if part.has("tier"):
		(%PartData as Label).text += "   /   Niveau %d   /   Puissance %d\n%s" % [int(part.tier), int(part.power_draw), _format_deltas(part.stats)]
	(%Installed as Label).text = module_summary.text
	(%InstalledTitle as Label).text = "Simulation" if _is_draft_dirty() else "Équipement actuel"
	_show_page("technical")
	_configure_focus()


func _leave_plans() -> void:
	if _drawer_id != "plans":
		return
	garage_preview.auto_rotation_speed = 0.14 if _spin_enabled else 0.0
	if _comparing:
		_comparing = false
		_update_preview()
	selected_badge.text = "NON ENREGISTRÉ" if _is_draft_dirty() else ("ACTIF" if select_button.disabled else "APERÇU")


func close_drawer() -> void:
	if _drawer_id.is_empty():
		return
	if _drawer_id == "bench":
		bench.stop()
	_leave_plans()
	_inspect.button_pressed = false
	var previous := plans_button if _drawer_id == "plans" else actions.get_node(_drawer_id.capitalize() + "Tab") as Button
	_drawer_id = ""
	garage_preview.show_team(false)
	_detail_open = false
	drawer.hide()
	for tab: Node in actions.get_children():
		(tab as Button).theme_type_variation = &"DockTab"
		(tab as Button).add_theme_color_override(&"icon_normal_color", ThemeFactory.CYAN)
		(tab as Button).add_theme_color_override(&"icon_hover_color", Color.WHITE)
	_layout()
	_configure_focus()
	previous.grab_focus()


func _back() -> void:
	if _drawer_id == "plans" and _plans._editing and _plans._stored:
		_plans.edit_mode(false)
		_plans.slots.grab_focus()
		_configure_focus()
	elif _detail_open:
		_detail_open = false
		_show_page(_drawer_id)
		_configure_focus()
		if is_instance_valid(_before_details) and _before_details.is_visible_in_tree():
			_before_details.grab_focus()
	elif drawer.visible:
		close_drawer()
	else:
		_request_exit()


func _request_exit() -> void:
	_store_current_draft()
	if not _drafts.is_empty():
		_ask("Quitter le hangar", "Abandonner les modifications non enregistrées de %d châssis ?" % _drafts.size(), "Abandonner", func() -> void: back_requested.emit())
	else:
		back_requested.emit()


func _ask(title: String, description: String, action_label: String, callback: Callable) -> void:
	_pending_action = callback
	confirm.title = title
	confirm.dialog_text = description
	confirm.ok_button_text = action_label
	confirm.popup_centered(Vector2i(mini(710, int(size.x * 0.9)), mini(360, int(size.y * 0.8))))
	confirm.get_cancel_button().grab_focus()


func _dismiss() -> void:
	_pending_action = Callable()


func _confirmed() -> void:
	var action := _pending_action
	_dismiss()
	if action.is_valid():
		action.call()


func _request_apply() -> void:
	var cost := _current_loadout_cost()
	if cost > 0:
		_ask("Confirmer l’achat", "Installer cette configuration sur %s pour %d CR ? Solde après achat : %d CR." % [chassis_name.text, cost, int(_profile.credits) - cost], "Acheter", _apply_draft)
	else:
		_apply_draft()


func _request_upgrade(id: String) -> void:
	var upgrade := GameDatabase.get_upgrade(id)
	var level := _upgrade_level(id)
	var costs: Array = upgrade.get("costs", [])
	if level < costs.size():
		_ask("Confirmer l’évolution", "%s  /  %s\nPasser au niveau %d pour %d CR ?" % [chassis_name.text, String(upgrade.name), level + 1, int(costs[level])], "Installer", _buy_upgrade.bind(id))


func _drive_changed(_index: int) -> void:
	var selection := "%s__%s__%s" % [_current_id, drive_family.get_item_metadata(drive_family.selected), drive_mount.get_item_metadata(drive_mount.selected)]
	_select_locomotion_value(selection)
	_on_locomotion_selected(locomotion_option.selected)


func _notify(message: String, variation: StringName = &"SectionLabel") -> void:
	status_message.text = message
	status_message.theme_type_variation = variation
	toast.show()
	_toast_timer.start()


func _configure_focus() -> void:
	var chain: Array[Control] = []
	if drawer.visible:
		for node: Node in pages.find_children("*", "Control", true, false):
			var item := node as Control
			if item.is_visible_in_tree() and (item is LineEdit or item is ItemList or (item is Button and not (item as Button).disabled)):
				chain.append(item)
		for button: Button in [_inspect, details_button, apply_button, cancel_button, %CloseDrawer]:
			if button.is_visible_in_tree() and not button.disabled:
				chain.append(button)
	else:
		for node: Node in actions.get_children():
			chain.append(node as Button)
		chain.append(plans_button)
		chain.append(back_button)
	for index in range(chain.size()):
		var item := chain[index]
		item.focus_mode = Control.FOCUS_ALL
		item.focus_previous = item.get_path_to(chain[posmod(index - 1, chain.size())])
		item.focus_next = item.get_path_to(chain[(index + 1) % chain.size()])
	if not chain.is_empty() and not chain.has(get_viewport().gui_get_focus_owner()):
		chain[0].grab_focus()


func _ready() -> void:
	theme = ThemeFactory.create_theme(_settings())
	_bind_actions()
	_populate_divisions()
	_populate_paints()
	_setup_sheet()
	_bind_save_events()
	refresh()
	call_deferred("_configure_focus")


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree() and is_node_ready():
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or confirm.visible:
		return
	if event is InputEventJoypadButton and event.is_pressed():
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_LEFT_SHOULDER or button == JOY_BUTTON_RIGHT_SHOULDER:
			var keys := DRAWERS.keys()
			var step := 1 if button == JOY_BUTTON_RIGHT_SHOULDER else -1
			var index := keys.find(_drawer_id) if drawer.visible else (-1 if step > 0 else 0)
			open_drawer(String(keys[posmod(index + step, keys.size())]))
			get_viewport().set_input_as_handled()
			return
		if button == JOY_BUTTON_Y and details_button.is_visible_in_tree():
			open_details()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return
		var handled := true
		match key_event.keycode:
			KEY_P:
				_toggle_drawer("plans")
			KEY_Q:
				_preview_call(&"rotate_left")
			KEY_E:
				_preview_call(&"rotate_right")
			KEY_MINUS, KEY_KP_SUBTRACT:
				_preview_call(&"zoom_out")
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				_preview_call(&"zoom_in")
			KEY_R:
				_preview_call(&"reset_view")
			_:
				handled = false
		if handled:
			get_viewport().set_input_as_handled()


func refresh() -> void:
	_profile = _read_profile()
	theme = ThemeFactory.create_theme(_settings())
	_layout()
	(%SpinToggle as Button).disabled = bool(_settings().get("reduced_motion", false))
	(%SpinToggle as Button).text = "Mouvement réduit" if (%SpinToggle as Button).disabled else ("Suspendre la rotation" if _spin_enabled else "Activer la rotation")
	credits_value.text = "%s CR" % _format_number(_number(_profile, "credits", 0.0))
	_all_entries = GameDatabase.get_all_chassis()
	_refresh_roster()
	if _drawer_id == "plans":
		_view_plan(int(_plan_slots.get(_current_id, 0)))


func _bind_actions() -> void:
	division_filter.item_selected.connect(_on_division_filter_selected)
	chassis_list.item_selected.connect(_show_chassis)
	for slot: String in ["core", "mobility", "utility"]:
		_option_for_slot(slot).focus_entered.connect(_inspect_slot.bind(slot))
	chassis_list.item_activated.connect(_activate_chassis)
	paint_option.item_selected.connect(_on_paint_selected)
	locomotion_option.item_selected.connect(_on_locomotion_selected)
	core_option.item_selected.connect(_on_module_selected.bind("core", core_option))
	mobility_option.item_selected.connect(_on_module_selected.bind("mobility", mobility_option))
	utility_option.item_selected.connect(_on_module_selected.bind("utility", utility_option))
	preset_balanced.pressed.connect(_apply_preset.bind("balanced"))
	preset_speed.pressed.connect(_apply_preset.bind("speed"))
	preset_control.pressed.connect(_apply_preset.bind("control"))
	preset_armor.pressed.connect(_apply_preset.bind("armor"))
	apply_button.pressed.connect(_request_apply)
	cancel_button.pressed.connect(_cancel_draft)
	select_button.pressed.connect(_select_current)
	back_button.pressed.connect(_request_exit)
	engine_button.pressed.connect(_request_upgrade.bind("engine"))
	servos_button.pressed.connect(_request_upgrade.bind("servos"))
	reactor_button.pressed.connect(_request_upgrade.bind("reactor"))
	armor_button.pressed.connect(_request_upgrade.bind("armor"))


func _bind_save_events() -> void:
	var save := _save_system()
	if save == null:
		return
	var callback := Callable(self, "_on_profile_changed")
	for signal_name: StringName in [&"profile_loaded", &"profile_changed"]:
		if save.has_signal(signal_name) and not save.is_connected(signal_name, callback):
			save.connect(signal_name, callback)
	var failure := Callable(self, "_on_save_failed")
	if save.has_signal(&"save_failed") and not save.is_connected(&"save_failed", failure):
		save.connect(&"save_failed", failure)


func _populate_divisions() -> void:
	division_filter.clear()
	division_filter.add_item("TOUTES LES DIVISIONS")
	division_filter.set_item_metadata(0, "")
	for division: Dictionary in GameDatabase.get_all_divisions():
		var index := division_filter.item_count
		division_filter.add_item("%s  //  %s" % [String(division.get("short", "DIV")), String(division.get("name", "DIVISION")).to_upper()])
		division_filter.set_item_metadata(index, String(division.get("id", "")))


func _populate_paints() -> void:
	paint_option.clear()
	_palette = _read_profile().get("unlocked_paints", GameDatabase.DEFAULT_PAINTS)
	var names := ["CYAN ION", "CORAIL", "VERT NEXUS", "JAUNE SOLAIRE", "VIOLET PHASE", "MAGENTA", "BLANC CÉRAMIQUE", "GRAPHITE"]
	for index in _palette.size():
		var label: String = names[index] if index < names.size() else "PEINTURE %02d" % (index + 1)
		if _palette[index] == SaveSystemService.K17.FROST:
			label = "GIVRE  /  K-17"
		elif _palette[index] == GameDatabase.Atlas.MAIL_PAINT:
			label = "MALACHITE  /  12 LIVRAISONS"
		elif _palette[index] == GameDatabase.Atlas.SEAL_PAINT:
			label = "CUIVRE  /  12 SCEAUX"
		elif _palette[index] == GameDatabase.Atlas.SKY_PAINT:
			label = "AURORE  /  16 VOIES HAUTES"
		elif _palette[index] == GameDatabase.Atlas.GLIDE_PAINT:
			label = "PULSAR  /  24 SAUTS"
		elif _palette[index] == GameDatabase.Atlas.NECTAR_PAINT:
			label = "NECTAR  /  18 LIVRAISONS"
		elif _palette[index] == GameDatabase.Atlas.COBALT_PAINT:
			label = "COBALT  /  18 SCEAUX"
		elif _palette[index] == GameDatabase.Atlas.CANOPY_PAINT:
			label = "CANOPÉE  /  24 VOIES HAUTES"
		elif _palette[index] == GameDatabase.Atlas.HALO_PAINT:
			label = "HALO  /  36 SAUTS"
		for world: Dictionary in GameDatabase.Atlas.WORLDS.values():
			if world.paint == _palette[index]:
				label = String(world.beacon).to_upper()+"  /  "+String(world.name).to_upper()
		for raid: Dictionary in GameDatabase.Atlas.RAIDS.values():
			if raid.paint==_palette[index]:
				label = String(raid.prize).to_upper()+"  /  RAID"
		paint_option.add_item(label)
		paint_option.set_item_metadata(index, _palette[index])


func _on_division_filter_selected(_index: int) -> void:
	_store_current_draft()
	_refresh_roster()


func _refresh_roster() -> void:
	var filter_id := ""
	if division_filter.selected >= 0:
		filter_id = String(division_filter.get_item_metadata(division_filter.selected))
	var previous_id := _current_id if not _current_id.is_empty() else _string(_profile, "selected_chassis", "biped")
	_entries.clear()
	chassis_list.clear()
	var selection_index := -1
	for chassis: Dictionary in _all_entries:
		if not filter_id.is_empty() and String(chassis.get("division_id", "")) != filter_id:
			continue
		var chassis_id := String(chassis.get("id", ""))
		var locked := not _is_unlocked(chassis_id)
		_entries.append(chassis)
		var index := _entries.size() - 1
		var prefix := "VERROUILLÉ  //  " if locked else ""
		var marker := "   •   " + ("Actif" if chassis_id == _profile.get("selected_chassis", "biped") else String(chassis.get("category", "")).capitalize())
		if _drafts.has(chassis_id):
			marker = "   •   Essai"
		chassis_list.add_item(prefix + String(chassis.get("name", chassis_id)) + marker)
		chassis_list.set_item_metadata(index, chassis_id)
		chassis_list.set_item_disabled(index, locked)
		chassis_list.set_item_tooltip(index, String(chassis.get("subtitle", "")))
		if chassis_id == previous_id:
			selection_index = index
	if _entries.is_empty():
		return
	if selection_index < 0 or chassis_list.is_item_disabled(selection_index):
		selection_index = _first_unlocked_index()
	chassis_list.select(selection_index)
	_show_chassis(selection_index)


func _show_chassis(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	_store_current_draft()
	chassis_list.select(index)
	var chassis := _entries[index]
	_current_id = String(chassis.get("id", ""))
	var division := GameDatabase.get_division(String(chassis.get("division_id", "command")))
	chassis_category.text = "HANGAR 08     /     %s     /     %s" % [
		String(chassis.get("category", "ARCHITECTURE")).to_upper(),
		String(division.get("name", "DIVISION")).to_upper(),
	]
	chassis_name.text = String(chassis.get("name", _current_id)).to_upper()
	chassis_subtitle.text = String(chassis.get("subtitle", "Configuration de course"))
	chassis_description.text = "%s  //  %s\n%s" % [
		String(chassis.get("manufacturer", "NEXUS WORKS")).to_upper(),
		String(division.get("short", "DIV")),
		String(chassis.get("lore", chassis.get("description", ""))),
	]
	ability_name.text = String(chassis.get("ability", "Système propriétaire")).to_upper()
	ability_description.text = String(chassis.get("ability_description", ""))
	var selected_id := _string(_profile, "selected_chassis", "biped")
	var is_selected := _current_id == selected_id
	selected_badge.text = "ACTIF" if is_selected else "PRÊT"
	selected_badge.theme_type_variation = &"MetricLabel" if is_selected else &"MutedLabel"
	select_button.disabled = is_selected or not _is_unlocked(_current_id)
	select_button.text = "CHÂSSIS ACTIF" if is_selected else "ÉQUIPER CE CHÂSSIS"
	_load_draft(chassis)
	_populate_locomotions_for_current()
	_populate_modules_for_current()
	_refresh_configuration()
	_refresh_upgrades()


func _load_draft(chassis: Dictionary) -> void:
	var paints: Dictionary = _profile.get("paints", {}) if _profile.get("paints", {}) is Dictionary else {}
	var all_loadouts: Dictionary = _profile.get("loadouts", {}) if _profile.get("loadouts", {}) is Dictionary else {}
	var all_locomotions: Dictionary = _profile.get("locomotions", {}) if _profile.get("locomotions", {}) is Dictionary else {}
	var saved_paint := String(paints.get(_current_id, chassis.get("paint", "#5EE7FF")))
	var saved_loadout: Dictionary = all_loadouts.get(_current_id, chassis.get("default_loadout", {})) if all_loadouts.get(_current_id, {}) is Dictionary else {}
	var saved_locomotion := String(all_locomotions.get(_current_id, LocomotionCatalog.get_default_configuration_id(_current_id)))
	var draft: Dictionary = _drafts.get(_current_id, {}) if _drafts.get(_current_id, {}) is Dictionary else {}
	_draft_style = Workshop.sanitize(draft.get("style", Workshop.for_chassis(_profile, _current_id)))
	_draft_paint = String(draft.get("paint", saved_paint))
	_draft_loadout = Dictionary(draft.get("loadout", saved_loadout)).duplicate(true)
	var requested_locomotion := String(draft.get("locomotion_id", saved_locomotion))
	_draft_locomotion_id = String(LocomotionCatalog.resolve_configuration(chassis, {"locomotion_id": requested_locomotion}).get("id", ""))
	_sync_paint()


func _store_current_draft() -> void:
	if _current_id.is_empty() or _draft_loadout.is_empty():
		return
	if not _is_draft_dirty():
		_drafts.erase(_current_id)
		return
	_drafts[_current_id] = _draft()


func _sync_paint() -> void:
	var closest := 0
	for index in _palette.size():
		if Color(String(paint_option.get_item_metadata(index))) == Color(_draft_paint):
			closest = index
			break
	if paint_option.item_count > _palette.size():
		paint_option.remove_item(_palette.size())
	if Color(String(paint_option.get_item_metadata(closest))) != Color(_draft_paint):
		closest = paint_option.item_count
		paint_option.add_item("Teinte d’origine")
		paint_option.set_item_metadata(closest, _draft_paint)
	_syncing = true
	paint_option.select(closest)
	_syncing = false
	paint_preview.color = Color(_draft_paint)


func _populate_modules_for_current() -> void:
	_syncing = true
	_populate_module_option("core", core_option)
	_populate_module_option("mobility", mobility_option)
	_populate_module_option("utility", utility_option)
	_syncing = false


func _populate_locomotions_for_current() -> void:
	_syncing = true
	locomotion_option.clear()
	var configurations := LocomotionCatalog.get_configurations_for_chassis(_current_id)
	for configuration: Dictionary in configurations:
		var index := locomotion_option.item_count
		var configuration_id := String(configuration.get("id", ""))
		var owned := _is_locomotion_owned(configuration_id)
		var ownership := "POSSÉDÉ" if owned else "%d CR" % int(configuration.get("cost", 0))
		locomotion_option.add_item("%02d  //  %s  •  T%d  •  %s" % [
			index + 1,
			String(configuration.get("short_name", configuration.get("name", "LOCOMOTION"))),
			int(configuration.get("tier", 0)),
			ownership,
		])
		locomotion_option.set_item_metadata(index, configuration_id)
		locomotion_option.set_item_tooltip(index, "%s  //  %s  //  PUISSANCE %d" % [
			String(configuration.get("description", "")),
			_format_deltas(configuration.get("stats", {})),
			int(configuration.get("power_draw", 0)),
		])
	_select_locomotion_value(_draft_locomotion_id)
	if locomotion_option.selected >= 0:
		_draft_locomotion_id = String(locomotion_option.get_item_metadata(locomotion_option.selected))
	_syncing = false


func _select_locomotion_value(locomotion_id: String) -> void:
	for index in range(locomotion_option.item_count):
		if String(locomotion_option.get_item_metadata(index)) == locomotion_id:
			locomotion_option.select(index)
			return
	if locomotion_option.item_count > 0:
		locomotion_option.select(0)


func _populate_module_option(slot_id: String, option_button: OptionButton) -> void:
	option_button.clear()
	var slot := GameDatabase.get_module_slot(slot_id)
	var chassis := GameDatabase.get_chassis(_current_id)
	var division_id := String(chassis.get("division_id", ""))
	for option: Dictionary in slot.get("options", []):
		var module_id := String(option.get("id", ""))
		if not GameDatabase.is_module_allowed_for_division(module_id, division_id):
			continue
		var owned := _is_module_owned(module_id)
		var label := String(option.get("name", "MODULE")).to_upper()
		if not owned:
			label += "  //  %d CR" % int(option.get("cost", 0))
		var index := option_button.item_count
		option_button.add_item(label)
		option_button.set_item_metadata(index, module_id)
		option_button.set_item_tooltip(index, String(option.get("description", "")))
	var requested := String(_draft_loadout.get(slot_id, slot.get("default_option_id", "")))
	_select_module_value(option_button, requested)
	_draft_loadout[slot_id] = _selected_module_id(option_button)


func _select_module_value(option_button: OptionButton, module_id: String) -> void:
	for index in range(option_button.item_count):
		if String(option_button.get_item_metadata(index)) == module_id:
			option_button.select(index)
			return
	if option_button.item_count > 0:
		option_button.select(0)


func _on_paint_selected(index: int) -> void:
	if _syncing or _current_id.is_empty() or index < 0 or index >= paint_option.item_count:
		return
	paint_option.select(index)
	_draft_paint = String(paint_option.get_item_metadata(index))
	paint_preview.color = Color(_draft_paint)
	_store_current_draft()
	_refresh_configuration()


func _inspect_slot(slot: String) -> void:
	_focused_slot = slot
	_refresh_module_detail()


func _on_module_selected(index: int, slot_id: String, option_button: OptionButton) -> void:
	if _syncing or _current_id.is_empty() or index < 0 or index >= option_button.item_count:
		return
	option_button.select(index)
	_focused_slot = slot_id
	_draft_loadout[slot_id] = String(option_button.get_item_metadata(index))
	_store_current_draft()
	_refresh_configuration()


func _on_locomotion_selected(index: int) -> void:
	if _syncing or _current_id.is_empty() or index < 0 or index >= locomotion_option.item_count:
		return
	locomotion_option.select(index)
	_draft_locomotion_id = String(locomotion_option.get_item_metadata(index))
	_store_current_draft()
	_refresh_configuration()


func _apply_preset(preset_id: String) -> void:
	var preset: Dictionary = PRESETS.get(preset_id, {})
	if preset.is_empty():
		return
	for slot_id: String in preset.keys():
		_draft_loadout[slot_id] = preset[slot_id]
	_populate_modules_for_current()
	_store_current_draft()
	_refresh_configuration()
	_notify("Préréglage adapté aux pièces compatibles.")


func _refresh_configuration() -> void:
	var number := int(_draft_style.get("number", 0))
	_number_visible.set_pressed_no_signal(number > 0)
	_number_visible.text = "N° actif" if number > 0 else "Sans n°"
	_tens.select(floori(maxi(number - 1, 0) / 10.0))
	_ones.select(maxi(number - 1, 0) % 10)
	for key: String in _style_options:
		(_style_options[key] as OptionButton).select(_draft_style.get(key, 0))
	if _drawer_id == "bench":
		bench.stop()
	_update_preview()
	if _drawer_id == "bench":
		bench.start(garage_preview as GaragePreview, "")
	_refresh_stats()
	_refresh_locomotion_detail()
	_refresh_module_detail()
	_refresh_module_summary()
	_refresh_apply_state()
	for index in range(_swatches.size()):
		var tile := _swatches[index]
		var color := Color(String(_palette[index]))
		tile.text = "Actif" if color == Color(_draft_paint) else ""
		tile.add_theme_color_override("font_color", Color.BLACK if color.get_luminance() > 0.3 else Color.WHITE)
	var configuration := LocomotionCatalog.get_configuration(_draft_locomotion_id)
	_select_module_value(drive_family, String(configuration.get("drive_id", "")))
	_select_module_value(drive_mount, String(configuration.get("mount_id", "")))
	(%Transaction as Control).visible = _is_draft_dirty() and _drawer_id not in ["upgrades", "camera", "fleet", "bench", "plans"]
	selected_badge.text = "NON ENREGISTRÉ" if _is_draft_dirty() else ("ACTIF" if select_button.disabled else "APERÇU")
	selected_badge.theme_type_variation = &"MetricLabel" if _is_draft_dirty() or select_button.disabled else &"MutedLabel"
	if _detail_open:
		_detail_open = false
		_show_page(_drawer_id)
	if drawer.visible:
		_configure_focus()


func _update_preview() -> void:
	var chassis := GameDatabase.get_chassis(_current_id)
	if chassis.is_empty():
		return
	var settings := _settings()
	if garage_preview.has_method(&"refresh_theme"):
		garage_preview.call(&"refresh_theme", settings)
	if garage_preview.has_method(&"configure"):
		var data := _plan() if _comparing else _draft()
		if data.is_empty():
			data = _draft()
		var customization := Dictionary(data.loadout).duplicate(true)
		customization["locomotion_id"] = data.locomotion_id
		customization["style"] = data.style
		garage_preview.configure(chassis, Color(data.paint), customization)
	if garage_preview.has_method(&"set_reduced_motion"):
		garage_preview.call(&"set_reduced_motion", bool(settings.get("reduced_motion", false)))


func _calculate_stats(loadout: Dictionary, drive: String) -> Dictionary:
	var chassis := GameDatabase.get_chassis(_current_id)
	var base: Dictionary = chassis.get("stats", {}) if chassis.get("stats", {}) is Dictionary else {}
	var totals := GameDatabase.calculate_module_totals(loadout)
	var locomotion := LocomotionCatalog.get_configuration(drive)
	var locomotion_stats: Dictionary = locomotion.get("stats", {}) if locomotion.get("stats", {}) is Dictionary else {}
	var final_values: Dictionary = {}
	for stat_id: String in STAT_IDS:
		final_values[stat_id] = int(base.get(stat_id, 0)) + int(totals.get(stat_id, 0)) + int(locomotion_stats.get(stat_id, 0))
	var engine := _upgrade_level("engine")
	var servos := _upgrade_level("servos")
	var cooling := _upgrade_level("reactor")
	var armor_upgrade := _upgrade_level("armor")
	final_values["speed"] += roundi(float(base.get("speed", 0)) * 0.035 * engine)
	final_values["acceleration"] += roundi(float(base.get("acceleration", 0)) * 0.045 * servos)
	final_values["handling"] += roundi(float(base.get("handling", 0)) * 0.035 * servos)
	final_values["armor"] += roundi(float(base.get("armor", 0)) * 0.060 * armor_upgrade)
	final_values["reactor"] += roundi(float(base.get("reactor", 0)) * 0.055 * cooling)
	return final_values


func _refresh_stats() -> void:
	var base: Dictionary = GameDatabase.get_chassis(_current_id).get("stats", {})
	var final_values := _calculate_stats(_draft_loadout, _draft_locomotion_id)
	_readings.configure(final_values,{},_settings())
	_set_stat(speed_bar, speed_value, int(base.get("speed", 0)), int(final_values["speed"]))
	_set_stat(acceleration_bar, acceleration_value, int(base.get("acceleration", 0)), int(final_values["acceleration"]))
	_set_stat(handling_bar, handling_value, int(base.get("handling", 0)), int(final_values["handling"]))
	_set_stat(armor_bar, armor_value, int(base.get("armor", 0)), int(final_values["armor"]))
	_set_stat(stability_bar, stability_value, int(base.get("stability", 0)), int(final_values["stability"]))
	_set_stat(reactor_bar, reactor_value, int(base.get("reactor", 0)), int(final_values["reactor"]))


func _set_stat(bar: ProgressBar, value_label: Label, base_value: int, configured_value: int) -> void:
	var final_value := clampi(configured_value, 0, 100)
	var delta := final_value - base_value
	bar.value = final_value
	bar.tooltip_text = "Base %d, configuration %d, variation %+d" % [base_value, final_value, delta]
	value_label.text = "%d > %d  (%+d)" % [base_value, final_value, delta]
	value_label.theme_type_variation = &"MetricLabel" if delta >= 0 else &"WarningLabel"


func _refresh_module_detail() -> void:
	var option_button := _option_for_slot(_focused_slot)
	var module_id := _selected_module_id(option_button)
	var option := GameDatabase.get_module_option(_focused_slot, module_id)
	if option.is_empty():
		module_detail.text = "Sélectionnez un module pour afficher sa fiche."
		return
	var allowed: Array = option.get("allowed_divisions", [])
	var division_names := PackedStringArray()
	for division_id: Variant in allowed:
		var division := GameDatabase.get_division(String(division_id))
		division_names.append(String(division.get("short", division_id)).to_upper())
	var affinity := "TOUTES DIVISIONS" if division_names.is_empty() else "AFFINITÉ " + " / ".join(division_names)
	var state := "POSSÉDÉ" if _is_module_owned(module_id) else "À ACQUÉRIR • %d CR" % int(option.get("cost", 0))
	module_detail.text = "%s   /   %s\n%s" % [String(option.get("role", "Module")), state, String(option.get("description", ""))]
	module_detail.tooltip_text = "%s  //  %s\n%s  •  TIER %d  •  %s\n%s\n%s\n%s" % [
		String(option.get("name", module_id)).to_upper(),
		String(option.get("manufacturer", "NEXUS RACING")).to_upper(),
		String(option.get("role", "Polyvalent")).to_upper(),
		int(option.get("tier", 0)),
		state,
		String(option.get("description", "")),
		_format_deltas(option.get("stats", {})),
		affinity,
	]


func _refresh_locomotion_detail() -> void:
	var configuration := LocomotionCatalog.get_configuration(_draft_locomotion_id)
	if configuration.is_empty():
		locomotion_detail.text = "Sélectionnez une locomotion pour afficher sa fiche."
		return
	var ownership := "POSSÉDÉ" if _is_locomotion_owned(_draft_locomotion_id) else "À ACQUÉRIR • %d CR" % int(configuration.get("cost", 0))
	locomotion_detail.text = "%s\n%s" % [ownership, String(configuration.get("description", ""))]
	locomotion_detail.tooltip_text = "%s  //  %s  •  TIER %d  •  %s\n%s\n%s  •  PUISSANCE %d" % [
		String(configuration.get("name", "LOCOMOTION")).to_upper(),
		String(configuration.get("manufacturer", "NEXUS RACING")).to_upper(),
		int(configuration.get("tier", 0)),
		ownership,
		String(configuration.get("description", "")),
		_format_deltas(configuration.get("stats", {})),
		int(configuration.get("power_draw", 0)),
	]


func _refresh_module_summary() -> void:
	var names := PackedStringArray()
	for slot_id: String in ["core", "mobility", "utility"]:
		var option := GameDatabase.get_module_option(slot_id, String(_draft_loadout.get(slot_id, "")))
		names.append(String(option.get("name", "MODULE")).to_upper())
	var locomotion := LocomotionCatalog.get_configuration(_draft_locomotion_id)
	names.append(String(locomotion.get("short_name", "LOCOMOTION")).to_upper())
	var totals := GameDatabase.calculate_module_totals(_draft_loadout)
	var locomotion_stats: Dictionary = locomotion.get("stats", {}) if locomotion.get("stats", {}) is Dictionary else {}
	for stat_id: String in STAT_IDS:
		totals[stat_id] = int(totals.get(stat_id, 0)) + int(locomotion_stats.get(stat_id, 0))
	module_summary.text = "%s\nTOTAL CONFIGURATION  //  %s" % ["  /  ".join(names), _format_deltas(totals)]


func _refresh_apply_state() -> void:
	var cost := _current_loadout_cost()
	var dirty := _is_draft_dirty()
	var credits := int(_number(_profile, "credits", 0.0))
	apply_button.disabled = not dirty or cost < 0 or cost > credits
	cancel_button.disabled = not dirty
	purchase_summary.visible = cost != 0
	if cost < 0:
		apply_button.text = "Incompatible"
		purchase_summary.text = "Cette combinaison ne peut pas être homologuée pour la division technique active."
	elif cost > credits:
		apply_button.text = "Solde insuffisant"
		purchase_summary.text = "Coût %d CR  •  Solde %d CR  •  Manque %d CR" % [cost, credits, cost - credits]
	elif cost > 0:
		apply_button.text = "Acheter   /   %d CR" % cost
		purchase_summary.text = "Solde après achat   /   %d CR" % (credits - cost)
	elif dirty:
		apply_button.text = "Enregistrer"
		purchase_summary.text = "Sans frais"
	else:
		apply_button.text = "Montage actif"
		purchase_summary.text = "Aucune modification en attente."


func _apply_draft() -> void:
	if _current_id.is_empty() or not _is_draft_dirty():
		return
	var save := _save_system()
	if save == null or not save.has_method(&"purchase_and_apply_garage"):
		_show_error("SERVICE GARAGE INDISPONIBLE")
		return
	var retained := _draft()
	_drafts.erase(_current_id)
	var result: Variant = save.call(&"purchase_and_apply_garage", _current_id, _draft_paint, _draft_loadout.duplicate(true), _draft_locomotion_id, _draft_style.duplicate())
	if not (result is bool and result):
		_drafts[_current_id] = retained
		_show_error("ACHAT OU MONTAGE REFUSÉ")
		return
	refresh()
	_notify("Configuration enregistrée pour %s." % chassis_name.text)


func _cancel_draft() -> void:
	_drafts.erase(_current_id)
	# Prevent _show_chassis() from persisting the outgoing draft again before it
	# reloads the saved profile configuration.
	_draft_loadout.clear()
	_draft_locomotion_id = ""
	var index := chassis_list.get_selected_items()[0] if not chassis_list.get_selected_items().is_empty() else 0
	_show_chassis(index)
	_notify("Configuration enregistrée restaurée.")


func _current_loadout_cost() -> int:
	var save := _save_system()
	if save != null and save.has_method(&"get_garage_cost"):
		return int(save.call(&"get_garage_cost", _current_id, _draft_loadout, _draft_locomotion_id))
	return 0


func _is_draft_dirty() -> bool:
	if not _draft_style.is_empty() and _draft_style != Workshop.for_chassis(_profile, _current_id):
		return true
	var chassis := GameDatabase.get_chassis(_current_id)
	var paints: Dictionary = _profile.get("paints", {}) if _profile.get("paints", {}) is Dictionary else {}
	var saved_paint := String(paints.get(_current_id, chassis.get("paint", "#5EE7FF")))
	if Color(saved_paint) != Color(_draft_paint):
		return true
	var all_loadouts: Dictionary = _profile.get("loadouts", {}) if _profile.get("loadouts", {}) is Dictionary else {}
	var saved: Dictionary = all_loadouts.get(_current_id, chassis.get("default_loadout", {})) if all_loadouts.get(_current_id, {}) is Dictionary else {}
	for slot_id: String in ["core", "mobility", "utility"]:
		if String(saved.get(slot_id, "")) != String(_draft_loadout.get(slot_id, "")):
			return true
	var all_locomotions: Dictionary = _profile.get("locomotions", {}) if _profile.get("locomotions", {}) is Dictionary else {}
	var saved_locomotion := String(all_locomotions.get(_current_id, LocomotionCatalog.get_default_configuration_id(_current_id)))
	if saved_locomotion != _draft_locomotion_id:
		return true
	return false


func _activate_chassis(index: int) -> void:
	_show_chassis(index)
	_select_current()


func _select_current() -> void:
	if _current_id.is_empty() or not _is_unlocked(_current_id):
		return
	var save := _save_system()
	if save == null or not save.has_method(&"select_chassis") or not bool(save.call(&"select_chassis", _current_id)):
		_show_error("SÉLECTION DU CHÂSSIS IMPOSSIBLE")
		return
	_notify("%s est le châssis actif." % chassis_name.text)


func _buy_upgrade(upgrade_id: String) -> void:
	var upgrade := GameDatabase.get_upgrade(upgrade_id)
	var level := _upgrade_level(upgrade_id)
	var costs: Array = upgrade.get("costs", [])
	if level >= costs.size():
		_notify("Niveau maximum atteint.")
		return
	var cost := int(costs[level])
	if int(_number(_profile, "credits", 0.0)) < cost:
		_show_error("CRÉDITS INSUFFISANTS // %d CR REQUIS" % cost)
		return
	var save := _save_system()
	if not _purchase_current_upgrade(save, upgrade_id):
		_show_error("AMÉLIORATION REFUSÉE")
		return
	_notify("%s installé." % String(upgrade.get("name", upgrade_id)))


func _purchase_current_upgrade(save_system: Node, upgrade_id: String) -> bool:
	if save_system == null or not save_system.has_method(&"buy_upgrade"):
		return false
	var result: Variant = save_system.call(&"buy_upgrade", upgrade_id, _current_id)
	return result is bool and result


func _refresh_upgrades() -> void:
	_update_upgrade_ui("engine", engine_level, engine_button)
	_update_upgrade_ui("servos", servos_level, servos_button)
	_update_upgrade_ui("reactor", reactor_level, reactor_button)
	_update_upgrade_ui("armor", armor_level, armor_button)


func _update_upgrade_ui(upgrade_id: String, level_label: Label, button: Button) -> void:
	var upgrade := GameDatabase.get_upgrade(upgrade_id)
	var level := _upgrade_level(upgrade_id)
	var costs: Array = upgrade.get("costs", [])
	level_label.text = "NIVEAU %d / %d  //  %s" % [level, costs.size(), String(upgrade.get("description", ""))]
	if level >= costs.size():
		button.text = "MAXIMUM"
		button.disabled = true
	else:
		button.text = "INSTALLER  •  %d CR" % int(costs[level])
		button.disabled = int(costs[level]) > int(_profile.get("credits", 0))
		if button.disabled:
			button.text = "Solde insuffisant   /   %d CR" % int(costs[level])


func _upgrade_level(upgrade_id: String) -> int:
	var upgrades: Variant = _profile.get("upgrades", {})
	if upgrades is Dictionary:
		var chassis_upgrades: Variant = Dictionary(upgrades).get(_current_id, {})
		if chassis_upgrades is Dictionary:
			return int(Dictionary(chassis_upgrades).get(upgrade_id, 0))
	return 0


func _is_module_owned(module_id: String) -> bool:
	var owned: Variant = _profile.get("owned_modules", [])
	return owned is Array and module_id in owned


func _is_locomotion_owned(locomotion_id: String) -> bool:
	var owned: Variant = _profile.get("owned_locomotions", [])
	return owned is Array and locomotion_id in owned


func _selected_module_id(option_button: OptionButton) -> String:
	return String(option_button.get_item_metadata(option_button.selected)) if option_button != null and option_button.selected >= 0 else ""


func _option_for_slot(slot_id: String) -> OptionButton:
	match slot_id:
		"mobility": return mobility_option
		"utility": return utility_option
		_: return core_option


func _format_deltas(value: Variant) -> String:
	var stats: Dictionary = value if value is Dictionary else {}
	return "VIT %+d  •  ACC %+d  •  MAN %+d  •  ARM %+d  •  STB %+d  •  RÉA %+d" % [
		int(stats.get("speed", 0)), int(stats.get("acceleration", 0)),
		int(stats.get("handling", 0)), int(stats.get("armor", 0)),
		int(stats.get("stability", 0)), int(stats.get("reactor", 0)),
	]


func _preview_call(method_name: StringName) -> void:
	if garage_preview != null and garage_preview.has_method(method_name):
		garage_preview.call(method_name)


func _is_unlocked(chassis_id: String) -> bool:
	var unlocked: Variant = _profile.get("owned_chassis", _profile.get("unlocked_chassis", _profile.get("unlockedChassis", [])))
	if unlocked is Array and not Array(unlocked).is_empty():
		return chassis_id in unlocked
	return true


func _first_unlocked_index() -> int:
	for index in range(_entries.size()):
		if _is_unlocked(String(_entries[index].get("id", ""))):
			return index
	return 0


func _on_profile_changed(_data: Dictionary = {}) -> void:
	refresh()


func _on_save_failed(message: String = "Sauvegarde indisponible") -> void:
	_show_error("ALERTE SAUVEGARDE // %s" % message.to_upper())


func _show_error(message: String) -> void:
	_notify(message, &"WarningLabel")


func _save_system() -> Node:
	return get_node_or_null("/root/SaveSystem")


func _read_profile() -> Dictionary:
	var save := _save_system()
	if save == null:
		return {}
	var value: Variant = save.get("profile")
	return Dictionary(value).duplicate(true) if value is Dictionary else {}


func _settings() -> Dictionary:
	var value: Variant = _profile.get("settings", {}) if not _profile.is_empty() else _read_profile().get("settings", {})
	return value if value is Dictionary else {}


func _string(source: Dictionary, key: String, fallback: String) -> String:
	if source.has(key):
		return str(source[key])
	var camel := key.get_slice("_", 0)
	for part_index in range(1, key.get_slice_count("_")):
		camel += key.get_slice("_", part_index).capitalize()
	return str(source.get(camel, fallback))


func _number(source: Dictionary, key: String, fallback: float) -> float:
	var value: Variant = source.get(key, fallback)
	return float(value) if value is int or value is float else fallback


func _format_number(value: float) -> String:
	var raw := str(roundi(value))
	var output := ""
	while raw.length() > 3:
		output = " %s%s" % [raw.right(3), output]
		raw = raw.left(raw.length() - 3)
	return raw + output
