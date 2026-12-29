class_name GameSessionService
extends Node
## Sanitizes race requests, commits results once, and owns Grand Prix state.

signal session_configured(config_data: Dictionary)
signal race_completed(result_data: Dictionary)
signal championship_changed(championship_data: Dictionary)

const Purse := preload("res://scripts/systems/race_purse.gd")
const Weekend := preload("res://scripts/data/race_weekend.gd")
const Salvage := preload("res://scripts/data/salvage.gd")
const MODES: Array[String] = ["quick", "time_trial", "elimination", "grand_prix"]
# Legacy wrapper for callers/tests. The authoritative list lives in
# GameDatabase.CHAMPIONSHIPS[command_cup].track_ids.
const GRAND_PRIX_TRACKS: Array[String] = ["foundry", "tempest", "glacier", "orbital"]
const MAX_RACERS := 8
const Book := preload("res://scripts/world/frontier_roadbook.gd")
const SpecialEcho := preload("res://scripts/race/frontier_echo.gd")
const Echo := preload("res://scripts/race/time_trial_echo.gd")
const DriveCondition := preload("res://scripts/race/drive_condition.gd")
const Variants := preload("res://scripts/data/track_variants.gd")
const DockRepair := preload("res://scripts/world/dock_repair.gd")
const K17 := preload("res://scripts/race/k17_contract.gd")
const Convoy := preload("res://scripts/systems/convoy.gd")
const Season := preload("res://scripts/systems/league_season.gd")

var config: Dictionary = {}
var last_result: Dictionary = {}
const RaceRules := preload("res://scripts/systems/race_rules.gd")
const Table := preload("res://scripts/systems/league_table.gd")
# RaceController owns a single active run. Both series survive switching
# modes and have independent slots in the same profile transaction.
var cup: Dictionary = {}
var raid: Dictionary = {}
var _in_raid := false
var championship: Dictionary:
	get: return raid if _in_raid else cup
	set(value):
		if _in_raid:
			raid = value
		else:
			cup = value
var _result_committed := false
var _pending_result: Dictionary = {}
var _pending_championship: Dictionary = {}
var _pending_championship_snapshot: Dictionary = {}
var _session_counter := 0
var _save_system_override: Node = null


func _ready() -> void:
	restore_championship()


func restore_championship() -> Dictionary:
	_in_raid = false
	raid = Dictionary(_profile().get("raid",{})).duplicate(true)
	championship = {}
	var save_system := _save_system()
	if save_system == null or not save_system.has_method(&"get_championship"):
		return {}
	var restored: Variant = save_system.call(&"get_championship")
	if not restored is Dictionary:
		return {}
	var restored_data: Dictionary = restored
	var round_index := int(restored_data.get("round_index", -1))
	var entrants: Variant = restored_data.get("entrants", [])
	var tracks: Variant = restored_data.get("tracks", [])
	if not bool(restored_data.get("active", false)):
		return {}
	if not tracks is Array or Array(tracks).is_empty() or round_index < 0 or round_index >= Array(tracks).size():
		return {}
	if not entrants is Array or Array(entrants).size() != MAX_RACERS:
		return {}
	championship = restored_data.duplicate(true)
	championship_changed.emit(championship.duplicate(true))
	return championship.duplicate(true)


