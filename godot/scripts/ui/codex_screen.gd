extends Control
class_name CodexScreen

signal back_requested

const Purse := preload("res://scripts/systems/race_purse.gd")
const ThemeFactory = preload("res://scripts/ui/ui_theme.gd")
const LoreData = preload("res://scripts/data/lore_database.gd")
const LeagueArt = preload("res://scripts/ui/league_art.gd")

@onready var chassis_tab: Button = %ChassisTab
@onready var tracks_tab: Button = %TracksTab
@onready var pilots_tab: Button = %PilotsTab
@onready var items_tab: Button = %ItemsTab
@onready var lore_tab: Button = %LoreTab
@onready var entries_list: ItemList = %EntriesList
@onready var count_summary: Label = %CountSummary
@onready var detail_eyebrow: Label = %DetailEyebrow
@onready var detail_title: Label = %DetailTitle
@onready var detail_subtitle: Label = %DetailSubtitle
@onready var detail_description: Label = %DetailDescription
@onready var feature_name: Label = %FeatureName
@onready var feature_description: Label = %FeatureDescription
@onready var telemetry_label: Label = %TelemetryLabel
@onready var index_value: Label = %IndexValue
@onready var back_button: Button = %BackButton

var _category := &"chassis"
var _entries: Array[Dictionary] = []


func _ready() -> void:
	theme = ThemeFactory.create_theme(_settings())
	lore_tab.text = "UNIVERS  //  %d"%LoreData.count()
	entries_list.fixed_icon_size = Vector2i(74, 62)
	entries_list.add_theme_font_size_override("font_size", 23 if _settings().get("large_text", false) else 21)
	for body: Label in [detail_description, feature_description]:
		body.add_theme_font_size_override("font_size", 25 if _settings().get("large_text", false) else 23)
	chassis_tab.pressed.connect(_set_category.bind(&"chassis"))
	tracks_tab.pressed.connect(_set_category.bind(&"tracks"))
	pilots_tab.pressed.connect(_set_category.bind(&"pilots"))
	items_tab.pressed.connect(_set_category.bind(&"items"))
	lore_tab.pressed.connect(_set_category.bind(&"lore"))
	entries_list.item_selected.connect(_show_entry)
	back_button.pressed.connect(func() -> void: back_requested.emit())
	_set_category(&"chassis")
	call_deferred("_configure_focus")


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree() and is_node_ready():
		theme = ThemeFactory.create_theme(_settings())


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back_requested.emit()
	elif event.is_action_pressed(&"ui_page_up"):
		get_viewport().set_input_as_handled()
		_cycle_category(-1)
	elif event.is_action_pressed(&"ui_page_down"):
		get_viewport().set_input_as_handled()
		_cycle_category(1)


func refresh() -> void:
	theme = ThemeFactory.create_theme(_settings())
	_set_category(_category)


func _set_category(category: StringName) -> void:
	_category = category
	match category:
		&"tracks": _entries = GameDatabase.get_all_tracks()
		&"pilots": _entries = _pilot_entries()
		&"items": _entries = GameDatabase.get_all_items()
		&"lore": _entries = LoreData.get_all()
		_: _entries = GameDatabase.get_all_chassis()
	chassis_tab.set_pressed_no_signal(category == &"chassis")
	tracks_tab.set_pressed_no_signal(category == &"tracks")
	pilots_tab.set_pressed_no_signal(category == &"pilots")
	items_tab.set_pressed_no_signal(category == &"items")
	lore_tab.set_pressed_no_signal(category == &"lore")
	_populate_list()


func _cycle_category(direction: int) -> void:
	var categories: Array[StringName] = [&"chassis", &"tracks", &"pilots", &"items", &"lore"]
	var index := categories.find(_category)
	_set_category(categories[posmod(index + direction, categories.size())])
	entries_list.grab_focus()


