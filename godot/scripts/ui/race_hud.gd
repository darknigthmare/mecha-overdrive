extends Control
class_name RaceHUD

signal pause_requested(paused: bool)
signal pit_requested
signal retry_requested
signal explore_requested
signal field_photo_requested
signal menu_requested
signal mobile_control_changed(action: StringName, strength: float)
signal mobile_action_triggered(action: StringName)

const ThemeFactory = preload("res://scripts/ui/ui_theme.gd")
const RaceInstruments = preload("res://scripts/ui/race_instruments.gd")
const RaceBroadcast = preload("res://scripts/data/race_broadcast.gd")
const MobileTouchControlsType = preload("res://scripts/input/mobile_touch_controls.gd")
const FirstPersonOverlayType = preload("res://scripts/ui/first_person_overlay.gd")
const MOBILE_TELEMETRY_COMPACT_HEIGHT := 68.0
const MOBILE_TELEMETRY_STANDARD_HEIGHT := 96.0
const MOBILE_TELEMETRY_MIN_WIDTH := 180.0

const Bindings := preload("res://scripts/input/pilot_bindings.gd")
var _bindings := {}
var _item_hint := ""
var _view_hint := ""
var _config: Dictionary = {}
const Radar := preload("res://scripts/ui/frontier_map.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Journal := preload("res://scripts/ui/frontier_log.gd")
var _chart_from_race := false
var journal: Journal
var journal_button: Button
var photo_button: Button
var radar: Radar
const K17 := preload("res://scripts/race/k17_contract.gd")
var _paused := false
var _pit := Button.new()
var _pit_hint := ""
var _built := false
var _countdown_revision := 0
var _focus_before_pause: Control

var _mode_label: Label
var _engineer_label: Label
var _track_label: Label
var _lap_label: Label
var _objective_label: Label
var _position_label: Label
var _time_label: Label
var _bottom_panel: RaceInstruments
var _item_label: Label
var _item_sprite: TextureRect
var _shown_item := ""
const LeagueArt = preload("res://scripts/ui/league_art.gd")
var _warning_label: Label
var _warning_gap: Control
var _drive_label: Label
var _drive_style := StyleBoxFlat.new()
var _race_layout: Control
var _briefing_overlay: Control
var _briefing_eyebrow: Label
var _briefing_track: Label
var _briefing_region: Label
var _briefing_session: Label
var _briefing_art: TextureRect
var _briefing_pilots: HBoxContainer
var _mobile_item: TextureRect
var _briefing_rules: Label
var _briefing_grid: Label
var _briefing_announcer: Label
var _briefing_lore: Label
var _briefing_conditions: Label
var _countdown_panel: PanelContainer
var _countdown_label: Label
var _countdown_stage_label: Label
var _countdown_notice_label: Label
var _finish_overlay: Control
var _finish_title: Label
var _finish_position: Label
var _finish_callout: Label
var _finish_venue: Label
var _pause_overlay: Control
var _pause_title: Label
var _pause_subtitle: Label
var _pause_goal: Label
var _resume_button: Button
var _retry_button: Button
var _menu_button: Button
var _mobile_controls: MobileTouchControls
var _race_safe_margin: MarginContainer
var _top_left_panel: PanelContainer
var _clock_panel: PanelContainer
var _rank_panel: PanelContainer
var _mobile_status_panel: PanelContainer
var _mobile_status_label: Label
var _touch_layout_enabled := false
var _mobile_status_item_name := "VIDE"
var _mobile_status_view_name := "TPS"
var _first_person_overlay: FirstPersonOverlay
var _first_person_chassis_id := ""
var _active_camera_view := "tps"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_interface()
	theme = ThemeFactory.create_theme(_settings())
	get_viewport().size_changed.connect(_layout_mobile_status)
	if not _config.is_empty():
		configure(_config)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or is_finish_visible():
		return
	if journal and InputMap.has_action(&"race_map") and event.is_action_pressed(&"race_map"):
		get_viewport().set_input_as_handled()
		if journal.visible:
			_resume()
		else:
			_chart_from_race = not _paused
			if not _paused:
				show_pause(true)
				pause_requested.emit(true)
			_open_chart()
		return
	var pad := event as InputEventJoypadButton
	var back := event.is_action_pressed(&"ui_cancel") or (pad!=null and pad.pressed and pad.button_index==JOY_BUTTON_B)
	if (_paused and back) or event.is_action_pressed(&"race_pause"):
		get_viewport().set_input_as_handled()
		if journal and journal.visible:
			_close_chart()
			return
		show_pause(not _paused)
		pause_requested.emit(_paused)


func configure(config: Dictionary) -> void:
	_config = config.duplicate(true)
	_bindings = _settings().get("bindings",{})
	_item_hint = Bindings.prompt(_bindings,"item")
	_view_hint = Bindings.label(_bindings,"camera",false)
	_pit_hint = Bindings.prompt(_bindings,"pit")
	if not is_node_ready() or not _built:
		return
	theme = ThemeFactory.create_theme(_settings())
	var mode := String(config.get("mode", "quick"))
	var track_id := String(config.get("track_id", config.get("track", "foundry")))
	var track := GameDatabase.get_track(track_id) if track_id in Atlas.ROUTES else RaceBroadcast.Variants.spec(track_id,int(config.get("variant",0)))
	_mode_label.text = _mode_name(mode)
	_pause_goal.visible = config.has("k17_id") or config.has("convoy") or config.has("trial_target")
	_retry_button.visible = not config.has("convoy")
	_menu_button.text = "ABANDONNER L’ÉTAPE" if config.has("convoy") else "ABANDONNER VERS LE MENU"
	if config.has("trial_target"):
		_pause_goal.text = "CONTRE-LA-MONTRE    /    CIBLE   " + _format_time(config.trial_target)
	if mode=="grand_prix":
		_menu_button.text = "REPRENDRE PLUS TARD"
		_pause_subtitle.text = "La manche reprendra sur la grille. Classement conservé."
	if config.has("outing"):
		_menu_button.text = "RETOUR AU PADDOCK"
		_pause_goal.visible = true
		_pause_goal.text = preload("res://scripts/race/paddock_run.gd").GOALS[config.outing.kind]
	ThemeFactory.connect_focus_chain([_resume_button, _retry_button, _menu_button])
	_track_label.text = String(config.get("track_name", track.get("name", track_id))).to_upper()
	_lap_label.text = "TOUR 1 / %d" % int(config.get("laps", track.get("default_laps", 3)))
	_objective_label.text = _objective(mode, config)
	_position_label.text = "S1  ·  DÉPART" if mode == "time_trial" else "01 / %02d" % int(config.get("racer_count", 8))
	if config.has("k17_id"):
		_pause_goal.text = "K-17    /    " + String(K17.JOBS[config.k17_id].goal)
		_mode_label.text = "K-17 SOL   /   FREE RELAY"
		_position_label.text = "SOLO"
		_objective_label.text = "CONTRAT   %02d / 03" % (K17.IDS.find(config.k17_id) + 1)
	if config.has("convoy"):
		var stage: Dictionary = config.convoy
		_mode_label.text = "CONVOIS LIBRES"
		_objective_label.text = String(stage.get("goal", "")).to_upper()
		_pause_goal.text = _objective_label.text + "\nUn abandon compte comme une défaite."
	_time_label.add_theme_color_override("font_color", Color.WHITE)
	_time_label.text = "00:00.000"
	_bottom_panel.heat = 0.0
	_bottom_panel.armor = 100.0
	_bottom_panel.update_motion({})
	_item_label.text = "SOLO" if mode == "time_trial" else "MODULE VIDE"
	if config.has("convoy") and not config.get("items_enabled", false):
		_item_label.text = "SANS OBJET"
	_mobile_status_item_name = _item_label.text
	_shown_item = ""
	_item_sprite.hide()
	_mobile_item.hide()
	_mobile_status_label.offset_left = 0
	_warning_label.visible = false
	_drive_label.hide()
	_countdown_notice_label.visible = false
	_layout_mobile_status()
	_race_layout.visible = true
	_briefing_overlay.visible = false
	_finish_overlay.visible = false
	show_countdown(null)
	show_pause(false)
	_configure_first_person(String(config.get("chassis_id", config.get("selected_chassis", "biped"))))
	_active_camera_view = String(config.get("camera_active_view", "tps"))
	if _first_person_overlay != null:
		_first_person_overlay.set_camera_mode(_active_camera_view)
	if _mobile_controls != null:
		var pod: bool = config.get("category_chassis_id",config.get("chassis_id")) == "tracked"
		_mobile_controls.use_twin_throttle(pod and bool(_settings().get("twin_touch",false)))
		_mobile_controls.set_items_enabled(mode != "time_trial" and bool(config.get("items_enabled", true)))
		_mobile_controls.configure(bool(config.get("force_touch_controls", false)))
	_update_mobile_status("SOLO" if mode == "time_trial" else "VIDE", _view_name(_active_camera_view))


func _roam_hint() -> String:
	return "%s change de cible ou lance la course au départ vert.\nCarte    /    Sol pour les flèches, Cap pour la direction directe." % _item_hint


func install_radar(chart: Radar.Course, roam: bool, found: Array) -> void:
	radar = Radar.new()
	radar.name = "FrontierRadar"
	add_child(radar)
	move_child(radar,_briefing_overlay.get_index())
	radar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radar.set_chart(chart,roam,found,true)
	_mode_label.text = "EXPLORATION" if roam else "SPRINT"
	_lap_label.text = "RELAIS   %d / 6" % found.size() if roam else "BALISES   0 / %d" % (chart.route.size()-1)
	_objective_label.text = "LOCALISER LES RELAIS" if roam else "SUIVRE LES BALISES"
	_item_label.text = "DIRECTION LIBRE"
	_pause_goal.visible = true
	_pause_goal.get_parent_control().get_parent_control().custom_minimum_size.x = 746.0
	_pause_goal.text = _roam_hint() if roam else "Cyan   balises    •    Or   boost    •    Violet   saut    •    Rose   voie haute.\n%s pour se replacer. Gardez le frein enfoncé pour reculer." % Bindings.prompt(_bindings,"reset")
	if not chart.forks.is_empty() and not roam:
		_mode_label.text = "DELTA"
		_pause_goal.text = "Trois fourches. Une porte suffit à chaque fois.\nBleu pour couper, or pour recharger et refroidir le réacteur."
	if chart.rush and not roam:
		_mode_label.text = "RUÉE"
		_mobile_controls.set_items_enabled(true)
		_lap_label.text = "SIGNAUX  0 / 4"
		_pause_goal.text = "Prenez les quatre signaux dans l’ordre de votre choix.\nGuidage   /   %s ou Cible. Puis visez l’arrivée verte." % _item_hint
	_menu_button.text = "RETOUR AU TERRITOIRE" if roam else "ABANDONNER LA RUÉE" if chart.rush else "ABANDONNER LE DELTA" if not chart.forks.is_empty() else "ABANDONNER LE SPRINT"
	_retry_button.text = "REVENIR AU CAMP" if roam else "RECOMMENCER LA RUÉE" if chart.rush else "RECOMMENCER LE DELTA" if not chart.forks.is_empty() else "RECOMMENCER LE SPRINT"
	if roam:
		_mobile_controls.set_items_enabled(true)
		_pause_title.text = "EXPLORATION"
		_pause_subtitle.text = "Retrouvez les relais et les départs sur la carte."
	elif _config.has("raid"):
		_menu_button.text = "SUSPENDRE LE RAID"
		_pause_title.text = "ÉTAPE %d / 4"%_config.stage
	journal = Journal.new()
	add_child(journal)
	journal.configure(radar,_item_hint)
	journal.closed.connect(_close_chart)
	journal_button = Button.new()
	journal_button.name = "Journal"
	journal_button.text = "CARTE ET JOURNAL" if roam else "CARTE DE LA COURSE"
	journal_button.custom_minimum_size.y = 67
	journal_button.pressed.connect(_open_chart)
	var parent := _resume_button.get_parent()
	parent.add_child(journal_button)
	parent.move_child(journal_button,_retry_button.get_index())
	var chain: Array[Control] = [_resume_button,journal_button]
	if roam:
		photo_button = Button.new()
		photo_button.name="FieldPhoto"
		photo_button.text="STUDIO PHOTO    /    LUMIÈRE ET MÉTÉO"
		photo_button.custom_minimum_size.y=60
		photo_button.pressed.connect(field_photo_requested.emit)
		parent.add_child(photo_button)
		parent.move_child(photo_button,_retry_button.get_index())
		chain.append(photo_button)
	chain.append(_retry_button)
	if not roam and _config.get("mode")=="quick":
		var explore := Button.new()
		explore.name = "ExploreHere"
		explore.text = "ABANDONNER ET EXPLORER ICI"
		explore.custom_minimum_size.y = 56
		explore.pressed.connect(explore_requested.emit)
		parent.add_child(explore)
		parent.move_child(explore,_menu_button.get_index())
		chain.append(explore)
		_menu_button.text = "ABANDONNER VERS LA CARTE"
	chain.append(_menu_button)
	ThemeFactory.connect_focus_chain(chain)


func _open_chart() -> void:
	_pause_overlay.hide()
	journal.open()


func _close_chart() -> void:
	if _chart_from_race:
		_resume()
		return
	journal.hide()
	_pause_overlay.show()
	journal_button.grab_focus()


func _outing_objective(stage: Dictionary) -> String:
	if stage.kind=="qualify": return "PLACE SUR LA GRILLE"
	if stage.kind=="practice": return "TOUR LIBRE"
	return "ESSAI LIBRE" if stage.segment else "DÉFI PRIVÉ"


func show_race_briefing(config: Dictionary, grid_entries: Array = []) -> void:
	if not is_node_ready() or not _built:
		return
	var briefing: Dictionary = RaceBroadcast.briefing(config)
	_briefing_eyebrow.text = String(briefing.get("eyebrow", "NEXUS GRAND LEAGUE"))
	_briefing_track.text = String(briefing.get("track_name", "CIRCUIT ZERO"))
	_briefing_region.text = String(briefing.get("region", "SECTEUR INTERGALACTIQUE"))
	_briefing_session.text = String(briefing.get("session", "COURSE RAPIDE"))
	_briefing_rules.text = String(briefing.get("rules", "RÈGLEMENT STANDARD")) + "\n" + String(briefing.get("rules_detail", ""))
	if Dictionary(config.get("outing",{})).get("observe",false):
		var present:Array=[]
		for row:Dictionary in grid_entries:
			if row.get("is_player",false):continue
			var entry:=row.duplicate()
			entry.starting_place=present.size()+1
			present.append(entry)
		grid_entries=present
	_briefing_grid.text = _grid_text(grid_entries)
	_briefing_art.texture = LeagueArt.picture(&"tracks", String(config.get("track_id", "foundry")))
	for old in _briefing_pilots.get_children():
		_briefing_pilots.remove_child(old)
		old.queue_free()
	for entry: Dictionary in grid_entries.slice(0, 4):
		var face := TextureRect.new()
		face.texture = LeagueArt.picture(&"chassis", String(entry.get("chassis_id", "biped"))) if entry.get("is_player", false) else LeagueArt.picture(&"pilots", String(entry.get("racer_id", "")))
		if face.texture == null:
			face.texture = LeagueArt.picture(&"chassis", String(entry.get("chassis_id", "biped")))
		face.custom_minimum_size = Vector2(158, 158)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_briefing_pilots.add_child(face)
	_briefing_announcer.text = "DIRECT // « %s »" % String(briefing.get("announcer", "Grille scellée."))
	_briefing_lore.text = String(briefing.get("lore", "Circuit homologué par la Ligue."))
	_briefing_conditions.text = "%s\n%s" % [String(briefing.get("objective", "OBJECTIF // VICTOIRE")), String(briefing.get("conditions", "CIRCUIT HOMOLOGUÉ"))]
	if config.has("weekend"):
		_briefing_eyebrow.text="GRAND TOUR    /    MANCHE %d SUR 8"%(int(config.weekend)+1)
		_briefing_session.text="DÉPART P%d    /    %d TOURS"%[int(config.roster[0].grid_slot)+1,config.laps]
		_briefing_rules.text="PISTE ÉVOLUTIVE    /    AVARIES ACTIVES\nP ou Stands pour choisir un service avant la ligne."
	if config.has("outing"):
		var stage: Dictionary = config.outing
		_briefing_eyebrow.text = "HANGAR 08    /    SESSION PRIVÉE"
		_briefing_session.text = String(stage.caption).to_upper()
		_briefing_rules.text = "ESSAI LIBRE    /    AUCUN CRÉDIT NI RECORD"
		_briefing_announcer.text = preload("res://scripts/race/paddock_run.gd").GOALS[stage.kind]
		var distance := "2 TOURS" if stage.kind=="rematch" else "1 TOUR"
		if stage.segment:
			distance = "%d M    /    %s" % [roundi(float(stage.end)-float(stage.start)),String(stage.get("section","Secteur")).to_upper()]
		_briefing_conditions.text = distance+"\n"+String(briefing.conditions)
		_mode_label.text = _briefing_session.text
		_lap_label.text = "DÉPART LANCÉ" if stage.segment else distance
		_objective_label.text = _outing_objective(stage)
		if stage.kind in ["practice","qualify"]:
			_briefing_eyebrow.text = "GRAND TOUR    /    CHRONOMÉTRAGE"
			_briefing_rules.text = "7 RIVAUX    /    SORTIE DES STANDS    /    CHAUFFE PUIS TOUR LANCÉ"
			_briefing_announcer.text = "Jaune, lève le pied. Rouge, séance interrompue."
			_briefing_conditions.text = "GRILLE DE DÉPART" if stage.kind=="qualify" else "ESSAIS LIBRES    /    MEILLEUR TEMPS"
			if stage.get("observe",false):
				_briefing_session.text="TRIBUNE   /   SEPT PILOTES"
				_briefing_announcer.text="Change de vue pour suivre un autre pilote."
				_briefing_rules.text="ESSAIS LIBRES    /    CHRONOS EN DIRECT"
	if config.has("k17_id"):
		var job: Dictionary = K17.JOBS[config.k17_id]
		_briefing_eyebrow.text = "FREE RELAY    /    CONTRAT %02d SUR 03" % (K17.IDS.find(config.k17_id) + 1)
		_briefing_session.text = "SOLO    /    2 TOURS    /    SANS ARMES"
		_briefing_rules.text = String(job.title).to_upper()
		_briefing_grid.text = "K-17 SOL    /    NAVIGATION"
		var pilot := _briefing_pilots.get_child(0) as TextureRect if _briefing_pilots.get_child_count() > 0 else null
		if pilot != null:
			pilot.texture = LeagueArt.picture(&"pilots", "k17")
		_briefing_announcer.text = "K-17    /    « %s »" % job.radio
		_briefing_lore.text = String(job.goal)
		_briefing_conditions.text = "MACHINE DE SÉRIE    /    HORS CLASSEMENT"
	if config.get("track_id","") in Atlas.ROUTES:
		var route: Array = Atlas.ROUTES[config.track_id]
		var region: Dictionary = Atlas.WORLDS[route[0]]
		_briefing_eyebrow.text = "TERRES LIBRES   /   SPRINT"
		_briefing_session.text = "%.2f KM   •   %d BALISES   •   %d PILOTES" % [Atlas.length_for(config.track_id)/1000.0,Array(route[4]).size()-1,config.racer_count]
		_briefing_announcer.text = "Cyan    /    balises        Or    /    boost        Violet    /    tremplins"
		_briefing_conditions.text = "Trajectoire libre entre deux balises   •   Maintenez le frein pour reculer.\n"+String(region.surface)
		if config.has("special"):
			var book:=preload("res://scripts/world/frontier_roadbook.gd")
			var path:=String(config.special)
			_briefing_eyebrow.text = "ATELIER   /   "+("CONTRE-LA-MONTRE" if config.mode=="time_trial" else "SPÉCIALE")
			_briefing_track.text=book.code(route[0],path)
			_briefing_lore.text=String(region.intro)
			_briefing_session.text="%.2f KM    /    %d BALISES    /    %s"%[book.metres(route[0],path)/1000.0,path.length()-1,"SOLO" if config.mode=="time_trial" else "8 PILOTES"]
			_briefing_rules.text = "RECORD PERSONNEL    /    SANS PRIME"
		if Atlas.delta(config.track_id) and not config.has("special"):
			_briefing_eyebrow.text = "TERRES LIBRES   /   DELTA"
			_briefing_session.text = "3 FOURCHES   •   8 CHEMINS   •   1 ARRIVÉE"
			_briefing_announcer.text = "Une porte suffit. Bleu pour couper, or pour recharger le réacteur."
			_briefing_conditions.text = "Choisissez votre ligne au volant, sans appuyer sur un bouton.\n"+String(region.surface)
		if Atlas.rush(config.track_id):
			_briefing_eyebrow.text = "TERRES LIBRES   /   RUÉE"
			_briefing_session.text = "4 SIGNAUX AU CHOIX    •    1 ARRIVÉE    •    8 PILOTES"
			_briefing_announcer.text = "Chaque signal compte une fois. Le guidage en or est facultatif."
			_briefing_conditions.text = _item_hint+" ou Cible    /    Changer le guidage\n"+String(region.surface)
		if config.has("raid"):
			_briefing_eyebrow.text = "%s    /    ÉTAPE %d SUR 4"%[String(Atlas.RAIDS[config.raid].name).to_upper(),config.stage]
	if config.has("convoy"):
		var stage: Dictionary = config.convoy
		_briefing_eyebrow.text = "LES CONVOIS LIBRES    /    " + String(stage.get("title", "")).to_upper()
		var laps := int(config.get("laps", 2))
		_briefing_session.text = "%d TOUR%s    /    %02d PARTANTS    /    %s" % [laps, "S" if laps > 1 else "", int(config.get("racer_count", 8)), "AVEC OBJETS" if config.get("items_enabled", false) else "SANS OBJETS"]
		_briefing_announcer.text = String(stage.get("goal", "")).to_upper()
		_briefing_lore.text = "Moteur touché ? Relâchez les gaz et le boost en roulant. La réparation coûte 12 % de vitesse."
		_briefing_conditions.text = "3 PORTES PAR TOUR   /   BONUS DE TEMPS AUX PORTES INTERMÉDIAIRES" if stage.get("objective") == "relay" else "AVARIES ACTIVES    /    HORS CLASSEMENT"
		if config.get("homologation_notice", "") != "":
			_briefing_conditions.text += "\n" + String(config.homologation_notice)
	_briefing_overlay.visible = true
	_finish_overlay.visible = false
	_countdown_panel.visible = false
	if _first_person_overlay != null:
		_first_person_overlay.visible = false
	if _mobile_controls != null:
		_mobile_controls.set_suppressed(true)
	var duration := ThemeFactory.motion_duration(_settings(), 0.22)
	if duration > 0.0:
		_briefing_overlay.modulate = Color(1.0, 1.0, 1.0, 0.0)
		create_tween().tween_property(_briefing_overlay, "modulate", Color.WHITE, duration)
	else:
		_briefing_overlay.modulate = Color.WHITE


func hide_race_briefing() -> void:
	if is_instance_valid(_briefing_overlay):
		_briefing_overlay.visible = false
	if _first_person_overlay != null:
		_first_person_overlay.set_camera_mode(_active_camera_view)
	if _mobile_controls != null:
		_mobile_controls.set_suppressed(false)
		_mobile_controls.configure(bool(_config.get("force_touch_controls", false)))


func is_briefing_visible() -> bool:
	return is_instance_valid(_briefing_overlay) and _briefing_overlay.visible


func update_race(snapshot: Dictionary) -> void:
	if not is_node_ready() or not _built:
		return
	var lap := int(snapshot.get("lap", snapshot.get("current_lap", 1)))
	var laps := int(snapshot.get("laps", snapshot.get("total_laps", _config.get("laps", 3))))
	_lap_label.text = "TOUR %d / %d" % [clampi(lap, 1, maxi(laps, 1)), maxi(laps, 1)]
	var position := int(snapshot.get("position", snapshot.get("rank", 1)))
	var racers := int(snapshot.get("racers", snapshot.get("racer_count", 8)))
	_position_label.text = "%02d / %02d" % [maxi(position, 1), maxi(racers, 1)]
	if not snapshot.has("k17_goal"):
		var bulletin := String(snapshot.get("weather", ""))
		var mode_title := "CONVOIS LIBRES" if _config.has("convoy") else _mode_name(String(_config.get("mode", "quick")))
		_mode_label.text = mode_title if bulletin.is_empty() else bulletin
	if _config.has("trial_target"):
		_mode_label.text = "CIBLE    " + _format_time(_config.trial_target)
	if snapshot.has("sector_label"):
		_position_label.text = String(snapshot.sector_label)
		_position_label.add_theme_color_override("font_color", ThemeFactory.CYAN if _position_label.text.contains("-") else ThemeFactory.YELLOW)
	if snapshot.has("k17_goal"):
		_position_label.text = snapshot.k17_score
		_track_label.text = String(snapshot.k17_goal).to_upper()
		var radio := String(snapshot.k17_radio)
		_mode_label.text = "K-17    /    " + (radio if not radio.is_empty() else "FREE RELAY")
		if not _top_left_panel.visible:
			_position_label.text = String(snapshot.k17_goal)
	_time_label.text = _format_time(float(snapshot.get("time", snapshot.get("elapsed", 0.0))))
	if snapshot.get("mode") == "elimination" and snapshot.has("next_elimination"):
		var remaining := ceili(float(snapshot.next_elimination))
		_objective_label.text = "ÉLIMINATION   ·   %d S" % remaining
		if not _objective_label.visible and remaining <= 10:
			_lap_label.text = "ÉLIM.  %d S" % remaining
	if _config.has("convoy"):
		_update_convoy(snapshot)
	if snapshot.has("run_status"):
		_mode_label.text = String(_config.outing.caption).to_upper()
		_lap_label.text = snapshot.run_status
		if snapshot.has("session_flag"):
			var flag := String(snapshot.session_flag)
			_mode_label.text = flag
			var color := Color("ff7276") if flag.begins_with("ROUGE") else Color("ffdb54") if flag.begins_with("JAUNE") else ThemeFactory.GREEN if flag.begins_with("VERT") else ThemeFactory.CYAN
			_mode_label.add_theme_color_override("font_color", color)
		_objective_label.text = _outing_objective(_config.outing)
	_pit.text=String(snapshot.get("pit_label",""))
	if not _pit.text.is_empty() and not mobile_controls_visible():
		_pit.text += "\n" + _pit_hint
	_pit.visible=not _pit.text.is_empty() and not _paused and _race_layout.visible
	_bottom_panel.heat = _as_percent(snapshot.get("heat", 0.0))
	_bottom_panel.armor = _integrity_percent(snapshot)
	_bottom_panel.update_motion(snapshot)

	var item: Variant = snapshot.get("item", snapshot.get("item_id", ""))
	var item_name := "VIDE"
	var item_id := String(Dictionary(item).get("id", "")) if item is Dictionary else str(item)
	if item_id != _shown_item:
		_shown_item = item_id
		_item_sprite.texture = LeagueArt.picture(&"items", item_id)
		_item_sprite.visible = _item_sprite.texture != null
		_mobile_item.texture = _item_sprite.texture
	if item is Dictionary:
		var held_item: Dictionary = item
		item_name = String(held_item.get("short", held_item.get("name", "MODULE"))).to_upper()
	elif not String(item).is_empty():
		var item_data := GameDatabase.get_item(String(item))
		item_name = String(item_data.get("short", item_data.get("name", item))).to_upper()
	var chassis_id := String(snapshot.get("chassis_id", _first_person_chassis_id if not _first_person_chassis_id.is_empty() else "biped"))
	_configure_first_person(chassis_id)
	_active_camera_view = String(snapshot.get("camera_view", "tps"))
	if _first_person_overlay != null:
		_first_person_overlay.set_camera_mode(_active_camera_view)
		_first_person_overlay.update_telemetry(snapshot)
	if snapshot.has("sector_label"):
		item_name = "FANTÔME" if snapshot.get("ghost_active", false) else "SOLO"
	if _config.has("k17_id"):
		item_name = "K-17"
	if radar and snapshot.has("trip_label"):
		radar.touch = _touch_layout_enabled
		var roam := radar.free_mode
		item_name = String(snapshot.terrain)
		if snapshot.get("weather","") == "":
			_mode_label.text = "EXPLORATION" if roam else "SPRINT   /   " + String(radar.chart.world.name).to_upper()
		_lap_label.text = "%s  /  %s" % [String(radar.chart.world.name).to_upper(),"LIBRE" if roam else "SPRINT"]
		_track_label.text = String(snapshot.trip_label).to_upper()
		if roam:
			_position_label.text = "%d  /  6  RELAIS" % snapshot.relay_count
			_time_label.text = "%.2f KM" % (float(snapshot.travelled)/1000.0)
			_objective_label.text = _item_hint.to_upper()+"    •    DÉPART" if snapshot.launch != "" else _item_hint.to_upper()+"    •    CHANGER DE RELAIS"
			if _touch_layout_enabled:
				_objective_label.text = "LANCER LA COURSE" if snapshot.launch != "" else "CHANGER DE RELAIS"
				if snapshot.launch != "" and String(snapshot.get("warning","")).is_empty():
					snapshot["warning"] = "DÉPART   •   Lancer la course"
			if snapshot.get("well",-1)>=0 and snapshot.launch=="":
				_position_label.text = "%d / 4   RELEVÉS" % Dictionary(snapshot.wind_scores).size()
				_objective_label.text = "AUTRE COLONNE" if _touch_layout_enabled else _item_hint.to_upper()+"    •    AUTRE COLONNE"
			elif snapshot.get("skyway",-1)>=0 and snapshot.launch=="":
				_position_label.text = "%d / 4   VOIES" % Array(snapshot.skyways).size()
				_objective_label.text = "VOIE SUIVANTE" if _touch_layout_enabled else _item_hint.to_upper()+"    •    VOIE SUIVANTE"
			elif snapshot.get("ramp",-1)>=0 and snapshot.launch=="":
				_objective_label.text = "TREMPLIN SUIVANT" if _touch_layout_enabled else _item_hint.to_upper()+"    •    TREMPLIN SUIVANT"
			elif snapshot.all_relays and snapshot.launch == "":
				_objective_label.text = "CHANGER DE DÉPART" if _touch_layout_enabled else _item_hint.to_upper()+"    •    DÉPART SUIVANT"
			if snapshot.has("observing"):
				_objective_label.text="PAUSE   /   PHOTO" if snapshot.in_sight else "REJOINDRE L’OBSERVATOIRE"
			if snapshot.has("at_gate") or snapshot.get("portal",-1)>=0:
				_position_label.text="%d / 9  LIAISONS"%Radar.Gates.links(snapshot.passages)
				var action:="PASSAGE" if snapshot.has("at_gate") else "PORTE SUIVANTE"
				_objective_label.text=action if _touch_layout_enabled else _item_hint.to_upper()+"    •    "+action
				if snapshot.has("at_gate") and String(snapshot.get("warning","")).is_empty(): snapshot["warning"]="PORTE OUVERTE   /   "+_objective_label.text
			if snapshot.has("escort"):
				_pause_title.text="ESCORTE"
				_pause_subtitle.text="Les cargos et votre chrono sont en pause."
				_pause_goal.text="Suivez chaque sillage orange. Le boost quitte l’aide d’allure. Ouvrez la carte pour abandonner sur place."
				_retry_button.text="QUITTER ET REVENIR AU CAMP"
			elif snapshot.has("mail"):
				_pause_title.text = "COURRIER DES DOUZE"
				_pause_subtitle.text = "La carte indique les étapes du trajet."
				_pause_goal.text = "Le chrono est suspendu. Revenir au camp rend le colis au dépôt et quitte la mission."
				_retry_button.text = "RENDRE LE COLIS ET RENTRER"
			elif _pause_title.text != "EXPLORATION":
				_pause_title.text = "EXPLORATION"
				_pause_subtitle.text = "Retrouvez les relais et les départs sur la carte."
				_pause_goal.text = _roam_hint()
				_retry_button.text = "REVENIR AU CAMP"
			if snapshot.has("mail"):
				var job: Dictionary = Radar.Atlas.MAIL[radar.chart.zone][snapshot.mail]
				_position_label.text = "%02d / %02d   ÉTAPES"%[snapshot.leg,Array(job.sites).size()-1]
				_lap_label.text = String(job.name).to_upper()
				_objective_label.text = "CARTE DU COLIS" if _touch_layout_enabled else _item_hint.to_upper()+"    •    CARTE DU COLIS"
				if not snapshot.loaded:
					_time_label.text = "COLLECTE"
				elif not snapshot.sealed:
					_time_label.text = "SANS SCEAU"
				elif job.seconds>0:
					_time_label.text = "%.1f S"%maxf(0,job.seconds-snapshot.mail_time)
				else:
					_time_label.text = "SANS CHOC" if job.seconds==0 else "SANS BOOST"
			elif snapshot.has("freight_offer") or snapshot.has("escorted") or snapshot.has("escort"):
				_objective_label.text="ESCORTE" if _touch_layout_enabled else _item_hint.to_upper()+"    •    ESCORTE DU CONVOI"
				if snapshot.has("escort"):
					_position_label.text="CARGO   %d / 3"%mini(3,snapshot.escort+1)
					_lap_label.text="ESCORTE    /    %d KM/H"%snapshot.formation
					_time_label.text="%.1f S"%snapshot.escort_time if snapshot.escort_time>0 else "CONTACT"
				elif snapshot.has("escorted"):
					_position_label.text="ESCORTÉ"
			elif snapshot.has("receipt"):
				_position_label.text="LIVRÉ"
				_objective_label.text="LIRE LE REÇU" if _touch_layout_enabled else _item_hint.to_upper()+"    •    LIRE LE REÇU"
		elif not radar.chart.forks.is_empty():
			var post:=int(snapshot.gate)
			_lap_label.text="BALISES   %02d / %02d"%[post-1,radar.chart.route.size()-1]
			if snapshot.get("weather","")=="":
				_mode_label.text="DELTA   /   "+String(radar.chart.world.name).to_upper()
			_objective_label.text = "UNE PORTE AU CHOIX" if radar.chart.forks.has(post) else "FOURCHE EN VUE" if radar.chart.forks.has(post+1) else "VISER LA BALISE"
		elif radar.chart.rush:
			_lap_label.text = "SIGNAUX   %d / 4" % mini(4,int(snapshot.gate)-1)
			_mode_label.text = "RUÉE    /    "+String(radar.chart.world.name).to_upper()
			_objective_label.text = "CIBLE   •   GUIDAGE" if _touch_layout_enabled else _item_hint.to_upper()+"    •    CHANGER DE CIBLE"
			if snapshot.gate>=4:
				_objective_label.text = "DERNIER SIGNAL" if snapshot.gate==4 else "ARRIVÉE OUVERTE"
		else:
			_lap_label.text = "BALISES  %02d / %02d" % [int(snapshot.gate)-1,radar.chart.route.size()-1]
			_objective_label.text = "SUIVRE LES BALISES"
			_track_label.text += "    /    %02d" % (radar.chart.route.size()-1) if snapshot.trip_label != "ARRIVÉE" else ""
		if _config.has("special"):
			var path:=String(_config.special)
			var next:=int(snapshot.gate)
			_track_label.text="VERS "+path[next]+"    /    "+String(snapshot.trip_label).to_upper() if next<path.length() else "ARRIVÉE"
			if snapshot.get("weather","")=="":
				_mode_label.text="SPÉCIALE   /   "+String(radar.chart.world.name).to_upper()
			if snapshot.has("sector_label"):
				item_name = "FANTÔME" if snapshot.get("ghost_active",false) else "SOLO"
		if _config.has("raid") and snapshot.get("weather","")=="":
			_mode_label.text = "RAID %d/4    /    "%_config.stage+String(radar.chart.world.name).to_upper()
	if snapshot.has("run_status"):
		item_name = String(snapshot.run_status).replace(" restants","").replace("Aspiration","Aspi.")
	if _config.has("convoy") and not _config.get("items_enabled", false):
		item_name = "SANS OBJET"
	var charges := int(snapshot.get("item_charges", snapshot.get("charges", 1)))
	var view_name := _view_name(_active_camera_view)
	_item_label.text = "%s%s\nVUE %s  [%s]" % [item_name, "  ×%d" % charges if item_name != "VIDE" and charges > 1 else "", view_name,_view_hint]
	_update_mobile_status(item_name, view_name)

	var warning := String(snapshot.get("warning", ""))
	if bool(snapshot.get("eliminated", false)):
		warning = "ÉLIMINÉ // COURSE INTERROMPUE"
	# One warning slot. A route instruction or a grid penalty takes precedence.
	var faults := FirstPersonOverlayType.drive_faults(snapshot) if warning.is_empty() else Vector2i.ZERO
	var repaired := warning.is_empty() and faults == Vector2i.ZERO and bool(snapshot.get("drive_repaired", false))
	var repair := float(snapshot.get("convoy_repair", 0.0))
	_drive_label.visible = repaired or faults != Vector2i.ZERO or (repair > 0.0 and warning.is_empty())
	if repair > 0.0 and warning.is_empty():
		_drive_label.text = "RÉPARATION   %d %%    ·    VITESSE −12 %%" % floori(repair * 100.0)
		_style_drive_warning(Vector2i.ONE, ThemeFactory.GREEN)
	elif repaired:
		_drive_label.text = "MOTEURS RÉPARÉS"
		_style_drive_warning(Vector2i.ONE, ThemeFactory.GREEN)
	elif _drive_label.visible:
		_show_drive_warning(snapshot, faults, item_id == "repair" and charges > 0)
	elif _bottom_panel.heat >= 92.0 and warning.is_empty():
		warning = "SURCHAUFFE RÉACTEUR"
	elif _bottom_panel.armor <= 25.0 and warning.is_empty():
		warning = "INTÉGRITÉ CRITIQUE"
	_engineer_label.text=String(snapshot.get("engineer",""))
	_engineer_label.visible=not _engineer_label.text.is_empty()
	var tv := String(snapshot.get("tv", ""))
	var speaking := not tv.is_empty() and warning.is_empty() and not _drive_label.visible
	if speaking:
		warning = "NEXUS TV    /    " + tv
	_warning_label.add_theme_color_override(&"font_color", ThemeFactory.CYAN if speaking else Radar.MINT if snapshot.has("receipt") or (snapshot.has("mail") and snapshot.sealed and not snapshot.edge) else ThemeFactory.ORANGE)
	_warning_label.text = warning.to_upper()
	_warning_label.visible = not warning.is_empty()
	if snapshot.has("objective"):
		_objective_label.text = String(snapshot.objective).to_upper()
	if snapshot.has("countdown"):
		show_countdown(snapshot.countdown)
	if _mobile_controls != null:
		_mobile_controls.update_context(snapshot)


func _update_convoy(snapshot: Dictionary) -> void:
	var stage: Dictionary = _config.convoy
	if snapshot.has("convoy_left"):
		var left := float(snapshot.convoy_left)
		_time_label.text = "%.1f s" % left
		_time_label.add_theme_color_override("font_color", ThemeFactory.ORANGE if left <= 3.0 else ThemeFactory.YELLOW)
		var gate := "PORTE %d/%d  ·  %d m" % [snapshot.convoy_gate, snapshot.convoy_total, snapshot.convoy_metres]
		if float(snapshot.convoy_bonus) > 0.0:
			gate = "RELAIS   +%.1f s" % snapshot.convoy_bonus
		_objective_label.text = gate
		if not _objective_label.visible:
			_lap_label.text = gate
	elif stage.get("objective") in ["clean", "contact"]:
		var hits := int(snapshot.get("convoy_hits", 0))
		var clean := String(stage.objective) == "clean"
		var score := "CHOCS  %d / 2" % hits if clean else "CHOCS  %d" % hits
		if clean and hits > 2:
			score = "LIMITE DÉPASSÉE"
		_lap_label.text += "  ·  " + score
	elif snapshot.has("convoy_rival"):
		_lap_label.text += "  ·  %s  %d/8" % [String(stage.pilot).to_upper(), snapshot.convoy_rival]


func _show_drive_warning(snapshot: Dictionary, faults: Vector2i, can_repair: bool) -> void:
	if snapshot.has("service_distance") and snapshot.has("service_lane"):
		var left := float(snapshot.service_lane) < 0.0
		_drive_label.text = "ATELIER %s   ·   %d m" % ["GAUCHE" if left else "DROITE", roundi(float(snapshot.service_distance))]
		_style_drive_warning(Vector2i(1, 0) if left else Vector2i(0, 1), ThemeFactory.GREEN)
		return
	var label := "SURCHAUFFE" if maxi(faults.x, faults.y) == FirstPersonOverlayType.Fault.HOT else "AVARIE"
	var output: Vector2 = snapshot.get("drive_output", Vector2.ONE)
	for i in 2:
		if faults[i]:
			label += "  G" if i == 0 else "  D"
			var loss := roundi(100.0 * (1.0 - clampf(output[i], 0.0, 1.0)))
			if loss > 0:
				label += " −%d%%" % loss
	var hint := "RÉCUPÉRATION"
	if can_repair:
		hint = "OBJET POUR RÉPARER" if _touch_layout_enabled else "RÉPARER  [%s]" % _item_hint
	elif bool(snapshot.get("boosting", false)):
		hint = "COUPEZ LE BOOST"
	elif float(snapshot.get("throttle", 0.0)) * (1.0 - float(snapshot.get("brake", 0.0))) > 0.30:
		hint = "RELÂCHEZ LES GAZ"
	_drive_label.text = "%s   ·   %s" % [label, hint]
	_style_drive_warning(faults, Color("ffbe6c"))


func _style_drive_warning(sides: Vector2i, tint: Color) -> void:
	if _drive_style.border_color != tint:
		_drive_label.add_theme_color_override(&"font_color", tint)
		_drive_style.border_color = tint
	_drive_style.border_width_left = 6 if sides.x else 0
	_drive_style.border_width_right = 6 if sides.y else 0


func show_countdown(value: Variant) -> void:
	if not is_node_ready() or not _built:
		return
	_countdown_revision += 1
	var revision := _countdown_revision
	if value == null or str(value).is_empty():
		_countdown_panel.visible = false
		return
	var text := str(value).to_upper()
	if value is int or value is float:
		text = "GO !" if float(value) <= 0.0 else str(ceili(float(value)))
		_countdown_stage_label.text = "PROPULSEURS LIBÉRÉS" if float(value) <= 0.0 else "DÉPART VERROUILLÉ"
	else:
		_countdown_stage_label.text = "CONTRÔLE COURSE"
	_countdown_label.add_theme_color_override(&"font_color", ThemeFactory.GREEN if text == "GO !" else ThemeFactory.YELLOW)
	_countdown_label.text = text
	_countdown_panel.visible = true
	_countdown_panel.modulate = Color.WHITE
	var duration := ThemeFactory.motion_duration(_settings(), 0.12)
	if duration > 0.0:
		_countdown_panel.scale = Vector2(1.18, 1.18)
		_countdown_panel.pivot_offset = _countdown_panel.size * 0.5
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_countdown_panel, "scale", Vector2.ONE, duration)
	if (value is int or value is float) and float(value) <= 0.0:
		_hide_countdown_after_delay(revision)


