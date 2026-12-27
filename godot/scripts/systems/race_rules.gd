extends RefCounted
## The hangar is read-only here. Preflight and race setup resolve the same
## physical mount, module tiers, power cap and four upgrade levels.

static func defaults(chassis_id: String = "") -> Dictionary:
	var output: Dictionary = {}
	var chassis := GameDatabase.get_chassis(chassis_id)
	var authored: Dictionary = chassis.get("default_loadout", {}) if chassis.get("default_loadout", {}) is Dictionary else {}
	for slot: Dictionary in GameDatabase.MODULE_SLOTS:
		var slot_id := String(slot.get("id", ""))
		var option_id := String(authored.get(slot_id, slot.get("default_option_id", "")))
		if not slot_id.is_empty() and not GameDatabase.get_module_option(slot_id, option_id).is_empty():
			output[slot_id] = option_id
	return output


static func modules(value: Variant, chassis_id: String, performance_class_id: String, reserved_power: int = 0) -> Dictionary:
	var authored_defaults := defaults(chassis_id)
	var performance_class := GameDatabase.get_performance_class(performance_class_id)
	if String(performance_class.get("module_policy", "all")) == "defaults_only":
		return authored_defaults
	var source: Dictionary = value if value is Dictionary else {}
	var division_id := String(GameDatabase.get_chassis(chassis_id).get("division_id", ""))
	var max_tier := int(performance_class.get("max_module_tier", 1))
	var available_power := maxi(0, int(performance_class.get("module_power_budget", 0)) - maxi(0, reserved_power))
	var used_power := 0
	var output: Dictionary = {}
	for slot: Dictionary in GameDatabase.MODULE_SLOTS:
		var slot_id := String(slot.get("id", ""))
		var safe_option_id := String(slot.get("default_option_id", ""))
		var option_id := String(source.get(slot_id, authored_defaults.get(slot_id, safe_option_id)))
		var option := GameDatabase.get_module_option(slot_id, option_id)
		var option_power := maxi(0, int(option.get("power_draw", 0)))
		if not option.is_empty() and int(option.get("tier", 0)) <= max_tier and used_power + option_power <= available_power and GameDatabase.is_module_allowed_for_division(option_id, division_id):
			output[slot_id] = option_id
			used_power += option_power
		else:
			output[slot_id] = safe_option_id
	return output


static func upgrades(profile: Dictionary, chassis_id: String, performance_class_id: String) -> Dictionary:
	var performance_class := GameDatabase.get_performance_class(performance_class_id)
	var maximum := clampi(int(performance_class.get("max_upgrade_level", 2)), 0, 4)
	var all_upgrades: Variant = profile.get("upgrades", {})
	if all_upgrades is Dictionary:
		var upgrades: Dictionary = all_upgrades
		var selected: Variant = upgrades.get(chassis_id, upgrades)
		if selected is Dictionary:
			var selected_upgrades: Dictionary = selected
			var output: Dictionary = {}
			for upgrade_id: String in GameDatabase.get_upgrade_ids():
				output[upgrade_id] = clampi(int(selected_upgrades.get(upgrade_id, 0)), 0, maximum)
			return output
	return {}


static func report(profile: Dictionary, chassis_id: String, class_id: String, entered: Dictionary = {}) -> Dictionary:
	var chassis := GameDatabase.get_chassis(chassis_id)
	var rules := GameDatabase.get_performance_class(class_id)
	if chassis.is_empty() or rules.is_empty():
		return {}
	var current := String(Dictionary(profile.get("locomotions",{})).get(chassis_id,LocomotionCatalog.get_default_configuration_id(chassis_id)))
	var raw := LocomotionCatalog.get_configuration(current)
	var requested := String(entered.get("locomotion_id",current))
	var drive := LocomotionCatalog.homologate_configuration(chassis,requested,rules)
	var reserved := int(drive.get("power_draw",0))
	var hangar: Dictionary = Dictionary(profile.get("loadouts",{})).get(chassis_id,defaults(chassis_id))
	var actual := modules(entered.get("loadout",hangar),chassis_id,class_id,reserved)
	var total := reserved
	var max_tier := int(rules.max_module_tier)
	var locked := not entered.is_empty()
	var rows: Array[Dictionary] = []
	var cause := "Grille figée" if locked else "Constructeur" if class_id=="stock" else "Hors classe"
	rows.append(_row("Locomotion",String(raw.get("short_name","Usine")),String(drive.short_name),cause))
	for slot: Dictionary in GameDatabase.MODULE_SLOTS:
		var old := GameDatabase.get_module_option(slot.id,hangar.get(slot.id,slot.default_option_id))
		var allowed := GameDatabase.get_module_option(slot.id,actual[slot.id])
		total += int(allowed.power_draw)
		var reason := "Grille figée" if locked else "Constructeur" if class_id=="stock" else "Hors classe" if int(old.get("tier",0))>max_tier else "Puissance"
		rows.append(_row(slot.name,String(old.get("name","Usine")),allowed.name,reason))
	var next := upgrades(profile,chassis_id,class_id)
	var old_levels := upgrades(profile,chassis_id,"unlimited")
	for key: String in GameDatabase.get_upgrade_ids():
		rows.append(_row(GameDatabase.UPGRADES[key].name,"Niveau %d"%old_levels.get(key,0),"Niveau %d"%next.get(key,0),"Plafond"))
	var changes := 0
	for row in rows:
		if row.changed:
			changes += 1
	return {"rows":rows,"total":total,"changes":changes,"locomotion_id":drive.id,"loadout":actual,"upgrades":next}


static func _row(slot: String, before: String, after: String, reason: String) -> Dictionary:
	return {"name":slot,"before":before,"after":after,"changed":before!=after,"why":reason if before!=after else "Conservé"}