func _populate_list() -> void:
	entries_list.clear()
	for index in range(_entries.size()):
		var entry := _entries[index]
		var icon := _illustration(entry)
		entries_list.add_item(_entry_label(entry, index), icon)
		entries_list.set_item_metadata(index, String(entry.get("id", "")))
	count_summary.text = "%d ARCHITECTURES   •   %d ENGAGÉS   •   %d CIRCUITS   •   %d ARCHIVES" % [
		GameDatabase.CHASSIS.size(), GameDatabase.PILOTS.size() + 1, GameDatabase.TRACKS.size(), LoreData.count(),
	]
	if not _entries.is_empty():
		entries_list.select(0)
		_show_entry(0)


func _illustration(entry: Dictionary) -> Texture2D:
	var id := String(entry.get("id", ""))
	if _category == &"pilots" and id == "player":
		var current := _profile()
		var kit := LoreData.Gear.for_chassis(current,String(current.get("selected_chassis","biped")))
		return LeagueArt.credential(kit.pilot)
	if _category == &"lore":
		if entry.has("licence"):
			return LeagueArt.credential(entry.licence)
		match id:
			"mara_vex": return LeagueArt.picture(&"pilots", "vex")
			"circuit_zero": return LeagueArt.picture(&"tracks", "caldera")
			"hangar_08": return load("res://assets/textures/openai/garage_bay.png") as Texture2D
			"grand_tour": return load("res://assets/textures/openai/intergalactic_crown_race.png") as Texture2D
			"season_three": return load("res://assets/textures/openai/paddock.png") as Texture2D
			"third_crown_clause": return LeagueArt.picture(&"tracks", "orbital")
			"five_divisions": return LeagueArt.picture(&"chassis", "tripod")
			"grid_ten": return LeagueArt.picture(&"chassis", "tracked")
	return LeagueArt.picture(_category, id)


func _entry_label(entry: Dictionary, index: int) -> String:
	var key := "callsign" if _category == &"pilots" else "title" if _category == &"lore" else "name"
	return "%02d   /   %s" % [index + 1, entry.get(key, "—")]


