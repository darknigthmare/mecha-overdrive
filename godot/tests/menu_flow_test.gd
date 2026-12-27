extends SceneTree

const Art = preload("res://scripts/ui/league_art.gd")
const Menu = preload("res://scenes/main_menu.tscn")
var menu: MainMenuScreen
var launched: Dictionary
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		push_error(detail)

func _button(id: String) -> Button:
	return menu.find_child(id, true, false) as Button

func _press(id: String) -> void:
	var button := _button(id)
	_check(button != null and not button.disabled, "Commande indisponible " + id)
	if button and not button.disabled:
		button.pressed.emit()

func _exercise() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var session := root.get_node("GameSession") as GameSessionService
	var profile := save.profile
	var championship := session.championship
	save.profile = save._default_profile()
	save.profile.settings = {"reduced_motion": true, "large_text": true}
	session.championship = {}
	for section: StringName in [&"items", &"tracks", &"pilots", &"chassis"]:
		var ids: Array = {&"items": Art.ITEMS, &"tracks": Art.TRACKS, &"pilots": Art.PILOTS, &"chassis": Art.CRAFT.keys()}[section]
		for id: String in ids:
			var sprite := Art.picture(section, id) as AtlasTexture
			_check(sprite and sprite.atlas and Rect2(Vector2.ZERO, sprite.atlas.get_size()).encloses(sprite.region), "Découpe hors de l’atlas " + id)
	menu = Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(config: Dictionary) -> void: launched = config)
	await process_frame
	_check(root.gui_get_focus_owner() == _button("Play") and not _button("Mode_quick"), "Accueil autonome")
	_press("Play")
	_check(not _button("Track_foundry"), "Aucun circuit sur l’écran des modes")
	_press("Mode_quick")
	for chassis: Dictionary in GameDatabase.CHASSIS:
		_check(_button("Craft_" + chassis.id) != null, "Catégorie " + chassis.id)
	_press("Craft_tracked")
	for track: Dictionary in GameDatabase.TRACKS:
		_check(_button("Track_" + track.id) != null, "Circuit " + track.id)
	_press("Track_dunes")
	_check(not _button("Start") and _button("Layout_0") and _button("Layout_3"),"Étape de choix du tracé")
	_press("Layout_2")
	_check(_button("DriveDamage") != null and menu._drive_damage, "Avaries actives par défaut")
	var with_damage := menu._key_for("dunes", "quick")
	_press("DriveDamage")
	_check(with_damage != menu._key_for("dunes", "quick"), "Records séparés")
	_press("DriveDamage")
	_press("Level_ace")
	_press("Start")
	_check(launched.get("drive_damage", false) and launched.record_key == with_damage, "Avaries transmises à la course")
	_check(launched.get("variant")==2 and launched.get("track_id") == "dunes" and launched.get("difficulty") == "ace", "Circuit et niveau appliqués")
	for racer: Dictionary in launched.get("roster", []):
		_check(racer.chassis_id == "tracked", "Grille Pod dédiée")
	_check(save.profile.selected_chassis == "biped", "Le hangar doit rester intact")
	_press("Back")
	_check(root.gui_get_focus_owner()==_button("Layout_2"), "Retour à la variante choisie")
	_press("Back")
	_check(root.gui_get_focus_owner() == _button("Track_dunes"), "Retour au circuit choisi")
	_press("Back")
	_press("Open")
	_press("Track_canopy")
	_press("Layout_0")
	_press("Start")
	_check(launched.get("mixed_divisions", false), "Grille libre explicite")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("Mode_time_trial")
	_check(not _button("Open"), "Aucune grille en solo")
	_press("Craft_orb")
	_press("Track_glacier")
	_press("Layout_3")
	_check(not _button("Level_ace"), "Pas de difficulté artificielle en solo")
	_press("Start")
	_check(launched.get("variant")==3 and "+v3" in launched.record_key,"Chrono technique distinct")
	_check(launched.get("racer_count") == 1 and not launched.get("items_enabled", true), "Chrono solo")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("Back")
	session.championship = {"active": true, "championship_id": "command_cup", "name": "Coupe Bipède", "tracks": ["foundry", "glacier"], "difficulty": "ace", "round_index": 1}
	var before := session.championship.duplicate(true)
	_press("Mode_grand_prix")
	_press("Craft_hover")
	_check(_button("Start") and not _button("Track_foundry"), "Calendrier imposé")
	_press("Start")
	_check(root.gui_get_focus_owner() == _button("Cancel"), "Remplacement annulé par défaut")
	_press("Cancel")
	_check(session.championship == before, "Annuler préserve le championnat")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("GrandPrixButton")
	_check(not _button("Level_ace") and menu.get("_track") == "glacier", "Reprise à la bonne manche")
	_press("Back")
	_press("Options")
	_press("Controls")
	_press("Back")
	_press("Back")
	_press("Career")
	_press("Back")
	menu.queue_free()
	save.profile = profile
	session.championship = championship
	await process_frame
	if failures == 0:
		print("MECHA MENU FLOW: PASS — 35 atlas regions, solo, dedicated, mixed, resume and cancel")
	quit(1 if failures else 0)
