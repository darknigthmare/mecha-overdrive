class_name MechaOverdriveApp
extends Node

## Top-level screen coordinator. Gameplay, menus and persistence stay separated,
## while this node owns transitions and input defaults shared by every scene.

const MAIN_MENU_SCENE := preload("res://scenes/main_menu.tscn")
const SEASON_INTRO_SCENE := preload("res://scenes/season_intro.tscn")
const Variants := preload("res://scripts/data/track_variants.gd")
const GridWalk := preload("res://scripts/ui/grid_walk.gd")
const Office := preload("res://scripts/ui/paddock_office.gd")
const Ship := preload("res://scripts/ui/ship_walk.gd")
const Town := preload("res://scripts/ui/dock_town.gd")
const Weekend := preload("res://scripts/data/race_weekend.gd")
const DockWalk := preload("res://scripts/ui/dock_walk.gd")
const GARAGE_SCENE := preload("res://scenes/garage.tscn")
const CODEX_SCENE := preload("res://scenes/codex.tscn")
const RESULTS_SCENE := preload("res://scenes/results.tscn")
const SeasonReel := preload("res://scripts/ui/season_cinematic.gd")
const RaceControllerType := preload("res://scripts/race/race_controller.gd")
const RenderQuality := preload("res://scripts/visual/render_quality.gd")
const ReplayArchive := preload("res://scripts/race/replay_archive.gd")
const FinishTape := preload("res://scripts/race/finish_tape.gd")
const SEASON_INTRO_SETTING := "season_intro_arc_2_seen"

const Bindings := preload("res://scripts/input/pilot_bindings.gd")
var _applied_controls := {}
var _active_screen: Node
var _race: RaceController
var _last_config: Dictionary = {}
var _road_film: Dictionary = {}
var _menu_focus := ""
var _from_deck := false
var _meeting := false
var _immersive := false
var _news := ""
var _office_return: Callable
var _boarded_at := ""
var _dock_card: Dictionary = {}
var _dock_at := DockWalk.START
var _expedition_return: Callable
var _departure := ""
var _preparing_grid := false
var _render_quality: RenderQuality
var _archive_path := ReplayArchive.PATH


func _ready() -> void:
	_register_input_defaults()
	_render_quality = RenderQuality.new(get_viewport())
	var save := get_node("/root/SaveSystem") as SaveSystemService
	_load_controls(save.profile)
	save.profile_changed.connect(_load_controls)
	save.profile_loaded.connect(_load_controls)
	_render_quality.configure(save.profile)
	save.profile_changed.connect(_render_quality.configure)
	save.profile_loaded.connect(_render_quality.configure)
	_show_opening()


func _process(delta: float) -> void:
	_render_quality.sample(delta, _visual_activity())


func _visual_activity() -> String:
	if _preparing_grid or get_tree().paused: return ""
	if is_instance_valid(_race):
		if _race._paused or _race._replay or _race.start_phase() != "racing": return ""
		return "frontier" if _race._chart else "league"
	if not is_instance_valid(_active_screen) or not _active_screen.can_process(): return ""
	if _active_screen is Town:
		var city := _active_screen as Town
		if city._paused or (city._course and city._course.replaying): return ""
		if city._course: return "urban" if city._course.route.elapsed >= 0 and city._course._out==0 else ""
		if city._overlay.visible: return ""
		return "walk"
	if _active_screen is MainMenuScreen:
		var cabin := (_active_screen as MainMenuScreen)._viewer
		return "inspection" if cabin and cabin.measurable() else ""
	if _active_screen is GridWalk or _active_screen is GarageScreen: return "garage"
	if _active_screen is DockWalk and (_active_screen as DockWalk)._hud.visible: return "walk"
	if _active_screen is Ship and (_active_screen as Ship)._page == "": return "walk"
	return ""


func _show_opening() -> void:
	if _season_intro_seen():
		_show_main_menu()
		return
	var intro := SEASON_INTRO_SCENE.instantiate() as SeasonIntroScreen
	if intro == null:
		push_error("Season intro scene root must use SeasonIntroScreen.")
		_show_main_menu()
		return
	intro.completed.connect(_complete_opening)
	_replace_screen(intro)


