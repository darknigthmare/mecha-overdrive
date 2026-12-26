extends SceneTree
## Targeted test: godot --headless --path godot --script res://tests/garage_preview_test.gd

const DatabaseScript = preload("res://scripts/data/game_database.gd")
const GaragePreviewScene = preload("res://scenes/components/garage_preview.tscn")

const GarageScene = preload("res://scenes/garage.tscn")
const DEFAULT_YAW := PI - 0.19
const DEFAULT_ZOOM := 0.96

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	var preview := GaragePreviewScene.instantiate() as Control
	root.add_child(preview)
	await process_frame
	await process_frame

	preview.call(&"set_reduced_motion", true)
	var stack := preview.get_node_or_null("Stack") as Control
	var viewport := preview.get_node_or_null("Stack/ViewportContainer/PreviewViewport") as SubViewport
	var overlay := preview.get_node_or_null("Stack/Overlay") as MarginContainer
	var turntable := preview.get_node_or_null("Stack/ViewportContainer/PreviewViewport/PreviewWorld/Turntable") as Node3D
	_expect(stack != null and stack.size.x > 0.0 and stack.size.is_equal_approx(preview.size), "le Stack 3D doit remplir tout le garage")
	_expect(viewport != null and preview.find_children("*", "SubViewport", true, false).size() == 1, "un unique SubViewport réactif est attendu")
	_expect(overlay != null and not overlay.visible, "les contrôles de caméra doivent quitter la zone centrale")

	var controls_value: Variant = preview.call(&"focus_controls")
	var controls: Array = controls_value if controls_value is Array else []
	_expect(controls.size() == 5, "les cinq contrôles de cadrage doivent être exposés au focus")
	for control_value: Variant in controls:
		var control := control_value as Control
		_expect(control != null and control.focus_mode == Control.FOCUS_ALL, "chaque contrôle de cadrage doit accepter le focus clavier/manette")
		_expect(control != null and control.custom_minimum_size.y >= 44.0, "chaque contrôle tactile doit mesurer au moins 44 px")

	var service_deck := preview.get_node_or_null("Stack/ViewportContainer/PreviewViewport/PreviewWorld/Bay/ServiceBay07")
	_expect(service_deck != null and service_deck.find_children("*", "MeshInstance3D", true, false).size() == 2, "le plateau et les parois doivent regrouper les surfaces statiques en deux lots")
	var crew := preview.call(&"pit_crew") as Node3D
	_expect(crew != null and int(crew.get_meta(&"pit_crew_actor_count", 0)) == 4, "le paddock doit contenir quatre mécanos procéduraux")
	_expect(crew != null and bool(crew.get_meta(&"web_lightweight", false)), "l’équipe mécano doit déclarer son profil léger Web/mobile")
	var crew_actors: Array[Node] = []
	for actor: Node in get_nodes_in_group(&"garage_pit_crew_actor"):
		if crew != null and crew.is_ancestor_of(actor):
			crew_actors.append(actor)
	_expect(crew_actors.size() == 4, "deux humanoïdes et deux robots de stand sont attendus")
	var kinds: Dictionary = {}
	var roles: Dictionary = {}
	for actor: Node in crew_actors:
		kinds[String(actor.get_meta(&"actor_kind", ""))] = int(kinds.get(String(actor.get_meta(&"actor_kind", "")), 0)) + 1
		roles[String(actor.get_meta(&"pit_role", ""))] = true
	_expect(int(kinds.get("humanoid", 0)) == 2 and int(kinds.get("robot", 0)) == 2, "le paddock doit mélanger humanoïdes en combinaison et robots originaux")
	_expect(roles.size() == 4, "chaque mécano doit avoir un rôle de stand distinct")
	var crew_meshes: Array = crew.find_children("*", "MeshInstance3D", true, false) if crew != null else []
	_expect(crew_meshes.size() <= 46, "le budget géométrique de l’équipe mécano doit rester léger")
	var crew_texture_found := false
	for candidate: Node in crew_meshes:
		var part := candidate as MeshInstance3D
		var material := part.material_override as StandardMaterial3D if part != null else null
		if material != null and material.albedo_texture != null and material.albedo_texture.resource_path.ends_with("garage_crew.png"):
			crew_texture_found = true
			break
	_expect(crew_texture_found, "la texture OpenAI garage_crew.png doit habiller combinaisons et outils")
	_expect(crew != null and not crew.is_processing(), "reduced_motion doit immobiliser l’équipe mécano")
	var drone := crew.get_node_or_null("HaloDiagnosticDrone") as Node3D if crew != null else null
	var helmet := crew.get_node_or_null("NexusInspector/Helmet") as Node3D
	var rest_rotation := helmet.rotation if helmet != null else Vector3.ZERO
	var drone_rest_y := drone.position.y if drone != null else 0.0
	preview.call(&"set_reduced_motion", false)
	if crew != null:
		crew.call(&"_process", 0.5)
	_expect(helmet != null and not helmet.rotation.is_equal_approx(rest_rotation), "le regard doit accompagner le diagnostic")
	_expect(crew != null and crew.is_processing(), "les animations de stand doivent pouvoir reprendre")
	_expect(drone != null and not is_equal_approx(drone.position.y, drone_rest_y), "le drone diagnostic doit animer son inspection")
	preview.call(&"set_reduced_motion", true)
	_expect(helmet != null and helmet.rotation.is_equal_approx(rest_rotation), "la réduction du mouvement doit rétablir le casque")
	_expect(drone != null and is_equal_approx(drone.position.y, drone_rest_y), "reduced_motion doit restaurer la pose de diagnostic stable")
	for spark: Node in get_nodes_in_group(&"garage_pit_crew_spark"):
		if crew != null and crew.is_ancestor_of(spark):
			var spark_mesh := spark as MeshInstance3D
			_expect(spark_mesh != null and not spark_mesh.visible, "les étincelles doivent disparaître en mouvement réduit")

	var chassis := DatabaseScript.get_chassis("biped")
	var loadout: Dictionary = Dictionary(chassis.get("default_loadout", {})).duplicate(true)
	preview.call(&"configure", chassis, "#5EE7FF", loadout)
	await process_frame
	await process_frame
	_expect(preview.call(&"current_visual") != null, "le modèle 3D réel doit être construit dans la preview plein écran")

	var camera := preview.get_node_or_null("Stack/ViewportContainer/PreviewViewport/PreviewWorld/PreviewCamera") as Camera3D
	for actor: Node in crew_actors:
		var actor_3d := actor as Node3D
		_expect(camera != null and actor_3d != null and camera.is_position_in_frustum(actor_3d.to_global(Vector3(0.0, 1.0, 0.0))), "%s doit rester visible dans le cadre" % actor.name)
		if camera != null and actor_3d != null and viewport != null:
			var screen_position := camera.unproject_position(actor_3d.to_global(Vector3(0.0, 1.0, 0.0)))
			var screen_x := screen_position.x / maxf(1.0, float(viewport.size.x))
			_expect(screen_x >= 0.04 and screen_x <= 0.96, "%s sort du cadre (x=%.3f)" % [actor.name, screen_x])
			_expect(absf(screen_x - 0.5) >= 0.05, "%s masque la silhouette centrale (x=%.3f)" % [actor.name, screen_x])
		_expect(actor_3d != null and absf(actor_3d.position.x) >= 1.3, "les mécanos ne doivent pas masquer l’axe central du mécha")

	preview.call(&"rotate", 0.63)
	preview.call(&"zoom", 0.17)
	var preserved_yaw := turntable.rotation.y if turntable != null else 0.0
	var preserved_zoom := float(preview.get("_zoom_factor"))
	loadout["core"] = "core_tactical_relay"
	preview.call(&"configure", chassis, "#FF8A48", loadout)
	await process_frame
	await process_frame
	_expect(turntable != null and is_equal_approx(turntable.rotation.y, preserved_yaw), "changer peinture ou module ne doit pas réinitialiser l’angle")
	_expect(is_equal_approx(float(preview.get("_zoom_factor")), preserved_zoom), "changer peinture ou module ne doit pas réinitialiser le zoom")
	var configured_visual := preview.call(&"current_visual") as Node
	var configured_loadout: Dictionary = configured_visual.get_meta("module_loadout", {}) if configured_visual != null else {}
	_expect(String(configured_loadout.get("core", "")) == "core_tactical_relay", "le module sélectionné doit être visible immédiatement")

	var tripod := DatabaseScript.get_chassis("tripod")
	preview.call(&"configure", tripod, "#FFD95A", tripod.get("default_loadout", {}))
	await process_frame
	await process_frame
	_expect(turntable != null and is_equal_approx(turntable.rotation.y, DEFAULT_YAW), "un changement de châssis doit recentrer le cadre")
	_expect(is_equal_approx(float(preview.get("_zoom_factor")), DEFAULT_ZOOM), "un changement de châssis doit restaurer le zoom par défaut")

	if viewport != null:
		var landscape_size := viewport.size
		preview.set_anchors_preset(Control.PRESET_TOP_LEFT)
		preview.size = Vector2(1000.0, 1600.0)
		preview.call(&"_sync_viewport_size")
		await process_frame
		var portrait_size := viewport.size
		_expect(portrait_size != landscape_size, "le SubViewport doit suivre les changements de taille")
		_expect(absf(float(portrait_size.x) / maxf(1.0, float(portrait_size.y)) - 0.625) < 0.08, "le SubViewport doit conserver le ratio portrait sans recadrage horizontal")
		_expect(portrait_size.x * portrait_size.y <= 1450000, "la preview doit respecter son budget de pixels desktop")

	preview.queue_free()
	await process_frame
	await _test_drawers()
	if _failures.is_empty():
		print("MECHA GARAGE PREVIEW: PASS (fullscreen, reactive viewport, focus/touch, preserved frame, exclusive drawers, purchase guard, draft restore, live modules, test bench, drive failure and recovery, 4 animated textured pit crew actors)")
		quit(0)
		return
	for failure: String in _failures:
		push_error("MECHA GARAGE PREVIEW: %s" % failure)
	quit(1)


