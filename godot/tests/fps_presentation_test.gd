extends SceneTree
## Targeted first-person presentation contract:
## godot --headless --path godot --script res://tests/fps_presentation_test.gd

const DatabaseScript = preload("res://scripts/data/game_database.gd")
const MechaFactoryScript = preload("res://scripts/mecha/mecha_factory.gd")

const EXPECTED_MODES := {
	"biped": "cockpit",
	"tripod": "cockpit",
	"quadruped": "cockpit",
	"hexapod": "sensorium",
	"octopod": "cockpit",
	"hover": "cockpit",
	"tracked": "cockpit",
	"monowheel": "cockpit",
	"orb": "sensorium",
	"centurion": "sensorium",
}
const REQUIRED_FIRST_PERSON_FIELDS: Array[String] = [
	"mode", "profile", "label", "fov", "operator_presence",
]
const COCKPIT_MESH_BUDGET := 24
const COCKPIT_TRIANGLE_BUDGET := 3500

var _failures: Array[String] = []


func _init() -> void:
	call_deferred(&"_run_tests")


func _run_tests() -> void:
	_test_chassis_and_factory_contract()
	await _test_hud_contract()
	if _failures.is_empty():
		print("MECHA FPS PRESENTATION: PASS (10 profiles, 7 pilot cockpits, 3 autonomous sensoriums, exclusive geometry, anchors, Web budgets, independent module gauges, drive warnings, desktop/mobile HUD)")
		quit(0)
		return
	for failure: String in _failures:
		push_error("MECHA FPS PRESENTATION: %s" % failure)
	quit(1)