func _complete_opening(mark_seen: bool = true) -> void:
	if mark_seen:
		var save := get_node_or_null("/root/SaveSystem")
		if save != null and save.has_method(&"update_settings"):
			var intro_setting := {}
			intro_setting[SEASON_INTRO_SETTING] = true
			save.call(&"update_settings", intro_setting)
	_show_main_menu()


func _season_intro_seen() -> bool:
	var save := get_node_or_null("/root/SaveSystem")
	if save == null:
		return false
	var profile_value: Variant = save.get("profile")
	if profile_value is Dictionary:
		var settings_value: Variant = Dictionary(profile_value).get("settings", {})
		if settings_value is Dictionary:
			return bool(Dictionary(settings_value).get(SEASON_INTRO_SETTING, false))
	return false


func _replace_screen(next_screen: Node) -> void:
	if is_instance_valid(_active_screen):
		_active_screen.queue_free()
	_active_screen = next_screen
	add_child(next_screen)


func _back_from_track() -> void:
	var previous := _last_config.duplicate()
	_show_main_menu(previous if previous.get("track_id","") in GameDatabase.Atlas.ROUTES else {})


func _open_dock() -> void:
	_end_race_node()
	_from_deck = false
	_menu_focus = "WalkButton"
	var dock := DockWalk.new()
	dock.road_film = _road_film
	_road_film = {}
	dock.at = _dock_at
	dock.port_requested.connect(_travel)
	dock.ship_requested.connect(_board)
	dock.frontier_requested.connect(_dock_expedition)
	dock.town_requested.connect(_visit)
	dock.office_requested.connect(_office)
	dock.back_requested.connect(_show_main_menu)
	dock.garage_requested.connect(_dock_garage)
	dock.race_requested.connect(_dock_course)
	dock.review_requested.connect(_review_at_dock)
	dock.resume = _dock_card
	_dock_card = {}
	_replace_screen(dock)


func _visit(at: Vector2) -> void:
	_dock_at=at
	var town := Town.new()
	town.closed.connect(_open_dock)
	town.salvage_requested.connect(_office.bind("salvage",at,_visit.bind(at)))
	_replace_screen(town)


func _board(at: Vector2) -> void:
	_dock_at=at
	_boarded_at=(get_node("/root/SaveSystem") as SaveSystemService).profile.port_id
	_ship(Vector2.ZERO)


func _ship(pos: Vector2) -> void:
	var ship := Ship.new()
	ship.at=pos
	ship.closed.connect(func()->void:
		if _boarded_at!=(get_node("/root/SaveSystem") as SaveSystemService).profile.port_id: _dock_at=DockWalk.START
		_open_dock())
	ship.garage_requested.connect(func(point: Vector2)->void: _garage_return(_ship.bind(point)))
	ship.salvage_requested.connect(func(point: Vector2)->void: _office("salvage",_dock_at,_ship.bind(point)))
	ship.weekend_requested.connect(func()->void: _office("weekend",_dock_at,_ship.bind(ship.at)))
	ship.frontier_requested.connect(_ship_expedition)
	_replace_screen(ship)


# A round trip through the Atlas restores the foot position. No reference
# to a deck scene survives a flight, and the league / raid slots stay separate.
func _dock_expedition(at: Vector2) -> void:
	_dock_at = at
	_expedition_return = _open_dock
	_departure = "Quais"
	_show_main_menu()


func _ship_expedition(at: Vector2) -> void:
	_expedition_return = _ship.bind(at)
	_departure = "Vaisseau"
	_show_main_menu()


func _end_expedition() -> void:
	var back := _expedition_return
	_expedition_return = Callable()
	_departure = ""
	if back.is_valid(): back.call()
	else: _show_main_menu()


func _garage_return(back: Callable) -> void:
	var garage := GARAGE_SCENE.instantiate() as GarageScreen
	garage.back_requested.connect(back)
	_replace_screen(garage)


func _office(page: String,at: Vector2,back := Callable()) -> void:
	_dock_at=at
	_office_return=back if back.is_valid() else _open_dock
	var office := Office.new()
	office.page=page
	office.notice=_news
	_news=""
	office.closed.connect(_office_return)
	office.garage.connect(_garage_return.bind(_office.bind(page,at,_office_return)))
	office.launch.connect(_start_meeting)
	office.stables.connect(_visit_stables)
	_replace_screen(office)