func configure(request: Dictionary) -> Dictionary:
	var custom := request.has("special")
	if custom and not Book.valid_request(request):
		return {}
	if request.has("weekend"):
		var approved := Weekend.race_config(_profile().weekend,_profile())
		if approved.is_empty() or request.weekend!=approved.weekend: return {}
		request=approved
	var job_id := String(request.get("k17_id", ""))
	var convoy := {}
	if request.has("convoy_id"):
		if not job_id.is_empty() or request.get("mode", "quick") != "quick":
			return {}
		var service := _save_system() as SaveSystemService
		var id := String(request.convoy_id)
		var craft := String(request.get("category_chassis_id", _profile().get("selected_chassis", "biped")))
		if service == null or not request.get("risk", false) is bool or not service.lock_convoy(id, craft, request.get("risk", false)):
			return {}
		var state := Convoy.read(service.profile.convoy)
		convoy = Convoy.offers(state)[0]
		convoy["parts"] = Array(state.parts).duplicate()
		convoy["risk"] = state.risk
		convoy["spares"] = state.spares
		# Rebuild from the dispatch sheet. A request cannot grant hardware or change the grid.
		request = {
			"track_id": convoy.track, "category_chassis_id": craft, "division_id": _chassis_division(craft),
			"grid_policy": "mixed", "performance_class_id": "tuned", "laps": convoy.laps, "drive_damage": true,
			"seed": int(GameDatabase.get_track(convoy.track).seed) + int(state.clears) * 97,
		}
	if not job_id.is_empty():
		if not K17.unlocked(job_id, _profile()) or request.get("mode", "quick") != "quick":
			return {}
		# Build the loan vehicle from the contract, never from a previous grid.
		var job: Dictionary = K17.JOBS[job_id]
		request = {
			"track_id": job.track, "category_chassis_id": job.craft, "division_id": _chassis_division(job.craft),
			"performance_class_id": "stock", "laps": 2, "drive_damage": true,
		}
	var mode := String(request.get("mode", "quick"))
	if not mode in MODES:
		mode = "quick"
	var difficulty := String(request.get("difficulty", "pilot"))
	# Solo runs have no AI opposition. Ranking and rewards must not depend
	# on the difficulty remembered from the previous competitive race.
	if mode == "time_trial" or not GameDatabase.has_difficulty(difficulty):
		difficulty = "pilot"
	var track_id := String(request.get("track_id", "foundry"))
	if not GameDatabase.has_track(track_id):
		track_id = "foundry"

	var profile_data := _profile()
	if not convoy.is_empty():
		profile_data["selected_chassis"] = request.category_chassis_id
	var selected_chassis := String(profile_data.get("selected_chassis", "biped"))
	var category_chassis_id := String(request.get("category_chassis_id", selected_chassis))
	if not GameDatabase.has_chassis(category_chassis_id):
		category_chassis_id = selected_chassis
	var race_category := GameDatabase.get_race_category_for_chassis(category_chassis_id)
	var race_category_id := String(race_category.get("id", category_chassis_id))
	var player_division := _chassis_division(selected_chassis)
	var requested_division := String(request.get("division_id", player_division))
	var division_id := requested_division if not GameDatabase.get_division(requested_division).is_empty() else player_division
	var grid_policy := _sanitize_grid_policy(String(request.get("grid_policy", "division")))
	var ruleset_id := String(request.get("ruleset_id", "open_mixed" if grid_policy == "mixed" else "division_locked"))
	var ruleset := GameDatabase.get_ruleset(ruleset_id)
	var expects_mixed := grid_policy == "mixed"
	if ruleset.is_empty() or bool(ruleset.get("mixed_divisions", false)) != expects_mixed:
		ruleset_id = "open_mixed" if expects_mixed else "division_locked"
		ruleset = GameDatabase.get_ruleset(ruleset_id)
	var performance_class_id := String(request.get("performance_class_id", ruleset.get("performance_class_id", "tuned")))
	if GameDatabase.get_performance_class(performance_class_id).is_empty():
		performance_class_id = "tuned"

	if mode == "grand_prix":
		var series_id := String(request.get("championship_id",request.get("cup_id","")))
		_in_raid = series_id.begins_with("raid/")
		if _in_raid and GameDatabase.get_championship(series_id).is_empty():
			return {}
		if _in_raid and not request.get("new_championship",false) and championship.get("active",false) and series_id!=championship.championship_id:
			return {}
		if bool(request.get("new_championship", false)) or championship.is_empty() or not bool(championship.get("active", false)):
			if not _start_championship(request, difficulty, profile_data):
				config = {}
				return {}
		var gp_tracks: Array = championship.get("tracks", GRAND_PRIX_TRACKS)
		if gp_tracks.is_empty():
			return {}
		difficulty = String(championship.get("difficulty", difficulty))
		track_id = String(gp_tracks[clampi(int(championship.get("round_index", 0)), 0, gp_tracks.size() - 1)])
		division_id = String(championship.get("division_id", division_id))
		category_chassis_id = String(championship.get("category_chassis_id", selected_chassis))
		race_category = GameDatabase.get_race_category_for_chassis(category_chassis_id)
		race_category_id = String(race_category.get("id", category_chassis_id))
		grid_policy = _sanitize_grid_policy(String(championship.get("grid_policy", "division")))
		ruleset_id = String(championship.get("ruleset_id", "division_locked"))
		ruleset = GameDatabase.get_ruleset(ruleset_id)
		performance_class_id = String(championship.get("performance_class_id", "tuned"))

	var variant := 0
	# Frontier courses have their own route data and always run as a single stage.
	if track_id in Variants.ROUTES and mode in ["quick","time_trial"] and job_id.is_empty() and convoy.is_empty() and request.get("variant") is int:
		variant = clampi(int(request.variant),0,3)
	var track := Variants.spec(track_id,variant)
	var frontier := track.has("frontier")
	if frontier and mode != "quick" and not custom and not (mode=="grand_prix" and _in_raid):
		return {}
	var roam := frontier and mode=="quick" and bool(request.get("roam", false))
	var laps := clampi(int(request.get("laps", track.get("default_laps", 3))), 1, 9)
	# Championship standings are homologated for eight stable entrants. A
	# request-level racer_count may never desynchronise the race from its table.
	var racer_count := 1 if mode == "time_trial" else (MAX_RACERS if mode == "grand_prix" else clampi(int(request.get("racer_count", MAX_RACERS)), 2, MAX_RACERS))
	if frontier:
		laps = 1
		racer_count = 1 if roam or mode=="time_trial" else MAX_RACERS
	_session_counter += 1
	var session_seed := int(request.get("seed", int(track.get("seed", 1)) + _session_counter * 97))
	var roster: Array = Array(championship.get("entrants", [])).duplicate(true) if mode == "grand_prix" else _build_roster(profile_data, racer_count, division_id, grid_policy, session_seed, performance_class_id, category_chassis_id)
	if not job_id.is_empty():
		racer_count = 1
	if racer_count == 1 and roster.size() > 1:
		roster.resize(1)
	config = {
		"session_id": _session_counter,
		"mode": mode,
		"track_id": track_id,
		"difficulty": difficulty,
		"laps": laps,
		"racer_count": racer_count,
		"items_enabled": mode != "time_trial" and bool(ruleset.get("items_enabled", true)),
		"show_ghost": mode == "time_trial" and bool(request.get("show_ghost", true)),
		"drive_damage": DriveCondition.allowed(mode) and bool(request.get("drive_damage", false)),
		"division_id": division_id,
		"race_category_id": race_category_id,
		"category_chassis_id": category_chassis_id,
		"grid_policy": grid_policy,
		"mixed_divisions": grid_policy == "mixed",
		"ruleset_id": ruleset_id,
		"performance_class_id": performance_class_id,
		"championship_id": String(championship.get("championship_id", "")) if mode == "grand_prix" else "",
		"cup_id": String(championship.get("championship_id", "")) if mode == "grand_prix" else "",
		"roster": roster,
		"camera_view": _camera_view(profile_data),
		"elimination_interval": clampf(float(request.get("elimination_interval", 32.0)), 15.0, 90.0) if mode == "elimination" else 0.0,
		"time_limit": clampf(float(request.get("time_limit", 900.0)), 60.0, 1800.0),
		"seed": session_seed,
	}
	config["variant"] = variant
	config["track_name"] = track.name
	if mode == "time_trial" and not custom:
		config["trial_target"] = Purse.target(track_id, roster[0].chassis_id, laps, variant)
	config["record_key"] = Echo.bracket(config, profile_data)
	if frontier:
		config["roam"] = roam
		var visit: Variant = request.get("visit",-1)
		var order: Variant = request.get("mail","")
		var zone: String = GameDatabase.Atlas.ROUTES[track_id][0]
		if not roam and mode=="quick" and not custom and GameDatabase.Atlas.bearing_valid(track_id,request.get("bearing")):
			config["bearing"]=request.bearing
		if roam and order is String and not GameDatabase.Atlas.mail_item(zone,order).is_empty():
			config["mail"]=order
		elif roam and request.get("escort") is String and request.escort==zone and track_id==GameDatabase.Atlas.FREIGHT[zone].start:
			config["escort"]=zone
		elif roam and request.get("observation","")==zone:
			config["observation"]=zone
		elif roam and request.get("chapter","")==zone:
			config["chapter"]=zone
		elif roam and GameDatabase.Atlas.waypoint_allowed(visit):
			config["visit"] = int(visit)
		config["items_enabled"] = false
		config["drive_damage"] = false
		config["record_key"] = "" if roam else Echo.bracket(config, profile_data) + GameDatabase.Atlas.timing_suffix(track_id)
		if custom:
			config["special"] = request.special
			if request.get("book_slot") is int:
				config["book_slot"] = clampi(int(request.book_slot),0,Book.SLOTS-1)
			config["record_key"] = Book.key(config, bool(Dictionary(profile_data.get("settings",{})).get("reduced_motion",false)))
			config["track_name"] = Book.title(track_id,request.special)
	if not frontier and mode=="quick" and job_id.is_empty() and convoy.is_empty() and roster[0].chassis_id==profile_data.selected_chassis:
		var heritage := Salvage.decorate(roster,profile_data)
		if heritage!="": config.record_key+="+relic"+heritage
	if request.has("weekend"):
		config.weekend=request.weekend
		Weekend.assign(profile_data.weekend,roster)
		config.record_key=""
	if mode=="grand_prix" and frontier:
		config["raid"] = GameDatabase.Atlas.raid_key(championship.championship_id)
		config["stage"] = int(championship.round_index)+1
	elif mode == "grand_prix":
		var dossier := Season.briefing(profile_data.get("season", {}), championship)
		if not dossier.is_empty():
			config["season"] = dossier
	if not convoy.is_empty():
		config["convoy"] = convoy
		config["record_key"] = ""
		config["items_enabled"] = convoy.objective in ["contact", "duel", "final", "podium"]
		_seed_convoy_pilot(roster, convoy.pilot)
	if not job_id.is_empty():
		config["k17_id"] = job_id
		config["items_enabled"] = false
		config["record_key"] = ""
	_result_committed = false
	_clear_pending_persistence()
	last_result = {}
	session_configured.emit(config.duplicate(true))
	return config.duplicate(true)


