extends SceneTree
## Secondary consoles on the same saved profile, including a narrow display.

const Garage := preload("res://scenes/garage.tscn")
const Result := preload("res://scenes/results.tscn")
const Shop := preload("res://scripts/ui/dock_shop.gd")
const Dials := preload("res://scripts/ui/pit_readings.gd")
var failed := 0
var view := SubViewport.new()


func _initialize() -> void:
	call_deferred("_exercise")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed += 1
		push_error(message)


func _settle() -> void:
	# Flush deferred container geometry and the initial follow_focus scroll.
	for frame in 2: await process_frame


func _inside(control: Control) -> void:
	var visible := Rect2(Vector2.ZERO,view.size).grow(1)
	_check(visible.encloses(control.get_global_rect()), "%s hors écran %s en %s" % [control.name,control.get_global_rect(),view.size])


func _exercise() -> void:
	# Preload cancellation must also work before the screens reach _ready.
	for screen: PackedScene in [Garage,Result]:
		var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		screen.instantiate().free()
		_check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==before,"Aucun nœud orphelin "+screen.resource_path)
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	save.profile.settings.high_contrast = true
	save.profile.settings.reduced_motion = true
	var credits := int(save.profile.credits)
	view.size = Vector2i(1920,1080)
	root.add_child(view)
	var garage := Garage.instantiate() as GarageScreen
	view.add_child(garage)
	garage.garage_preview.process_mode = Node.PROCESS_MODE_DISABLED
	await _settle()
	var stats := garage._calculate_stats(garage._draft_loadout,garage._draft_locomotion_id)
	_check(garage._readings.visible and garage._readings.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Lecture sans obstacle tactile")
	_check(garage.chassis_name.get_theme_font("font")==MechaUITheme.SPEED, "Police du stand")
	var slot := 0
	for key: String in Dials.NAMES:
		_check(garage._readings._values[slot]==clampi(stats[key],0,100),"Valeur atelier "+key)
		slot+=1
	for dimensions: Vector2i in [Vector2i(1920,1080),Vector2i(1280,720)]:
		view.size = dimensions
		await _settle()
		_inside(garage._readings)
		for tab: Button in garage.actions.get_children():
			_inside(tab)
			_check(tab.size.y>=44 and tab.icon != null,"Zone tactile "+tab.text)
		for page: String in garage.DRAWERS:
			garage.open_drawer(page)
			await _settle()
			_check(not garage._readings.visible, "Masquage de l’indicateur "+page)
			_inside(garage.drawer)
			_inside(garage.get_node("%CloseDrawer"))
			if page=="modules":
				_check(garage.sheet_scroll.scroll_vertical==0,"Premier libellé visible à l’ouverture")
			garage.close_drawer()
	garage.free()
	var shop := Shop.new()
	view.add_child(shop)
	shop.open_shop(true)
	await _settle()
	var comparison := shop.find_child("Comparison",true,false) as Dials
	_check(comparison != null and comparison._delta,"Comparatif de la casse")
	if comparison:
		var offer := shop._offers[shop._index]
		var current := GameDatabase.get_module_option(offer.slot, save.get_loadout()[offer.slot])
		slot = 0
		for key: String in Dials.NAMES:
			_check(comparison._values[slot]==int(offer.stats[key])-int(current.stats[key]),"Écart du module "+key)
			slot+=1
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_RIGHT_SHOULDER
	pad.pressed = true
	shop._input(pad)
	_check(shop._index==1,"Parcours à la manette")
	var key_event := InputEventKey.new()
	key_event.keycode = KEY_PAGEUP
	key_event.pressed = true
	shop._input(key_event)
	_check(shop._index==0,"Retour au clavier")
	shop._ask()
	shop._input(pad)
	_check(shop._confirming and shop._index==0,"Confirmation protégée")
	shop.free()
	var result := Result.instantiate() as ResultsScreen
	view.add_child(result)
	var trial := {"mode":"time_trial","track_id":"foundry","elapsed":76.512,"new_record":true,"best_time":76.512,"credits":250,"laps_completed":3,"previous_record":77.5,"sector_summary":"S1  08.420   S2  08.301   S3  08.500","ghost_saved":true}
	result.present(trial)
	_check(result.championship_summary.text.contains("00:25.504"),"Moyenne sur les tours terminés")
	for dimensions: Vector2i in [Vector2i(1366,768),Vector2i(390,844),Vector2i(844,390)]:
		view.size = dimensions
		await _settle()
		_check(result._survey.visible and not result._route.is_processing(),"Tracé de référence immobile")
		_inside(result._survey)
		_inside(result.championship_summary)
		_inside(result.retry_button)
		_inside(result.menu_button)
		_inside(result.reward_value)
		_check(not result.championship_summary.get_global_rect().intersects(result._survey.get_global_rect()),"Chrono lisible")
	trial.variant = 1
	result.present(trial)
	_check(not result._survey.visible,"Aucun tracé standard pour une variante")
	trial.variant = 0
	trial.save_failed = true
	result.present(trial)
	_check(not result._survey.visible and not result.championship_panel.visible,"Aucun faux débrief après échec")
	_check(save.profile.credits==credits,"Aucun débit ni prime sur simple consultation")
	view.free()
	print("PIT DISPLAY | garage, shop, timing, controls | ",failed," errors")
	quit(1 if failed>0 else 0)