func _show_entry(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	var entry := _entries[index]
	var art := %DetailArt as TextureRect
	art.texture = _illustration(entry)
	art.visible = art.texture != null
	index_value.text = "%02d / %02d" % [index + 1, _entries.size()]
	match _category:
		&"tracks": _show_track(entry)
		&"pilots": _show_pilot(entry)
		&"items": _show_item(entry)
		&"lore": _show_lore(entry)
		_: _show_chassis(entry)


func _show_chassis(entry: Dictionary) -> void:
	detail_eyebrow.text = "ARCHITECTURE // %s" % String(entry.get("category", "INCONNUE"))
	detail_title.text = String(entry.get("name", "CHÂSSIS")).to_upper()
	detail_subtitle.text = String(entry.get("subtitle", "Configuration de course"))
	detail_description.text = String(entry.get("description", ""))
	feature_name.text = String(entry.get("ability", "SYSTÈME PROPRIÉTAIRE")).to_upper()
	feature_description.text = String(entry.get("ability_description", ""))
	var stats: Dictionary = entry.get("stats", {})
	telemetry_label.text = "VITESSE  %3d     ACCÉL.  %3d     MANIABILITÉ  %3d\nBLINDAGE %3d     STABILITÉ %3d     RÉACTEUR     %3d\nCONFIGURATIONS LOCOMOTRICES  50" % [
		int(stats.get("speed", 0)), int(stats.get("acceleration", 0)), int(stats.get("handling", 0)),
		int(stats.get("armor", 0)), int(stats.get("stability", 0)), int(stats.get("reactor", 0)),
	]


func _show_track(entry: Dictionary) -> void:
	detail_eyebrow.text = "CIRCUIT // %s" % String(entry.get("region", "SECTEUR NON CARTOGRAPHIÉ"))
	detail_title.text = String(entry.get("name", "CIRCUIT")).to_upper()
	var tags: Array = entry.get("tags", [])
	detail_subtitle.text = "   •   ".join(PackedStringArray(tags))
	detail_description.text = String(entry.get("description", ""))
	feature_name.text = "DANGER %d / 5" % int(entry.get("difficulty", 1))
	var hazards: Array = entry.get("hazards", [])
	var names := {
		"vent": "évents", "debris": "débris", "sand": "sable", "ice": "verglas",
		"gravity": "gravité variable", "mud": "boue", "spores": "spores",
		"rain": "pluie", "crosswind": "vent latéral", "current": "courants",
		"pressure": "pression", "lava": "lave", "eruption": "éruptions",
	}
	var warnings := PackedStringArray()
	for hazard: String in hazards:
		warnings.append(names.get(hazard, hazard))
	feature_description.text = "Sur la piste    /    " + " et ".join(warnings)
	var craft := String(_profile().get("selected_chassis", "biped"))
	var laps := int(entry.get("default_laps", 3))
	telemetry_label.text = "TOURS STANDARD  %d\nCIBLE  %s   /   %s\nPROTOCOLES  RAPIDE • CHRONO • ÉLIMINATION • GRAND PRIX" % [
		laps, _format_time(Purse.target(entry.id,craft,laps)), String(GameDatabase.get_chassis(craft).name).to_upper(),
	]


func _show_pilot(entry: Dictionary) -> void:
	var callsign := String(entry.get("callsign", entry.get("name", "PILOTE"))).to_upper()
	var trait_id := String(entry.get("trait", "adaptive"))
	detail_eyebrow.text = "PILOTE // %s" % String(entry.get("team", "INDÉPENDANT")).to_upper()
	detail_title.text = String(entry.get("name", callsign)).to_upper()
	detail_subtitle.text = "INDICATIF %s   •   ORIGINE %s" % [callsign, String(entry.get("origin", "NEXUS")).to_upper()]
	detail_description.text = String(entry.get("bio", "Pilote homologué pour le Grand Tour des Huit Mondes."))
	var rival := String(entry.get("id",""))
	if LoreData.Gear.SEATS.has(rival):
		detail_subtitle.text += "   •   "+LeagueArt.Licence.origin(LoreData.Gear.SEATS[rival])
	feature_name.text = "STYLE // %s" % _trait_name(trait_id)
	feature_description.text = _trait_description(trait_id)
	telemetry_label.text = "ÉCURIE       %s\nORIGINE      %s\nSTATUT       %s" % [String(entry.get("team", "INDÉPENDANT")).to_upper(), String(entry.get("origin", "NEXUS")).to_upper(), "PLACE DU JOUEUR" if bool(entry.get("player", false)) else "RIVAL ACTIF"]


func _show_item(entry: Dictionary) -> void:
	detail_eyebrow.text = "ARSENAL DE COURSE"
	detail_title.text = String(entry.get("name", "OBJET")).to_upper()
	detail_subtitle.text = "IDENTIFIANT TACTIQUE    /    %s" % String(entry.get("short", entry.get("id", "--"))).to_upper()
	detail_description.text = String(entry.get("description", ""))
	feature_name.text = _item_role(String(entry.get("kind", "")))
	feature_description.text = "Activation instantanée. Un seul module peut être conservé à la fois. La distribution favorise les pilotes distancés."
	telemetry_label.text = "COMPATIBILITÉ  10 / 10 CHÂSSIS\nHOMOLOGATION   CIRCUIT ZERO\nSÉCURITÉ       DÉCHARGE À ÉNERGIE LIMITÉE"


func _show_lore(entry: Dictionary) -> void:
	detail_eyebrow.text = String(entry.get("epoch", "ARCHIVE DU NEXUS"))
	detail_title.text = String(entry.get("title", "ARCHIVE")).to_upper()
	detail_subtitle.text = String(entry.get("subtitle", "Dossier de Circuit Zero"))
	detail_description.text = String(entry.get("description", ""))
	feature_name.text = String(entry.get("protocol", "PROTOCOLE")).to_upper()
	feature_description.text = String(entry.get("protocol_description", ""))
	telemetry_label.text = String(entry.get("telemetry", "DONNÉES CLASSIFIÉES"))


func _pilot_entries() -> Array[Dictionary]:
	var entries := GameDatabase.get_all_pilots()
	var profile := _profile()
	entries.push_front({
		"id": "player",
		"name": String(profile.get("pilot_name", "PILOTE 01")),
		"callsign": String(profile.get("pilot_name", "PILOTE 01")),
		"paint": "#5EE7FF",
		"trait": "adaptive",
		"team": "Hangar 08",
		"origin": "Licence libre",
		"bio": "Dernière recrue indépendante de la Saison 03. Votre architecture, votre locomotion et vos résultats écrivent ce dossier.",
		"player": true,
	})
	return entries


func _trait_name(trait_id: String) -> String:
	match trait_id:
		"aggressive": return "ATTAQUE TARDIVE"
		"technical": return "PRÉCISION TECHNIQUE"
		"defensive": return "DÉFENSE DE LIGNE"
		"opportunist": return "OPPORTUNISME"
		"clean_line": return "TRAJECTOIRE PROPRE"
		"rammer": return "CONTACT CONTRÔLÉ"
		"strategist": return "GESTION TACTIQUE"
		"drifter": return "DÉRIVE ORBITALE"
		_: return "ADAPTATION"


func _trait_description(trait_id: String) -> String:
	match trait_id:
		"aggressive": return "Ferme les portes tôt et réserve ses attaques pour les derniers secteurs."
		"technical": return "Privilégie les apex réguliers et anticipe les changements d’adhérence."
		"defensive": return "Protège sa ligne et conserve ses systèmes défensifs sous pression."
		"opportunist": return "Exploite les contacts, dangers et erreurs de la grille sans prévenir."
		"clean_line": return "Évite les contacts inutiles et construit sa vitesse sur la constance."
		"rammer": return "Transforme sa masse et les collisions en outils de dépassement."
		"strategist": return "Adapte objets et trajectoire à la position, aux menaces et au tour restant."
		"drifter": return "Utilise la glisse pour conserver son élan dans les changements de gravité."
		_: return "Change de ligne et de tactique selon le monde, la grille et les dangers."


func _item_role(kind: String) -> String:
	match kind:
		"projectile": return "INTERCEPTION À DISTANCE"
		"area": return "CONTRÔLE DE PELOTON"
		"defense": return "PROTECTION ACTIVE"
		"mobility": return "SURCHARGE DE MOBILITÉ"
		"trap": return "CONTRÔLE DE TRAJECTOIRE"
		"repair": return "RESTAURATION D’INTÉGRITÉ"
		_: return "SYSTÈME DE COURSE"


func _configure_focus() -> void:
	ThemeFactory.connect_focus_chain([chassis_tab, tracks_tab, pilots_tab, items_tab, lore_tab, entries_list, back_button])
	ThemeFactory.connect_focus_chain([chassis_tab, tracks_tab, pilots_tab, items_tab, lore_tab], true)
	entries_list.grab_focus()


func _format_time(seconds: float) -> String:
	var minutes := floori(seconds / 60.0)
	var remainder := seconds - minutes * 60.0
	return "%02d:%05.2f" % [minutes, remainder]


func _profile() -> Dictionary:
	var save := get_node_or_null("/root/SaveSystem")
	if save == null:
		return {}
	var value: Variant = save.get("profile")
	return Dictionary(value).duplicate(true) if value is Dictionary else {}


func _settings() -> Dictionary:
	var profile := _profile()
	var value: Variant = profile.get("settings", {})
	if value is Dictionary:
		return value
	return {}
