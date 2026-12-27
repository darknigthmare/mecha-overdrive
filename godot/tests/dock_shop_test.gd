extends SceneTree

const DockShop := preload("res://scripts/ui/dock_shop.gd")
var save: SaveSystemService
var shop: DockShop
var failures := 0
var exits := 0
var _path := ""


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _button(id: String) -> Button:
	return shop.find_child(id, true, false) as Button


func _press(id: String) -> void:
	var button := _button(id)
	_check(button != null and not button.disabled, "Commande absente " + id)
	if button and not button.disabled:
		button.pressed.emit()


func _layout() -> void:
	await process_frame
	await process_frame
	var panel := shop._panel
	var rect := panel.get_global_rect()
	_check(rect.position.y >= 0 and rect.end.y <= shop.size.y, "Débordement vertical " + str(rect))
	_check(rect.position.x >= shop.size.x * 0.5 and rect.end.x <= shop.size.x, "Le commerce doit laisser la moitié de la vue libre.")
	for node: Node in panel.find_children("*", "Button", true, false):
		var btn := node as Button
		var text_size := btn.get_theme_font("font").get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, btn.get_theme_font_size("font_size"))
		_check(text_size.x + 32 <= btn.size.x, "Bouton rogné " + btn.text)
	for node: Node in panel.find_children("*", "Label", true, false):
		var label := node as Label
		_check(label.size.x > 0 and label.get_line_count() * label.get_line_height() <= label.size.y + 1, "Texte rogné " + label.text)


func _inventory() -> void:
	for frame: Dictionary in GameDatabase.CHASSIS:
		save.profile.selected_chassis = frame.id
		var regular := save.get_dock_offers(false)
		var used := save.get_dock_offers(true)
		_check(regular.size() > 2 and used.size() == 2, "Sélection " + frame.id)
		for item: Dictionary in regular:
			_check(not save.is_module_owned(item.id) and item.price == item.cost and GameDatabase.is_module_allowed_for_division(item.id, frame.division_id), "Pièce " + item.id)
		for item: Dictionary in used:
			_check(item.price == roundi(int(item.cost) * 0.7) and absi(item.drift) in [1, 2, 3], "Tarif et capteur")
		var stats: Dictionary = save.profile.stats
		stats.credits_earned = 499
		_check(save.get_dock_offers(true) == used, "Stock stable sous le seuil")
		stats.credits_earned = 500
		_check(save.get_dock_offers(true)[0].id == used[1].id, "Rotation des pièces")
		_check(not save.buy_dock_module(frame.id, used[0].id, true, -int(used[0].drift)), "Offre périmée")
		stats.credits_earned = 0
	save.profile.selected_chassis = "biped"
	var item := save.get_dock_offers(true)[0]
	_check(not save.buy_dock_module("tracked", item.id, false), "Châssis changé")
	_check(not save.buy_dock_module("biped", "core_hive_capacitor", false), "Division étrangère")
	_check(not save.buy_dock_module("biped", "absent", false), "Identifiant inconnu")
	_check(not save.buy_dock_module("biped", item.id, true), "Capteur non réglé")
	_check(not save.buy_dock_module("biped", item.id, true, item.drift), "Mauvaise correction")
	_check(not save.buy_dock_module("biped", item.id, false, 1), "Correction au comptoir")
	_check(not save.buy_dock_module("biped", "core_phase_lattice", false), "Solde insuffisant")
	_check(save.profile.credits == 1800, "Aucun débit sur les refus")


func _exercise() -> void:
	save = root.get_node("SaveSystem") as SaveSystemService
	_path = "user://dock_shop_%s" % Time.get_ticks_usec()
	save._save_path = _path + ".json"
	save._temp_path = _path + ".tmp"
	save._backup_path = _path + ".bak"
	save.profile = save._default_profile()
	_inventory()
	save.profile.settings = {"large_text": true, "high_contrast": true}
	shop = DockShop.new()
	root.add_child(shop)
	shop.closed.connect(func() -> void: exits += 1)
	shop.open_shop(false)
	shop.set_anchors_preset(Control.PRESET_TOP_LEFT)
	shop.size = Vector2(1280, 720)
	await _layout()
	_check(shop.size == Vector2(1280, 720), "Dimensions de la vue réduite")
	shop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_check(_button("Buy") != null and not _button("Inspect"), "Vente de neuf")
	var regular := save.get_dock_offers(false)
	for index in regular.size():
		await _layout()
		_check(shop._index == index, "Navigation")
		_press("Next")
	_check(shop._index == 0, "Retour au premier article")
	_press("Buy")
	await _layout()
	_check(_button("Cancel").has_focus(), "Annulation sélectionnée par défaut")
	_press("Cancel")
	_check(save.profile.credits == 1800, "Annulation sans débit")
	_press("Buy")
	_press("Pay")
	var bought := regular[0]
	_check(bought.id == "core_tactical_relay" and bought.price == 1650 and save.get_dock_offers(true)[0].price == 1155, "Exemple du guide")
	await _layout()
	_check(save.is_module_owned(bought.id) and save.profile.credits == 1800 - int(bought.cost), "Achat neuf")
	_check(not _button("Buy") and _button("Fit") != null, "Pose facultative")
	_check(not save.buy_dock_module("biped", bought.id, false), "Double achat")
	_press("Fit")
	save.load_profile()
	_check(save.get_loadout("biped")[bought.slot] == bought.id, "Pose sauvegardée")
	_press("Leave")
	_check(exits == 1 and not shop.visible, "Retour à pied")
	save.profile = save._default_profile()
	save.profile.selected_chassis = "tracked"
	save.profile.settings = {"large_text": true, "high_contrast": true}
	save.save_profile()
	var item := save.get_dock_offers(true)[0]
	var before := save.get_loadout()
	shop.open_shop(true)
	await _layout()
	_check(_button("Inspect") != null and not _button("Buy"), "Inspection obligatoire")
	_press("Inspect")
	await _layout()
	for tick in absi(item.drift):
		_press("Minus" if item.drift > 0 else "Plus")
	await _layout()
	_press("Buy")
	save._temp_path = "user://missing_shop_path/not_saved.tmp"
	_press("Pay")
	await _layout()
	_check(save.profile.credits == 1800 and not save.is_module_owned(item.id), "Échec d’écriture sans perte")
	save._temp_path = _path + ".tmp"
	_press("Buy")
	_press("Pay")
	save.load_profile()
	_check(save.is_module_owned(item.id) and save.profile.credits == 1800 - int(item.price), "Casse et débit persistants")
	_check(save.get_loadout() == before and not save.buy_dock_module("tracked", item.id, false), "Aucun changement implicite de montage ni rachat")
	_press("Fit")
	save.load_profile()
	_check(save.get_loadout()[item.slot] == item.id and save.get_loadout_cost("tracked", save.get_loadout()) == 0, "Pose sans double débit")
	_press("Leave")
	_check(exits == 2, "Réouverture")
	shop.queue_free()
	for suffix: String in [".json", ".tmp", ".bak"]:
		if FileAccess.file_exists(_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_path + suffix))
	print("Comptoir et casse • ", failures, " erreur(s)")
	quit(1 if failures else 0)