func _seed_convoy_pilot(roster: Array, pilot_id: String) -> void:
	if roster.any(func(slot: Dictionary) -> bool: return slot.id == pilot_id):
		return
	var driver := GameDatabase.get_pilot(pilot_id)
	var slot: Dictionary = roster.back()
	slot.merge({"id": pilot_id, "pilot_id": pilot_id, "racer_id": pilot_id,
		"name": driver.callsign, "paint": Color(driver.paint).to_html(false).to_upper()}, true)


func current_config() -> Dictionary:
	return config.duplicate(true)


func complete_race(raw_result: Dictionary) -> Dictionary:
	if config.get("roam", false):
		return {}
	if _result_committed:
		return last_result.duplicate(true)
	if config.is_empty():
		configure({})

	var dnf := bool(raw_result.get("dnf", false))
	var eliminated := bool(raw_result.get("eliminated", false))
	var finished := bool(raw_result.get("finished", false)) and not dnf and not eliminated
	var elapsed := maxf(0.0, float(raw_result.get("elapsed", 0.0)))
	var position := clampi(int(raw_result.get("position", config.get("racer_count", MAX_RACERS))), 1, int(config.get("racer_count", MAX_RACERS)))
	var laps_completed := clampi(int(raw_result.get("laps_completed", 0)), 0, int(config.get("laps", 3)))
	var mode := String(config.get("mode", "quick"))
	var track_id := String(config.get("track_id", "foundry"))
	var track := Variants.spec(track_id,int(config.get("variant",0)))
	var racer_count := int(config.get("racer_count", MAX_RACERS))
	var save_system := _save_system()
	var purse := Purse.quote(track_id, config.roster[0].chassis_id, config.laps, mode, config.difficulty, position, int(config.get("variant",0)))
	var pays := finished and elapsed > 0.0
	var bonus := int(purse.bonus) if pays and roundi(elapsed * 1000.0) <= roundi(purse.target * 1000.0) else 0
	var result := {
		"session_id": int(config.get("session_id", 0)),
		"mode": mode,
		"track_id": track_id,
		"difficulty": String(config.get("difficulty", "pilot")),
		"track_name": String(track.get("name", track_id)),
		"racer_count": racer_count,
		"total_racers": racer_count,
		"finished": finished,
		"dnf": not finished,
		"eliminated": eliminated,
		"reason": String(raw_result.get("reason", "finished" if finished else "dnf")),
		"position": position,
		"elapsed": elapsed,
		"laps_completed": laps_completed,
		"reward": int(purse.base) + bonus if pays else 0,
		"record_valid": pays,
		"classification": _sanitize_classification(raw_result.get("classification", [])),
		"dock_repair": DockRepair.capture(raw_result, config),
		"variant": int(config.get("variant",0)),
		"debrief": raw_result.get("debrief",{}),
		"disputes": raw_result.get("disputes",[]),
	}
	if mode == "time_trial" and not config.has("special"):
		result["trial_target"] = purse.target
		result["trial_bonus"] = bonus
	if track.has("frontier"):
		result["frontier"] = track.frontier
		if config.has("raid"):
			result["raid"] = config.raid
		result["badges"] = 0 if not finished else 3 if position == 1 else 2 if position <= 3 else 1
		result["gates"] = maxi(int(raw_result.get("gate",1))-1,0)
		result["metres"] = float(raw_result.get("travelled",0.0))
		if GameDatabase.Atlas.delta(config.track_id) and not config.has("special"):
			result["choices"] = int(raw_result.get("choices",0)) & 7
	if config.get("drive_damage", false):
		var loss: Vector2 = raw_result.get("drive_peak_loss", Vector2.ZERO)
		result["drive_peak_loss"] = loss.clamp(Vector2.ZERO, Vector2.ONE)
		result["drive_repairs"] = maxi(0, int(raw_result.get("drive_repairs", 0)))
	result.pit_stops=maxi(0,int(raw_result.get("pit_stops",0)))
	result.pit_seconds=maxf(0,float(raw_result.get("pit_seconds",0)))
	if config.has("weekend"):
		result.weekend=config.weekend
		result.sponsor_bonus=Weekend.reward(_profile().weekend,result)
		result.reward+=result.sponsor_bonus
		result.record_valid=false
	if config.has("k17_id"):
		var job_id := String(config.k17_id)
		var report: Dictionary = raw_result.get("k17_report", {})
		var passed := finished and laps_completed == int(config.laps) and elapsed > 0.0 and bool(report.get("success", false))
		result["k17_id"] = job_id
		result["k17_report"] = report.duplicate(true)
		result["k17_success"] = passed
		result["reward"] = int(K17.JOBS[job_id].credits) if passed and int(_profile().get("k17_completed", 0)) == K17.IDS.find(job_id) else 0
		result["record_valid"] = false
	if config.has("convoy"):
		result["convoy_id"] = config.convoy.id
		result["convoy_hits"] = int(raw_result.get("convoy_hits", -1))
		result["convoy_gates"] = int(raw_result.get("convoy_gates", 0))
		var receipt := Convoy.score(Convoy.read(_profile().get("convoy")), result)
		result["convoy_report"] = receipt
		result["reward"] = int(receipt.get("reward", 0))
		result["record_valid"] = false
	if config.has("special"):
		result["special"] = config.special
		result["track_name"] = config.track_name
		result["reward"] = 0
		result.erase("badges")
		result.erase("dock_repair")
		result["record_valid"] = finished and laps_completed==1 and elapsed>=1.0 and elapsed<=1800.0 and result.gates==String(config.special).length()-1
	_apply_record_contract(result, save_system)
	var echo: Variant = raw_result.get("echo")
	if mode == "time_trial" and result.record_valid and (SpecialEcho.valid_run(echo,config.record_key) if config.has("special") else Echo._valid(echo,String(config.record_key))):
		var data: Dictionary = echo
		if absf(float(data.ticks) / Echo.HZ - elapsed) < 0.0001:
			result["sector_summary"] = SpecialEcho.gate_summary(data) if config.has("special") else Echo.summary(data)
			if result.new_record:
				result["echo"] = data

	var championship_snapshot := championship.duplicate(true)
	var championship_applied := true

	if mode == "grand_prix":
		championship_applied = _apply_championship_result(result)
		if championship_applied:
			var championship_result := _championship_result()
			result["championship"] = championship_result
			result["round"] = int(championship_result.get("round", 1))
			result["total_rounds"] = int(championship_result.get("total_rounds", _championship_tracks().size()))
			result["championship_standings"] = championship_result.get("standings", [])
			result["championship_complete"] = bool(championship_result.get("complete", false))
			result["can_continue"] = bool(championship_result.get("can_continue", false))
			if config.has("raid") and result.championship_won:
				var trophies: Dictionary = _profile().get("raid_titles",{})
				result["raid_prize"] = "" if trophies.has(config.raid) else GameDatabase.Atlas.RAIDS[config.raid].prize
			if config.has("season"):
				result["season"] = Season.score(_profile().season, championship_snapshot, result)

	if not championship_applied:
		championship = championship_snapshot
		_clear_pending_persistence()
		var invalid_result := _persistence_failure_result(result, false)
		invalid_result["save_error_message"] = "Le championnat n’est plus disponible. Retournez au paddock."
		_result_committed = false
		last_result = invalid_result.duplicate(true)
		return invalid_result.duplicate(true)

	var candidate_championship := championship.duplicate(true)
	var persistence_ok := false
	if save_system == null:
		# Detached sessions are intentionally in-memory for deterministic unit tests.
		persistence_ok = not is_inside_tree()
	elif save_system.has_method(&"record_race_result"):
		persistence_ok = bool(save_system.call(&"record_race_result", result.duplicate(true)))
	if not persistence_ok:
		_pending_result = result.duplicate(true)
		_pending_championship = candidate_championship
		_pending_championship_snapshot = championship_snapshot
		championship = championship_snapshot
		var failed_result := _persistence_failure_result(result, true)
		_result_committed = false
		last_result = failed_result.duplicate(true)
		return failed_result.duplicate(true)

	return _finalize_persisted_result(result)


