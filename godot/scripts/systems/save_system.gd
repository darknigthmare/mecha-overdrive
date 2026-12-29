class_name SaveSystemService
extends Node
const RaceRules := preload("res://scripts/systems/race_rules.gd")
const Fleet := preload("res://scripts/data/ship_fleet.gd")
const TownData := preload("res://scripts/data/town_life.gd")
const Salvage := preload("res://scripts/data/salvage.gd")
const Weekend := preload("res://scripts/data/race_weekend.gd")
const Team := preload("res://scripts/data/dock_team.gd")
const Run := preload("res://scripts/race/paddock_run.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Repair := preload("res://scripts/world/dock_repair.gd")
const Workshop := preload("res://scripts/data/workshop_style.gd")
## Versioned, defensive profile persistence for MECHA OVERDRIVE.
##
## Every public mutation validates its input, writes through a temporary file,
## and emits an immutable profile copy. Race records are accepted only for a
## genuinely finished run; a DNF may count as a race but can never set a record.

signal profile_loaded(profile_data: Dictionary)
signal profile_changed(profile_data: Dictionary)
signal save_failed(message: String)

const Bindings := preload("res://scripts/input/pilot_bindings.gd")
const SAVE_VERSION := 6
const Wind := preload("res://scripts/data/wind_wells.gd")
const Survey := preload("res://scripts/data/migration.gd")
const Gates := preload("res://scripts/data/frontier_gates.gd")
const Book := preload("res://scripts/world/frontier_roadbook.gd")
const SpecialEcho := preload("res://scripts/race/frontier_echo.gd")
const Echo := preload("res://scripts/race/time_trial_echo.gd")
const RenderQuality := preload("res://scripts/visual/render_quality.gd")
const SUN_PHASES := ["cycle", "day", "sunset", "night"]
const K17 := preload("res://scripts/race/k17_contract.gd")
const Table := preload("res://scripts/systems/league_table.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Convoy := preload("res://scripts/systems/convoy.gd")
const Season := preload("res://scripts/systems/league_season.gd")
const CHAMPIONSHIP_SCHEMA_VERSION := 4
const CHAMPIONSHIP_CANONICAL_RULES_VERSION := 3
const LEGACY_DIVISION_CHAMPIONSHIP_IDS: Array[String] = [
	"command_cup", "stabilized_cup", "swarm_cup", "ground_cup", "experimental_cup",
]
const HISTORIC_MODULE_IDS: Array[String] = [
	"core_balanced", "core_overdrive", "core_bastion",
	"mobility_vector", "mobility_sprint", "mobility_adaptive",
	"utility_coolant", "utility_aegis", "utility_scanner",
]
const SAVE_PATH := "user://mecha_overdrive_profile.json"
const TEMP_PATH := "user://mecha_overdrive_profile.tmp"
const BACKUP_PATH := "user://mecha_overdrive_profile.backup.json"
const CORRUPT_PATH := "user://mecha_overdrive_profile.corrupt.json"
const BACKUP_CORRUPT_PATH := "user://mecha_overdrive_profile.backup.corrupt.json"
const MAX_UPGRADE_LEVEL := 4
const CHAMPIONSHIP_TRACKS: Array[String] = ["foundry", "dunes", "glacier", "orbital"]
const CHAMPIONSHIP_RACER_COUNT := 8

var profile: Dictionary = {}
var _save_path := SAVE_PATH
var _temp_path := TEMP_PATH
var _backup_path := BACKUP_PATH
var _corrupt_path := CORRUPT_PATH
var _backup_corrupt_path := BACKUP_CORRUPT_PATH


func _ready() -> void:
	load_profile()


func load_profile() -> Dictionary:
	var source: Dictionary = {}
	var primary := _read_profile_candidate(_save_path)
	var backup: Dictionary = {}
	var recovered_from_backup := false
	if bool(primary.get("valid", false)):
		source = Dictionary(primary.get("data", {}))
	else:
		backup = _read_profile_candidate(_backup_path)
		if bool(backup.get("valid", false)):
			source = Dictionary(backup.get("data", {}))
			recovered_from_backup = true

	var invalid_primary := bool(primary.get("exists", false)) and not bool(primary.get("valid", false))
	var invalid_backup := bool(backup.get("exists", false)) and not bool(backup.get("valid", false))
	if invalid_primary:
		_archive_invalid_file(_save_path, _corrupt_path)
	if invalid_backup:
		_archive_invalid_file(_backup_path, _backup_corrupt_path)

	profile = _sanitize_profile(source)
	if invalid_primary and not recovered_from_backup:
		save_failed.emit("Profil et backup illisibles : un profil sain a été recréé")
	elif invalid_backup and source.is_empty():
		save_failed.emit("Backup illisible : un profil sain a été recréé")
	if not bool(primary.get("valid", false)) or recovered_from_backup or source.is_empty() or int(source.get("version", 0)) != SAVE_VERSION:
		save_profile()
	profile_loaded.emit(profile.duplicate(true))
	return profile.duplicate(true)


func save_profile() -> bool:
	profile["version"] = SAVE_VERSION
	var failure := _write_profile()
	if not failure.is_empty():
		_report_save_failure(failure)
		return false
	return true


## Separate disk errors from notifications. A listener responding to a failed
## purchase must see the original balance even during the save_failed signal.
func _write_profile() -> String:
	var file := FileAccess.open(_temp_path, FileAccess.WRITE)
	if file == null:
		return "Impossible d’ouvrir le fichier temporaire"
	file.store_string(JSON.stringify(profile, "\t", false))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return "Écriture incomplète du profil"

	var target_absolute := ProjectSettings.globalize_path(_save_path)
	var temp_absolute := ProjectSettings.globalize_path(_temp_path)
	var backup_absolute := ProjectSettings.globalize_path(_backup_path)
	var secured_previous_save := false
	if FileAccess.file_exists(_save_path):
		if FileAccess.file_exists(_backup_path):
			var remove_error := DirAccess.remove_absolute(backup_absolute)
			if remove_error != OK:
				return "Impossible de remplacer le backup précédent"
		var backup_error := DirAccess.rename_absolute(target_absolute, backup_absolute)
		if backup_error != OK:
			return "Impossible de sécuriser l’ancienne sauvegarde"
		secured_previous_save = true
	var replace_error := DirAccess.rename_absolute(temp_absolute, target_absolute)
	if replace_error != OK:
		if secured_previous_save and FileAccess.file_exists(_backup_path):
			DirAccess.rename_absolute(backup_absolute, target_absolute)
		return "Impossible de finaliser la sauvegarde"
	return ""


func reset_profile() -> Dictionary:
	var snapshot := profile
	profile = _default_profile()
	_commit_profile(snapshot)
	return profile.duplicate(true)


func select_chassis(chassis_id: String) -> bool:
	if not GameDatabase.has_chassis(chassis_id):
		return false
	var snapshot := profile.duplicate(true)
	profile["selected_chassis"] = chassis_id
	return _commit_profile(snapshot)


func set_paint(chassis_id: String, paint_hex: String = "") -> bool:
	# `set_paint("#AABBCC")` is accepted as a convenience for the selected chassis.
	if paint_hex.is_empty() and chassis_id.begins_with("#"):
		paint_hex = chassis_id
		chassis_id = String(profile.get("selected_chassis", "biped"))
	if not GameDatabase.has_chassis(chassis_id) or not Color.html_is_valid(paint_hex):
		return false
	var snapshot := profile.duplicate(true)
	var paints: Dictionary = profile.get("paints", {})
	paints[chassis_id] = Color(paint_hex).to_html(false).to_upper()
	profile["paints"] = paints
	return _commit_profile(snapshot)


func set_module(chassis_id: String, slot_id: String, module_id: String) -> bool:
	if not GameDatabase.has_chassis(chassis_id) or GameDatabase.get_module_option(slot_id, module_id).is_empty():
		return false
	var division_id := String(GameDatabase.get_chassis(chassis_id).get("division_id", ""))
	if not GameDatabase.is_module_allowed_for_division(module_id, division_id) or not is_module_owned(module_id):
		return false
	var snapshot := profile.duplicate(true)
	var loadouts: Dictionary = profile.get("loadouts", {})
	var loadout := _sanitize_loadout(loadouts.get(chassis_id, {}), chassis_id)
	loadout[slot_id] = module_id
	loadouts[chassis_id] = loadout
	profile["loadouts"] = loadouts
	return _commit_profile(snapshot)


func set_locomotion(chassis_id: String, locomotion_id: String) -> bool:
	if not GameDatabase.has_chassis(chassis_id):
		return false
	var configuration := LocomotionCatalog.get_configuration(locomotion_id)
	if configuration.is_empty() or String(configuration.get("family_id", "")) != chassis_id:
		return false
	if not is_locomotion_owned(locomotion_id):
		return false
	var snapshot := profile.duplicate(true)
	var locomotions: Dictionary = profile.get("locomotions", {})
	locomotions[chassis_id] = locomotion_id
	profile["locomotions"] = locomotions
	return _commit_profile(snapshot)


func get_locomotion(chassis_id: String = "") -> String:
	if chassis_id.is_empty():
		chassis_id = String(profile.get("selected_chassis", "biped"))
	if not GameDatabase.has_chassis(chassis_id):
		return ""
	var locomotions: Dictionary = profile.get("locomotions", {}) if profile.get("locomotions", {}) is Dictionary else {}
	var requested := String(locomotions.get(chassis_id, LocomotionCatalog.get_default_configuration_id(chassis_id)))
	var configuration := LocomotionCatalog.get_configuration(requested)
	if configuration.is_empty() or String(configuration.get("family_id", "")) != chassis_id:
		return LocomotionCatalog.get_default_configuration_id(chassis_id)
	return requested


func is_module_owned(module_id: String) -> bool:
	var owned: Variant = profile.get("owned_modules", [])
	return owned is Array and module_id in owned


## Stock depends on earned credits, never on a purchase or on reopening the stall.
func manage_team(action: String, id: String) -> bool:
	var next := Team.change(profile.team,action,id,int(profile.credits))
	if next.is_empty(): return false
	var snapshot := profile.duplicate(true)
	profile.team = next.team
	profile.credits = next.credits
	return _commit_profile(snapshot)


func manage_ship(action: String, id: String) -> bool:
	if action=="exhibit" and not Dictionary(Dictionary(profile.salvage.hulls).get(id,{})).get("ready",false): return false
	if action=="talk":
		var pair:=id.split("/")
		if pair.size()!=2 or pair[1]!=profile.port_id: return false
		if pair[0]!="noor" and pair[0] not in profile.team.active: return false
	var next := Fleet.change(profile.ship,action,id,int(profile.credits))
	if next.is_empty(): return false
	var snapshot := profile.duplicate(true)
	profile.ship = next.ship
	profile.credits = next.credits
	return _commit_profile(snapshot)


func port_action(page: String, action: String, id := "", index := 0) -> bool:
	var snapshot := profile.duplicate(true)
	var ok := Weekend.transact(profile,action,index) if page=="weekend" else Salvage.transact(profile,id,action,index)
	if not ok: return false
	Fleet.arrive(profile.ship,profile.port_id)
	return _commit_profile(snapshot)


func record_challenge(stage: Dictionary, report: Dictionary) -> bool:
	var id := String(stage.get("rival",""))
	if id not in Run.RIVALS or stage.kind not in ["duel","shadow","speed","rematch"]: return false
	var current: Dictionary = profile.paddock_rivals[id]
	if not Run.unlocked(current,stage.kind): return false
	var snapshot := profile.duplicate(true)
	if report.get("contact",false): current.pending = true
	if report.get("success",false) and report.get("done",false):
		if stage.kind not in current.cleared:
			var wins: Array = current.cleared
			wins.append(String(stage.kind))
		if stage.kind=="rematch": current.pending = false
	if snapshot==profile: return true
	return _commit_profile(snapshot)


func choose_port(id: String) -> bool:
	if not Ports.PORTS.has(id): return false
	if id == profile.port_id: return true
	var snapshot := profile.duplicate(true)
	profile.port_id = id
	profile.dock_visit = {}
	return _commit_profile(snapshot)


func shipment_stamp() -> String:
	return "%s/%d" % [profile.selected_chassis, floori(int(profile.stats.credits_earned) / 500.0)]


func receive_shipment(id: String, stamp: String) -> bool:
	if id != profile.port_id or stamp != shipment_stamp(): return false
	if Dictionary(profile.deliveries).get(id) == stamp: return true
	var snapshot := profile.duplicate(true)
	profile.deliveries[id] = stamp
	return _commit_profile(snapshot)


func finish_repairs(report: Dictionary) -> bool:
	if report.is_empty() or profile.dock_repair != report: return false
	var snapshot := profile.duplicate(true)
	profile.dock_repair = {}
	return _commit_profile(snapshot)


func get_dock_offers(scrapyard: bool) -> Array[Dictionary]:
	var port := Ports.get_port(profile.port_id)
	var offers: Array[Dictionary] = []
	var frame := GameDatabase.get_chassis(String(profile.selected_chassis))
	var shipment := floori(int(profile.stats.credits_earned) / 500.0)
	for slot: Dictionary in GameDatabase.MODULE_SLOTS:
		for module: Dictionary in slot.options:
			if module.id in HISTORIC_MODULE_IDS or frame.get("division_id") not in module.allowed_divisions:
				continue
			var item := module.duplicate(true)
			item.slot = slot.id
			var rebate := int(port.rebate) if slot.id == port.slot else 0
			item.discount = 30 if scrapyard else rebate
			item.new_price = roundi(int(item.cost) * (100 - rebate) / 100.0)
			item.price = roundi(int(item.cost) * 0.70) if scrapyard else item.new_price
			item.drift = 0
			if scrapyard:
				var sensor := posmod(String(item.id).hash() + shipment, 6)
				item.drift = sensor - 3 if sensor < 3 else sensor - 2
			offers.append(item)
	# Keep catalog order within each family, then rotate over every item.
	var local: Array[Dictionary] = []
	for offer: Dictionary in offers:
		if offer.slot == port.slot: local.append(offer)
	for offer: Dictionary in offers:
		if offer.slot != port.slot: local.append(offer)
	offers = local
	if scrapyard and offers.size() > 2:
		var first := shipment % offers.size()
		return [offers[first], offers[(first + 1) % offers.size()]]
	return offers


func buy_dock_module(chassis_id: String, module_id: String, scrapyard: bool, correction: int = 0) -> bool:
	if chassis_id != profile.selected_chassis or is_module_owned(module_id):
		return false
	for item: Dictionary in get_dock_offers(scrapyard):
		if item.id != module_id:
			continue
		if correction != -int(item.drift) or int(profile.credits) < int(item.price):
			return false
		var snapshot := profile.duplicate(true)
		profile.credits -= int(item.price)
		var inventory := get_owned_modules()
		inventory.append(module_id)
		profile.owned_modules = inventory
		return _commit_profile(snapshot)
	return false


func get_owned_modules() -> Array[String]:
	var output: Array[String] = []
	var owned: Variant = profile.get("owned_modules", [])
	if owned is Array:
		for module_id: Variant in owned:
			output.append(String(module_id))
	return output


func is_locomotion_owned(locomotion_id: String) -> bool:
	var owned: Variant = profile.get("owned_locomotions", [])
	return owned is Array and locomotion_id in owned


func get_owned_locomotions() -> Array[String]:
	var output: Array[String] = []
	var owned: Variant = profile.get("owned_locomotions", [])
	if owned is Array:
		for locomotion_id: Variant in owned:
			output.append(String(locomotion_id))
	return output


func get_locomotion_cost(chassis_id: String, locomotion_id: String) -> int:
	if not GameDatabase.has_chassis(chassis_id):
		return -1
	var configuration := LocomotionCatalog.get_configuration(locomotion_id)
	if configuration.is_empty() or String(configuration.get("family_id", "")) != chassis_id:
		return -1
	return 0 if is_locomotion_owned(locomotion_id) else maxi(0, int(configuration.get("cost", 0)))


const PLAN_COUNT := 6
const PLAN_NAME_LIMIT := 22


## A plan is an inventory wish list. It can contain compatible unowned
## parts. Only purchase_and_apply_garage is allowed to equip or charge.
func _clean_plan(chassis_id: String, raw: Variant, palette: Array) -> Dictionary:
	if not raw is Dictionary or not GameDatabase.has_chassis(chassis_id):
		return {}
	var entry: Dictionary = raw
	for field: String in ["name", "locomotion_id", "paint"]:
		if not entry.get(field) is String:
			return {}
	var title := String(entry.name).replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges().left(PLAN_NAME_LIMIT)
	if title.is_empty() or not Color.html_is_valid(entry.paint):
		return {}
	var color := Color(entry.paint).to_html(false).to_upper()
	var allowed := Color(GameDatabase.get_chassis(chassis_id).paint).to_html(false).to_upper() == color
	for swatch: String in palette:
		if Color(swatch).to_html(false).to_upper() == color:
			allowed = true
			break
	if not allowed or not entry.get("loadout") is Dictionary:
		return {}
	var locomotion := LocomotionCatalog.get_configuration(entry.locomotion_id)
	if locomotion.get("family_id", "") != chassis_id:
		return {}
	var modules: Dictionary = entry.loadout
	for key: String in ["core", "mobility", "utility"]:
		if not modules.get(key) is String:
			return {}
	var valid := _sanitize_loadout(modules, chassis_id)
	if valid != modules:
		return {}
	return {
		"name": title, "paint": color, "style": Workshop.sanitize(entry.get("style")),
		"loadout": valid, "locomotion_id": entry.locomotion_id,
	}


func save_plan(chassis_id: String, index: int, plan: Dictionary) -> bool:
	if index < 0 or index >= PLAN_COUNT:
		return false
	var cleaned := _clean_plan(chassis_id, plan, profile.unlocked_paints)
	if cleaned.is_empty():
		return false
	var snapshot := profile.duplicate(true)
	var plans: Dictionary = profile.get("plans", {})
	var slots: Dictionary = plans.get(chassis_id, {})
	slots[str(index)] = cleaned
	plans[chassis_id] = slots
	profile["plans"] = plans
	return _commit_profile(snapshot)


func delete_plan(chassis_id: String, index: int) -> bool:
	var plans: Dictionary = profile.get("plans", {})
	var slots: Dictionary = plans.get(chassis_id, {})
	if not slots.has(str(index)):
		return false
	var snapshot := profile.duplicate(true)
	slots.erase(str(index))
	return _commit_profile(snapshot)


func get_garage_cost(chassis_id: String, requested_loadout: Dictionary, locomotion_id: String) -> int:
	var module_cost := get_loadout_cost(chassis_id, requested_loadout)
	var locomotion_cost := get_locomotion_cost(chassis_id, locomotion_id)
	if module_cost < 0 or locomotion_cost < 0:
		return -1
	return module_cost + locomotion_cost


func get_loadout_cost(chassis_id: String, requested_loadout: Dictionary) -> int:
	if not GameDatabase.has_chassis(chassis_id):
		return -1
	var division_id := String(GameDatabase.get_chassis(chassis_id).get("division_id", ""))
	var owned := get_owned_modules()
	var counted: Dictionary = {}
	var cost := 0
	for slot: Dictionary in GameDatabase.MODULE_SLOTS:
		var slot_id := String(slot.get("id", ""))
		var module_id := String(requested_loadout.get(slot_id, ""))
		var option := GameDatabase.get_module_option(slot_id, module_id)
		if option.is_empty() or not GameDatabase.is_module_allowed_for_division(module_id, division_id):
			return -1
		if module_id not in owned and not counted.has(module_id):
			cost += maxi(0, int(option.get("cost", 0)))
			counted[module_id] = true
	return cost


func purchase_and_equip_loadout(chassis_id: String, requested_loadout: Dictionary) -> bool:
	var paints: Dictionary = profile.get("paints", {})
	var current_paint := String(paints.get(chassis_id, GameDatabase.get_chassis(chassis_id).get("paint", "#5EE7FF")))
	return purchase_and_apply_garage(chassis_id, current_paint, requested_loadout)


func purchase_and_apply_garage(chassis_id: String, paint_hex: String, requested_loadout: Dictionary, locomotion_id: String = "", style: Dictionary = {}) -> bool:
	if not Color.html_is_valid(paint_hex):
		return false
	if locomotion_id.is_empty():
		locomotion_id = get_locomotion(chassis_id)
	var locomotion := LocomotionCatalog.get_configuration(locomotion_id)
	if locomotion.is_empty() or String(locomotion.get("family_id", "")) != chassis_id:
		return false
	var cost := get_garage_cost(chassis_id, requested_loadout, locomotion_id)
	var credits := maxi(0, int(profile.get("credits", 0)))
	if cost < 0 or credits < cost:
		return false
	var snapshot := profile.duplicate(true)
	var owned := get_owned_modules()
	for slot: Dictionary in GameDatabase.MODULE_SLOTS:
		var module_id := String(requested_loadout.get(String(slot.get("id", "")), ""))
		if module_id not in owned:
			owned.append(module_id)
	var owned_locomotions := get_owned_locomotions()
	if locomotion_id not in owned_locomotions:
		owned_locomotions.append(locomotion_id)
	var loadouts: Dictionary = profile.get("loadouts", {})
	loadouts[chassis_id] = _sanitize_loadout(requested_loadout, chassis_id)
	var paints: Dictionary = profile.get("paints", {})
	paints[chassis_id] = Color(paint_hex).to_html(false).to_upper()
	var locomotions: Dictionary = profile.get("locomotions", {})
	locomotions[chassis_id] = locomotion_id
	profile["owned_modules"] = owned
	profile["owned_locomotions"] = owned_locomotions
	profile["loadouts"] = loadouts
	profile["paints"] = paints
	profile["locomotions"] = locomotions
	if not style.is_empty():
		profile["styles"][chassis_id] = Workshop.sanitize(style)
	profile["credits"] = credits - cost
	return _commit_profile(snapshot)


func get_loadout(chassis_id: String = "") -> Dictionary:
	if chassis_id.is_empty():
		chassis_id = String(profile.get("selected_chassis", "biped"))
	if not GameDatabase.has_chassis(chassis_id):
		return {}
	var loadouts: Dictionary = profile.get("loadouts", {})
	return _sanitize_loadout(loadouts.get(chassis_id, {}), chassis_id).duplicate(true)


func set_camera_view(camera_view: String) -> bool:
	if camera_view not in ["tps", "fps"]:
		return false
	return update_settings({"camera_view": camera_view})


func get_camera_view() -> String:
	var settings: Dictionary = profile.get("settings", {})
	return _sanitize_camera_view(String(settings.get("camera_view", "tps")))


func buy_upgrade(upgrade_id: String, chassis_id: String = "") -> bool:
	if chassis_id.is_empty():
		chassis_id = String(profile.get("selected_chassis", "biped"))
	# Also tolerate the natural `(chassis_id, upgrade_id)` ordering.
	if GameDatabase.has_chassis(upgrade_id) and not GameDatabase.get_upgrade(chassis_id).is_empty():
		var swap := chassis_id
		chassis_id = upgrade_id
		upgrade_id = swap
	if not GameDatabase.has_chassis(chassis_id):
		return false
	var upgrade := GameDatabase.get_upgrade(upgrade_id)
	if upgrade.is_empty():
		return false
	var current_level := get_upgrade_level(upgrade_id, chassis_id)
	var costs: Array = upgrade.get("costs", [])
	if current_level >= MAX_UPGRADE_LEVEL or current_level >= costs.size():
		return false
	var cost := maxi(0, int(costs[current_level]))
	var credits := maxi(0, int(profile.get("credits", 0)))
	if credits < cost:
		return false
	var snapshot := profile.duplicate(true)
	var all_upgrades: Dictionary = profile.get("upgrades", {})
	var chassis_upgrades: Dictionary = all_upgrades.get(chassis_id, {})
	chassis_upgrades[upgrade_id] = current_level + 1
	all_upgrades[chassis_id] = chassis_upgrades
	profile["upgrades"] = all_upgrades
	profile["credits"] = credits - cost
	return _commit_profile(snapshot)


func get_upgrade_level(upgrade_id: String, chassis_id: String = "") -> int:
	if chassis_id.is_empty():
		chassis_id = String(profile.get("selected_chassis", "biped"))
	var all_upgrades: Dictionary = profile.get("upgrades", {})
	var chassis_upgrades: Dictionary = all_upgrades.get(chassis_id, {})
	return clampi(int(chassis_upgrades.get(upgrade_id, 0)), 0, MAX_UPGRADE_LEVEL)


func get_upgrade_cost(upgrade_id: String, chassis_id: String = "") -> int:
	var upgrade := GameDatabase.get_upgrade(upgrade_id)
	var costs: Array = upgrade.get("costs", [])
	var level := get_upgrade_level(upgrade_id, chassis_id)
	return int(costs[level]) if level < costs.size() else -1


func update_settings(changes: Dictionary) -> bool:
	if changes.has("sun_phase") and changes.sun_phase not in SUN_PHASES:
		return false
	if changes.has("render_quality") and not RenderQuality.valid(changes.render_quality):
		return false
	var snapshot := profile.duplicate(true)
	var settings: Dictionary = Dictionary(profile.get("settings", {})).duplicate()
	for key: String in ["high_contrast", "reduced_motion", "large_text", "camera_shake", "metric_units", "season_intro_arc_2_seen", "dynamic_shadows", "tv_voice", "engineer", "twin_touch", "terrain_guide"]:
		if changes.has(key) and changes[key] is bool:
			settings[key] = changes[key]
	for key: String in ["master_volume", "music_volume", "effects_volume"]:
		if changes.has(key) and (changes[key] is int or changes[key] is float):
			settings[key] = clampf(float(changes[key]), 0.0, 1.0)
	if changes.has("camera_view"):
		settings["camera_view"] = _sanitize_camera_view(String(changes["camera_view"]))
	if changes.has("render_quality"):
		settings["render_quality"] = changes.render_quality
	if changes.has("sun_phase"):
		settings["sun_phase"] = changes.sun_phase
	if changes.has("bindings"):
		var plan := Bindings.sanitize(changes.bindings)
		if plan!=changes.bindings:
			return false
		settings["bindings"] = plan
	profile["settings"] = settings
	return _commit_profile(snapshot)


## A licence is a cosmetic choice on the equipped chassis. Do not process a
## shop order, change the livery, or unlock hardware when changing a pilot.
func assign_pilot(index: int) -> bool:
	if index<0 or index>=Workshop.choice_count("pilot"): return false
	var id := String(profile.get("selected_chassis",""))
	if not GameDatabase.has_chassis(id): return false
	var kit := Workshop.for_chassis(profile,id)
	if kit.pilot==index: return true
	var snapshot := profile.duplicate(true)
	kit.pilot = index
	profile.styles[id] = kit
	return _commit_profile(snapshot)


func set_pilot_name(pilot_name: String) -> bool:
	var sanitized := pilot_name.strip_edges().substr(0, 18)
	if sanitized.is_empty():
		return false
	var snapshot := profile.duplicate(true)
	profile["pilot_name"] = sanitized
	return _commit_profile(snapshot)


func get_championship() -> Dictionary:
	var value: Variant = profile.get("championship", {})
	if value is Dictionary:
		var championship_data: Dictionary = value
		return championship_data.duplicate(true)
	return {}


func save_championship(championship_data: Dictionary) -> bool:
	var snapshot := profile.duplicate(true)
	profile["championship"] = _sanitize_championship(championship_data)
	return _commit_profile(snapshot)


func save_raid(data: Dictionary) -> bool:
	var checked := _sanitize_championship(data,profile,SAVE_VERSION,true)
	if data.get("active",false) and checked.is_empty():
		return false
	var snapshot := profile.duplicate(true)
	profile["raid"] = checked
	return _commit_profile(snapshot)


func _valid_stage(result: Dictionary, standing: Dictionary) -> bool:
	var prior: Dictionary = profile.get("raid",{})
	var key := String(result.get("raid",""))
	if not prior.get("active",false) or key=="" or key!=prior.get("raid") or result.get("mode")!="grand_prix" or result.has("season"):
		return false
	var current := int(prior.round_index)
	var total := Array(prior.tracks).size()
	if current<0 or current>=total or result.get("round")!=current+1 or result.get("track_id")!=prior.tracks[current]:
		return false
	if standing.get("championship_id")!=prior.championship_id or standing.get("round_index")!=current+1 or standing.get("complete")!=(current+1==total):
		return false
	if standing.get("active")!=(current+1<total):
		return false
	if current+1<total and _sanitize_championship(standing,profile,SAVE_VERSION,true).is_empty():
		return false
	return true


func clear_championship() -> bool:
	var current: Variant = profile.get("championship", {})
	if current is Dictionary and Dictionary(current).is_empty():
		return true
	var snapshot := profile.duplicate(true)
	profile["championship"] = {}
	return _commit_profile(snapshot)


func sign_season(team: String, sponsor: String) -> bool:
	if not Season.TEAMS.has(team) or not Season.SPONSORS.has(sponsor):
		return false
	var contract := Season.read(profile.get("season"))
	if contract.team != "":
		return false
	var snapshot := profile.duplicate(true)
	contract.team = team
	contract.sponsor = sponsor
	profile.season = contract
	return _commit_profile(snapshot)


# A completed delivery pays once. A later clean run pays only its
# previously missing seal. Neither changes championship points or podiums.
func deliver_mail(zone: String, id: String, sealed: bool) -> int:
	if Atlas.mail_item(zone,id).is_empty():
		return -1
	var old := int(Dictionary(profile.mail).get(id,0))
	var next := 2 if sealed else 1
	if old>=next:
		return 0
	var before := profile.duplicate(true)
	var gain := (Atlas.MAIL_FEE if old==0 else 0)+(Atlas.SEAL_FEE if sealed else 0)
	profile.mail[id]=next
	profile.credits+=gain
	profile.stats.credits_earned+=gain
	return gain if _commit_profile(before) else -1


# A time is a complete escort, from first contact through the third link.
# Store milliseconds. A later gold pays only the previously missing bonus.
func record_escort(zone: String, msec: int) -> int:
	if not zone in Atlas.FREIGHT or msec<3000*Atlas.FREIGHT[zone].link or msec>86400000:
		return -1
	var best := int(Dictionary(profile.escorts).get(zone,0))
	if best>0 and best<=msec:
		return 0
	var snapshot := profile.duplicate(true)
	var limit: int = Atlas.FREIGHT[zone].goal*1000
	var gain := Atlas.ESCORT_FEE if best==0 else 0
	if msec<=limit and (best==0 or best>limit):
		gain+=Atlas.PILOT_FEE
	profile.escorts[zone]=msec
	profile.credits+=gain
	profile.stats.credits_earned+=gain
	return gain if _commit_profile(snapshot) else -1


func cross_skyway(zone: String, lane: int) -> bool:
	if not zone in Atlas.SKYWAYS or lane<0 or lane>=Array(Atlas.SKYWAYS[zone]).size():
		return false
	var found: Array = Dictionary(profile.get("skyways",{})).get(zone,[])
	if lane in found:
		return true
	var before := profile.duplicate(true)
	found.append(lane)
	profile.skyways[zone] = found
	return _commit_profile(before)


func record_jump(zone: String, ramp: int, metres: int) -> bool:
	if not zone in Atlas.FLIGHTS or ramp<0 or ramp>=Array(Atlas.FLIGHTS[zone]).size() or metres<1 or metres>220:
		return false
	var scores: Dictionary = Dictionary(profile.get("jump_records",{})).get(zone,{})
	if metres <= int(scores.get(str(ramp),0)):
		return true
	var before := profile.duplicate(true)
	scores[str(ramp)] = metres
	profile.jump_records[zone] = scores
	return _commit_profile(before)


# A notebook is part of the driver profile. A failed write rolls back
# the thumbnail, its grade and the two optional liveries together.
func record_species(zone: String, stars: int, image: Image) -> int:
	if not zone in Survey.SITES or stars<1 or stars>3: return -1
	var book:Dictionary=profile.album
	if book.has(zone) and int(book[zone].stars)>=stars:
		return 0
	var encoded:=Survey.preview(image)
	if encoded.is_empty(): return -1
	var before:=profile.duplicate(true)
	book[zone]={"shot":encoded,"stars":stars}
	return 1 if _commit_profile(before) else -1


func record_wind(zone: String, slot: int, speed: int) -> bool:
	if not zone in Wind.WELLS or slot<0 or slot>=4 or speed<Wind.MINIMUM or speed>550:
		return false
	var scores: Dictionary = Dictionary(profile.wind_records).get(zone,{})
	if speed <= int(scores.get(str(slot),0)): return true
	var before := profile.duplicate(true)
	scores[str(slot)] = speed
	profile.wind_records[zone] = scores
	return _commit_profile(before)


func record_passage(zone: String, slot: int) -> bool:
	var other := Gates.destination(zone,slot)
	if other.is_empty():
		return false
	var mark := zone+"/"+other
	if mark in profile.passages:
		return true
	var before := profile.duplicate(true)
	(profile.passages as Array).append(mark)
	return _commit_profile(before)


func discover_relay(zone: String,index: int) -> bool:
	if not zone in Atlas.WORLDS or index < 0 or index >= Array(Atlas.WORLDS[zone].sites).size():
		return false
	var found: Array = Dictionary(profile.get("relays",{})).get(zone,[])
	if index in found:
		return true
	var before := profile.duplicate(true)
	found.append(index)
	profile.relays[zone] = found
	return _commit_profile(before)


func lock_convoy(id: String, craft: String, risk: bool) -> bool:
	var state := Convoy.read(profile.get("convoy"))
	var locked := Convoy.lock(state, id, craft, risk)
	if locked.is_empty():
		return false
	if state == locked:
		return true
	var snapshot := profile.duplicate(true)
	profile.convoy = locked
	return _commit_profile(snapshot)


func reset_convoy() -> bool:
	var snapshot := profile.duplicate(true)
	profile.convoy = Convoy.restart(Convoy.read(profile.get("convoy")))
	return _commit_profile(snapshot)


func save_card(zone: String, slot: int, path: String) -> bool:
	if slot<0 or slot>=Book.SLOTS or not Book.approved(zone,path):
		return false
	var snapshot:=profile.duplicate(true)
	var id:=zone+str(slot)
	if path==Book.DEFAULTS[zone][slot]:
		var cards: Dictionary=profile.roadbook
		cards.erase(id)
	else:
		profile.roadbook[id]=path
	return _commit_profile(snapshot)


func _record_special(result: Dictionary) -> bool:
	# Player-authored races never change medals, credits, standings or official ghosts.
	if not result.get("record_valid",false):
		return true
	var id:=String(result.get("record_key",""))
	var time:=float(result.get("elapsed",0.0))
	if result.get("dnf",false) or result.get("eliminated",false) or result.get("laps_completed",0)!=1 or result.get("mode") not in ["time_trial","quick"]:
		return false
	var approved:=Book.clean_times({id:time})
	var parts:=id.split("/")
	if approved.is_empty() or not result.get("finished",false) or parts[1]!=result.special or Book.base(parts[0])!=result.track_id:
		return false
	if result.get("gates",0)!=parts[1].length()-1 or (parts[4]=="chrono")!=(result.mode=="time_trial"):
		return false
	var best:=Book.best(profile,id)
	if best>0.0 and time>=best:
		return true
	var snapshot:=profile.duplicate(true)
	approved.merge(profile.special_times)
	profile.special_times=approved
	var archive: Dictionary=profile.special_ghosts
	archive.erase(id)
	if SpecialEcho.valid_run(result.get("echo"),id):
		var newest:={id:result.echo}
		newest.merge(archive)
		profile.special_ghosts=newest
	return _commit_profile(snapshot)


func record_race_result(result: Dictionary) -> bool:
	if result.has("special"):
		return _record_special(result)
	var snapshot := profile.duplicate(true)
	if result.has("weekend") and not Weekend.score(profile,result): return false
	if result.has("convoy_id"):
		# Route, parts and credits travel together. No cup, podium or time record.
		var score := Convoy.score(Convoy.read(profile.get("convoy")), result)
		if score.is_empty() or score != result.get("convoy_report") or score.reward != result.get("reward"):
			return false
		profile.convoy = score.after
		profile.credits += score.reward
		profile.stats.credits_earned += score.reward
		return _arrive(snapshot, result)
	if result.has("k17_id"):
		# Training cannot create podiums, records, or repeat payouts. Commit
		# progress and credits together, including on a failed-write retry.
		var job_id := String(result.k17_id)
		var completed := int(profile.get("k17_completed", 0))
		if not K17.unlocked(job_id, profile):
			return false
		if not result.get("k17_success", false) or K17.IDS.find(job_id) < completed:
			return true
		var job: Dictionary = K17.JOBS[job_id]
		if not result.get("finished", false) or result.get("dnf", false) or result.get("track_id") != job.track or result.get("laps_completed") != 2:
			return false
		profile["k17_completed"] = completed + 1
		profile["credits"] += int(job.credits)
		profile.stats.credits_earned += int(job.credits)
		return _arrive(snapshot, result)
	var bonus := 0
	if result.has("raid") and result.has("season"):
		return false
	if result.has("season"):
		var before := get_championship()
		if before.is_empty() or result.get("mode") != "grand_prix" or result.get("round") != int(before.round_index) + 1:
			return false
		if result.get("track_id") != before.tracks[before.round_index] or Dictionary(result.get("championship", {})).get("championship_id") != before.championship_id:
			return false
		var report := Season.score(profile.season, before, result)
		if report.is_empty() or report != result.season:
			return false
		profile.season = report.after
		bonus = int(report.bonus)
	var championship_data: Dictionary = {}
	if result.has("championship") and result["championship"] is Dictionary:
		championship_data = Dictionary(result["championship"]).duplicate(true)
		if result.has("raid"):
			if not _valid_stage(result,championship_data):
				return false
			profile.raid = _sanitize_championship(championship_data,profile,SAVE_VERSION,true)
		else:
			profile["championship"] = _sanitize_championship(championship_data)
	elif result.has("raid"):
		return false
	var finished := bool(result.get("finished", false)) and not bool(result.get("dnf", false))
	var mode := String(result.get("mode", "quick"))
	var stats: Dictionary = profile.get("stats", {})
	stats["races"] = maxi(0, int(stats.get("races", 0))) + 1
	# A solo time trial still pays credits and sets records, but has no podium.
	if finished and mode != "time_trial":
		var position := maxi(1, int(result.get("position", 99)))
		if position == 1:
			stats["wins"] = maxi(0, int(stats.get("wins", 0))) + 1
		if position <= 3:
			stats["podiums"] = maxi(0, int(stats.get("podiums", 0))) + 1
	var champion_id := String(championship_data.get("champion_id", ""))
	var championship_won := (
		bool(result.get("championship_won", false))
		and not championship_data.is_empty()
		and bool(championship_data.get("complete", false))
		and champion_id == "player"
	)
	if championship_won and result.has("raid"):
		var key := String(result.raid)
		var frames: Array = Dictionary(profile.raid_titles).get(key,[])
		var craft := String(championship_data.category_chassis_id)
		if not frames.has(craft):
			frames.append(craft)
			profile.raid_titles[key] = frames
	elif championship_won:
		stats["championships"] = maxi(0, int(stats.get("championships", 0))) + 1
	profile["stats"] = stats

	# DNF results deliberately stop here: no credits, no best time, no record.
	if not finished:
		return _arrive(snapshot, result)

	var reward := maxi(0, int(result.get("reward", 0))) + bonus
	profile["credits"] = maxi(0, int(profile.get("credits", 0))) + reward
	stats["credits_earned"] = maxi(0, int(stats.get("credits_earned", 0))) + reward
	profile["stats"] = stats

	var elapsed := float(result.get("elapsed", 0.0))
	var track_id := String(result.get("track_id", ""))
	if track_id in Atlas.ROUTES and (mode=="quick" or result.has("raid")) and elapsed>0.0 and result.get("laps_completed")==1:
		var pos := int(result.get("position",8))
		var grade := 3 if pos == 1 else 2 if pos<=3 else 1
		var badges: Dictionary = profile.rally_badges
		badges[track_id] = maxi(grade,int(badges.get(track_id,0)))
	if bool(result.get("record_valid", true)) and elapsed > 0.0 and GameDatabase.has_track(track_id):
		var records: Dictionary = profile.get("records", {})
		var track_records: Dictionary = records.get(track_id, {})
		var layout := clampi(int(result.get("variant",0)),0,3)
		var board := mode if layout==0 else "%s/v%d" % [mode,layout]
		var previous := float(track_records.get(board, INF))
		if elapsed < previous:
			track_records[board] = elapsed
			records[track_id] = track_records
			profile["records"] = records
		var key := String(result.get("record_key", ""))
		if key.begins_with(Echo.PHYSICS + "/" + track_id + "/" + mode + "/") and is_finite(elapsed):
			var class_records: Dictionary = profile.get("class_records", {})
			if elapsed < float(class_records.get(key, INF)):
				class_records[key] = elapsed
				profile["class_records"] = class_records
				# Keep the time and the replay in the same atomic profile write.
				var echoes: Dictionary = profile.get("echoes", {})
				echoes.erase(key)
				if Echo._valid(result.get("echo"), key):
					var newest := {key: result.echo}
					newest.merge(echoes)
					echoes = newest
				profile["echoes"] = echoes
	return _arrive(snapshot, result)


func _arrive(snapshot: Dictionary, result: Dictionary) -> bool:
	var id := String(result.get("track_id",""))
	if Ports.PORTS.has(id):
		var places := {}
		for row: Variant in result.get("classification", []):
			if row is Dictionary and Dictionary(row).get("racer_id") in ["rook","iris","vex","player"]:
				places[row.racer_id] = Dictionary(row).get("position")
		profile.team = Team.after(profile.team,result)
		profile.debrief = Run.read_log(result.get("debrief"))
		if result.get("disputes") is Array:
			for pilot: String in Run.RIVALS:
				if pilot in result.disputes: profile.paddock_rivals[pilot].pending = true
		profile.port_id = id
		profile.dock_visit = {"track":id, "positions":places}
		if result.has("dock_repair"):
			profile.dock_repair = Repair.read(result.dock_repair)
	return _commit_profile(snapshot)


func _commit_profile(snapshot: Dictionary) -> bool:
	profile = _sanitize_profile(profile)
	var failure := _write_profile()
	if not failure.is_empty():
		profile = snapshot
		_report_save_failure(failure)
		return false
	profile_changed.emit(profile.duplicate(true))
	return true


func _default_profile() -> Dictionary:
	# Un premier enregistrement doit conserver un profil neuf à l'identique.
	var relays := {}
	var jump_records := {}
	var skyways := {}
	for zone: String in Atlas.WORLDS:
		relays[zone] = []
		jump_records[zone] = {}
		skyways[zone] = []
	var paints: Dictionary = {}
	var upgrades: Dictionary = {}
	var loadouts: Dictionary = {}
	var locomotions: Dictionary = {}
	var owned_locomotions: Array[String] = []
	var chassis_ids: Array[String] = []
	for chassis: Dictionary in GameDatabase.CHASSIS:
		var chassis_id := String(chassis.get("id", "biped"))
		chassis_ids.append(chassis_id)
		paints[chassis_id] = String(chassis.get("paint", "#5EE7FF")).trim_prefix("#").to_upper()
		var levels: Dictionary = {}
		for upgrade_id: String in GameDatabase.get_upgrade_ids():
			levels[upgrade_id] = 0
		upgrades[chassis_id] = levels
		loadouts[chassis_id] = _default_loadout(chassis_id)
		var default_locomotion := LocomotionCatalog.get_default_configuration_id(chassis_id)
		locomotions[chassis_id] = default_locomotion
		owned_locomotions.append(default_locomotion)
	return {
		"version": SAVE_VERSION,
		"pilot_name": "PILOTE 01",
		"ship": Fleet.read({"visited":["foundry"],"souvenir":"foundry"}),
		"town": TownData.read(null),
		"salvage": Salvage.read(null),
		"weekend": Weekend.read(null),
		"team": Team.read(null),
		"debrief": {},
		"paddock_rivals": Run.progress(null),
		"port_id": "foundry",
		"dock_visit": {},
		"dock_repair": {},
		"deliveries": {},
		"credits": 1800,
		"selected_chassis": "biped",
		"owned_chassis": chassis_ids,
		"paints": paints,
		"styles": {},
		"plans": {},
		"unlocked_paints": GameDatabase.DEFAULT_PAINTS.duplicate(),
		"k17_completed": 0,
		"season": Season.read(null),
		"convoy": Convoy.read(null),
		"upgrades": upgrades,
		"loadouts": loadouts,
		"locomotions": locomotions,
		"owned_locomotions": owned_locomotions,
		"owned_modules": HISTORIC_MODULE_IDS.duplicate(),
		"records": {},
		"relays": relays,
		"passages": [],
		"wind_records": {},
		"album": {},
		"rally_badges": {},
		"jump_records": jump_records,
		"skyways": skyways,
		"mail": {},
		"escorts": {},
		"class_records": {},
		"echoes": {},
		"roadbook": {},
		"special_times": {},
		"special_ghosts": {},
		"championship": {},
		"raid": {},
		"raid_titles": {},
		"stats": {"races": 0, "wins": 0, "podiums": 0, "championships": 0, "credits_earned": 0},
		"settings": {
			"bindings": {}, "twin_touch": false, "terrain_guide": true,
			"high_contrast": false, "reduced_motion": false, "large_text": false,
			"dynamic_shadows": not OS.has_feature("web"),
			"render_quality": "auto",
			"sun_phase": "cycle", "tv_voice": false, "engineer": true,
			"camera_shake": true, "metric_units": true,
			"season_intro_arc_2_seen": false,
			"master_volume": 0.85, "music_volume": 0.65, "effects_volume": 0.85,
			"camera_view": "tps",
		},
	}


func _sanitize_profile(source: Dictionary) -> Dictionary:
	var clean := _default_profile()
	if source.get("port_id") is String and Ports.PORTS.has(source.port_id):
		clean.port_id = source.port_id
	clean.ship = Fleet.read(source.get("ship"))
	clean.town = TownData.read(source.get("town"))
	clean.salvage = Salvage.read(source.get("salvage"))
	clean.weekend = Weekend.read(source.get("weekend"))
	clean.team = Team.read(source.get("team"))
	clean.debrief = Run.read_log(source.get("debrief"))
	clean.paddock_rivals = Run.progress(source.get("paddock_rivals"))
	clean.dock_visit = Ports.visit(source.get("dock_visit"), clean.port_id)
	clean.dock_repair = Repair.read(source.get("dock_repair"))
	if source.get("deliveries") is Dictionary:
		for id: String in Ports.PORTS:
			var stamp: Variant = Dictionary(source.deliveries).get(id)
			if stamp is String and String(stamp).length() <= 48:
				clean.deliveries[id] = stamp
	clean["convoy"] = Convoy.read(source.get("convoy"))
	clean["season"] = Season.read(source.get("season"))
	var relays: Variant = source.get("relays")
	var badges: Variant = source.get("rally_badges")
	var lanes: Variant = source.get("skyways")
	var crossed := 0
	var escorts: Variant = source.get("escorts")
	var mail: Variant = source.get("mail")
	var delivered := 0
	var seals := 0
	var scores: Variant = source.get("jump_records")
	var cleared := 0
	for zone: String in Atlas.WORLDS:
		var collected: Array = []
		var world: Dictionary = Atlas.WORLDS[zone]
		if relays is Dictionary and (relays as Dictionary).get(zone) is Array:
			for value: Variant in relays[zone]:
				if typeof(value) in [TYPE_INT, TYPE_FLOAT] and value >= 0 and value < Array(world.sites).size() and float(value) == int(value) and not collected.has(int(value)):
					collected.append(int(value))
		if escorts is Dictionary:
			var ms: Variant = (escorts as Dictionary).get(zone)
			if typeof(ms) in [TYPE_INT,TYPE_FLOAT] and ms>=3000*Atlas.FREIGHT[zone].link and ms<=86400000 and ms==int(ms):
				clean.escorts[zone]=int(ms)
		if mail is Dictionary:
			for job: Dictionary in Atlas.MAIL[zone]:
				var status: Variant = (mail as Dictionary).get(job.id)
				if typeof(status) in [TYPE_INT,TYPE_FLOAT] and (status == 1 or status == 2):
					clean.mail[job.id] = int(status)
					delivered += 1
					seals += int(status==2)
		clean.relays[zone] = collected
		if collected.size() == Array(world.sites).size():
			var unlocked: Array = clean.unlocked_paints
			unlocked.append(world.paint)
		var table := {}
		if scores is Dictionary and (scores as Dictionary).get(zone) is Dictionary:
			for i in Array(Atlas.FLIGHTS[zone]).size():
				var score: Variant = (scores[zone] as Dictionary).get(str(i))
				if typeof(score) in [TYPE_INT,TYPE_FLOAT] and score>=1 and score<=220 and score==int(score):
					table[str(i)] = int(score)
		clean.jump_records[zone] = table
		cleared += Atlas.marks(zone,table)
		var bridges: Array = []
		if lanes is Dictionary and (lanes as Dictionary).get(zone) is Array:
			for value: Variant in lanes[zone]:
				if typeof(value) in [TYPE_INT, TYPE_FLOAT] and value>=0 and value<Array(Atlas.SKYWAYS[zone]).size() and float(value)==int(value) and int(value) not in bridges:
					bridges.append(int(value))
		clean.skyways[zone]=bridges
		crossed += bridges.size()
	if delivered>=12:
		(clean.unlocked_paints as Array).append(Atlas.MAIL_PAINT)
	if seals>=12:
		(clean.unlocked_paints as Array).append(Atlas.SEAL_PAINT)
	if crossed>=16:
		var swatches: Array = clean.unlocked_paints
		swatches.append(Atlas.SKY_PAINT)
	if cleared>=24:
		var palette: Array = clean.unlocked_paints
		palette.append(Atlas.GLIDE_PAINT)
	# Keep the original milestones when an explorer moves on to Orée and Ione.
	var bonus: Array = clean.unlocked_paints
	clean.wind_records = Wind.cleaned(source.get("wind_records"))
	var climates := Wind.tally(clean.wind_records)
	if climates.x==24: bonus.append(Wind.COPPER)
	if climates.y==24: bonus.append(Wind.BOREAL)
	clean.album = Survey.sanitise(source.get("album"))
	if Dictionary(clean.album).size()==Survey.SITES.size(): bonus.append(Survey.DYE)
	if Survey.tally(clean.album)==18: bonus.append(Survey.IRIS)
	clean.passages = Gates.cleaned(source.get("passages"))
	if Gates.links(clean.passages)==9: bonus.append(Gates.STELLAR)
	if Gates.count(clean)==6: bonus.append(Gates.GLASS)
	var tally := Atlas.escort_tally(clean.escorts)
	if tally.x==Atlas.WORLDS.size(): bonus.append(Atlas.ESCORT_PAINT)
	if tally.y==Atlas.WORLDS.size(): bonus.append(Atlas.PILOT_PAINT)
	if delivered>=18: bonus.append(Atlas.NECTAR_PAINT)
	if seals>=18: bonus.append(Atlas.COBALT_PAINT)
	if crossed>=24: bonus.append(Atlas.CANOPY_PAINT)
	if cleared>=36: bonus.append(Atlas.HALO_PAINT)
	if badges is Dictionary:
		for id: String in Atlas.ROUTES:
			var value: Variant = (badges as Dictionary).get(id)
			if typeof(value) in [TYPE_INT,TYPE_FLOAT] and value >= 1 and value <= 3 and value == int(value):
				clean.rally_badges[id] = int(value)
	var titles: Variant = source.get("raid_titles")
	if titles is Dictionary:
		for key: String in Atlas.RAIDS:
			var victories: Variant = (titles as Dictionary).get(key)
			if not victories is Array:
				continue
			var known: Array[String] = []
			for craft: Dictionary in GameDatabase.CHASSIS:
				if craft.id in victories:
					known.append(craft.id)
			if not known.is_empty():
				clean.raid_titles[key] = known
				var unlocked: Array = clean.unlocked_paints
				unlocked.append(Atlas.RAIDS[key].paint)
	var saved_jobs: Variant = source.get("k17_completed", 0)
	if (saved_jobs is int or saved_jobs is float) and saved_jobs >= 0 and saved_jobs <= K17.IDS.size() and int(saved_jobs) == saved_jobs:
		clean["k17_completed"] = int(saved_jobs)
		if int(saved_jobs) == K17.IDS.size():
			var palette: Array = clean.unlocked_paints
			palette.append(K17.FROST)
	clean["pilot_name"] = String(source.get("pilot_name", source.get("pilotName", clean["pilot_name"]))).strip_edges().substr(0, 18)
	if String(clean["pilot_name"]).is_empty():
		clean["pilot_name"] = "PILOTE 01"
	clean["credits"] = clampi(int(source.get("credits", clean["credits"])), 0, 99999999)
	var selected := String(source.get("selected_chassis", source.get("selectedChassis", "biped")))
	clean["selected_chassis"] = selected if GameDatabase.has_chassis(selected) else "biped"

	var source_paints: Dictionary = source.get("paints", {}) if source.get("paints", {}) is Dictionary else {}
	var clean_paints: Dictionary = clean["paints"]
	for chassis_id: String in clean_paints.keys():
		var paint_value := String(source_paints.get(chassis_id, clean_paints[chassis_id]))
		if Color.html_is_valid(paint_value):
			clean_paints[chassis_id] = Color(paint_value).to_html(false).to_upper()
	clean["paints"] = clean_paints
	var styles: Variant = source.get("styles")
	if styles is Dictionary:
		for chassis_id: String in clean_paints:
			if (styles as Dictionary).get(chassis_id) is Dictionary:
				clean["styles"][chassis_id] = Workshop.sanitize(styles[chassis_id])

	var plans: Variant = source.get("plans")
	if plans is Dictionary:
		for chassis_id: String in clean_paints:
			var slots: Variant = (plans as Dictionary).get(chassis_id)
			if not slots is Dictionary:
				continue
			var valid_plans := {}
			for index in PLAN_COUNT:
				var entry := _clean_plan(chassis_id, (slots as Dictionary).get(str(index)), clean.unlocked_paints)
				if not entry.is_empty():
					valid_plans[str(index)] = entry
			if not valid_plans.is_empty():
				clean.plans[chassis_id] = valid_plans

	var source_upgrades: Dictionary = source.get("upgrades", {}) if source.get("upgrades", {}) is Dictionary else {}
	var clean_upgrades: Dictionary = clean["upgrades"]
	for chassis_id: String in clean_upgrades.keys():
		var old_levels: Dictionary = source_upgrades.get(chassis_id, {}) if source_upgrades.get(chassis_id, {}) is Dictionary else {}
		var new_levels: Dictionary = clean_upgrades[chassis_id]
		for upgrade_id: String in new_levels.keys():
			new_levels[upgrade_id] = clampi(int(old_levels.get(upgrade_id, 0)), 0, MAX_UPGRADE_LEVEL)
		clean_upgrades[chassis_id] = new_levels
	clean["upgrades"] = clean_upgrades

	# v2 profiles have no modular loadouts. Missing or invalid slots migrate to
	# the catalog defaults without invalidating the rest of the profile.
	var source_loadouts: Dictionary = source.get("loadouts", {}) if source.get("loadouts", {}) is Dictionary else {}
	var clean_loadouts: Dictionary = clean["loadouts"]
	for chassis_id: String in clean_loadouts.keys():
		clean_loadouts[chassis_id] = _sanitize_loadout(source_loadouts.get(chassis_id, {}), chassis_id)
	clean["loadouts"] = clean_loadouts

	# v4 and older profiles have no locomotion choice. They migrate to the
	# constructor mounting for each chassis; cross-family or stale IDs are
	# rejected without affecting paint, modules, upgrades or championship data.
	var source_locomotions: Dictionary = source.get("locomotions", {}) if source.get("locomotions", {}) is Dictionary else {}
	var clean_locomotions: Dictionary = clean["locomotions"]
	for chassis_id: String in clean_locomotions.keys():
		var requested_locomotion := String(source_locomotions.get(chassis_id, clean_locomotions[chassis_id]))
		var configuration := LocomotionCatalog.get_configuration(requested_locomotion)
		if not configuration.is_empty() and String(configuration.get("family_id", "")) == chassis_id:
			clean_locomotions[chassis_id] = requested_locomotion
	clean["locomotions"] = clean_locomotions

	# The unreleased v5 schema may already contain a selected drive. Preserve it
	# while granting every chassis its constructor configuration by default.
	var owned_locomotions: Array[String] = []
	var clean_owned_value: Variant = clean.get("owned_locomotions", [])
	if clean_owned_value is Array:
		for default_id: Variant in clean_owned_value:
			owned_locomotions.append(String(default_id))
	var source_owned_locomotions: Variant = source.get("owned_locomotions", [])
	if source_owned_locomotions is Array:
		for raw_locomotion_id: Variant in source_owned_locomotions:
			var owned_id := String(raw_locomotion_id)
			if not LocomotionCatalog.get_configuration(owned_id).is_empty() and owned_id not in owned_locomotions:
				owned_locomotions.append(owned_id)
	for selected_locomotion: Variant in clean_locomotions.values():
		var selected_id := String(selected_locomotion)
		if selected_id not in owned_locomotions:
			owned_locomotions.append(selected_id)
	clean["owned_locomotions"] = owned_locomotions

	# v3 exposed the original nine modules without purchase. They remain owned
	# forever; v4 adds only validated catalogue IDs to that historical grant.
	var valid_module_ids: Dictionary = {}
	for option: Dictionary in GameDatabase.get_all_module_options():
		valid_module_ids[String(option.get("id", ""))] = true
	var owned_modules: Array[String] = []
	for module_id: String in HISTORIC_MODULE_IDS:
		if valid_module_ids.has(module_id):
			owned_modules.append(module_id)
	var source_owned: Variant = source.get("owned_modules", [])
	if source_owned is Array:
		for raw_module_id: Variant in source_owned:
			var module_id := String(raw_module_id)
			if valid_module_ids.has(module_id) and module_id not in owned_modules:
				owned_modules.append(module_id)
	clean["owned_modules"] = owned_modules
	for chassis_id: String in clean_loadouts.keys():
		var owned_loadout: Dictionary = clean_loadouts[chassis_id]
		var fallback_loadout := _default_loadout(chassis_id)
		for slot_id: String in owned_loadout.keys():
			if String(owned_loadout[slot_id]) not in owned_modules:
				owned_loadout[slot_id] = fallback_loadout.get(slot_id, owned_loadout[slot_id])
		clean_loadouts[chassis_id] = owned_loadout
	clean["loadouts"] = clean_loadouts

	var old_settings: Dictionary = source.get("settings", {}) if source.get("settings", {}) is Dictionary else {}
	var new_settings: Dictionary = clean["settings"]
	for key: String in new_settings.keys():
		if not old_settings.has(key):
			continue
		if new_settings[key] is bool and old_settings[key] is bool:
			new_settings[key] = old_settings[key]
		elif new_settings[key] is float and (old_settings[key] is int or old_settings[key] is float):
			new_settings[key] = clampf(float(old_settings[key]), 0.0, 1.0)
		elif key == "camera_view":
			new_settings[key] = _sanitize_camera_view(String(old_settings[key]))
		elif key == "render_quality" and RenderQuality.valid(old_settings[key]):
			new_settings[key] = old_settings[key]
		elif key == "sun_phase" and old_settings[key] in SUN_PHASES:
			new_settings[key] = old_settings[key]
	new_settings["bindings"] = Bindings.sanitize(old_settings.get("bindings"))
	clean["settings"] = new_settings

	var old_stats: Dictionary = source.get("stats", {}) if source.get("stats", {}) is Dictionary else {}
	var new_stats: Dictionary = clean["stats"]
	for key: String in new_stats.keys():
		new_stats[key] = clampi(int(old_stats.get(key, 0)), 0, 99999999)
	clean["stats"] = new_stats
	clean["records"] = _sanitize_records(source.get("records", {}))
	var times: Variant = source.get("class_records", {})
	if times is Dictionary:
		for key: Variant in times:
			var seconds: Variant = times[key]
			if key is String and String(key).length() <= 150 and typeof(seconds) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(seconds)) and float(seconds) > 0.0:
				clean.class_records[key] = seconds
	clean["echoes"] = Echo.clean_echoes(source.get("echoes"), clean.class_records)
	clean.roadbook = Book.clean_book(source.get("roadbook"))
	clean.special_times = Book.clean_times(source.get("special_times"))
	clean.special_ghosts = SpecialEcho.clean_runs(source.get("special_ghosts"),clean.special_times)
	clean["raid"] = _sanitize_championship(source.get("raid"),clean,SAVE_VERSION,true)
	clean["championship"] = _sanitize_championship(source.get("championship", {}), clean, int(source.get("version", 1)))
	clean["version"] = SAVE_VERSION
	Fleet.arrive(clean.ship,clean.port_id)
	return clean


func _sanitize_records(value: Variant) -> Dictionary:
	var clean: Dictionary = {}
	if not value is Dictionary:
		return clean
	var records: Dictionary = value
	for track_id: Variant in records.keys():
		var track_key := String(track_id)
		if not GameDatabase.has_track(track_key) or not records[track_id] is Dictionary:
			continue
		var raw_track: Dictionary = records[track_id]
		var track_records: Dictionary = {}
		for mode: Variant in raw_track.keys():
			var seconds: Variant = raw_track[mode]
			if (seconds is int or seconds is float) and float(seconds) > 0.0:
				track_records[String(mode)] = float(seconds)
		if not track_records.is_empty():
			clean[track_key] = track_records
	return clean


func _sanitize_championship(value: Variant, profile_context: Dictionary = {}, source_version: int = SAVE_VERSION, is_raid := false) -> Dictionary:
	if not value is Dictionary:
		return {}
	var source: Dictionary = value
	if not bool(source.get("active", false)) or bool(source.get("abandoned", false)):
		return {}
	var difficulty := String(source.get("difficulty", "pilot"))
	if not GameDatabase.has_difficulty(difficulty):
		return {}

	var selected_chassis := String(profile_context.get("selected_chassis", profile.get("selected_chassis", "biped")))
	if not GameDatabase.has_chassis(selected_chassis):
		selected_chassis = "biped"
	var selected_division := String(GameDatabase.get_chassis(selected_chassis).get("division_id", "command"))
	var selected_category := GameDatabase.get_race_category_for_chassis(selected_chassis)
	var selected_category_id := String(selected_category.get("id", selected_chassis))
	var selected_cup := GameDatabase.get_championship_for_chassis(selected_chassis)
	var legacy_cup_id := String(selected_cup.get("id", "%s_cup" % selected_division))
	if GameDatabase.get_championship(legacy_cup_id).is_empty():
		legacy_cup_id = "command_cup"
	# v2 only knew one anonymous GP. Migrate it to the dedicated cup matching
	# the selected chassis so an existing championship is never silently lost.
	var default_cup_id := legacy_cup_id if source_version < CHAMPIONSHIP_SCHEMA_VERSION else "command_cup"
	var championship_id := String(source.get("championship_id", source.get("cup_id", default_cup_id)))
	# Until v5, the five dedicated IDs represented whole technical divisions.
	# In v6 they identify exact categories, so every legacy dedicated cup must
	# follow the selected chassis -- including the second chassis of a division.
	if source_version < SAVE_VERSION and championship_id in LEGACY_DIVISION_CHAMPIONSHIP_IDS:
		championship_id = legacy_cup_id
	var definition := GameDatabase.get_championship(championship_id)
	if definition.is_empty() or definition.has("raid")!=is_raid:
		return {}
	# From v3 onward, a saved cup references immutable catalogue rules. This
	# closes tampering and prevents stale fields from rewriting its homologation.
	var track_source: Variant = source.get("tracks", definition.get("track_ids", CHAMPIONSHIP_TRACKS)) if source_version < CHAMPIONSHIP_CANONICAL_RULES_VERSION else definition.get("track_ids", CHAMPIONSHIP_TRACKS)
	var tracks := _sanitize_track_list(track_source, is_raid)
	if tracks.is_empty():
		return {}
	var round_index := int(source.get("round_index", -1))
	if round_index < 0 or round_index >= tracks.size():
		return {}
	var authored_division := String(definition.get("division_id", ""))
	var division_id := _sanitize_division(selected_division if authored_division.is_empty() else authored_division)
	var category_chassis_id := String(definition.get("category_chassis_id", selected_chassis))
	if not GameDatabase.has_chassis(category_chassis_id):
		category_chassis_id = selected_chassis
	var race_category_id := String(GameDatabase.get_race_category_for_chassis(category_chassis_id).get("id", selected_category_id))
	var ruleset_id := String(definition.get("ruleset_id", "division_locked"))
	var ruleset := GameDatabase.get_ruleset(ruleset_id)
	if ruleset.is_empty():
		ruleset_id = "open_mixed" if bool(definition.get("mixed_divisions", false)) else "division_locked"
		ruleset = GameDatabase.get_ruleset(ruleset_id)
	var mixed_divisions := bool(definition.get("mixed_divisions", false))
	var grid_policy := "mixed" if mixed_divisions else "division"
	var performance_class_id := String(definition.get("performance_class_id", ruleset.get("performance_class_id", "tuned")))
	if GameDatabase.get_performance_class(performance_class_id).is_empty():
		performance_class_id = "tuned"
	var performance_class := GameDatabase.get_performance_class(performance_class_id)
	var profile_loadouts: Dictionary = profile_context.get("loadouts", profile.get("loadouts", {}))

	var entrants: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	var has_player := false
	var raw_entrants: Variant = source.get("entrants", [])
	if not raw_entrants is Array:
		return {}
	for raw_entrant: Variant in raw_entrants:
		if not raw_entrant is Dictionary:
			continue
		var entrant: Dictionary = raw_entrant
		var entrant_id := String(entrant.get("id", ""))
		if entrant_id.is_empty() or seen_ids.has(entrant_id):
			continue
		seen_ids[entrant_id] = true
		has_player = has_player or entrant_id == "player"
		var entrant_name := String(entrant.get("name", "PILOTE")).strip_edges().substr(0, 24)
		if entrant_name.is_empty():
			entrant_name = "PILOTE"
		var chassis_id := String(entrant.get("chassis_id", selected_chassis if entrant_id == "player" else _fallback_chassis_id(entrants.size(), division_id, grid_policy)))
		if not GameDatabase.has_chassis(chassis_id):
			return {}
		if grid_policy == "division" and chassis_id != category_chassis_id:
			if source_version < SAVE_VERSION:
				chassis_id = category_chassis_id
			else:
				return {}
		if grid_policy == "division" and String(GameDatabase.get_chassis(chassis_id).get("division_id", "")) != division_id:
			return {}
		var entrant_chassis := GameDatabase.get_chassis(chassis_id)
		var constructor_locomotion_id := LocomotionCatalog.get_default_configuration_id(chassis_id)
		var requested_locomotion_id := String(entrant.get("locomotion_id", constructor_locomotion_id))
		var homologated_locomotion := LocomotionCatalog.homologate_configuration(entrant_chassis, requested_locomotion_id, performance_class)
		if homologated_locomotion.is_empty() or String(homologated_locomotion.get("family_id", "")) != chassis_id:
			homologated_locomotion = LocomotionCatalog.get_configuration(constructor_locomotion_id)
		var locomotion_id := String(homologated_locomotion.get("id", constructor_locomotion_id))
		var paint := String(entrant.get("paint", entrant_chassis.get("paint", "#5EE7FF")))
		if not Color.html_is_valid(paint):
			paint = String(entrant_chassis.get("paint", "#5EE7FF"))
		var loadout_source: Variant = entrant.get("loadout", profile_loadouts.get(chassis_id, {}))
		entrants.append({
			"id": entrant_id,
			"racer_id": entrant_id,
			"name": entrant_name,
			"pilot_id": String(entrant.get("pilot_id", "player" if entrant_id == "player" else entrant_id)),
			"chassis_id": chassis_id,
			"division_id": String(entrant_chassis.get("division_id", division_id)),
			"race_category_id": String(GameDatabase.get_race_category_for_chassis(chassis_id).get("id", chassis_id)),
			"locomotion_id": locomotion_id,
			"paint": Color(paint).to_html(false).to_upper(),
			"loadout": RaceRules.modules(_sanitize_loadout(loadout_source, chassis_id), chassis_id, performance_class_id, int(homologated_locomotion.get("power_draw",0))),
			"module_variant": String(entrant.get("module_variant", "standard")),
			"points": clampi(int(entrant.get("points", 0)), 0, 9999),
			"finishes": Table.history(entrant.get("finishes"),round_index),
		})
	if entrants.size() != CHAMPIONSHIP_RACER_COUNT or not has_player:
		return {}

	var completed_tracks: Array[String] = []
	for track_index in range(round_index):
		completed_tracks.append(tracks[track_index])
	var approved := {
		"active": true,
		"abandoned": false,
		"championship_id": championship_id,
		"cup_id": championship_id,
		"name": String(definition.get("name", championship_id)),
		"difficulty": difficulty,
		"division_id": division_id,
		"race_category_id": race_category_id,
		"category_chassis_id": category_chassis_id,
		"ruleset_id": ruleset_id,
		"grid_policy": grid_policy,
		"mixed_divisions": mixed_divisions,
		"performance_class_id": performance_class_id,
		"round_index": round_index,
		"tracks": tracks,
		"completed_tracks": completed_tracks,
		"entrants": entrants,
		"champion_id": "",
	}
	if is_raid:
		approved["raid"] = definition.raid
	return approved


func _default_loadout(chassis_id: String = "") -> Dictionary:
	return RaceRules.defaults(chassis_id)


func _sanitize_loadout(value: Variant, chassis_id: String = "") -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var output := _default_loadout(chassis_id)
	var division_id := String(GameDatabase.get_chassis(chassis_id).get("division_id", ""))
	for slot_id: String in output.keys():
		var option_id := String(source.get(slot_id, output[slot_id]))
		if not GameDatabase.get_module_option(slot_id, option_id).is_empty() and GameDatabase.is_module_allowed_for_division(option_id, division_id):
			output[slot_id] = option_id
	return output


func _sanitize_camera_view(value: String) -> String:
	return value if value in ["tps", "fps"] else "tps"


func _sanitize_grid_policy(value: String) -> String:
	# Fail closed: malformed or future policies can never silently open a grid.
	return "mixed" if value == "mixed" else "division"


func _sanitize_division(value: String) -> String:
	return value if not GameDatabase.get_division(value).is_empty() else "command"


func _sanitize_track_list(value: Variant, is_raid := false) -> Array[String]:
	var output: Array[String] = []
	if not value is Array:
		return output
	for raw_id: Variant in value:
		var track_id := String(raw_id)
		if GameDatabase.has_track(track_id) and (track_id in Atlas.ROUTES)==is_raid and track_id not in output:
			output.append(track_id)
	return output


func _fallback_chassis_id(index: int, division_id: String, grid_policy: String) -> String:
	var pool: Array[Dictionary] = GameDatabase.get_all_chassis() if grid_policy == "mixed" else GameDatabase.get_chassis_for_division(division_id)
	if pool.is_empty():
		return "biped"
	return String(pool[index % pool.size()].get("id", "biped"))


func _read_profile_candidate(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"exists": false, "valid": false, "data": {}}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"exists": true, "valid": false, "data": {}}
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK:
		return {"exists": true, "valid": false, "data": {}}
	var decoded: Variant = parser.data
	if decoded is Dictionary:
		return {"exists": true, "valid": true, "data": decoded}
	return {"exists": true, "valid": false, "data": {}}


func _archive_invalid_file(source_path: String, corrupt_path: String) -> void:
	if not FileAccess.file_exists(source_path):
		return
	var corrupt_absolute := ProjectSettings.globalize_path(corrupt_path)
	if FileAccess.file_exists(corrupt_path):
		DirAccess.remove_absolute(corrupt_absolute)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(source_path), corrupt_absolute)


func _report_save_failure(message: String) -> void:
	push_warning(message)
	save_failed.emit(message)