func show_false_start(penalty_seconds: float) -> void:
	if not is_node_ready() or not _built:
		return
	_countdown_notice_label.text = "FAUX DÉPART // PROPULSEURS VERROUILLÉS %.1f S" % penalty_seconds
	_countdown_notice_label.visible = true
	_drive_label.hide()
	_warning_label.text = "FAUX DÉPART DÉTECTÉ // PÉNALITÉ DE GRILLE"
	_warning_label.visible = true


func show_finish(result: Dictionary) -> void:
	if not is_node_ready() or not _built:
		return
	var call: Dictionary = RaceBroadcast.finish_call(result)
	if radar:
		radar.hide()
	_pit.hide()
	_race_layout.visible = false
	_briefing_overlay.visible = false
	_countdown_panel.visible = false
	_finish_title.text = String(call.get("title", "ARRIVÉE HOMOLOGUÉE"))
	if _first_person_overlay != null:
		_first_person_overlay.visible = false
	_finish_position.text = String(call.get("position", "-- / 08"))
	_finish_callout.text = String(call.get("callout", "Drapeau à damier."))
	_finish_venue.text = String(call.get("venue", "NEXUS GRAND LEAGUE"))
	if result.has("special") and result.get("finished",false) and not result.get("save_failed",false):
		_finish_title.text="NOUVEAU RECORD" if result.get("new_record",false) else "SPÉCIALE TERMINÉE"
		_finish_venue.text=String(result.track_name).to_upper()
		_finish_callout.text="%d balises    •    %.2f km parcourus"%[result.gates,float(result.metres)/1000.0]
	if result.has("k17_id") and not result.get("save_failed", false):
		var passed := bool(result.k17_success)
		var job: Dictionary = K17.JOBS[result.k17_id]
		_finish_title.text = "CONTRAT VALIDÉ" if passed else "CONTRAT INACHEVÉ"
		_finish_position.text = String(job.title).to_upper()
		_finish_callout.text = "K-17    /    " + String(job.ending if passed else job.hint)
		_finish_venue.text = "FREE RELAY    /    KHEPRI"
	if _config.has("convoy") and not result.get("save_failed", false):
		var stage: Dictionary = _config.convoy
		_finish_venue.text = "LES CONVOIS LIBRES    /    " + String(stage.get("title", "")).to_upper()
		if result.get("reason") == "convoy_timeout":
			_finish_title.text = "TEMPS ÉCOULÉ"
			_finish_callout.text = "La balise s’est éteinte avant votre passage."
		elif result.get("reason") == "abandoned":
			_finish_title.text = "ÉTAPE ABANDONNÉE"
			_finish_callout.text = "L’équipe a ramené la machine au hangar."
		elif result.has("convoy_report"):
			var report: Dictionary = result.convoy_report
			_finish_title.text = "ÉTAPE VALIDÉE" if report.get("passed", false) else "OBJECTIF MANQUÉ"
			_finish_callout.text = String(stage.get("goal", ""))
	_finish_overlay.visible = true
	if _mobile_controls != null:
		_mobile_controls.set_suppressed(true)
	var duration := ThemeFactory.motion_duration(_settings(), 0.24)
	if duration > 0.0:
		_finish_overlay.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var panel := _finish_overlay.get_node_or_null("Center/Panel") as Control
		if panel != null:
			panel.scale = Vector2(0.92, 0.92)
			panel.pivot_offset = panel.size * 0.5
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(panel, "scale", Vector2.ONE, duration)
		create_tween().tween_property(_finish_overlay, "modulate", Color.WHITE, duration)
	else:
		_finish_overlay.modulate = Color.WHITE


