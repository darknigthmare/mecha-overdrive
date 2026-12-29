extends Control
class_name ResultsScreen

signal retry_requested
signal explore_requested
signal replay_requested
signal persistence_retry_requested
signal menu_requested
signal convoy_requested
signal career_requested
signal next_requested
signal contract_requested(config: Dictionary)
const Convoy := preload("res://scripts/systems/convoy.gd")
const K17 := preload("res://scripts/race/k17_contract.gd")

const Stage = preload("res://scripts/ui/podium_stage.gd")
const Table := preload("res://scripts/systems/league_table.gd")
const LeagueArt = preload("res://scripts/ui/league_art.gd")
const ThemeFactory = preload("res://scripts/ui/ui_theme.gd")

@onready var result_eyebrow: Label = %ResultEyebrow
@onready var result_title: Label = %ResultTitle
@onready var position_value: Label = %PositionValue
@onready var time_value: Label = %TimeValue
@onready var best_value: Label = %BestValue
@onready var reward_value: Label = %RewardValue
@onready var result_summary: Label = %ResultSummary
@onready var podium_headline: Label = %PodiumHeadline
@onready var podium: PodiumPresenter = %PodiumPresenter
@onready var podium_panel: PanelContainer = $SafeArea/ContentPanel/Content/Classification/PodiumPanel
@onready var standings_list: ItemList = %StandingsList
@onready var championship_panel: PanelContainer = %ChampionshipPanel
@onready var championship_summary: Label = %ChampionshipSummary
@onready var retry_button: Button = %RetryButton
@onready var next_button: Button = %NextButton
@onready var menu_button: Button = %MenuButton
@onready var content_panel: PanelContainer = %ContentPanel

@onready var _safe: MarginContainer = $SafeArea
@onready var _classification: BoxContainer = $SafeArea/ContentPanel/Content/Classification
@onready var _actions: BoxContainer = $SafeArea/ContentPanel/Content/Actions
@onready var _metrics: GridContainer = $SafeArea/ContentPanel/Content/Metrics
@onready var _leaderboard: VBoxContainer = %Leaderboard
@onready var _board_title: Label = %BoardTitle
@onready var _art := TextureRect.new()
@onready var _stage := Stage.new()
@onready var _survey := Control.new()
@onready var _route := preload("res://scripts/ui/stand_route.gd").new()
var _result: Dictionary = {}
var _entrance: Tween
@onready var _toggle := Button.new()
@onready var _replay := Button.new()
var recording_saved := false
var return_to_dock := false
var _series_visible := false
var _present_when_ready := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = ThemeFactory.create_theme(_settings())
	_build_presentation()
	resized.connect(_layout)
	retry_button.pressed.connect(_on_retry_pressed)
	next_button.pressed.connect(_on_next_pressed)
	menu_button.pressed.connect(_leave_results)
	if _present_when_ready:
		_apply_result()
	else:
		present({})


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave_results()


func _leave_results() -> void:
	if _result.has("season"):
		career_requested.emit()
	else:
		menu_requested.emit()


func return_from_replay() -> void:
	show()
	_replay.grab_focus()


func _on_retry_pressed() -> void:
	if bool(_result.get("save_failed", false)) and bool(_result.get("persistence_retry_available", false)):
		persistence_retry_requested.emit()
		return
	retry_requested.emit()


func _on_next_pressed() -> void:
	if _result.has("frontier") and _result.get("mode")=="quick":
		explore_requested.emit()
		return
	if _result.has("convoy_report"):
		convoy_requested.emit()
		return
	if not _result.has("k17_id"):
		next_requested.emit()
		return
	var next := K17.next_id(_result.k17_id)
	if next.is_empty() or not _result.get("k17_success", false):
		return
	var session := get_node("/root/GameSession") as GameSessionService
	var config := session.configure({"k17_id": next})
	if not config.is_empty():
		contract_requested.emit(config)


func present(result: Dictionary) -> void:
	_result = result.duplicate(true)
	if not is_node_ready():
		_present_when_ready = true
		return
	_apply_result()