func retry_result_persistence() -> Dictionary:
	if _result_committed:
		return last_result.duplicate(true)
	if _pending_result.is_empty():
		return last_result.duplicate(true)

	var save_system := _save_system()
	var persistence_ok := false
	if save_system == null:
		persistence_ok = not is_inside_tree()
	elif save_system.has_method(&"record_race_result"):
		persistence_ok = bool(save_system.call(&"record_race_result", _pending_result.duplicate(true)))
	if not persistence_ok:
		championship = _pending_championship_snapshot.duplicate(true)
		var failed_result := _persistence_failure_result(_pending_result, true)
		last_result = failed_result.duplicate(true)
		return failed_result.duplicate(true)

	championship = _pending_championship.duplicate(true)
	return _finalize_persisted_result(_pending_result.duplicate(true))


func has_pending_persistence() -> bool:
	return not _pending_result.is_empty() and not _result_committed


func _persistence_failure_result(candidate: Dictionary, retry_available: bool) -> Dictionary:
	var failure := candidate.duplicate(true)
	failure["persisted"] = false
	failure["save_failed"] = true
	failure.erase("echo")
	failure.erase("season")
	failure.erase("raid_prize")
	failure.erase("badges")
	failure.erase("convoy_report")
	failure.erase("sponsor_bonus")
	failure["result_homologated"] = false
	failure["persistence_retry_available"] = retry_available
	failure["save_error_message"] = "Progression non enregistrée. Réessayez la sauvegarde avant de quitter."
	failure["reward"] = 0
	failure.erase("trial_bonus")
	if failure.has("k17_id"):
		failure["k17_success"] = false
	failure["new_record"] = false
	failure["record"] = false
	failure["best_time"] = float(failure.get("previous_record", 0.0))
	failure["record_time"] = failure["best_time"]
	if String(failure.get("mode", "quick")) == "grand_prix":
		var restored := _championship_result() if not championship.is_empty() else {}
		if not restored.is_empty():
			restored["complete"] = false
			restored["championship_complete"] = false
			restored["can_continue"] = false
			restored["champion_id"] = ""
		failure["championship"] = restored
		failure["round"] = int(restored.get("round", 0))
		failure["total_rounds"] = int(restored.get("total_rounds", 0))
		failure["championship_standings"] = restored.get("standings", [])
		failure["championship_complete"] = false
		failure["championship_won"] = false
		failure["championship_points"] = 0
		failure["points"] = 0
		failure["can_continue"] = false
	return failure