func _visit_stables() -> void:
	var tour:=GridWalk.new()
	tour.phase=GridWalk.Phase.TOUR
	tour.closed.connect(_office.bind("weekend",_dock_at,_office_return))
	_replace_screen(tour)


func _start_meeting(config: Dictionary) -> void:
	_meeting=true
	_from_deck=true
	_immersive=config.get("immersive",false) and config.has("weekend")
	if not _immersive:
		_start_race(config)
		return
	var launch:=config.duplicate(true)
	launch.erase("immersive")
	var walk:=GridWalk.new()
	walk.config=launch
	walk.depart.connect(_start_race.bind(launch))
	walk.closed.connect(_cancel_departure)
	_replace_screen(walk)


func _cancel_departure() -> void:
	# The timing session has not started yet. An abort would file a DNF.
	_show_main_menu()


func _return_to_box() -> void:
	_end_race_node()
	var walk:=GridWalk.new()
	walk.config=_last_config
	walk.phase=GridWalk.Phase.INBOUND
	walk.road_film = _road_film
	_road_film = {}
	walk.damage=Dictionary((get_node("/root/SaveSystem") as SaveSystemService).profile.get("dock_repair",{})).duplicate()
	walk.closed.connect(_back_from_track)
	_replace_screen(walk)


func _travel() -> void:
	_dock_at = DockWalk.START
	_open_dock()


func _dock_garage(at: Vector2) -> void:
	_dock_at = at
	var garage := GARAGE_SCENE.instantiate() as GarageScreen
	garage.back_requested.connect(_open_dock)
	_replace_screen(garage)


func _review_at_dock(stage: Dictionary, at: Vector2) -> void:
	_dock_at = at
	_dock_card = stage.duplicate(true)
	var logbook: Dictionary = (get_node("/root/SaveSystem") as SaveSystemService).profile.debrief
	var tape := ReplayArchive.read(_archive_path)
	if tape == null or tape.clock.is_empty() or logbook.is_empty() or tape.config.track_id!=logbook.track or int(tape.config.get("variant",0))!=logbook.variant or absf(tape.clock[-1]-float(logbook.elapsed))>0.05 or int(stage.event)>=Array(logbook.events).size():
		_dock_card.error = "Le film de cette course est indisponible. La reprise en piste reste accessible."
		_open_dock()
		return
	var cfg := tape.config.duplicate(true)
	cfg.incident_time = logbook.events[int(stage.event)].at
	_from_deck = true
	_start_race(cfg,tape)


func _dock_course(config: Dictionary, at: Vector2) -> void:
	if config.has("outing"):
		var stage: Dictionary = config.outing
		if stage.has("rival"):
			_dock_card = {"kind":"rivals","rival":stage.rival,"track":stage.track,"variant":stage.variant}
		elif stage.kind in ["sample","incident"]:
			_dock_card = stage.duplicate(true)
			_dock_card.erase("baseline")
	_dock_at = at
	_from_deck = true
	_start_race(config)


func _show_main_menu(previous: Dictionary = {}) -> void:
	if _meeting:
		_meeting=false
		_immersive=false
		_from_deck=false
		_end_race_node()
		_office("weekend",_dock_at,_office_return)
		return
	if _from_deck:
		_open_dock()
		return
	if not _expedition_return.is_valid(): _dock_at = DockWalk.START
	_end_race_node()
	var menu := MAIN_MENU_SCENE.instantiate() as MainMenuScreen
	if menu == null:
		push_error("Main menu scene root must use MainMenuScreen.")
		return
	menu.frame_report = _render_quality
	menu.race_requested.connect(_start_race)
	menu.screen_requested.connect(_show_secondary_screen)
	menu.quit_requested.connect(_quit_game)
	menu.return_focus = _menu_focus
	menu.return_course = previous
	if _expedition_return.is_valid():
		menu.departure = _departure
		menu.return_requested.connect(_end_expedition)
	menu.has_recording = FileAccess.file_exists(_archive_path)
	_menu_focus = ""
	_replace_screen(menu)