func _apply_result() -> void:
	theme = ThemeFactory.create_theme(_settings())
	var position := int(_value(["position", "rank"], 0))
	var total := maxi(int(_value(["total_racers", "racer_count", "field_size"], 8)), 1)
	var dnf := bool(_value(["dnf", "did_not_finish", "eliminated"], false))
	var mode := String(_value(["mode"], "quick"))
	var track_name := String(_value(["track_name", "track"], "CIRCUIT ZERO"))
	var is_record := bool(_value(["new_record", "record"], false))
	var save_failed := bool(_value(["save_failed"], false))
	var championship := _championship_data()
	var job_id := String(_result.get("k17_id", ""))
	var contract := job_id in K17.IDS
	var passed := bool(_result.get("k17_success", false)) and not save_failed
	var championship_complete := not save_failed and bool(_value(["championship_complete", "series_complete"], championship.get("complete", false)))
	var championship_won := bool(_value(["championship_won", "series_won"], false))
	var championship_id := String(championship.get("championship_id", championship.get("cup_id", "")))
	var champion_id := String(championship.get("champion_id", ""))
	if champion_id.is_empty() and championship_won:
		champion_id = "player"

	result_eyebrow.text = "%s // %s" % [_mode_name(mode), track_name.to_upper()]
	if dnf:
		result_title.text = "COURSE INTERROMPUE"
		position_value.text = "DNF"
		result_summary.text = "La télémétrie a été conservée, mais aucun record ni bonus de classement n’est attribué."
	elif mode == "time_trial":
		result_title.text = "NOUVEAU RECORD" if is_record else "CHRONO HOMOLOGUÉ"
		position_value.text = "RECORD" if is_record else "VALIDÉ"
		var target := float(_result.get("trial_target", 0.0))
		var bonus := int(_result.get("trial_bonus", 0))
		result_summary.text = "Chrono enregistré dans les archives des Huit Mondes."
		if target > 0.0:
			var margin := absf(target - float(_result.get("elapsed", 0.0)))
			var status := "Prime de %d CR incluse" % bonus if bonus > 0 else "Encore %.3f s à gagner" % margin
			result_summary.text = "Cible    %s    /    %s" % [_format_time(target), status]
	elif position == 1:
		result_title.text = "VICTOIRE"
		position_value.text = "1ER / %d" % total
		result_summary.text = "Victoire homologuée. Votre signature gagne du terrain face à Meridian Apex."
	else:
		result_title.text = "ARRIVÉE HOMOLOGUÉE"
		position_value.text = "%s / %d" % [_ordinal(position), total]
		result_summary.text = "Course validée. Analysez les écarts puis ajustez votre architecture au garage."
	if _result.has("special"):
		result_eyebrow.text="ATELIER   /   "+track_name.to_upper()
		if not dnf:
			result_title.text="NOUVEAU RECORD" if is_record else "SPÉCIALE TERMINÉE"
			result_summary.text="%d balises    •    %.2f km parcourus    •    Classement local"%[_result.gates,float(_result.metres)/1000.0]
	elif _result.has("frontier"):
		var rush := GameDatabase.Atlas.rush(_result.track_id)
		var split := GameDatabase.Atlas.delta(_result.track_id)
		result_eyebrow.text = ("RUÉE   /   " if rush else "DELTA   /   " if split else "SPRINT   /   ")+track_name.to_upper()
		if not dnf:
			result_summary.text = "%s   •   %.2f km parcourus   •   %d / 3 insignes" % ["4 signaux" if rush else "%d balises" % _result.gates,float(_result.metres)/1000.0,_result.badges]
			if split:
				var path:=PackedStringArray()
				for flag: int in [1,2,4]:
					path.append("OR" if int(_result.get("choices",0)) & flag else "COURT")
				result_summary.text = "%s    •    %.2f km parcourus    •    %d / 3 insignes"%["   ›   ".join(path),float(_result.metres)/1000.0,_result.badges]
	if _result.has("drive_peak_loss") and not dnf:
		var loss: Vector2 = _result.drive_peak_loss
		var count := int(_result.get("drive_repairs", 0))
		result_summary.text = "Moteurs intacts. Aucune perte de poussée."
		if maxf(loss.x, loss.y) > 0.005:
			result_summary.text = "Perte maximale de poussée    G %d %%   /   D %d %%     •     Réparations %d" % [roundi(loss.x * 100.0), roundi(loss.y * 100.0), count]
	if save_failed:
		result_eyebrow.text = "SAUVEGARDE // ACTION REQUISE"
		result_title.text = "PROGRESSION NON ENREGISTRÉE"
		position_value.text = "À REVALIDER"
		result_summary.text = String(_value(["save_error_message"], "La course reste provisoire tant que la sauvegarde n’a pas abouti."))
	elif championship_complete:
		_apply_championship_epilogue(championship_id, champion_id)

	var elapsed := float(_value(["time", "elapsed", "race_time"], 0.0))
	var best := float(_value(["best_lap", "best_time", "record_time"], 0.0))
	time_value.text = _format_time(elapsed) if elapsed > 0.0 else "--:--.---"
	best_value.text = ("NOUVEAU  •  " if is_record and mode != "time_trial" else "") + (_format_time(best) if best > 0.0 else "--:--.---")
	var credits := int(_value(["credits", "credits_earned", "reward"], 0))
	var points := int(_value(["points", "championship_points"], 0))
	reward_value.text = "LIBRE" if _result.has("special") else "+%d CR" % credits
	if points > 0:
		reward_value.text += "   •   +%d PTS" % points

	var classification: Variant = _value(["standings", "classification", "racers"], [])
	podium.present([] if save_failed or contract else classification, position, dnf, mode)
	var winner := podium.winner_name().to_upper()
	podium_headline.text = "PODIUM // CLASSEMENT HOMOLOGUÉ"
	podium_panel.visible = not save_failed and mode != "time_trial" and not podium.top_three().is_empty()
	if save_failed:
		podium_headline.text = "CLASSEMENT PROVISOIRE // SAUVEGARDE REQUISE"
	elif podium_panel.visible and not dnf and not winner.is_empty():
		podium_headline.text = "PODIUM // %s PREND LE TROPHÉE" % winner
	if not save_failed and championship_complete and championship_id == "nexus_open":
		match champion_id:
			"player":
				podium_headline.text = "PODIUM // LA GRILLE LIBRE PREND LA COURONNE"
			"vex":
				podium_headline.text = "PODIUM // MARA VEX PREND LA COURONNE"
			_:
				if not champion_id.is_empty():
					podium_headline.text = "PODIUM // LA COURONNE ÉCHAPPE À VEX"
	_art.texture = LeagueArt.picture(&"tracks", String(_result.get("track_id", "foundry")))
	_survey.hide()
	_route.set_process(false)
	_board_title.text = "CLASSEMENT   /   ÉCARTS"
	_series_visible = false
	_toggle.visible = false
	_board_title.visible = true
	standings_list.visible = true
	_populate_standings(position, total)
	championship_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	championship_panel.size_flags_vertical = Control.SIZE_FILL
	championship_summary.add_theme_font_size_override(&"font_size", 25 if _large() else 22)
	_populate_championship(mode)
	if mode == "time_trial" and not save_failed:
		_show_telemetry(dnf, elapsed)
	var position_title := "STATUT" if mode == "time_trial" else "CLASSEMENT"
	(_metrics.get_node("PositionPanel/Position/PositionLabel") as Label).text = "OBJECTIF" if contract else position_title
	(_metrics.get_node("BestPanel/Best/BestLabel") as Label).text = "CONTRAT" if contract else "RECORD PERSONNEL"
	if contract:
		podium_panel.hide()
		best_value.text = "%02d / 03" % (K17.IDS.find(job_id) + 1)
		if not save_failed:
			_show_contract(job_id, passed)
	_stage.present(podium.top_three(), ThemeFactory.motion_duration(_settings()) <= 0.0)
	_layout.call_deferred()
	var can_continue := not save_failed and bool(_value(["can_continue", "has_next_race"], mode == "grand_prix" and not championship_complete))
	if contract:
		can_continue = passed and not K17.next_id(job_id).is_empty()
	next_button.text = "CONTRAT SUIVANT" if contract else "MANCHE SUIVANTE"
	if not save_failed and _result.has("convoy_report"):
		_show_convoy()
		can_continue = true
		next_button.text = "RETOUR AU CONVOI"
	var persistence_retry_available := bool(_value(["persistence_retry_available"], false))
	var can_explore := _result.has("frontier") and mode=="quick" and not save_failed and explore_requested.has_connections()
	if can_explore:
		next_button.text = "EXPLORER ICI"
		next_button.theme_type_variation = &"Button"
	next_button.visible = can_continue or can_explore
	next_button.disabled = not next_button.visible
	retry_button.visible = not can_continue
	retry_button.disabled = save_failed and not persistence_retry_available
	if save_failed:
		retry_button.text = "RÉESSAYER LA SAUVEGARDE"
		menu_button.text = "QUITTER SANS SAUVEGARDER"
	else:
		retry_button.text = "REJOUER LA SAISON" if championship_complete else "RECOMMENCER"
		menu_button.text = "ATELIER DE SPÉCIALES" if _result.has("special") else "AUTRE ITINÉRAIRE" if _result.has("frontier") else "RETOUR AU PADDOCK" if championship_complete or return_to_dock else "MENU PRINCIPAL"
		if _result.has("raid"):
			menu_button.text = "RETOUR AUX RAIDS"
			retry_button.text = "REJOUER LE RAID"
		if _result.has("season"):
			menu_button.text = "BILAN DE CARRIÈRE"
			if championship_complete:
				retry_button.text = "REJOUER LA COUPE"
	var focus_button: Button = next_button if can_continue else retry_button
	if _result.has("weekend") and not save_failed:
		retry_button.hide()
		menu_button.text="PODIUM ET PRESSE"
		focus_button=menu_button
	if focus_button.disabled:
		focus_button = menu_button
	var focus_chain: Array[Control] = [focus_button]
	if can_explore:
		focus_chain.append(next_button)
	_replay.visible = replay_requested.has_connections()
	if _replay.visible:
		focus_chain.append(_replay)
	if focus_button != menu_button:
		focus_chain.append(menu_button)
	if _toggle.visible:
		focus_chain.append(_toggle)
	ThemeFactory.connect_focus_chain(focus_chain)
	focus_button.call_deferred("grab_focus")
	_play_entrance()