func is_finish_visible() -> bool:
	return is_instance_valid(_finish_overlay) and _finish_overlay.visible


func _hide_countdown_after_delay(revision: int) -> void:
	await get_tree().create_timer(0.85, true, false, true).timeout
	if revision == _countdown_revision and is_instance_valid(_countdown_panel):
		_countdown_panel.visible = false


func show_pause(paused: bool) -> void:
	_paused = paused
	if not paused: _chart_from_race = false
	if not is_node_ready() or not _built:
		return
	_pause_overlay.visible = paused
	if journal:
		journal.hide()
	if paused: _pit.hide()
	if _mobile_controls != null:
		var presentation_blocked := (_briefing_overlay != null and _briefing_overlay.visible) or (_finish_overlay != null and _finish_overlay.visible)
		_mobile_controls.set_suppressed(paused or presentation_blocked)
	if paused:
		_focus_before_pause = get_viewport().gui_get_focus_owner()
		_resume_button.call_deferred("grab_focus")
	else:
		if is_instance_valid(_focus_before_pause):
			_focus_before_pause.call_deferred("grab_focus")


func _instrument_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	return panel


func _metric(value: String, pixels: int, alignment: HorizontalAlignment, tint := Color.WHITE) -> Label:
	var label := _label(value, &"Label", alignment)
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.75
	font.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.15, 1), Vector2.ZERO)
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", pixels)
	label.add_theme_constant_override(&"outline_size", 7)
	label.add_theme_color_override(&"font_outline_color", Color(0.01, 0.03, 0.06, 0.8))
	label.add_theme_color_override(&"font_color", tint)
	return label