func _show_secondary_screen(screen_id: StringName) -> void:
	_menu_focus = "GarageButton" if screen_id == &"garage" else "CodexButton"
	match screen_id:
		&"dock":
			_open_dock()
		&"nexus":
			_menu_focus = "NexusTV"
			var tape := ReplayArchive.read(_archive_path)
			if tape:
				_start_race(tape.config, tape)
			elif _active_screen is MainMenuScreen:
				(_active_screen as MainMenuScreen).recording_unavailable()
		&"garage":
			var garage := GARAGE_SCENE.instantiate() as GarageScreen
			if garage == null:
				push_error("Garage scene root must use GarageScreen.")
				return
			garage.back_requested.connect(_show_main_menu)
			_replace_screen(garage)
		&"codex":
			var codex := CODEX_SCENE.instantiate() as CodexScreen
			if codex == null:
				push_error("Codex scene root must use CodexScreen.")
				return
			codex.back_requested.connect(_show_main_menu)
			_replace_screen(codex)
		_: return


func _season_reel(result: Dictionary = {}) -> void:
	var reel := SeasonReel.new()
	_replace_screen(reel)
	var save := get_node("/root/SaveSystem") as SaveSystemService
	reel.play(_last_config, result, save.profile.settings)
	await reel.completed
	reel.hide()


func _start_race(config: Dictionary, recording: FinishTape = null) -> void:
	_road_film = {}
	if _preparing_grid:
		return
	_preparing_grid = true
	if not recording:
		_last_config = config.duplicate(true)
	_end_race_node()
	if config.has("season"):
		await _season_reel()
	if is_instance_valid(_active_screen):
		_active_screen.queue_free()
		_active_screen = null
	var race := RaceControllerType.new() as RaceController
	if race == null:
		_preparing_grid = false
		push_error("Race controller script must instantiate RaceController.")
		_show_main_menu()
		return
	_race = race
	race.race_finished.connect(_show_results)
	race.menu_requested.connect(_back_from_track)
	race.retry_requested.connect(_start_race)
	add_child(race)
	if OS.has_feature("web") or OS.has_feature("mobile") or config.has("crossing"):
		var cover := CanvasLayer.new()
		cover.name = "PreparingGrid"
		cover.layer = 100
		add_child(cover)
		var stage := Label.new()
		var meter := ColorRect.new()
		var briefing:=_loading_card(config, stage, meter)
		cover.add_child(briefing)
		var arrived:=Time.get_ticks_msec()
		race.set_process(false)
		race.set_process_unhandled_input(false)
		await get_tree().process_frame
		await get_tree().process_frame
		await race.start_staged(config, func(text: String, step: int, total: int) -> void:
			stage.text = text.to_upper()
			meter.size.x = meter.get_parent_control().size.x * step / total
		)
		if config.has("crossing"):
			race.process_mode=PROCESS_MODE_DISABLED
			race._hud.process_mode=PROCESS_MODE_DISABLED
			if config.crossing.revealed:
				var entry:=preload("res://scripts/ui/frontier_chapter.gd").new()
				cover.add_child(entry)
				entry.reveal(config.crossing)
				await entry.closed
			else:
				var wait_ms:=750-(Time.get_ticks_msec()-arrived)
				if wait_ms>0: await get_tree().create_timer(wait_ms*0.001).timeout
			race._hud.process_mode=PROCESS_MODE_ALWAYS
			race.process_mode=PROCESS_MODE_INHERIT
		cover.queue_free()
	else:
		race.start(config)
	if recording:
		race.open_recording(recording, _show_main_menu)
	_preparing_grid = false