func _show_convoy() -> void:
	var report: Dictionary = _result.convoy_report
	var event: Dictionary = Convoy.LEGS[_result.convoy_id]
	result_eyebrow.text = "CONVOIS LIBRES   /   %s" % String(event.title).to_upper()
	(_metrics.get_node("BestPanel/Best/BestLabel") as Label).text = "ÉTAPE"
	best_value.text = "%02d / 04" % (report.step + 1)
	var facts := PackedStringArray([event.goal])
	if event.objective == "relay":
		facts.append("%d / 6 portes" % _result.convoy_gates)
	if event.objective in ["contact", "clean"]:
		facts.append("%d choc(s)" % maxi(0, _result.convoy_hits))
	if report.complete:
		result_title.text = "CONVOI LIVRÉ"
		facts.append("Les outils du Hangar 08 passent la Porte.")
		if report.after.clears == 1:
			facts.append("Echo vous attend après la Canopée.")
	elif report.passed:
		result_title.text = "ÉTAPE VALIDÉE"
		facts.append("Pièce reçue   /   " + String(Convoy.PARTS[event.part].name))
		facts.append("%d secours" % report.after.spares)
	else:
		result_title.text = "CONVOI PERDU" if report.lost else "ÉTAPE À REPRENDRE"
		if _result.reason == "convoy_timeout":
			facts.append("Relais hors délai")
		elif _result.dnf:
			facts.append("Course interrompue")
		facts.append("Retour au départ, crédits conservés" if report.lost else "Un seul secours restant")
	if report.passed and report.reward == 0:
		facts.append("Podium manqué" if report.risk and _result.position > 3 else "Prime déjà reçue")
	result_summary.text = "    •    ".join(facts)