func _build_interface() -> void:
	if _built:
		return
	_built = true

	_first_person_overlay = FirstPersonOverlayType.new()
	_first_person_overlay.name = "FirstPersonPresentation"
	_first_person_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_first_person_overlay)

	_race_safe_margin = MarginContainer.new()
	_race_layout = _race_safe_margin
	_race_safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_race_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_race_safe_margin.add_theme_constant_override(side, 32)
	add_child(_race_safe_margin)
	_pit.name="PitCall"
	add_child(_pit)
	_pit.position=Vector2(42,303)
	_pit.size=Vector2(376,84)
	_pit.clip_text=true
	_pit.focus_mode=Control.FOCUS_NONE
	_pit.add_theme_font_size_override("font_size",22)
	_pit.add_theme_color_override("font_color",Color("66ffd4"))
	_pit.pressed.connect(pit_requested.emit)
	_pit.hide()

	var layout := VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_theme_constant_override(&"separation", 16)
	_race_safe_margin.add_child(layout)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", 14)
	layout.add_child(top)
	_rank_panel = _instrument_panel()
	top.add_child(_rank_panel)
	var rank := VBoxContainer.new()
	_rank_panel.add_child(rank)
	_position_label = _metric("01 / 08", 42, HORIZONTAL_ALIGNMENT_LEFT, ThemeFactory.YELLOW)
	_lap_label = _metric("TOUR 1 / 3", 23, HORIZONTAL_ALIGNMENT_LEFT)
	rank.add_child(_position_label)
	rank.add_child(_lap_label)

	_top_left_panel = _instrument_panel()
	top.add_child(_top_left_panel)
	var left := VBoxContainer.new()
	_top_left_panel.add_child(left)
	_mode_label = _metric("COURSE RAPIDE", 16, HORIZONTAL_ALIGNMENT_CENTER, ThemeFactory.CYAN)
	_track_label = _metric("FONDERIE NÉON", 26, HORIZONTAL_ALIGNMENT_CENTER)
	left.add_child(_mode_label)
	left.add_child(_track_label)

	_clock_panel = _instrument_panel()
	top.add_child(_clock_panel)
	var center := VBoxContainer.new()
	_clock_panel.add_child(center)
	_time_label = _metric("00:00.000", 36, HORIZONTAL_ALIGNMENT_RIGHT)
	_objective_label = _metric("", 18, HORIZONTAL_ALIGNMENT_RIGHT, ThemeFactory.CYAN)
	center.add_child(_time_label)
	center.add_child(_objective_label)

	_engineer_label=_metric("",25,HORIZONTAL_ALIGNMENT_CENTER,Color("98f6d5"))
	_engineer_label.name="EngineerRadio"
	_engineer_label.add_theme_constant_override("outline_size",2)
	_engineer_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_engineer_label.custom_minimum_size.y=48
	var comm:=StyleBoxFlat.new()
	comm.bg_color=Color("081c27e8")
	comm.border_color=Color("60c6bc")
	comm.border_width_left=4
	comm.content_margin_left=22
	comm.content_margin_right=22
	_engineer_label.add_theme_stylebox_override("normal",comm)
	_engineer_label.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	_engineer_label.hide()
	layout.add_child(_engineer_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(spacer)

	_warning_label = _metric("", 24, HORIZONTAL_ALIGNMENT_CENTER, ThemeFactory.ORANGE)
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color("07131eb5")
	strip.content_margin_left = 20.0
	strip.content_margin_right = 20.0
	strip.content_margin_top = 5.0
	strip.content_margin_bottom = 5.0
	_warning_label.add_theme_stylebox_override(&"normal",strip)
	_warning_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_warning_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_warning_label.custom_minimum_size.y = 46.0
	_warning_label.visible = false
	layout.add_child(_warning_label)
	_drive_label = _metric("", 24, HORIZONTAL_ALIGNMENT_CENTER, Color("ffdb88"))
	_drive_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_drive_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_drive_label.add_theme_constant_override(&"outline_size", 0)
	_drive_style.bg_color = Color("101321ed")
	_drive_style.border_color = ThemeFactory.ORANGE
	_drive_style.content_margin_left = 18
	_drive_style.content_margin_right = 18
	_drive_style.content_margin_top = 5
	_drive_style.content_margin_bottom = 5
	_drive_label.add_theme_stylebox_override(&"normal", _drive_style)
	_drive_label.hide()
	layout.add_child(_drive_label)
	_warning_gap = Control.new()
	_warning_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(_warning_gap)

	_bottom_panel = RaceInstruments.new()
	_bottom_panel.name = "RaceInstruments"
	_bottom_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_race_safe_margin.add_child(_bottom_panel)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override(&"separation", 14)
	_bottom_panel.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.offset_top = -193
	bottom.offset_bottom = -113
	_item_sprite = TextureRect.new()
	_item_sprite.name = "PickupIcon"
	_item_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_item_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_item_sprite.custom_minimum_size = Vector2(78, 78)
	_item_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_sprite.hide()
	bottom.add_child(_item_sprite)
	_item_label = _metric("MODULE VIDE", 21, HORIZONTAL_ALIGNMENT_LEFT)
	_item_label.custom_minimum_size.x = 280.0
	_item_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(_item_label)

	_build_mobile_status()

	_build_briefing_overlay()

	var countdown_center := CenterContainer.new()
	countdown_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	countdown_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(countdown_center)
	_countdown_panel = PanelContainer.new()
	_countdown_panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	_countdown_panel.custom_minimum_size = Vector2(285.0, 150.0)
	_countdown_panel.visible = false
	countdown_center.add_child(_countdown_panel)
	var countdown_stack := VBoxContainer.new()
	countdown_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	countdown_stack.add_theme_constant_override(&"separation", 4)
	_countdown_panel.add_child(countdown_stack)
	_countdown_stage_label = _metric("DÉPART VERROUILLÉ", 21, HORIZONTAL_ALIGNMENT_CENTER)
	countdown_stack.add_child(_countdown_stage_label)
	_countdown_label = _metric("3", 128, HORIZONTAL_ALIGNMENT_CENTER, ThemeFactory.YELLOW)
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	countdown_stack.add_child(_countdown_label)
	_countdown_notice_label = _label("FAUX DÉPART", &"WarningLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_countdown_notice_label.visible = false
	_countdown_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	countdown_stack.add_child(_countdown_notice_label)

	_build_finish_overlay()

	_build_mobile_controls()
	_build_pause_overlay()


func _build_briefing_overlay() -> void:
	_briefing_overlay = Control.new()
	_briefing_overlay.name = "RaceBriefingOverlay"
	_briefing_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_briefing_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_briefing_overlay.visible = false
	add_child(_briefing_overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.006, 0.016, 0.03, 0.90)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_briefing_overlay.add_child(shade)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 92)
	margin.add_theme_constant_override(&"margin_top", 56)
	margin.add_theme_constant_override(&"margin_right", 92)
	margin.add_theme_constant_override(&"margin_bottom", 56)
	_briefing_overlay.add_child(margin)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"HeroPanel"
	margin.add_child(panel)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override(&"separation", 8)
	panel.add_child(content)
	_briefing_eyebrow = _label("NEXUS GRAND LEAGUE // GRILLE OFFICIELLE", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_briefing_track = _label("FONDERIE NÉON", &"DisplayLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_briefing_region = _label("MONDE-FORGE MERIDIAN", &"SectionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_briefing_session = _label("COURSE RAPIDE // 3 TOURS // 08 PARTANTS", &"SectionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(_briefing_eyebrow)
	content.add_child(_briefing_track)
	content.add_child(_briefing_region)
	content.add_child(_briefing_session)
	var cards := HBoxContainer.new()
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override(&"separation", 12)
	content.add_child(cards)
	var rules_panel := _panel()
	rules_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(rules_panel)
	var venue := VBoxContainer.new()
	venue.add_theme_constant_override("separation", 14)
	rules_panel.add_child(venue)
	_briefing_art = TextureRect.new()
	_briefing_art.name = "VenueArt"
	_briefing_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_briefing_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_briefing_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_briefing_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	venue.add_child(_briefing_art)
	_briefing_rules = _label("DIVISION DÉDIÉE", &"SectionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_briefing_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_rules.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	venue.add_child(_briefing_rules)
	var grid_panel := _panel()
	grid_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(grid_panel)
	var entrants := VBoxContainer.new()
	entrants.alignment = BoxContainer.ALIGNMENT_CENTER
	entrants.add_theme_constant_override("separation", 20)
	grid_panel.add_child(entrants)
	_briefing_pilots = HBoxContainer.new()
	_briefing_pilots.name = "GridPortraits"
	_briefing_pilots.alignment = BoxContainer.ALIGNMENT_CENTER
	_briefing_pilots.add_theme_constant_override("separation", 12)
	entrants.add_child(_briefing_pilots)
	_briefing_grid = _label("GRILLE // 01 VOUS", &"SectionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_briefing_grid.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_grid.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_briefing_grid.add_theme_font_size_override("font_size", 28 if _settings().get("large_text", false) else 25)
	_briefing_grid.add_theme_constant_override("line_spacing", 6)
	entrants.add_child(_briefing_grid)
	_briefing_announcer = _label("DIRECT // GRILLE SCELLÉE", &"SectionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_briefing_announcer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_lore = _label("Circuit homologué par la Ligue.", &"MutedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_briefing_lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_conditions = _label("OBJECTIF // VICTOIRE", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_briefing_conditions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_lore.add_theme_font_size_override("font_size", 22)
	_briefing_conditions.add_theme_font_size_override("font_size", 21)
	content.add_child(_briefing_announcer)
	content.add_child(_briefing_lore)
	content.add_child(_briefing_conditions)


func _build_finish_overlay() -> void:
	_finish_overlay = Control.new()
	_finish_overlay.name = "FinishBroadcastOverlay"
	_finish_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finish_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finish_overlay.visible = false
	add_child(_finish_overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.005, 0.015, 0.03, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_finish_overlay.add_child(shade)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finish_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.theme_type_variation = &"HeroPanel"
	panel.custom_minimum_size = Vector2(720.0, 330.0)
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override(&"separation", 10)
	panel.add_child(stack)
	stack.add_child(_label("NEXUS GRAND LEAGUE // DRAPEAU À DAMIER", &"EyebrowLabel", HORIZONTAL_ALIGNMENT_CENTER))
	_finish_title = _label("ARRIVÉE HOMOLOGUÉE", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_finish_position = _label("1RE / 08", &"DisplayLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_finish_callout = _label("Drapeau à damier.", &"SectionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_finish_venue = _label("CIRCUIT ZERO // CALDEIRA IX", &"MutedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_finish_callout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_finish_title)
	stack.add_child(_finish_position)
	stack.add_child(_finish_callout)
	stack.add_child(_finish_venue)


func _grid_text(entries: Array) -> String:
	var lines := PackedStringArray(["GRILLE // APERÇU DES PARTANTS"])
	for index in range(mini(entries.size(), 4)):
		if not entries[index] is Dictionary:
			continue
		var entry: Dictionary = entries[index]
		var name := String(entry.get("display_name", entry.get("name", "PILOTE %02d" % (index + 1)))).to_upper()
		var chassis := GameDatabase.get_chassis(String(entry.get("chassis_id", "")))
		var marker := "VOUS" if bool(entry.get("is_player", entry.get("player", false))) else String(chassis.get("name", "MÉCHA")).to_upper()
		lines.append("%02d  %-14s  %s" % [entry.get("starting_place",index+1), name, marker])
	if entries.size() > 4:
		lines.append("+ %d AUTRES SIGNATURES HOMOLOGUÉES" % (entries.size() - 4))
	return "\n".join(lines)


func _build_mobile_controls() -> void:
	_mobile_controls = MobileTouchControlsType.new()
	_mobile_controls.name = "MobileTouchControls"
	_mobile_controls.control_changed.connect(func(action: StringName, strength: float) -> void:
		mobile_control_changed.emit(action, strength)
	)
	_mobile_controls.action_triggered.connect(func(action: StringName) -> void:
		mobile_action_triggered.emit(action)
	)
	_mobile_controls.touch_mode_changed.connect(_apply_touch_layout)
	_mobile_controls.layout_changed.connect(_layout_mobile_status)
	add_child(_mobile_controls)
	_apply_touch_layout(_mobile_controls.is_touch_mode())


func _build_mobile_status() -> void:
	_mobile_status_panel = PanelContainer.new()
	_mobile_status_panel.name = "MobileTelemetry"
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0.01, 0.04, 0.08, 0.78)
	strip.border_color = ThemeFactory.CYAN
	strip.border_width_bottom = 3
	_mobile_status_panel.add_theme_stylebox_override(&"panel", strip)
	_mobile_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mobile_status_panel.clip_contents = true
	_mobile_status_panel.custom_minimum_size = Vector2.ZERO
	_mobile_status_panel.visible = false
	add_child(_mobile_status_panel)
	var content := Control.new()
	content.name = "TelemetryContent"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.clip_contents = true
	_mobile_status_panel.add_child(content)
	_mobile_status_label = _label("000 KM/H  •  TEMP 00%  •  ARM 100%", &"SectionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_mobile_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mobile_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(_mobile_status_label)
	_mobile_status_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mobile_item = TextureRect.new()
	_mobile_item.name = "MobilePickupIcon"
	_mobile_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mobile_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mobile_item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_mobile_item)
	_mobile_item.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_mobile_item.offset_right = 50
	_mobile_item.hide()
	_layout_mobile_status()


func _apply_touch_layout(enabled: bool) -> void:
	_touch_layout_enabled = enabled
	if _bottom_panel != null:
		_bottom_panel.visible = not enabled
	if _mobile_status_panel != null:
		_mobile_status_panel.visible = enabled
	if _race_safe_margin != null:
		var margin := 18 if enabled else 32
		for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
			_race_safe_margin.add_theme_constant_override(side, margin)
	_layout_mobile_status()


func _layout_mobile_status() -> void:
	if _mobile_status_panel == null:
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var landscape := viewport_size.x >= viewport_size.y
	_objective_label.visible = landscape and viewport_size.x >= 1000.0
	_warning_gap.custom_minimum_size.y = 84
	if _touch_layout_enabled:
		_warning_gap.custom_minimum_size.y = viewport_size.y * 0.34
		if landscape:
			# Compact controls occupy both sides of the lower half. Keep the
			# warning under the upper gauges, above the touch clusters.
			var compact := viewport_size.y < MobileTouchControlsType.COMPACT_LANDSCAPE_MAX_HEIGHT or viewport_size.x < MobileTouchControlsType.COMPACT_LANDSCAPE_MAX_WIDTH
			_warning_gap.custom_minimum_size.y = viewport_size.y * 0.55 if compact else 112
	_drive_label.add_theme_font_size_override(&"font_size", clampi(roundi(viewport_size.x * 0.015), 13, 29))
	var factor := clampf(viewport_size.x / 1440.0, 0.65, 1.0)
	_time_label.add_theme_font_size_override(&"font_size", roundi(36 * factor))
	_position_label.add_theme_font_size_override(&"font_size", roundi(42 * factor))
	if _config.get("mode") == "time_trial" or _config.has("k17_id"):
		_position_label.add_theme_font_size_override(&"font_size", roundi(29 * factor))
	_track_label.add_theme_font_size_override(&"font_size", roundi(26 * factor))
	_lap_label.add_theme_font_size_override(&"font_size", roundi(23 * factor))
	_warning_label.add_theme_font_size_override(&"font_size", roundi(24 * factor))
	_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning_label.custom_minimum_size.x = minf(920.0,viewport_size.x*0.62)
	if _countdown_label != null:
		_countdown_label.add_theme_font_size_override(&"font_size", roundi(128 * factor))
		_countdown_stage_label.add_theme_font_size_override(&"font_size", roundi(21 * factor))
	if _top_left_panel != null:
		_top_left_panel.visible = not _touch_layout_enabled or landscape
	if landscape:
		var compact_landscape := (
			viewport_size.x < MobileTouchControlsType.COMPACT_LANDSCAPE_MAX_WIDTH
			or viewport_size.y < MobileTouchControlsType.COMPACT_LANDSCAPE_MAX_HEIGHT
		)
		_refresh_mobile_status_text(compact_landscape)
		if compact_landscape and _mobile_controls != null:
			var regions: Dictionary = _mobile_controls.control_regions()
			var steering: Rect2 = regions.get("steering", Rect2())
			var actions: Rect2 = regions.get("actions", Rect2())
			var gutter_left := steering.end.x + MobileTouchControlsType.COMPACT_CLUSTER_GAP
			var gutter_right := actions.position.x - MobileTouchControlsType.COMPACT_CLUSTER_GAP
			var gutter_bottom := viewport_size.y - 18.0
			var telemetry_height := MOBILE_TELEMETRY_COMPACT_HEIGHT
			if gutter_right - gutter_left >= MOBILE_TELEMETRY_MIN_WIDTH and gutter_bottom - telemetry_height >= 0.0:
				_mobile_status_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
				_mobile_status_panel.offset_left = gutter_left
				_mobile_status_panel.offset_right = gutter_right
				_mobile_status_panel.offset_top = gutter_bottom - telemetry_height
				_mobile_status_panel.offset_bottom = gutter_bottom
				return
		_mobile_status_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_mobile_status_panel.offset_left = -270.0
		_mobile_status_panel.offset_right = 270.0
		_mobile_status_panel.offset_top = -18.0 - MOBILE_TELEMETRY_STANDARD_HEIGHT
		_mobile_status_panel.offset_bottom = -18.0
	else:
		_refresh_mobile_status_text(false)
		_mobile_status_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_mobile_status_panel.offset_left = -minf(260.0, viewport_size.x * 0.44)
		_mobile_status_panel.offset_right = minf(260.0, viewport_size.x * 0.44)
		_mobile_status_panel.offset_top = minf(350.0, viewport_size.y * 0.42)
		_mobile_status_panel.offset_bottom = _mobile_status_panel.offset_top + MOBILE_TELEMETRY_STANDARD_HEIGHT


func _update_mobile_status(item_name: String, view_name: String) -> void:
	if _mobile_status_label == null:
		return
	_mobile_status_item_name = item_name
	_mobile_status_view_name = view_name
	var viewport_size := get_viewport_rect().size
	var compact_landscape := (
		viewport_size.x >= viewport_size.y
		and (
			viewport_size.x < MobileTouchControlsType.COMPACT_LANDSCAPE_MAX_WIDTH
			or viewport_size.y < MobileTouchControlsType.COMPACT_LANDSCAPE_MAX_HEIGHT
		)
	)
	_refresh_mobile_status_text(compact_landscape)


func _refresh_mobile_status_text(compact: bool) -> void:
	if _mobile_status_label == null:
		return
	var speed := "%03d" % _bottom_panel.speed
	var heat := roundi(_bottom_panel.heat)
	var armor := roundi(_bottom_panel.armor)
	var boost := roundi(_bottom_panel.energy * 100.0)
	var mode := "ASPI +" if _bottom_panel.drafting else "BOOST"
	_mobile_item.visible = not _shown_item.is_empty() and _mobile_item.texture != null and not compact
	_mobile_status_label.offset_left = 54 if _mobile_item.visible else 0
	if compact:
		_mobile_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_mobile_status_label.add_theme_font_size_override(&"font_size", 12)
		_mobile_status_label.clip_text = true
		_mobile_status_label.text = "%s KM/H   %s %02d%%\nTEMP %02d%%   ARM %02d%%\n%s   %s" % [
			speed,
			mode,
			boost,
			heat,
			armor,
			_mobile_status_item_name.left(9),
			_mobile_status_view_name,
		]
		return
	_mobile_status_label.add_theme_font_size_override(&"font_size", 17 if get_viewport_rect().size.x >= 600 else 12)
	_mobile_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mobile_status_label.clip_text = false
	_mobile_status_label.text = "%s KM/H   •   %s %02d%%\nTEMP %02d%%   •   ARM %02d%%\n%s  •  VUE %s" % [
		speed,
		mode,
		boost,
		heat,
		armor,
		_mobile_status_item_name,
		_mobile_status_view_name,
	]


func first_person_interface_mode() -> String:
	if _first_person_overlay == null:
		return "tps"
	return _first_person_overlay.interface_mode()


func sensor_overlay_visible() -> bool:
	return _first_person_overlay != null and _first_person_overlay.sensor_overlay_visible()


func _configure_first_person(chassis_id: String) -> void:
	var normalized := chassis_id if GameDatabase.has_chassis(chassis_id) else "biped"
	if normalized == _first_person_chassis_id:
		return
	_first_person_chassis_id = normalized
	if _first_person_overlay != null:
		_first_person_overlay.configure(GameDatabase.get_chassis(normalized))


func _view_name(camera_view: String) -> String:
	if camera_view != "fps":
		return "TPS"
	var chassis := GameDatabase.get_chassis(_first_person_chassis_id)
	var first_person: Dictionary = chassis.get("first_person", {}) if chassis.get("first_person", {}) is Dictionary else {}
	return "CAPTEURS" if String(first_person.get("mode", "cockpit")) == "sensorium" else "COCKPIT"


func mobile_controls_visible() -> bool:
	return _mobile_controls != null and _mobile_controls.is_touch_mode()


func force_mobile_controls(enabled: bool) -> void:
	if _mobile_controls != null:
		_mobile_controls.configure(enabled)


func release_mobile_controls() -> void:
	if _mobile_controls != null:
		_mobile_controls.release_controls()


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.visible = false
	add_child(_pause_overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.02, 0.04, 0.88)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"HeroPanel"
	panel.custom_minimum_size = Vector2(520.0, 0.0)
	center.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 14)
	panel.add_child(stack)
	_pause_title = _label("COURSE SUSPENDUE", &"TitleLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_pause_subtitle = _label("Le chronomètre et la simulation sont en pause.", &"MutedLabel", HORIZONTAL_ALIGNMENT_CENTER)
	stack.add_child(_pause_title)
	stack.add_child(_pause_subtitle)
	_pause_goal = _label("", &"SectionLabel", HORIZONTAL_ALIGNMENT_CENTER)
	_pause_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_goal.visible = false
	stack.add_child(_pause_goal)
	_resume_button = Button.new()
	_resume_button.text = "REPRENDRE"
	_resume_button.theme_type_variation = &"PrimaryButton"
	_resume_button.custom_minimum_size.y = 58.0
	_resume_button.pressed.connect(_resume)
	stack.add_child(_resume_button)
	_retry_button = Button.new()
	_retry_button.text = "RECOMMENCER LA COURSE"
	_retry_button.custom_minimum_size.y = 54.0
	_retry_button.pressed.connect(func() -> void: retry_requested.emit())
	stack.add_child(_retry_button)
	_menu_button = Button.new()
	_menu_button.text = "ABANDONNER VERS LE MENU"
	_menu_button.theme_type_variation = &"DangerButton"
	_menu_button.custom_minimum_size.y = 54.0
	_menu_button.pressed.connect(func() -> void: menu_requested.emit())
	stack.add_child(_menu_button)


func _resume() -> void:
	show_pause(false)
	pause_requested.emit(false)


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"CardPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _label(text_value: String, variation: StringName, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text_value
	label.theme_type_variation = variation
	label.horizontal_alignment = alignment
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _as_percent(value: Variant) -> float:
	var number := float(value) if value is int or value is float else 0.0
	return clampf(number * 100.0 if number <= 1.0 else number, 0.0, 100.0)


func _integrity_percent(snapshot: Dictionary) -> float:
	var current := float(snapshot.get("integrity", snapshot.get("armor", snapshot.get("health", 100.0))))
	var maximum := float(snapshot.get("max_integrity", snapshot.get("max_armor", snapshot.get("max_health", 100.0))))
	if maximum <= 0.0:
		return 0.0
	return clampf(current / maximum * 100.0, 0.0, 100.0)


func _objective(mode: String, config: Dictionary) -> String:
	match mode:
		"time_trial": return "BATTEZ LE TEMPS DE RÉFÉRENCE"
		"elimination": return "ÉVITEZ LA DERNIÈRE POSITION"
		"grand_prix": return "MARQUEZ DES POINTS DE CHAMPIONNAT"
		_: return "FRANCHISSEZ LA LIGNE EN TÊTE"


func _mode_name(mode: String) -> String:
	match mode:
		"time_trial": return "CONTRE-LA-MONTRE"
		"elimination": return "ÉLIMINATION"
		"grand_prix": return "GRAND PRIX"
		_: return "COURSE RAPIDE"


func _format_time(seconds: float) -> String:
	var safe := maxf(seconds, 0.0)
	var minutes := floori(safe / 60.0)
	var remainder := safe - minutes * 60.0
	return "%02d:%06.3f" % [minutes, remainder]


func _settings() -> Dictionary:
	var save := get_node_or_null("/root/SaveSystem")
	if save == null:
		return {}
	var profile: Variant = save.get("profile")
	if profile is Dictionary:
		var profile_data: Dictionary = profile
		var value: Variant = profile_data.get("settings", {})
		return value if value is Dictionary else {}
	return {}