func _loading_card(config: Dictionary, stage: Label, meter: ColorRect) -> Control:
	var track_id := String(config.get("track_id", "foundry"))
	var card := TextureRect.new()
	card.texture = preload("res://scripts/ui/league_art.gd").picture(&"tracks", track_id)
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := Gradient.new()
	shade.colors = PackedColorArray([Color("05112322"), Color("040912f7"), Color("030914")])
	shade.offsets = PackedFloat32Array([0.24, 0.79, 1.0])
	var fade := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = shade
	ramp.fill_to = Vector2.DOWN
	fade.texture = ramp
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var circuit := GameDatabase.get_track(track_id) if track_id in GameDatabase.Atlas.ROUTES else Variants.spec(track_id, int(config.get("variant",0)))
	var title := String(circuit.get("name", track_id)).to_upper()
	if config.has("special"):
		title = "SPÉCIALE    /    "+preload("res://scripts/world/frontier_roadbook.gd").code(circuit.frontier,config.special)
	elif config.get("roam",false):
		title = "EXPLORATION LIBRE"
	var label_font := FontVariation.new()
	label_font.base_font = ThemeDB.fallback_font
	label_font.variation_embolden = 1.15
	var lines := [String(circuit.get("region", "")).to_upper(), title, "MISE EN GRILLE"]
	if config.has("crossing"):
		var source: String=GameDatabase.Atlas.WORLDS[config.crossing.from].name
		var goal: String=GameDatabase.Atlas.WORLDS[circuit.frontier].name
		lines[0]="LIGNE DE TRANSIT    /    %.2f KM PARCOURUS"%(config.crossing.travelled/1000.0)
		lines[1]=source.to_upper()+"    ›    "+goal.to_upper()
		lines[2]="OUVERTURE DE LA PORTE"
	for i in lines.size():
		var caption := stage if i == 2 else Label.new()
		caption.text = lines[i]
		caption.add_theme_font_override("font", label_font)
		caption.add_theme_font_size_override("font_size", [28, 66 if config.has("special") else 82, 28][i])
		caption.add_theme_color_override("font_color", [Color("82ecff"), Color.WHITE, Color("ffdb58")][i])
		card.add_child(caption)
		caption.position = Vector2(108, [630, 678, 916][i])
	var baseline := ColorRect.new()
	baseline.color = Color("374653")
	card.add_child(baseline)
	baseline.position = Vector2(108, 885)
	baseline.size = Vector2(1704, 9)
	baseline.add_child(meter)
	meter.color = Color("ffdb58")
	meter.size = Vector2(0, 9)
	var hint := Label.new()
	hint.text = "Moteur touché ? Coupez le boost ou suivez la clé verte vers l’atelier." if config.get("drive_damage", false) else "Levez le pied avant le virage puis accélérez dès la sortie."
	if config.has("special"):
		hint.text="Spéciale partagée. Les records et les fantômes restent propres à ce code."
	elif config.has("mail"):
		hint.text="Colis orange à embarquer. Passez près des relais indiqués dans l’ordre du contrat."
	elif config.has("escort"):
		hint.text="Restez dans le sillage orange de chaque cargo. La liaison devient verte une fois aligné."
	elif config.has("observation"):
		hint.text="À moins de 105 m du site, ouvrez le studio photo et sélectionnez Faune."
	elif config.get("roam",false):
		hint.text="Ouvrez la carte depuis la pause pour guider le mécha vers un relais ou une porte."
	elif GameDatabase.Atlas.delta(track_id):
		hint.text="Aux trois fourches, prenez la porte bleue au plus court ou la dorée pour recharger le boost."
	elif GameDatabase.Atlas.rush(track_id):
		hint.text="Quatre signaux à activer dans l’ordre de votre choix. Le dernier ouvre l’arrivée."
	elif track_id in GameDatabase.Atlas.ROUTES:
		hint.text = circuit.description
	if config.has("convoy"):
		hint.text = "Hangar 08   /   " + String(config.convoy.goal) + "   •   " + ("Prime au podium" if config.convoy.risk else "Prime à l’objectif")
	if config.has("crossing"):
		hint.text="Le réacteur garde sa charge. Trois portes vous attendent dans chaque territoire."
	hint.add_theme_font_size_override("font_size", 32)
	hint.add_theme_color_override("font_color", Color("e1ecf5"))
	hint.size = Vector2(1704,84)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.position = Vector2(108, 790)
	card.add_child(hint)
	return card