func _test_chassis_and_factory_contract() -> void:
	_expect(DatabaseScript.CHASSIS.size() == EXPECTED_MODES.size(), "la base doit publier exactement les dix architectures homologuées")
	var mode_counts := {"cockpit": 0, "sensorium": 0}
	for chassis: Dictionary in DatabaseScript.CHASSIS:
		var chassis_id := String(chassis.get("id", "unknown"))
		var expected_mode := String(EXPECTED_MODES.get(chassis_id, ""))
		_expect(not expected_mode.is_empty(), "%s : architecture absente du contrat FPS" % chassis_id)

		var first_person_value: Variant = chassis.get("first_person", {})
		var first_person: Dictionary = {}
		if first_person_value is Dictionary:
			first_person = Dictionary(first_person_value)
		_expect(not first_person.is_empty(), "%s : fiche first_person absente" % chassis_id)
		for field_name: String in REQUIRED_FIRST_PERSON_FIELDS:
			_expect(first_person.has(field_name), "%s : first_person.%s absent" % [chassis_id, field_name])
		var mode := String(first_person.get("mode", ""))
		_expect(mode == expected_mode, "%s : mode FPS %s au lieu de %s" % [chassis_id, mode, expected_mode])
		if mode_counts.has(mode):
			mode_counts[mode] = int(mode_counts[mode]) + 1
		_expect(not String(first_person.get("profile", "")).is_empty(), "%s : profil de présentation FPS vide" % chassis_id)
		_expect(not String(first_person.get("label", "")).is_empty(), "%s : libellé de vue FPS vide" % chassis_id)
		_expect(not String(first_person.get("operator_presence", "")).is_empty(), "%s : présence opérateur non documentée" % chassis_id)
		var fov := float(first_person.get("fov", 0.0))
		_expect(fov >= 55.0 and fov <= 110.0, "%s : FOV %.1f hors enveloppe jouable" % [chassis_id, fov])

		var loadout_value: Variant = chassis.get("default_loadout", {})
		var loadout: Dictionary = Dictionary(loadout_value).duplicate(true) if loadout_value is Dictionary else {}
		var visual := MechaFactoryScript.build(
			chassis,
			Color(String(chassis.get("paint", "#5EE7FF"))),
			true,
			loadout
		) as Node3D
		root.add_child(visual)
		_expect(String(visual.get_meta("first_person_mode", "")) == mode, "%s : meta first_person_mode désynchronisée" % chassis_id)
		_expect(String(visual.get_meta("first_person_profile", "")) == String(first_person.get("profile", "")), "%s : meta first_person_profile désynchronisée" % chassis_id)
		_expect(String(visual.get_meta("operator_presence", "")) == String(first_person.get("operator_presence", "")), "%s : meta operator_presence désynchronisée" % chassis_id)

		var fps_anchor := visual.call(&"camera_anchor", "fps") as Marker3D
		var tps_anchor := visual.call(&"camera_anchor", "tps") as Marker3D
		_expect(fps_anchor != null and fps_anchor.name == &"CameraFPS", "%s : ancre CameraFPS absente" % chassis_id)
		_expect(tps_anchor != null and tps_anchor.name == &"CameraTPS", "%s : ancre CameraTPS absente" % chassis_id)
		if fps_anchor != null and tps_anchor != null:
			_expect(fps_anchor.position.distance_to(tps_anchor.position) >= 1.0, "%s : ancres FPS/TPS indifférenciées" % chassis_id)

		var cockpit_root := visual.find_child("FPSInteriorRoot", true, false)
		var cockpit_canopy := visual.find_child("CockpitCanopy", true, false)
		var sensor_origin := visual.find_child("SensorOrigin", true, false)
		var pilot_cockpit_count := _group_node_count(visual, &"mecha_pilot_cockpit")
		var cockpit_interior_count := _group_node_count(visual, &"mecha_cockpit_interior")
		var sensor_array_count := _group_node_count(visual, &"mecha_sensor_array")
		if mode == "cockpit":
			_expect(cockpit_root != null, "%s : FPSInteriorRoot absent du châssis piloté" % chassis_id)
			_expect(cockpit_canopy != null, "%s : verrière CockpitCanopy absente du châssis piloté" % chassis_id)
			_expect(sensor_origin == null and sensor_array_count == 0, "%s : un cockpit piloté embarque par erreur le sensorium autonome" % chassis_id)
			_expect(pilot_cockpit_count > 0, "%s : groupe mecha_pilot_cockpit vide" % chassis_id)
			_expect(cockpit_interior_count > 0, "%s : groupe mecha_cockpit_interior vide" % chassis_id)
			if cockpit_root != null:
				var cockpit_meshes := _mesh_count(cockpit_root)
				var cockpit_triangles := _triangle_count(cockpit_root)
				_expect(cockpit_meshes > 0 and cockpit_meshes <= COCKPIT_MESH_BUDGET, "%s : cockpit hors budget meshes (%d/%d)" % [chassis_id, cockpit_meshes, COCKPIT_MESH_BUDGET])
				_expect(cockpit_triangles > 0 and cockpit_triangles <= COCKPIT_TRIANGLE_BUDGET, "%s : cockpit hors budget triangles (%d/%d)" % [chassis_id, cockpit_triangles, COCKPIT_TRIANGLE_BUDGET])
				_validate_optional_metric(visual, &"first_person_mesh_count", cockpit_meshes, chassis_id)
				_validate_optional_metric(visual, &"first_person_triangle_count", cockpit_triangles, chassis_id)
			visual.call(&"set_camera_mode", "fps")
			_expect(_visible_group_node_count(visual, &"mecha_cockpit_interior") > 0, "%s : intérieur invisible après passage FPS" % chassis_id)
			_check_instruments(visual as RacerVisual, chassis_id)
			visual.call(&"set_camera_mode", "tps")
			_expect(_visible_group_node_count(visual, &"mecha_cockpit_interior") == 0, "%s : intérieur cockpit encore visible en TPS" % chassis_id)
		else:
			_expect(cockpit_root == null and cockpit_canopy == null, "%s : le robot autonome conserve un cockpit de pilote" % chassis_id)
			_expect(pilot_cockpit_count == 0 and cockpit_interior_count == 0, "%s : groupes cockpit présents sur le robot autonome" % chassis_id)
			_expect(sensor_origin != null, "%s : SensorOrigin absent du robot autonome" % chassis_id)
			_expect(sensor_array_count > 0, "%s : groupe extérieur mecha_sensor_array vide" % chassis_id)
		visual.free()

	_expect(int(mode_counts.get("cockpit", 0)) == 7, "la flotte doit contenir sept châssis pilotés")
	_expect(int(mode_counts.get("sensorium", 0)) == 3, "la flotte doit contenir trois robots autonomes")