func _finalize_persisted_result(candidate: Dictionary) -> Dictionary:
	var result := candidate.duplicate(true)
	if result.has("season"):
		result["reward"] += int(result.season.bonus)
	if result.has("echo"):
		var saved: Dictionary = _profile().get("special_ghosts" if result.has("special") else "echoes", {})
		result["ghost_saved"] = saved.get(result.record_key) == result.echo
		result.erase("echo")
	result["persisted"] = true
	result["save_failed"] = false
	result["result_homologated"] = true
	result["persistence_retry_available"] = false
	_result_committed = true
	last_result = result.duplicate(true)
	_clear_pending_persistence()
	if String(result.get("mode", "quick")) == "grand_prix":
		championship_changed.emit(championship.duplicate(true))
	race_completed.emit(result.duplicate(true))
	return result.duplicate(true)


func _clear_pending_persistence() -> void:
	_pending_result = {}
	_pending_championship = {}
	_pending_championship_snapshot = {}


func abort_race(reason: String = "abandoned") -> Dictionary:
	# Leave the current championship stage unscored. The grid was saved
	# before the start. Only an official finish/DNF can advance the table.
	if config.get("mode")=="grand_prix" and reason=="abandoned":
		return {}
	return complete_race({
		"finished": false,
		"dnf": true,
		"reason": reason,
		"position": int(config.get("racer_count", MAX_RACERS)),
		"elapsed": 0.0,
		"laps_completed": 0,
	})


func start_next_championship_round() -> Dictionary:
	if championship.is_empty() or not bool(championship.get("active", false)):
		return {}
	return configure({
		"mode": "grand_prix",
		"difficulty": String(championship.get("difficulty", "pilot")),
		"championship_id": String(championship.get("championship_id", "command_cup")),
		"new_championship": false,
	})


func start_next_grand_prix_round() -> Dictionary:
	# Compatibility wrapper for v2 callers.
	return start_next_championship_round()


func abandon_championship() -> bool:
	if championship.is_empty():
		return true
	var snapshot := championship.duplicate(true)
	championship["active"] = false
	championship["abandoned"] = true
	if not _persist_championship():
		championship = snapshot
		return false
	championship_changed.emit(championship.duplicate(true))
	return true