func _test_drawers() -> void:
	var garage := GarageScene.instantiate() as GarageScreen
	root.add_child(garage)
	await process_frame
	await process_frame
	_expect(not garage.drawer.visible, "aucun tiroir ne doit recouvrir le mécha à l’arrivée")
	_expect(root.gui_get_focus_owner() == garage.get_node("%FleetTab"), "la flotte doit être la première action")
	var saved := garage._read_profile()
	var saved_paint := garage._draft_paint
	_expect(not garage._is_draft_dirty(), "la teinte enregistrée sans dièse doit être reconnue")
	for key: String in garage.DRAWERS:
		var tab := garage.actions.get_node(key.capitalize() + "Tab") as Button
		_expect(tab.icon != null and not tab.text.is_empty(), "chaque icône doit conserver son libellé")
		garage.open_drawer(key)
		await process_frame
		await process_frame
		var visible_pages := 0
		for page: Node in garage.pages.get_children():
			if (page as Control).is_visible_in_tree():
				visible_pages += 1
				_expect(page.name == StringName(key.capitalize()), "le tiroir doit correspondre à la famille choisie")
		_expect(visible_pages == 1, "un seul tiroir à la fois : %s" % key)
		_expect(garage.drawer.is_ancestor_of(root.gui_get_focus_owner()), "le focus doit rejoindre le tiroir : %s" % key)
		_expect(garage.drawer.get_rect().position.x > garage.size.x * 0.44, "l’atelier ne doit pas recouvrir le centre")
	garage.open_drawer("drive")
	garage.drive_mount.select((garage.drive_mount.selected + 1) % garage.drive_mount.item_count)
	garage._drive_changed(garage.drive_mount.selected)
	_expect(garage._is_draft_dirty(), "la sélection par montage doit préparer une modification")
	_test_bench(garage)
	garage.open_drawer("drive")
	garage.open_details()
	_expect(garage._detail_open and not garage.drive_family.is_visible_in_tree(), "la fiche remplace la sélection")
	garage._back()
	_expect(garage.drive_family.is_visible_in_tree() and not garage._detail_open, "le retour doit restaurer le tiroir")
	garage._cancel_draft()
	garage.open_drawer("paint")
	garage._on_paint_selected((garage.paint_option.selected + 1) % GameDatabase.DEFAULT_PAINTS.size())
	var draft_paint := garage._draft_paint
	garage._show_chassis(1 if garage._current_id == "biped" else 0)
	garage._request_exit()
	_expect(garage.confirm.visible, "les essais des autres châssis doivent aussi être protégés")
	garage.confirm.hide()
	garage._dismiss()
	garage._show_chassis(garage._entries.find(GameDatabase.get_chassis(String(saved.get("selected_chassis", "biped")))))
	_expect(garage._draft_paint == draft_paint, "les essais doivent survivre au changement de châssis")
	garage._cancel_draft()
	_expect(garage._draft_paint == saved_paint and garage._drafts.is_empty(), "annulation sans brouillon résiduel")
	garage._request_upgrade("engine")
	if garage._upgrade_level("engine") < 4:
		_expect(garage.confirm.visible, "la dépense nécessite une confirmation")
		garage.confirm.hide()
		garage._dismiss()
	_expect(garage._read_profile() == saved, "les essais ne doivent jamais débiter le profil")
	garage.close_drawer()
	_expect(not garage.drawer.visible and root.gui_get_focus_owner() == garage.get_node("%PaintTab"), "le retour doit retrouver la tuile d’origine")
	garage.queue_free()
	await process_frame