func _check_instruments(visual: RacerVisual, chassis_id: String) -> void:
	var dial := visual.get_meta("cockpit_live_mfd") as ShaderMaterial
	visual.set_motion(0.61,0.5,true,0.0)
	visual.set_module_inputs(0.77,0.82,false)
	CockpitVisuals.drive_instruments(visual,{})
	var q: Vector3 = dial.get_shader_parameter("readings")
	_expect(q.is_equal_approx(Vector3(0.61,0.82,1.0)),chassis_id+" display speed, heat and boost")
	var lamps: Array = visual.get_meta("cockpit_lamps", [])
	_expect(lamps.size() == 5, chassis_id + " lacks independent physical instruments")
	if lamps.size() != 5:
		return
	var state := {"left": 0.1, "right": 0.9, "mobility": 0.3, "utility": 0.6, "core": 0.44, "hit_left": 0.9}
	CockpitVisuals.drive_instruments(visual, state)
	var left := lamps[0] as StandardMaterial3D
	var right := lamps[2] as StandardMaterial3D
	_expect(left.emission == Color("ff713a") and right.emission == Color("58deff"), chassis_id + " wrong impact side")
	state.hit_left = 0.0
	CockpitVisuals.drive_instruments(visual, state)
	_expect(left.emission == right.emission and right.emission_energy_multiplier > left.emission_energy_multiplier, chassis_id + " thrust is not independent")
	var mobility := lamps[1] as StandardMaterial3D
	var utility := lamps[3] as StandardMaterial3D
	var core := lamps[4] as StandardMaterial3D
	_expect(mobility.emission_energy_multiplier < core.emission_energy_multiplier and core.emission_energy_multiplier < utility.emission_energy_multiplier, chassis_id + " slot values are coupled")