func _start_championship(request: Dictionary, difficulty: String, profile_data: Dictionary = {}) -> bool:
	if profile_data.is_empty():
		profile_data = _profile()
	var championship_id := String(request.get("championship_id", request.get("cup_id", "command_cup")))
	var definition := GameDatabase.get_championship(championship_id)
	if definition.is_empty():
		championship_id = "command_cup"
		definition = GameDatabase.get_championship(championship_id)
	var stats_value: Variant = profile_data.get("stats", {})
	var profile_stats: Dictionary = stats_value if stats_value is Dictionary else {}
	var access := GameDatabase.championship_access(championship_id, profile_stats, {})
	if not bool(access.get("available", false)):
		return false

	var tracks: Array = Array(definition.get("track_ids", GRAND_PRIX_TRACKS)).duplicate()
	var mixed_divisions := bool(definition.get("mixed_divisions", false))
	var grid_policy := "mixed" if mixed_divisions else "division"
	var division_id := String(definition.get("division_id", ""))
	var category_chassis_id := String(definition.get("category_chassis_id", profile_data.get("selected_chassis", "biped")))
	if not GameDatabase.has_chassis(category_chassis_id):
		category_chassis_id = String(profile_data.get("selected_chassis", "biped"))
	if division_id.is_empty():
		division_id = _chassis_division(String(profile_data.get("selected_chassis", "biped")))
	var ruleset_id := String(definition.get("ruleset_id", "open_mixed" if mixed_divisions else "division_locked"))
	var performance_class_id := String(definition.get("performance_class_id", "tuned"))
	var roster_seed := int(request.get("seed", championship_id.hash()))
	var entrants := _build_roster(profile_data, MAX_RACERS, division_id, grid_policy, roster_seed, performance_class_id, category_chassis_id)
	if not definition.has("raid"):
		Season.seed_rival(profile_data.get("season", {}), entrants, championship_id == "nexus_open")
	for entrant_index in range(entrants.size()):
		var entrant: Dictionary = entrants[entrant_index]
		entrant["points"] = 0
		entrant["finishes"] = []
		entrants[entrant_index] = entrant
	var championship_snapshot := championship.duplicate(true)
	championship = {
		"active": true,
		"abandoned": false,
		"championship_id": championship_id,
		"cup_id": championship_id,
		"name": String(definition.get("name", championship_id)),
		"difficulty": difficulty,
		"division_id": division_id,
		"race_category_id": String(GameDatabase.get_race_category_for_chassis(category_chassis_id).get("id", category_chassis_id)),
		"category_chassis_id": category_chassis_id,
		"ruleset_id": ruleset_id,
		"grid_policy": grid_policy,
		"mixed_divisions": mixed_divisions,
		"performance_class_id": performance_class_id,
		"round_index": 0,
		"tracks": tracks,
		"completed_tracks": [],
		"entrants": entrants,
		"champion_id": "",
	}
	if definition.has("raid"):
		championship["raid"] = definition.raid
	if not _persist_championship():
		championship = championship_snapshot
		return false
	championship_changed.emit(championship.duplicate(true))

	return true

func _apply_championship_result(result: Dictionary) -> bool:
	if championship.is_empty():
		if not _start_championship(config, String(config.get("difficulty", "pilot"))):
			return false
	var entrants: Array = championship.get("entrants", [])
	var classification: Array = result.get("classification", [])
	if classification.is_empty():
		classification = _fallback_classification(int(result.get("position", MAX_RACERS)))
		if config.has("season"):
			result["classification"] = classification
	result["championship_won"] = false
	var player_points := Table.score(entrants,classification,int(championship.get("round_index",0)),bool(result.get("dnf",false)))
	championship["entrants"] = entrants
	result["points"] = player_points
	result["championship_points"] = player_points
	var completed_tracks: Array = championship.get("completed_tracks", [])
	completed_tracks.append(String(config.get("track_id", "foundry")))
	championship["completed_tracks"] = completed_tracks
	championship["round_index"] = int(championship.get("round_index", 0)) + 1
	if int(championship["round_index"]) >= _championship_tracks().size():
		championship["active"] = false
		var sorted_entrants := Table.ordered(entrants)
		var champion_id := ""
		if not sorted_entrants.is_empty():
			var champion: Dictionary = sorted_entrants[0]
			champion_id = String(champion.get("id", ""))
		championship["champion_id"] = champion_id
		result["championship_won"] = champion_id == "player"
	return true


func _apply_record_contract(result: Dictionary, save_system: Node) -> void:
	var record_valid := bool(result.get("record_valid", false))
	var elapsed := float(result.get("elapsed", 0.0))
	var key := String(config.get("record_key", ""))
	result["record_key"] = key
	var previous_record := 0.0
	if save_system != null:
		var profile_value: Variant = save_system.get("profile")
		if profile_value is Dictionary:
			var profile_data: Dictionary = profile_value
			previous_record = Book.best(profile_data,key) if config.has("special") else Echo.best(profile_data, key)

	var new_record := record_valid and elapsed > 0.0 and (previous_record <= 0.0 or elapsed < previous_record)
	var best_time := elapsed if new_record else previous_record
	result["previous_record"] = previous_record
	result["new_record"] = new_record
	result["record"] = new_record
	result["best_time"] = best_time
	result["record_time"] = best_time


