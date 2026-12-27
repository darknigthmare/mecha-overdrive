extends SceneTree

const Convoy := preload("res://scripts/systems/convoy.gd")
var menu: MainMenuScreen
var launched: Dictionary
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)

func _button(id: String) -> Button:
	return menu.find_child(id, true, false) as Button

func _press(id: String) -> void:
	var button := _button(id)
	_check(button != null and not button.disabled, "Commande indisponible " + id)
	if button and not button.disabled:
		button.pressed.emit()

func _check_text() -> void:
	for node: Node in menu.find_children("*", "Label", true, false):
		var line := node as Label
		var font := line.get_theme_font("font")
		var size := line.get_theme_font_size("font_size")
		if line.autowrap_mode == TextServer.AUTOWRAP_OFF:
			_check(font.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= line.size.x, "Largeur " + line.text)
		_check(line.get_line_count() * line.get_line_height() <= line.size.y + 1, "Hauteur " + line.text)
	for node: Node in menu.find_children("*", "Button", true, false):
		var button := node as Button
		var size := button.get_theme_font_size("font_size")
		var text_size := button.get_theme_font("font").get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var margin := 200 if button.name in [&"Convoy", &"Contracts"] else 40
		_check(text_size.x <= button.size.x - margin and text_size.y <= button.size.y, "Bouton " + button.text)

func _exercise() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var path := "user://convoy_menu_%s" % Time.get_ticks_usec()
	save._save_path = path + ".json"
	save._temp_path = path + ".tmp"
	save._backup_path = path + ".bak"
	save.profile = save._default_profile()
	save.profile.settings = {"reduced_motion": true, "large_text": true, "high_contrast": true}
	menu = preload("res://scenes/main_menu.tscn").instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
	await process_frame
	_press("Play")
	_check_text()
	_press("Convoy")
	var routes := Convoy.offers(Convoy.read(null))
	_check(routes.size() == 2 and not _button("ResetConvoy"), "Deux routes au départ")
	_check_text()
	_press("Leg_" + routes[1].id)
	_press("Back")
	_check(root.gui_get_focus_owner() == _button("Leg_" + routes[1].id), "Retour à la route choisie")
	_press("Back")
	_check(root.gui_get_focus_owner() == _button("Convoy"), "Retour aux modes")
	_press("Convoy")
	_press("Leg_" + routes[0].id)
	for category: Dictionary in GameDatabase.RACE_CATEGORIES:
		_press("ChangeCraft")
		_check(not _button("Open"), "Aucun changement de règlement")
		_press("Craft_" + category.chassis_id)
		_check(menu._craft == category.chassis_id, "Châssis " + category.chassis_id)
		_check_text()
	_press("ChangeCraft")
	_press("Craft_tracked")
	_press("Podium")
	_check_text()
	save._temp_path = "user://missing_convoy_path/not_saved.tmp"
	_press("StartConvoy")
	_check(launched.is_empty() and menu._note.text.contains("refusé"), "Départ refusé sans sauvegarde")
	save._temp_path = path + ".tmp"
	_press("StartConvoy")
	_check(launched.get("category_chassis_id") == "tracked" and launched.has("convoy"), "Pod au départ")
	_check(save.profile.selected_chassis == "biped", "Hangar préservé")
	save.load_profile()
	menu.open_convoy()
	_check(not _button("Leg_" + routes[1].id), "Seule la route engagée est disponible")
	_check_text()
	_press("Leg_" + routes[0].id)
	_check(not _button("ChangeCraft") and not _button("Standard") and menu._risk and menu._craft == "tracked", "Châssis et prime conservés")
	_check_text()
	_press("Back")
	_press("ResetConvoy")
	_check(root.gui_get_focus_owner() == _button("Cancel"), "Confirmation sans abandon par défaut")
	_check_text()
	_press("Cancel")
	_check(save.profile.convoy.locked == routes[0].id, "Annuler conserve la tournée")
	_press("ResetConvoy")
	_press("Confirm")
	_check(_button("Leg_" + routes[1].id) != null and not _button("ResetConvoy"), "Réinitialisation confirmée")
	save.profile.selected_chassis = "tracked"
	for history: Array in [[], ["forge"], ["red", "spores"], ["red", "signal"], ["forge", "spores", "echo"]]:
		save.profile.convoy = Convoy.read({"version": 1, "path": history, "clears": 1, "spares": 1, "best": {"charter": 1400}})
		menu.open_convoy()
		_check_text()
		for leg: Dictionary in Convoy.offers(save.profile.convoy):
			_press("Leg_" + leg.id)
			_check(menu._craft == "tracked", "Pod présélectionné depuis le hangar")
			_check_text()
			_press("Podium")
			_check_text()
			_press("Back")
	menu.queue_free()
	await process_frame
	for suffix: String in [".json", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	if failures == 0:
		print("CONVOY MENU PASS — navigation, machine, prime, sauvegarde et abandon")
	quit(1 if failures else 0)