func _show_results(result: Dictionary) -> void:
	if _from_deck and is_instance_valid(_race):
		_road_film = _race.finish_residue()
	if result.has("outing"):
		var stage: Dictionary = Dictionary(result.outing).duplicate(true)
		stage.report = result.report
		if stage.kind in ["practice","qualify"]:
			var save := get_node("/root/SaveSystem") as SaveSystemService
			var snapshot := save.profile.duplicate(true)
			_news=String(Dictionary(result.report).get("notice","Tour incomplet. Tu peux reprendre la séance."))
			if Weekend.timed(save.profile,stage,result.report):
				_news=String(Dictionary(result.report).get("notice","Temps enregistré   •   %.3f s"%result.report.elapsed)) if save._commit_profile(snapshot) else "Échec de sauvegarde. Séance à reprendre."
			_show_main_menu.call_deferred()
			return
		if stage.kind in ["duel","shadow","speed","rematch"] and not (get_node("/root/SaveSystem") as SaveSystemService).record_challenge(stage,result.report):
			stage.error = "Défi terminé. La progression n’a pas pu être enregistrée."
		_dock_card = stage
		_open_dock.call_deferred()
		return
	var can_replay := is_instance_valid(_race) and _race.has_replay()
	var archived := false
	if can_replay:
		_race.park_for_results()
		archived = ReplayArchive.write(_race._tape, _archive_path)
	else:
		_end_race_node()
	if result.has("season") and _last_config.has("season"):
		await _season_reel(result)
	var results := RESULTS_SCENE.instantiate() as ResultsScreen
	if results == null:
		push_error("Results scene root must use ResultsScreen.")
		_show_main_menu()
		return
	if _from_deck:
		results.return_to_dock = true
		_dock_at = DockWalk.SERVICE if not Dictionary(result.get("dock_repair",{})).is_empty() else DockWalk.START
	results.retry_requested.connect(_retry_last_race)
	results.persistence_retry_requested.connect(_retry_result_persistence.bind(results))
	results.menu_requested.connect(_return_to_box if _immersive and result.has("weekend") and not result.get("save_failed",false) else _back_from_track)
	results.career_requested.connect(_return_to_career)
	results.convoy_requested.connect(_return_to_convoy)
	results.next_requested.connect(_start_next_round)
	results.contract_requested.connect(_start_race)
	if can_replay:
		if result.has("frontier") and result.get("mode")=="quick":
			results.explore_requested.connect(_race.explore_here)
		results.recording_saved = archived
		results.replay_requested.connect(_open_replay.bind(results))
	_replace_screen(results)
	results.call_deferred(&"present", result)


func _open_replay(results: ResultsScreen) -> void:
	if is_instance_valid(_race) and _race.has_replay() and results.visible:
		results.hide()
		_race.open_replay(results.return_from_replay)


func _return_to_convoy() -> void:
	_show_main_menu()
	(_active_screen as MainMenuScreen).open_convoy()


func _return_to_career() -> void:
	_show_main_menu()
	(_active_screen as MainMenuScreen)._show("career")


func _retry_result_persistence(results: ResultsScreen) -> void:
	if not is_instance_valid(results):
		return
	var session := get_node_or_null("/root/GameSession") as GameSessionService
	if session == null or not session.has_method(&"retry_result_persistence"):
		return
	var retried: Variant = session.call(&"retry_result_persistence")
	if retried is Dictionary:
		if Dictionary(retried).has("season"):
			_show_results(retried)
			return
		results.present(Dictionary(retried))


func _retry_last_race() -> void:
	var request := _last_config.duplicate(true)
	var session := get_node_or_null("/root/GameSession") as GameSessionService
	if session != null and session.has_method(&"configure"):
		# The last round has already been committed on the results screen. A
		# completed championship therefore restarts the same cup; other modes
		# simply reset their race transaction before rebuilding the controller.
		if String(request.get("mode", "quick")) == "grand_prix":
			request["new_championship"] = not bool(session.championship.get("active", false))
		var configured: Variant = session.call(&"configure", request)
		if configured is Dictionary:
			request = configured
	if request.is_empty():
		_show_main_menu()
		return
	_start_race(request)


func _start_next_round() -> void:
	var session := get_node_or_null("/root/GameSession") as GameSessionService
	if session == null:
		_show_main_menu()
		return
	var config := session.start_next_championship_round() if session.has_method(&"start_next_championship_round") else session.start_next_grand_prix_round()
	if not config.is_empty():
		_start_race(config)
	else:
		_show_main_menu()


func _end_race_node() -> void:
	if is_instance_valid(_race):
		_race.close_feedback()
		_race.queue_free()
	_race = null


func _quit_game() -> void:
	get_tree().quit()


func _register_input_defaults() -> void:
	Bindings.install({})


func _load_controls(profile: Dictionary) -> void:
	var plan: Dictionary = Dictionary(profile.get("settings",{})).get("bindings",{})
	if plan!=_applied_controls:
		_applied_controls = plan.duplicate()
		Bindings.install(plan)