func _championship_result() -> Dictionary:
	var output := championship.duplicate(true)
	var total_rounds := _championship_tracks().size()
	var completed_rounds := clampi(int(championship.get("round_index", 0)), 0, total_rounds)
	var complete := completed_rounds >= total_rounds and not bool(championship.get("active", false)) and not bool(championship.get("abandoned", false))
	var entrants: Array = championship.get("entrants", [])
	var sorted_entrants := Table.ordered(entrants)
	var standings: Array[Dictionary] = []
	for index in range(sorted_entrants.size()):
		var entrant: Dictionary = sorted_entrants[index]
		var entrant_id := String(entrant.get("id", ""))
		var entrant_name := String(entrant.get("name", "PILOTE"))
		standings.append({
			"racer_id": entrant_id,
			"id": entrant_id,
			"pilot": entrant_name,
			"name": entrant_name,
			"points": maxi(0, int(entrant.get("points", 0))),
			"finishes": Array(entrant.get("finishes",[])).duplicate(),
			"position": index + 1,
			"player": entrant_id == "player",
		})
	output["round"] = clampi(completed_rounds, 1, total_rounds)
	output["total_rounds"] = total_rounds
	output["standings"] = standings
	output["complete"] = complete
	output["championship_complete"] = complete
	output["can_continue"] = bool(championship.get("active", false)) and completed_rounds < total_rounds
	return output


func _championship_tracks() -> Array:
	var tracks: Variant = championship.get("tracks", GRAND_PRIX_TRACKS)
	return tracks if tracks is Array and not Array(tracks).is_empty() else GRAND_PRIX_TRACKS


func _profile() -> Dictionary:
	var save_system := _save_system()
	if save_system != null:
		var profile_value: Variant = save_system.get("profile")
		if profile_value is Dictionary:
			return Dictionary(profile_value).duplicate(true)
	return {"selected_chassis": "biped", "pilot_name": "PILOTE 01", "paints": {}, "loadouts": {}, "settings": {"camera_view": "tps"}}


func _camera_view(profile_data: Dictionary) -> String:
	var settings: Dictionary = profile_data.get("settings", {}) if profile_data.get("settings", {}) is Dictionary else {}
	var value := String(settings.get("camera_view", "tps"))
	return value if value in ["tps", "fps"] else "tps"


func _sanitize_grid_policy(value: String) -> String:
	# Mixed divisions are never inferred from malformed input.
	return "mixed" if value == "mixed" else "division"


func _chassis_division(chassis_id: String) -> String:
	var division_id := String(GameDatabase.get_chassis(chassis_id).get("division_id", "command"))
	return division_id if not GameDatabase.get_division(division_id).is_empty() else "command"


func _build_roster(profile_data: Dictionary, racer_count: int, division_id: String, grid_policy: String, seed_value: int, performance_class_id: String = "tuned", category_chassis_id: String = "") -> Array[Dictionary]:
	var all_chassis := GameDatabase.get_all_chassis()
	var selected_id := String(profile_data.get("selected_chassis", "biped"))
	if category_chassis_id.is_empty() or not GameDatabase.has_chassis(category_chassis_id):
		category_chassis_id = selected_id
	var pool: Array[Dictionary] = []
	if grid_policy == "mixed":
		pool.assign(all_chassis)
	else:
		pool.append(GameDatabase.get_chassis(category_chassis_id))
	if pool.is_empty():
		pool = [GameDatabase.get_chassis("biped")]
	if grid_policy == "division" and selected_id != category_chassis_id:
		selected_id = category_chassis_id
	var paints: Dictionary = profile_data.get("paints", {}) if profile_data.get("paints", {}) is Dictionary else {}
	var preview := RaceRules.report(profile_data,selected_id,performance_class_id)
	var pilots := GameDatabase.get_all_pilots()
	var roster: Array[Dictionary] = []
	for index in range(clampi(racer_count, 1, MAX_RACERS)):
		var is_player := index == 0
		var chassis: Dictionary = GameDatabase.get_chassis(selected_id) if is_player else pool[(index + abs(seed_value)) % pool.size()]
		var chassis_id := String(chassis.get("id", "biped"))
		var category := GameDatabase.get_race_category_for_chassis(chassis_id)
		var locomotion_id := String(preview.locomotion_id) if is_player else _roster_locomotion(chassis, index + abs(seed_value), performance_class_id)
		var pilot: Dictionary = pilots[(index - 1 + abs(seed_value)) % pilots.size()] if not is_player else {}
		var racer_id := "player" if is_player else String(pilot.get("id", "rival_%02d" % index))
		var loadout: Dictionary = preview.loadout if is_player else _variant_loadout(index + abs(seed_value), chassis_id, performance_class_id)
		if not is_player:
			var mount := LocomotionCatalog.get_configuration(locomotion_id)
			loadout = RaceRules.modules(loadout,chassis_id,performance_class_id,int(mount.get("power_draw",0)))
		var paint := String(paints.get(chassis_id, chassis.get("paint", "#5EE7FF"))) if is_player else String(pilot.get("paint", chassis.get("paint", "#5EE7FF")))
		if not Color.html_is_valid(paint):
			paint = String(chassis.get("paint", "#5EE7FF"))
		roster.append({
			"id": racer_id, "racer_id": racer_id,
			"name": String(profile_data.get("pilot_name", "PILOTE 01")) if is_player else String(pilot.get("callsign", pilot.get("name", "RIVAL"))),
			"pilot_id": "player" if is_player else String(pilot.get("id", racer_id)),
			"chassis_id": chassis_id,
			"division_id": _chassis_division(chassis_id),
			"race_category_id": String(category.get("id", chassis_id)),
			"locomotion_id": locomotion_id,
			"paint": Color(paint).to_html(false).to_upper(),
			"loadout": loadout,
			"module_variant": String(loadout.get("core", "core_balanced")),
			"points": 0,
		})
	return roster