func _show_contract(job_id: String, passed: bool) -> void:
	var job: Dictionary = K17.JOBS[job_id]
	var report: Dictionary = _result.k17_report
	result_eyebrow.text = "FREE RELAY   /   " + String(job.title).to_upper()
	result_title.text = "CONTRAT VALIDÉ" if passed else "CONTRAT INACHEVÉ"
	position_value.text = String(report.get("score", "DNF")) if not _result.dnf else "DNF"
	result_summary.text = "K-17    /    « %s »" % (job.ending if passed else job.hint)
	championship_panel.visible = true
	championship_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	championship_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	championship_summary.add_theme_font_size_override(&"font_size", 27)
	_board_title.hide()
	standings_list.hide()
	var lines := PackedStringArray(["TÉLÉMÉTRIE    /    " + String(_result.track_name).to_upper()])
	match job_id:
		"thaw":
			var loss: Vector2 = _result.get("drive_peak_loss", Vector2.ZERO)
			lines.append("Perte de poussée max.   G %d %%   /   D %d %%" % [roundi(loss.x * 100), roundi(loss.y * 100)])
			lines.append("Récupération    /    " + (String(report.route) if not String(report.get("route", "")).is_empty() else "Aucune"))
		"relay":
			lines.append("Antenne gauche    /    " + ("REÇUE" if report.get("left", false) else "MANQUÉE"))
			lines.append("Antenne droite    /    " + ("REÇUE" if report.get("right", false) else "MANQUÉE"))
		"beacon":
			var sectors: Array = report.get("sectors", [])
			for i in 3:
				if sectors.size() > i + 3:
					var gain := float(sectors[i]) - float(sectors[i + 3])
					lines.append("S%d    %.3f s    /    %.3f s    %+.3f s     %s" % [i + 1, sectors[i], sectors[i + 3], -gain, "OK" if gain >= 0.049999 else "—"])
	if passed:
		lines.append("Prime déjà reçue" if int(_result.reward) == 0 else "Prime versée    /    %d CR" % int(_result.reward))
		var next := K17.next_id(job_id)
		lines.append("SUITE    /    " + String(K17.JOBS[next].title) if next != "" else "HANGAR    /    Teinte Givre disponible")
	else:
		lines.append(String(job.goal))
	championship_summary.text = "\n\n".join(lines)


