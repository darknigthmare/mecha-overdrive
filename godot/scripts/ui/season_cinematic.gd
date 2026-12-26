extends Control

## Two live shots from the pit lane. The camera, machinery and rails share a
## private world so the race clock and player input never run behind the reel.
signal completed
const Art := preload("res://scripts/ui/league_art.gd")
const Season := preload("res://scripts/systems/league_season.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const LENGTH := 6.4
const CUT := 3.1
const INK := Color("#07101b")
const ICE := Color("#83eeff")
var _scene := PitLane.new()
var _elapsed := 0.0
var _done := false
var _second := false
var _speaker := Label.new()
var _words := Label.new()
var _portrait := TextureRect.new()
var _meter := ColorRect.new()
var _quotes: Array[Dictionary] = []

# Use the podium's normalized local bounds, lighting and exact race loadouts.
class PitLane extends "res://scripts/ui/podium_stage.gd":
	var _slots: Array[Node3D] = []
	var _rigs: Array[RacerVisual] = []
	var _reduced := false
	var _post := false
	var _ahead := false

	func prepare(config: Dictionary, result: Dictionary, reduced: bool) -> void:
		if DisplayServer.get_name() == "headless":
			return
		_reduced = reduced
		_post = not result.is_empty()
		_ahead = _post and bool(result.season.won_duel)
		_viewport.size = Vector2i(1056, 420) if OS.has_feature("web") or OS.has_feature("mobile") else Vector2i(1536, 612)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if reduced else SubViewport.UPDATE_ALWAYS
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = 34.0
		_camera.environment.ambient_light_energy = 0.9
		for light: DirectionalLight3D in _viewport.find_children("*", "DirectionalLight3D", false, false):
			light.light_energy *= 0.74
		var floor_piece := _strip(Vector3(0, -0.15, 0), Vector3(30, 0.28, 62), Color("#172538"))
		var deck := MaterialLibrary.road_for(GameDatabase.get_track(config.track_id), Color("#72859c"), false).duplicate() as StandardMaterial3D
		deck.uv1_scale = Vector3(4, 9, 1)
		deck.roughness = 0.82
		deck.metallic = 0.23
		floor_piece.material_override = deck
		for x: float in [-5.1, 0.0, 5.1]:
			_strip(Vector3(x, 0, 0), Vector3(0.055, 0.018, 61), Color("#9fc9e7"))
			for z in range(-28, 26, 4):
				_strip(Vector3(x + 0.18, 0, z), Vector3(0.17, 0.022, 1.8), Color("#e6b047"))
		for side: int in [-1, 1]:
			var wall := _strip(Vector3(side * 7.6, 0.23, 0), Vector3(0.68, 0.46, 60), Color("#32435b"))
			wall.material_override = MaterialLibrary.infrastructure(Color("#a2c2e1"), 8.0)
			_strip(Vector3(side * 7.6, 0.5, 0), Vector3(0.68, 0.075, 60), Color("#75ddff"))
			for z in range(-26, 25, 5):
				_strip(Vector3(side * 8.2, 1.9, z), Vector3(0.15, 3.8, 0.24), Color("#255070"))
				_strip(Vector3(side * 8.2, 3.9, z), Vector3(0.3, 0.52, 0.31), Color("#b4efff"))
		for id: String in ["player", config.season.rival]:
			for entry: Dictionary in config.roster:
				if entry.id != id:
					continue
				var base := Node3D.new()
				_platforms.add_child(base)
				_slots.append(base)
				base.position.x = -2.35 if id == "player" else 2.35
				_ground_shadow(base)
				var pivot := _add_machine(base, entry, entry)
				pivot.rotation.y = PI
				var rig := pivot.get_child(0) as RacerVisual
				rig.set_accessibility(reduced)
				rig.process_mode = Node.PROCESS_MODE_DISABLED if reduced else Node.PROCESS_MODE_INHERIT
				_rigs.append(rig)
				break

	func _ground_shadow(base: Node3D) -> void:
		var fade := GradientTexture2D.new()
		fade.gradient = Gradient.new()
		fade.gradient.colors = PackedColorArray([Color("#050716ee"), Color("#050716c0"), Color("#05071600")])
		fade.gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(0.5, 0.5)
		fade.fill_to = Vector2(0.5, 1.0)
		var plane := PlaneMesh.new()
		plane.size = Vector2(5.2, 4.7)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_texture = fade
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var shade := MeshInstance3D.new()
		shade.mesh = plane
		shade.material_override = paint
		base.add_child(shade)

	func _strip(at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
		var obj := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = dimensions
		obj.mesh = box
		var paint := StandardMaterial3D.new()
		paint.albedo_color = tint
		paint.roughness = 0.63
		if tint.v > 0.7:
			paint.emission_enabled = true
			paint.emission = tint
		obj.material_override = paint
		obj.position = at
		_platforms.add_child(obj)
		return obj

	func pose(second: bool, u: float) -> void:
		if _slots.size() != 2:
			return
		if _reduced:
			u = 0.54
		var progress := (float(int(second)) + u) * 0.5
		var stagger := (1 if _ahead else -1) if _post else 0
		var run := -11.0 * pow(1.0 - progress, 3) if _post else -4.8 + 4.8 * progress
		for i in 2:
			var sign_x := float(1 - i * 2)
			_slots[i].position.z = run + sign_x * stagger * 1.35
			if not _reduced:
				var speed := 0.85 * pow(1.0 - progress, 2) if _post else 0.24
				_rigs[i].set_motion(speed, 0.0, false, 0.0, 1.0 if _post else 0.0)
		if not second:
			# Track alongside the rival. Pull back as the pilot catches up.
			_camera.position = Vector3(4.4 + 2.3 * u, 1.35 + u, run + 6.9 + u)
			_camera.look_at(Vector3(1.15 - u, 1.28, run))
		else:
			_camera.position = Vector3(-5.4 + u * 2.85, 3.9 - 2.2 * u, run + 9.9 - u)
			_camera.look_at(Vector3(-0.88, 1.26, run))

func play(config: Dictionary, result: Dictionary, settings: Dictionary) -> void:
	name = "SeasonCinematic"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.create_theme(settings)
	var post := not result.is_empty()
	var contract: Dictionary = config.season
	var crew: Dictionary = Season.TEAMS[contract.team]
	var lead := GameDatabase.get_pilot(crew.lead)
	var rival := GameDatabase.get_pilot(contract.rival)
	var track := GameDatabase.get_track(config.track_id)
	var open := String(config.championship_id) == "nexus_open"
	var final := int(contract.round) == int(contract.total)
	var words := "La trajectoire intérieure est à moi. Il va falloir improviser."
	match String(rival.id):
		"vex": words = "Une seule machine pour huit mondes. Une victoire et le Conseil signera."
		"nyx": words = "J’ai étudié tes trajectoires. Cette fois, je coupe avant toi."
		"brakk": words = "Deux châssis, une porte. Moi, je ne freine pas."
	var reply := String(crew.launch) if rival.id == crew.rival else "Le transpondeur de ton rival est allumé. Termine devant lui."
	if final:
		reply = "Le Conseil est en direct. La Charte libre se joue sur cette manche." if open else "Dernière manche. Le titre nous donnera accès au Grand Open."
	elif int(contract.round) > 1:
		var radio := {
			"glacier": ["Tu sens tes appuis partir ? Ce n’est que le premier virage.", "Les capteurs givrent. Fais confiance aux balises de Khepri."],
			"dunes": ["Le prochain convoi part sans toi.", "La poussière masque les portes. Sors de son sillage."],
			"foundry": ["Tu as prévu un refroidisseur de secours ?", "Les ouvriers de la Forge ont parié leur paie sur nous."],
			"orbital": ["Admire la vue. Je m’occupe du chrono.", "Poste orbitale nous suit sur toutes les fréquences."],
			"canopy": ["Tu connais les racines qui ont percé le béton ?", "Les serres d’Elysia vivent des relais. On roule pour elles."],
			"tempest": ["La foudre vient de couper ta fréquence, Hangar 08.", "On te reçoit toujours. Surveille les sorties de courbe."],
			"abyss": ["En bas, personne ne t’entendra demander le passage.", "La dernière balise est sous pression. Garde une marge."],
			"caldera": ["Cette chaleur, c’est chez moi.", "Ne gaspille pas toute la poussée au départ."],
		}
		var lines: Array = radio.get(config.track_id, [words, reply])
		words = lines[0]
		reply = lines[1]
	if post:
		words = "Cette fois, tu m’as eu. Je veux ma revanche." if result.season.won_duel else "Regarde bien ma trajectoire. Tu y trouveras ton retard."
		reply = "On a les chronos. Préparons la prochaine manche."
		if result.dnf:
			words = "J’ai vu le signal de détresse. Le remorqueur est en route."
			reply = "Rentre au hangar. La machine passe avant les points."
		elif final:
			if open:
				words = "Le Conseil a reçu les temps. La séance est ouverte."
				reply = "Les huit mondes restent libres. Le Hangar 08 entre au Conseil." if result.championship_won else ("Vex impose la licence unique. On fera appel du verdict." if result.championship.champion_id == "vex" else "Vex a perdu. La Charte tient jusqu’au prochain vote.")
			else:
				reply = "Invitation reçue. Le Grand Open nous attend." if result.championship_won else "Le titre nous échappe. On corrige les réglages et on repart."
		elif int(result.season.bonus) > 0:
			reply = "Prime de saison versée. %d crédits pour le Hangar 08." % result.season.bonus
	_quotes = [{"pilot": rival, "text": words}, {"pilot": lead, "text": reply}]
	var sky := TextureRect.new()
	sky.texture = Art.picture(&"tracks", config.track_id)
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky.modulate = Color(0.76, 0.81, 0.88)
	_place(sky, Rect2(0, 100, 1920, 790))
	_place(_scene, Rect2(0, 98, 1920, 765))
	_scene.prepare(config, result, settings.get("reduced_motion", false))
	for frame: Rect2 in [Rect2(0, 0, 1920, 111), Rect2(0, 856, 1920, 224)]:
		var bar := ColorRect.new()
		bar.color = INK
		_place(bar, frame)
	_meter.color = ICE
	_place(_meter, Rect2(0, 852, 0, 5))
	var place := Label.new()
	place.text = "%s     /     %s      •      %02d / %02d" % [String(track.name).to_upper(), "ARRIVÉE" if post else "GRILLE", contract.round, contract.total]
	place.add_theme_font_size_override("font_size", 32)
	_place(place, Rect2(74, 31, 1400, 58))
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_place(_portrait, Rect2(80, 884, 166, 166))
	_speaker.add_theme_font_size_override("font_size", 29)
	_place(_speaker, Rect2(286, 884, 1500, 49))
	_words.add_theme_font_size_override("font_size", 40 if settings.get("large_text") else 35)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_words, Rect2(286, 946, 1555, 117))
	var skip := Button.new()
	skip.name = "Skip"
	skip.text = "PASSER    ›"
	skip.add_theme_font_size_override("font_size", 29)
	_place(skip, Rect2(1558, 14, 288, 82))
	skip.mouse_filter = Control.MOUSE_FILTER_STOP
	skip.pressed.connect(finish)
	skip.grab_focus()
	_speak(0)
	_process(0.0)

func _place(node: Control, rect: Rect2) -> void:
	add_child(node)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size

func _speak(index: int) -> void:
	var pilot: Dictionary = _quotes[index].pilot
	_speaker.text = "%s    /    %s" % [String(pilot.name).to_upper(), pilot.team]
	_speaker.add_theme_color_override("font_color", Color(pilot.paint))
	_words.text = _quotes[index].text
	_portrait.texture = Art.picture(&"pilots", pilot.id)

func _process(delta: float) -> void:
	if _done or _quotes.is_empty():
		return
	_elapsed += delta
	if _elapsed >= LENGTH:
		finish()
		return
	if _elapsed >= CUT and not _second:
		_second = true
		_speak(1)
		_scene._viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if _scene._reduced else SubViewport.UPDATE_ALWAYS
	_meter.size.x = 1920.0 * _elapsed / LENGTH
	_scene.pose(_second, (_elapsed - CUT) / (LENGTH - CUT) if _second else _elapsed / CUT)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		finish()

func finish() -> void:
	if _done:
		return
	_done = true
	set_process(false)
	completed.emit()