func _test_hud_contract() -> void:
	var hud_script := load("res://scripts/ui/race_hud.gd") as GDScript
	_expect(hud_script != null and hud_script.can_instantiate(), "RaceHUD et ses dépendances doivent compiler avant le test de présentation")
	if hud_script == null or not hud_script.can_instantiate():
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var hud: Control = hud_script.new() as Control
	viewport.add_child(hud)
	await process_frame
	await process_frame
	var hud_contract_ready := (
		hud.has_method(&"first_person_interface_mode")
		and hud.has_method(&"sensor_overlay_visible")
	)
	_expect(hud_contract_ready, "RaceHUD doit exposer first_person_interface_mode() et sensor_overlay_visible()")
	if not hud_contract_ready:
		viewport.queue_free()
		await process_frame
		return

	var base_snapshot := {
		"lap": 1,
		"laps": 3,
		"position": 1,
		"racers": 8,
		"elapsed": 12.45,
		"speed_kmh": 286.0,
		"heat": 0.41,
		"armor": 92.0,
		"max_armor": 100.0,
		"item_id": "",
	}

	hud.call(&"configure", {"mode": "quick", "track_id": "foundry", "racer_count": 8, "chassis_id": "biped"})
	hud.call(&"update_race", base_snapshot.merged({"chassis_id": "biped", "camera_view": "fps"}, true))
	await process_frame
	_expect(String(hud.call(&"first_person_interface_mode")) == "cockpit", "le HUD doit sélectionner le cockpit pour Raptor R2")
	_expect(not bool(hud.call(&"sensor_overlay_visible")), "le sensorium ne doit pas recouvrir un cockpit piloté")
	var item_label := hud.get("_item_label") as Label
	_expect(item_label != null and item_label.text.contains("VUE COCKPIT"), "la télémétrie doit annoncer la vue cockpit")

	var overlay := hud.get("_first_person_overlay") as FirstPersonOverlay
	_expect(overlay._levels.is_empty(), "legacy snapshots must not invent readings")
	var channels := {
		"left": 0.20, "right": 0.85, "hit_left": 0.0, "hit_right": 0.92,
		"core": 1.15, "mobility": 0.52, "utility": -0.3,
		"core_id": "core_bastion", "mobility_id": "mobility_vector", "utility_id": "utility_coolant",
	}
	var packet := base_snapshot.merged({"chassis_id": "biped", "camera_view": "fps", "modules": channels}, true)
	hud.call(&"update_race", packet)
	_expect(overlay._levels == PackedFloat32Array([0.2, 1.0, 0.52, 0.0, 0.85, 0.0, 0.92]), "independent channels in bounded display order")
	_expect(overlay._names == PackedStringArray(["BASTION", "SERVOS", "CRYO"]), "equipment identifiers must match the installed modules")
	hud.call(&"update_race", base_snapshot.merged({"camera_view": "fps"}, true))
	_expect(overlay._levels.is_empty(), "stale readings after missing telemetry")

	hud.call(&"configure", {"mode": "quick", "track_id": "foundry", "racer_count": 8, "chassis_id": "hexapod"})
	hud.call(&"update_race", base_snapshot.merged({"chassis_id": "hexapod", "camera_view": "fps"}, true))
	await process_frame
	_expect(String(hud.call(&"first_person_interface_mode")) == "sensorium", "le HUD doit sélectionner le sensorium pour Mantis H6")
	_expect(bool(hud.call(&"sensor_overlay_visible")), "le sensorium autonome doit être visible en FPS")
	item_label = hud.get("_item_label") as Label
	_expect(item_label != null and item_label.text.contains("VUE ") and not item_label.text.contains("VUE COCKPIT"), "la télémétrie autonome ne doit pas annoncer un faux cockpit")
	var sensor_overlay := _find_sensor_overlay(hud)
	_expect(sensor_overlay != null, "le HUD autonome doit exposer un overlay sensorium identifiable")
	if sensor_overlay != null:
		_expect(sensor_overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "le sensorium doit laisser passer toutes les commandes")
		_expect(sensor_overlay.visible, "l’overlay sensorium identifié doit être visible en FPS")
		_expect(_non_empty_label_count(sensor_overlay) >= 2, "le sensorium doit afficher au moins deux diagnostics lisibles")

	hud.call(&"update_race", base_snapshot.merged({"chassis_id": "hexapod", "camera_view": "tps", "modules": channels}, true))
	_expect(not overlay.visible and overlay._levels.is_empty(), "no gauges in external view")
	await process_frame
	_expect(String(hud.call(&"first_person_interface_mode")) == "tps", "la vue externe doit restaurer le mode HUD TPS")
	_expect(not bool(hud.call(&"sensor_overlay_visible")), "le sensorium doit disparaître en TPS")
	item_label = hud.get("_item_label") as Label
	_expect(item_label != null and item_label.text.contains("VUE TPS"), "la télémétrie doit annoncer le retour TPS")

	var alert := hud.get("_drive_label") as Label
	var worn := packet.merged({"drive_wear": Vector2(0.06, 0), "drive_output": Vector2(0.96, 1), "throttle": 1.0, "camera_view": "tps"}, true)
	hud.call(&"update_race", worn)
	_expect(alert.visible and alert.text.contains("G −4%") and alert.text.contains("RELÂCHEZ LES GAZ"), "TPS left wear threshold and loss")
	hud.call(&"update_race", worn.merged({"brake": 1.0}))
	_expect(alert.text.contains("RÉCUPÉRATION"), "braking cools the drive")
	hud.call(&"update_race", worn.merged({"service_lane": -0.5, "service_distance": 65.2, "item": "repair"}))
	_expect(alert.text.contains("ATELIER GAUCHE") and alert.text.contains("65 m"), "nearby service before using repair")
	hud.call(&"update_race", worn.merged({"warning": "DANGER"}))
	_expect(not alert.visible and (hud.get("_warning_label") as Label).text == "DANGER", "danger before mechanical advice")
	hud.call(&"update_race", base_snapshot.merged({"drive_repaired": true}))
	_expect(alert.visible and alert.text == "MOTEURS RÉPARÉS", "service confirmed without residual wear")
	hud.call(&"update_race", packet.merged({"drive_heat": Vector2(0, 0.8), "emp_time": 1.0, "drive_output": Vector2(0.2, 1)}))
	_expect(not alert.visible and overlay._faults == Vector2i.ZERO, "EMP and exact heat threshold are not mechanical faults")
	hud.call(&"update_race", packet.merged({"drive_heat": Vector2(0, 0.81), "boosting": true}))
	_expect(alert.visible and alert.text.contains("SURCHAUFFE  D") and alert.text.contains("COUPEZ LE BOOST") and overlay._faults == Vector2i(0, FirstPersonOverlay.Fault.HOT), "cockpit hot right drive")

	viewport.size = Vector2i(844, 390)
	hud.call(&"force_mobile_controls", true)
	hud.call(&"update_race", base_snapshot.merged({"chassis_id": "orb", "camera_view": "fps"}, true))
	await process_frame
	await process_frame
	_expect(bool(hud.call(&"mobile_controls_visible")), "les commandes tactiles forcées doivent rester actives avec le sensorium")
	_expect(String(hud.call(&"first_person_interface_mode")) == "sensorium" and bool(hud.call(&"sensor_overlay_visible")), "Orb S7 doit conserver son sensorium en paysage mobile compact")
	sensor_overlay = _find_sensor_overlay(hud)
	if sensor_overlay != null:
		var viewport_rect := Rect2(Vector2.ZERO, Vector2(viewport.size))
		var overlay_rect := Rect2(sensor_overlay.position, sensor_overlay.size)
		_expect(sensor_overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "le sensorium mobile ne doit capturer aucun toucher")
		_expect(overlay_rect.size.x > 0.0 and overlay_rect.size.y > 0.0 and viewport_rect.encloses(overlay_rect), "le sensorium mobile doit rester dans le viewport 844x390")
	var first_person_overlay := hud.get("_first_person_overlay") as Control
	var mobile_left_panel := first_person_overlay.get("_sensor_left_panel") as Control if first_person_overlay != null else null
	var mobile_right_panel := first_person_overlay.get("_sensor_right_panel") as Control if first_person_overlay != null else null
	_expect(mobile_left_panel != null and not mobile_left_panel.visible, "le diagnostic gauche doit se replier en paysage mobile compact")
	_expect(mobile_right_panel != null and not mobile_right_panel.visible, "le diagnostic droit doit se replier en paysage mobile compact")
	var mobile_sensor_header := first_person_overlay.get("_sensor_header") as Label if first_person_overlay != null else null
	_expect(mobile_sensor_header != null and mobile_sensor_header.offset_top >= 150.0, "le titre sensorium compact doit rester sous l’en-tête de course")

	packet.chassis_id = "orb"
	hud.call(&"update_race", packet)
	await process_frame
	var strip := overlay._instrument_rect()
	_expect(overlay._levels.size() == 7 and overlay._compact, "touch sensorium loses module readings")
	_expect(strip.end.y < viewport.size.y * 0.4 and strip.position.x > 0 and strip.end.x < viewport.size.x, "instrument strip overlaps the road")
	var mobile := hud.get("_mobile_controls") as MobileTouchControls
	for bounds: Rect2 in mobile.control_regions().values():
		_expect(not strip.intersects(bounds), "instrument strip overlaps touch controls")

	hud.call(&"update_race", packet.merged({"item": "repair", "drive_heat": Vector2.ONE, "drive_output": Vector2(0.3, 0.6)}))
	await process_frame
	await process_frame
	var bounds := alert.get_global_rect()
	_expect(alert.visible and alert.text.contains("OBJET") and alert.text.contains("G −70%") and alert.text.contains("D −40%"), "mobile repair and independent output")
	_expect(Rect2(Vector2.ZERO, Vector2(viewport.size)).encloses(bounds), "mobile advice must remain in the viewport")
	_expect(not bounds.intersects(strip) and not bounds.intersects((hud.get("_mobile_status_panel") as Control).get_global_rect()), "mechanical advice must clear the instruments")
	for region: Rect2 in mobile.control_regions().values():
		_expect(not bounds.intersects(region), "mechanical advice blocks touch controls")
	hud.call(&"update_race", packet)
	_expect(not alert.visible and overlay._faults == Vector2i.ZERO, "missing channels clear stale warnings")

	viewport.queue_free()
	await process_frame