func _apply_championship_epilogue(championship_id: String, champion_id: String) -> void:
	var player_champion := champion_id == "player"
	if _result.has("raid"):
		result_eyebrow.text = "RAID   /   "+String(GameDatabase.Atlas.RAIDS[_result.raid].name).to_upper()
		result_title.text = "RAID REMPORTÉ" if player_champion else "FIN DU RAID"
		if player_champion:
			position_value.text = "CHAMPION"
			var prize := String(_result.get("raid_prize",""))
			result_summary.text = "Titre de catégorie confirmé." if prize=="" else "Nouvelle peinture au hangar   /   "+prize
		else:
			var leader := GameDatabase.get_pilot(champion_id)
			result_summary.text = "%s remporte le raid au cumul des quatre étapes."%String(leader.get("callsign",champion_id)).to_upper()
	elif championship_id == "nexus_open":
		result_eyebrow.text = "FINALE // CIRCUIT ZERO"
		if player_champion:
			result_title.text = "COURONNE DES HUIT MONDES"
			position_value.text = "CHAMPION"
			result_summary.text = "Meridian Apex perd sa clause d’exclusivité. Le Hangar 08 protège la Charte libre et gagne son siège au Conseil des constructeurs."
		elif champion_id == "vex":
			result_title.text = "COURONNE SOUS EXCLUSIVITÉ"
			position_value.text = "VEX CHAMPIONNE"
			result_summary.text = "Mara Vex décroche son troisième titre. Meridian Apex exige désormais la clause d’exclusivité : la Charte libre et l’accès ouvert à la grille sont directement menacés."
		else:
			result_title.text = "COURONNE CONTESTÉE"
			position_value.text = "CHARTE PROTÉGÉE"
			result_summary.text = "Un autre rival prive Mara Vex de son troisième titre. Sans la Couronne nécessaire à Meridian Apex pour imposer son exclusivité, la Charte libre reste temporairement protégée."
	elif player_champion:
		result_title.text = "COUPE REMPORTÉE"
		position_value.text = "CHAMPION"
		result_summary.text = "Votre titre de catégorie offre au Hangar 08 son invitation sportive au Grand Open des Huit Mondes."
	else:
		result_summary.text = "La Coupe se termine sans titre. Renforcez votre architecture avant de repartir chercher l’invitation au Grand Open."


func _populate_standings(player_position: int, total: int) -> void:
	standings_list.clear()
	var entries: Variant = _value(["standings", "classification", "racers"], [])
	var has_entries := false
	if entries is Array:
		var entries_array: Array = entries
		has_entries = not entries_array.is_empty()
		for index in range(entries_array.size()):
			var entry: Variant = entries_array[index]
			if entry is Dictionary:
				var entry_dictionary: Dictionary = entry
				var rank := int(entry_dictionary.get("position", entry_dictionary.get("rank", index + 1)))
				var pilot := String(entry_dictionary.get("pilot", entry_dictionary.get("name", entry_dictionary.get("display_name", "PILOTE %02d" % (index + 1)))))
				var delta := String(entry_dictionary.get("delta", entry_dictionary.get("gap", "")))
				_add_row(rank,pilot,delta)
				if bool(entry_dictionary.get("player", false)) or rank == player_position:
					standings_list.select(index)
	if not has_entries:
		for rank in range(1, total + 1):
			var pilot := "VOUS" if rank == player_position else "RIVAL %02d" % rank
			standings_list.add_item("%02d   %s" % [rank, pilot])
			if rank == player_position:
				standings_list.select(rank - 1)
	standings_list.mouse_filter = Control.MOUSE_FILTER_STOP