func _roster_locomotion(chassis: Dictionary, variant_seed: int, performance_class_id: String) -> String:
	var chassis_id := String(chassis.get("id","biped"))
	var configurations := LocomotionCatalog.get_configurations_for_chassis(chassis_id)
	var performance_class := GameDatabase.get_performance_class(performance_class_id)
	var allowed: Array[Dictionary] = []
	for configuration: Dictionary in configurations:
		if LocomotionCatalog.is_configuration_allowed_for_class(configuration, performance_class):
			allowed.append(configuration)
	if allowed.is_empty():
		return LocomotionCatalog.get_default_configuration_id(chassis_id)
	return String(allowed[posmod(variant_seed, allowed.size())].get("id", LocomotionCatalog.get_default_configuration_id(chassis_id)))


func _default_loadout(chassis_id: String = "") -> Dictionary:
	return RaceRules.defaults(chassis_id)


func _variant_loadout(variant_index: int, chassis_id: String = "", performance_class_id: String = "tuned") -> Dictionary:
	var performance_class := GameDatabase.get_performance_class(performance_class_id)
	if String(performance_class.get("module_policy", "all")) == "defaults_only":
		return _default_loadout(chassis_id)
	var output: Dictionary = {}
	var division_id := String(GameDatabase.get_chassis(chassis_id).get("division_id", ""))
	var max_tier := int(performance_class.get("max_module_tier", 1))
	var slot_index := 0
	for slot: Dictionary in GameDatabase.MODULE_SLOTS:
		var candidates: Array[Dictionary] = []
		for option: Dictionary in slot.get("options", []):
			var module_id := String(option.get("id", ""))
			if int(option.get("tier", 0)) <= max_tier and GameDatabase.is_module_allowed_for_division(module_id, division_id):
				candidates.append(option)
		if not candidates.is_empty():
			var selected_index := posmod(variant_index + slot_index * 2, candidates.size())
			output[String(slot.get("id", ""))] = String(candidates[selected_index].get("id", slot.get("default_option_id", "")))
		slot_index += 1
	return output


func _persist_championship() -> bool:
	var save_system := _save_system()
	if save_system == null:
		return not is_inside_tree()
	if _in_raid:
		return save_system.has_method(&"save_raid") and bool(save_system.call(&"save_raid",championship.duplicate(true)))
	if bool(championship.get("active", false)):
		if not save_system.has_method(&"save_championship"):
			return false
		return bool(save_system.call(&"save_championship", championship.duplicate(true)))
	if not save_system.has_method(&"clear_championship"):
		return false
	return bool(save_system.call(&"clear_championship"))


func _save_system() -> Node:
	if _save_system_override != null and is_instance_valid(_save_system_override):
		return _save_system_override
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/SaveSystem")


func _fallback_classification(player_position: int) -> Array[Dictionary]:
	var ai_ids: Array[String] = []
	for entrant: Dictionary in championship.get("entrants", []):
		var entrant_id := String(entrant.get("id", ""))
		if entrant_id != "player":
			ai_ids.append(entrant_id)
	var output: Array[Dictionary] = []
	var ai_index := 0
	for rank in range(MAX_RACERS):
		if rank == clampi(player_position - 1, 0, MAX_RACERS - 1):
			output.append({"racer_id": "player", "position": rank + 1})
		elif ai_index < ai_ids.size():
			output.append({"racer_id": ai_ids[ai_index], "position": rank + 1})
			ai_index += 1
	return output


func _sanitize_classification(value: Variant) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	if not value is Array:
		return output
	var seen: Dictionary = {}
	for raw_entry: Variant in value:
		if not raw_entry is Dictionary:
			continue
		var entry: Dictionary = raw_entry
		var racer_id := String(entry.get("racer_id", entry.get("id", "")))
		if racer_id.is_empty() or seen.has(racer_id):
			continue
		seen[racer_id] = true
		var display_name := String(entry.get("display_name", entry.get("name", entry.get("pilot", racer_id))))
		var finish_time := maxf(0.0, float(entry.get("finish_time", 0.0)))
		if finish_time <= 0.0:
			finish_time = maxf(0.0, float(entry.get("elapsed", 0.0)))
		var delta_text := String(entry.get("delta", entry.get("gap", "")))
		output.append({
			"racer_id": racer_id,
			"name": display_name,
			"pilot": display_name,
			"player": racer_id == "player" or bool(entry.get("player", false)),
			"chassis_id": String(entry.get("chassis_id", "")),
			"division_id": String(entry.get("division_id", "")),
			"delta": delta_text,
			"gap": delta_text,
			"position": output.size() + 1,
			"armor_ratio": clampf(float(entry.get("armor_ratio",1.0)),0.0,1.0) if typeof(entry.get("armor_ratio")) in [TYPE_FLOAT,TYPE_INT] else 1.0,
			"elapsed": finish_time,
			"finish_time": finish_time,
			"finished": bool(entry.get("finished", false)),
			"classified": bool(entry.get("classified", entry.get("finished", false))),
			"dnf": bool(entry.get("dnf", entry.get("did_not_finish", false))),
			"eliminated": bool(entry.get("eliminated", false)),
		})
	return output