func _find_sensor_overlay(hud: Node) -> Control:
	for candidate: Node in hud.find_children("*", "Control", true, false):
		var control := candidate as Control
		if control == null:
			continue
		var normalized_name := String(control.name).to_lower()
		if control.is_in_group(&"mecha_sensorium_hud") or (normalized_name.contains("sensor") and normalized_name.contains("overlay")):
			return control
	return null


func _group_node_count(node: Node, group_name: StringName) -> int:
	var count := 1 if node.is_in_group(group_name) else 0
	for child: Node in node.get_children():
		count += _group_node_count(child, group_name)
	return count


func _visible_group_node_count(node: Node, group_name: StringName) -> int:
	var count := 0
	if node is Node3D and node.is_in_group(group_name) and (node as Node3D).visible:
		count = 1
	for child: Node in node.get_children():
		count += _visible_group_node_count(child, group_name)
	return count


func _mesh_count(node: Node) -> int:
	if node == null:
		return 0
	var count := 1 if node is MeshInstance3D else 0
	for child: Node in node.get_children():
		count += _mesh_count(child)
	return count


func _triangle_count(node: Node) -> int:
	if node == null:
		return 0
	var count := 0
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		if mesh != null:
			count += mesh.get_faces().size() / 3
	for child: Node in node.get_children():
		count += _triangle_count(child)
	return count


func _validate_optional_metric(visual: Node, meta_name: StringName, measured: int, chassis_id: String) -> void:
	if visual.has_meta(meta_name):
		_expect(int(visual.get_meta(meta_name, -1)) == measured, "%s : meta %s incohérente avec la géométrie réelle" % [chassis_id, meta_name])


func _non_empty_label_count(node: Node) -> int:
	var count := 1 if node is Label and not (node as Label).text.strip_edges().is_empty() else 0
	for child: Node in node.get_children():
		count += _non_empty_label_count(child)
	return count


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