func _populate_championship(mode: String) -> void:
	var championship: Variant = _value(["championship", "series"], {})
	var championship_dictionary: Dictionary = {}
	if championship is Dictionary:
		championship_dictionary = championship
	championship_panel.visible = mode == "grand_prix" or not championship_dictionary.is_empty()
	if not championship_panel.visible:
		return
	var round_index := int(_dictionary_value(championship_dictionary, "round", _value(["round"], 1)))
	var round_total := int(_dictionary_value(championship_dictionary, "total_rounds", 4))
	var standings: Variant = _dictionary_value(championship_dictionary, "standings", [])
	var championship_name := String(_dictionary_value(championship_dictionary, "name", "CHAMPIONNAT"))
	var grid_policy := String(_dictionary_value(championship_dictionary, "grid_policy", "division"))
	var category_chassis_id := String(_dictionary_value(championship_dictionary, "category_chassis_id", ""))
	var category := GameDatabase.get_race_category_for_chassis(category_chassis_id)
	var grid_label := "OPEN / TOUTES CATÉGORIES" if grid_policy == "mixed" else "CATÉGORIE %s" % String(category.get("name", "ACTIVE")).to_upper()
	var lines := PackedStringArray([
		championship_name.to_upper() + "     •     MANCHE %d / %d" % [round_index, round_total],
		grid_label,
	])
	if _result.has("season"):
		var report: Dictionary = _result.season
		var nameplate := String(GameDatabase.get_pilot(report.rival).callsign)
		var duel := "DUEL GAGNÉ" if bool(report.won_duel) else "DUEL PERDU"
		if _result.dnf:
			duel = "ABANDON"
		elif int(report.rival_position) == 0:
			duel = "HORS CLASSEMENT"
		lines[1] = "%s    /    %s      •      PRIME +%d CR" % [nameplate, duel, report.bonus]
		if report.bonus > 0 and not _result.championship_complete:
			result_summary.text = "Primes incluses dans les gains     /     " + "     •     ".join(report.claims)
		elif report.bonus > 0 and championship_dictionary.get("championship_id", "") != "nexus_open":
			result_summary.text = "Accès au Grand Open     •     " + "     •     ".join(report.claims)
	if standings is Array:
		var standings_array: Array = standings
		for index in range(standings_array.size()):
			var entry: Variant = standings_array[index]
			if entry is Dictionary:
				var entry_dictionary: Dictionary = entry
				if entry_dictionary.get("racer_id") == "player" or bool(entry_dictionary.get("player", false)):
					lines.append("HANGAR 08     /     %s     •     %d PTS" % [_ordinal(index + 1), int(entry_dictionary.get("points", 0))])
		if not standings_array.is_empty() and not bool(_result.get("save_failed", false)):
			_toggle.visible = true
			_toggle.text = "VOIR LES ÉCARTS DE LA MANCHE"
			_series_visible = true
			_board_title.text = "RAID    /    PLACES PAR ÉTAPE" if _result.has("raid") else "COUPE    /    PLACES PAR MANCHE"
			standings_list.clear()
			for entrant: Dictionary in standings_array:
				var rank := standings_list.item_count + 1
				var pilot := String(entrant.get("pilot", entrant.get("name", "PILOTE")))
				var id := String(entrant.get("racer_id", ""))
				var placings := Table.details(entrant)
				_add_row(rank,pilot,"%d PTS    %s" % [int(entrant.get("points",0)),placings])
				standings_list.set_item_tooltip(rank-1,pilot+"    /    "+placings+"\n"+Table.RULE)
				if id == "player" or bool(entrant.get("player", false)):
					standings_list.select(rank - 1)
	championship_summary.text = "\n".join(lines)


func _large() -> bool:
	return bool(_settings().get("large_text",false))