func _test_bench(garage: GarageScreen) -> void:
	var preview := garage.garage_preview as GaragePreview
	var draft := garage._drafts.duplicate(true)
	var loadout := garage._draft_loadout.duplicate(true)
	var visual := preview.current_visual()
	var bench := garage.bench
	var reduced := preview.reduced_motion
	preview.rotate(0.38)
	preview.zoom(0.12)
	var yaw := preview._turntable.rotation.y
	var zoom := preview._zoom_factor
	var camera_distance := preview._base_camera_distance
	garage.open_drawer("modules")
	garage._inspect_slot("utility")
	garage.open_drawer("bench")
	_expect(bench._parts.selected == 3 and preview._bench_rack.is_in_group("mecha_module_utility"), "le banc doit cibler la pièce sélectionnée")
	_expect(not garage.apply_button.is_visible_in_tree() and not garage.details_button.is_visible_in_tree(), "aucun achat depuis le banc")
	for i in bench.SLOTS.size():
		bench._parts.item_selected.emit(i + 1)
		_expect(preview._bench_rack.is_in_group("mecha_module_" + String(bench.SLOTS[i])), "chaque module est inspectable")
	bench._parts.item_selected.emit(0)
	_expect(preview._bench_rack == null, "retour à la vue complète")
	(bench.get_node("Controls/Cycle") as Button).pressed.emit()
	bench._process(1.2)
	_expect(visual.speed_ratio > 0.7, "le cycle démarre par une accélération")
	for expected: int in [0, 2, 3, 1, 4, 5, 6, 7, 8, 9]:
		bench._process(bench.DURATION)
		_expect(bench._command == expected, "ordre des essais et répétition")
	(bench.get_node("Controls/Test2") as Button).pressed.emit()
	_expect(visual.steering < 0 and bench._sequence == -1, "commande manuelle prioritaire")
	bench._select(1)
	_expect(visual._brake_input > 0.9 and not visual.boosting, "freinage indépendant")
	bench._process(1.2)
	_expect(visual.speed_ratio < 0.1, "décélération effective")
	preview.set_reduced_motion(true)
	bench._select(7)
	bench._process(1.3)
	_expect(bench._command == -1 and visual.reduced_motion, "fin du choc en mouvement réduit")
	preview.set_reduced_motion(reduced)
	bench._select(0)
	(bench.get_node("Controls/Stop") as Button).pressed.emit()
	_expect(not visual.boosting and is_zero_approx(visual.steering), "arrêt du banc")
	bench._fault_toggle.pressed.emit()
	var faults := bench._fault_controls
	_expect(faults.is_visible_in_tree() and not (bench.get_node("Controls") as GridContainer).visible, "volet pannes exclusif")
	_expect(bench._fault_toggle.get_node(bench._fault_toggle.focus_next) == faults.get_child(0), "navigation vers les chocs")
	(faults.get_child(bench.Fault.LEFT) as Button).pressed.emit()
	_expect(visual._wear.x > 0.9 and visual._wear.y == 0.0, "avarie moteur gauche seule")
	bench._fault_action(bench.Fault.PUSH)
	for step in 24:
		visual._process(0.04)
		bench._process(0.04)
	_expect(visual._thermal.x > 0.8 and visual._thermal.y < 0.8, "surchauffe côté touché")
	var hot_power := bench._gauges[3].value
	_expect(hot_power < bench._gauges[4].value and bench._gauges[4].value == 100, "perte de puissance mesurable à gauche")
	var hot := visual._thermal
	var worn := visual._wear
	bench._fault_action(bench.Fault.COAST)
	bench._process(0.5)
	_expect(not visual.boosting and visual._thermal.x < hot.x and visual._wear.x < worn.x, "relâcher refroidit et réduit l’usure")
	_expect(bench._gauges[3].value > hot_power, "la puissance disponible remonte même sans accélérer")
	bench._fault_action(bench.Fault.REPAIR)
	_expect(visual._wear == Vector2.ZERO and visual._thermal == Vector2.ZERO, "réparation complète")
	bench._fault_action(bench.Fault.RIGHT)
	_expect(visual._wear.y > 0.9 and visual._wear.x == 0.0, "avarie moteur droit seule")
	bench._fault_toggle.pressed.emit()
	_expect(not faults.visible and visual._output == Vector2.ONE, "retour aux essais sans avarie")
	bench._fault_toggle.pressed.emit()
	bench._fault_action(bench.Fault.RIGHT)
	bench._fault_action(bench.Fault.PUSH)
	garage.close_drawer()
	_expect(visual._output == Vector2.ONE and bench._condition.wear == Vector2.ZERO, "fermeture sans avarie")
	_expect(not visual.boosting and not bench.is_processing() and preview.pit_crew().visible, "fermeture du banc")
	_expect(is_equal_approx(preview._turntable.rotation.y, yaw) and is_equal_approx(preview._zoom_factor, zoom), "retour au cadrage précédent")
	_expect(preview.current_visual() == visual and garage._drafts == draft and garage._draft_loadout == loadout, "une seule machine et brouillon inchangé")
	garage.open_drawer("bench")
	bench._select(0)
	bench._inspect(1)
	for step in 18:
		visual._process(0.04)
		bench._process(0.04)
	_expect(bench._gauges[0].value > 30, "activité du noyau à pleine poussée")
	garage.open_drawer("drive")
	_expect(not visual.boosting and not bench.is_processing(), "changer de tiroir interrompt les essais")
	_expect(is_equal_approx(preview._base_camera_distance, camera_distance), "le module déployé ne modifie pas le cadrage d’origine")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