# Measure each run in the actual face. ItemList keeps native scrolling,
# selection and accessibility, with a stable column for times or points.
func _add_row(rank: int, pilot: String, result: String) -> void:
	var prefix := "  %02d    %s" % [rank,pilot.to_upper()]
	var font := standings_list.get_theme_font("font")
	var px := standings_list.get_theme_font_size("font_size")
	var space := maxf(1.0, font.get_string_size(" ",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
	var used := font.get_string_size(prefix,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var gap := maxi(2,roundi((285.0-used)/space))
	standings_list.add_item(prefix + " ".repeat(gap) + result)


func _build_presentation() -> void:
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)
	move_child(_art, 0)
	var strong := bool(_settings().get("high_contrast",false))
	var bg := $Background as ColorRect
	bg.color = Color(ThemeFactory.BACKGROUND,0.94 if strong else 0.67)
	bg.draw.connect(_backlight.bind(bg))
	_survey.name = "Tracé"
	_survey.size_flags_horizontal = SIZE_EXPAND_FILL
	_survey.size_flags_stretch_ratio = 1.45
	_survey.mouse_filter = MOUSE_FILTER_IGNORE
	_classification.add_child(_survey)
	_classification.move_child(_survey,0)
	_survey.add_child(_route)
	_route.mouse_filter = MOUSE_FILTER_IGNORE
	_survey.resized.connect(_fit_route)
	_survey.hide()
	content_panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	podium_panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	podium.get_parent().add_child(_stage)
	podium.get_parent().move_child(_stage, 1)
	_toggle.custom_minimum_size.y = 56
	_toggle.pressed.connect(_switch_standings)
	_leaderboard.add_child(_toggle)
	_replay.text = "NEXUS TV" if recording_saved else "REVOIR ICI"
	_replay.tooltip_text = "Rediffusion enregistrée à l’accueil" if recording_saved else "Rediffusion disponible uniquement depuis ce podium"
	_replay.name = "Replay"
	_replay.pressed.connect(replay_requested.emit)
	_actions.add_child(_replay)
	_actions.move_child(_replay, menu_button.get_index())
	var big := _large()
	result_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	result_eyebrow.add_theme_font_size_override("font_size",29 if big else 25)
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	result_title.add_theme_font_override("font",ThemeFactory.SPEED)
	result_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_metrics.add_theme_constant_override("h_separation",0)
	_metrics.add_theme_constant_override("v_separation",2)
	for metric: PanelContainer in _metrics.get_children():
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color.BLACK if strong else Color(ThemeFactory.SURFACE,0.87)
		strip.border_width_top = 3 if metric.get_index()==0 else 1
		strip.border_color = ThemeFactory.YELLOW if metric.get_index()==0 else Color(ThemeFactory.MUTED,0.46)
		strip.set_content_margin_all(9)
		strip.content_margin_left = 22
		metric.add_theme_stylebox_override(&"panel", strip)
		var heading := metric.get_child(0).get_child(0) as Label
		var amount := metric.get_child(0).get_child(1) as Label
		for line: Label in [heading,amount]: line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		heading.add_theme_font_size_override("font_size",25 if big else 22)
		heading.add_theme_color_override("font_color",ThemeFactory.MUTED)
		amount.add_theme_color_override("font_color",ThemeFactory.YELLOW if metric.get_index()==0 else ThemeFactory.TEXT)
	result_summary.add_theme_color_override(&"font_color", ThemeFactory.TEXT)
	result_summary.add_theme_font_size_override(&"font_size", 28 if big else 25)
	podium_headline.add_theme_font_size_override(&"font_size", 27 if big else 24)
	podium_headline.add_theme_color_override(&"font_color", ThemeFactory.YELLOW)
	podium_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_board_title.add_theme_font_size_override("font_size",29 if big else 26)
	_board_title.add_theme_color_override("font_color",ThemeFactory.CYAN)
	ThemeFactory.instrument(championship_panel,ThemeFactory.CYAN,strong,16)
	_toggle.add_theme_font_size_override("font_size",25 if big else 23)
	standings_list.add_theme_font_size_override(&"font_size", 28 if big else 25)
	standings_list.add_theme_constant_override(&"v_separation", 13)
	standings_list.add_theme_constant_override(&"h_separation", 12)
	standings_list.add_theme_color_override(&"font_selected_color", ThemeFactory.YELLOW)
	standings_list.add_theme_color_override(&"guide_color", Color(ThemeFactory.MUTED,0.26))


func _backlight(bg: Control) -> void:
	var dark := ThemeFactory.BACKGROUND
	ThemeFactory.Lens.shade(bg,Rect2(0,0,bg.size.x,bg.size.y*0.4),dark,Color(dark,0))
	ThemeFactory.Lens.shade(bg,Rect2(0,bg.size.y*0.65,bg.size.x,bg.size.y*0.35),Color(dark,0),dark)


func _fit_route() -> void:
	var bounds := Vector2(970,680)
	var ratio := minf(_survey.size.x/bounds.x,_survey.size.y/bounds.y)
	_route.scale = Vector2.ONE * ratio
	_route.position = (_survey.size - bounds * ratio) * 0.5


func _switch_standings() -> void:
	if _series_visible:
		_series_visible = false
		_toggle.text = "VOIR LE CLASSEMENT GÉNÉRAL"
		_board_title.text = "CLASSEMENT   /   ÉCARTS"
		_populate_standings(int(_result.get("position", 0)), int(_result.get("total_racers", 8)))
	else:
		_populate_championship("grand_prix")
	standings_list.ensure_current_is_visible()


func _layout() -> void:
	var portrait := size.y > size.x
	var logical_width := 860.0 if portrait else 1760.0
	var logical_height := 1670.0 if portrait else 990.0
	var factor := minf(size.x / logical_width, size.y / logical_height)
	if factor <= 0.0:
		return
	_classification.vertical = portrait
	_actions.vertical = portrait
	_metrics.columns = 2 if portrait else 4
	podium_panel.custom_minimum_size = Vector2(0, 435 if portrait else 0)
	_leaderboard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_survey.custom_minimum_size.y = 420 if portrait else 0
	_leaderboard.custom_minimum_size.x = 0 if portrait else 556
	podium_panel.size_flags_stretch_ratio = 1.92
	for amount: Label in [position_value,time_value,best_value,reward_value]:
		var px := 46 if _large() else 40
		var font := amount.get_theme_font("font")
		while px>25 and font.get_string_size(amount.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>367: px-=1
		amount.add_theme_font_size_override("font_size",px)
	_actions.alignment = BoxContainer.ALIGNMENT_BEGIN
	_safe.scale = Vector2.ONE * factor
	_safe.size = Vector2(logical_width, logical_height)
	_safe.position = (size - Vector2(logical_width, logical_height) * factor) * 0.5
	result_title.add_theme_font_size_override(&"font_size", 40 if portrait and result_title.text.length() > 19 else 64)
	result_title.add_theme_color_override(&"font_color", ThemeFactory.YELLOW if result_title.text in ["CONVOI LIVRÉ", "ÉTAPE VALIDÉE", "RAID REMPORTÉ", "VICTOIRE", "NOUVEAU RECORD", "COUPE REMPORTÉE", "COURONNE DES HUIT MONDES", "CONTRAT VALIDÉ"] else Color.WHITE)
	for button: Button in [retry_button, next_button, menu_button, _replay]:
		button.custom_minimum_size = Vector2(320, 100 if portrait else 78)
		button.add_theme_font_size_override(&"font_size", 29 if _large() else 26)
		if button.theme_type_variation == &"PrimaryButton":
			button.add_theme_font_override("font",ThemeFactory.SPEED)


func _show_telemetry(dnf: bool, elapsed: float) -> void:
	# The selector knows the standard course only. Never substitute its
	# outline for a custom stage, variant or a point-to-point race.
	var circuit := String(_result.get("track_id",""))
	if not _result.has("special") and int(_result.get("variant",0)) == 0:
		for spec: Dictionary in GameDatabase.TRACKS:
			if spec.id == circuit:
				_survey.show()
				_route.watch(circuit,_settings())
				_route.set_process(ThemeFactory.motion_duration(_settings())>0)
				_fit_route()
				break
	standings_list.visible = false
	championship_panel.visible = true
	championship_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_title.visible = false
	championship_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	championship_summary.add_theme_font_size_override(&"font_size", 28)
	var lines := PackedStringArray(["CHRONOMÉTRAGE   /   HANGAR 08"])
	var laps := int(_result.get("laps_completed",0))
	if _survey.visible and not dnf and laps > 0 and elapsed > 0:
		lines.append("%d m    /    %d %s" % [roundi(_route.distance*laps),laps,"tour" if laps==1 else "tours"])
		if laps > 1:
			lines.append("Moyenne au tour     "+_format_time(elapsed/laps))
	else:
		lines.append("Temps total     " + time_value.text)
	var prior := float(_result.get("previous_record", 0.0))
	if prior > 0.0 and not dnf:
		lines.append("Ancienne référence    %s     •     %+.3f s" % [_format_time(prior), elapsed - prior])
	var sectors := String(_result.get("sector_summary", ""))
	if not sectors.is_empty():
		lines.append(("DERNIÈRES BALISES\n" if _result.has("special") else "DERNIER TOUR\n") + sectors)
	if bool(_result.get("ghost_saved", false)) and not dnf:
		lines.append("Fantôme enregistré")
	championship_summary.text = ("\n" if lines.size()>4 else "\n\n").join(lines)


func _play_entrance() -> void:
	if _entrance != null:
		_entrance.kill()
	content_panel.modulate = Color.WHITE
	var duration := ThemeFactory.motion_duration(_settings(), 0.28)
	if duration > 0.0:
		_entrance = create_tween()
		_entrance.tween_property(content_panel, "modulate:a", 1.0, duration).from(0.0)


func _championship_data() -> Dictionary:
	var value: Variant = _value(["championship", "series"], {})
	return Dictionary(value).duplicate(true) if value is Dictionary else {}


func _value(keys: Array[String], fallback: Variant) -> Variant:
	for key in keys:
		if _result.has(key):
			return _result[key]
	return fallback


func _dictionary_value(source: Variant, key: String, fallback: Variant) -> Variant:
	if source is Dictionary:
		var source_dictionary: Dictionary = source
		return source_dictionary.get(key, fallback)
	return fallback


func _mode_name(mode: String) -> String:
	match mode:
		"grand_prix": return "GRAND PRIX"
		"time_trial": return "CONTRE-LA-MONTRE"
		"elimination": return "ÉLIMINATION"
		_: return "COURSE RAPIDE"


func _ordinal(value: int) -> String:
	if value <= 0:
		return "--"
	return "1ER" if value == 1 else "%dE" % value


func _format_time(seconds: float) -> String:
	var minutes := floori(seconds / 60.0)
	var remainder := seconds - minutes * 60.0
	return "%02d:%06.3f" % [minutes, remainder]


func _settings() -> Dictionary:
	var save := get_node_or_null("/root/SaveSystem")
	if save == null:
		return {}
	var profile: Variant = save.get("profile")
	if profile is Dictionary:
		var profile_dictionary: Dictionary = profile
		var value: Variant = profile_dictionary.get("settings", {})
		return value if value is Dictionary else {}
	return {}
