extends Control
class_name MainMenuScreen

signal race_requested(config: Dictionary)
signal screen_requested(screen_id: StringName)
signal quit_requested

const Art = preload("res://scripts/ui/league_art.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const COVER = preload("res://assets/textures/openai/paddock.png")
const MODES := {
	"quick": ["Course rapide", "Choisissez votre circuit et affrontez sept rivaux.", "foundry"],
	"grand_prix": ["Championnat", "Gagnez une coupe pour accéder au Grand Open des huit mondes.", "orbital"],
	"time_trial": ["Contre-la-montre", "Battez votre record en solo, sans armes ni adversaires.", "glacier"],
	"elimination": ["Élimination", "Le dernier est éliminé après 42 secondes, puis toutes les 32 secondes.", "caldera"],
}
const INK := Color("#07101b")
const WHITE := Color("#f6fbff")
const GOLD := Color("#ffda40")
const ICE := Color("#83eeff")
var return_focus := ""
var _page := "home"
var _mode := "quick"
var _craft := "biped"
var _track := "foundry"
var _level := "pilot"
var _show_ghost := true
var _drive_damage := true
const DriveCondition := preload("res://scripts/race/drive_condition.gd")
const Echo := preload("res://scripts/race/time_trial_echo.gd")
const K17 := preload("res://scripts/race/k17_contract.gd")
const Season := preload("res://scripts/systems/league_season.gd")
const Convoy := preload("res://scripts/systems/convoy.gd")
var _leg: Dictionary
var _risk := false
var _team := ""
var _sponsor := ""
var _from_season := false
var _from_masteries := false
var _contract_from := "modes"
var _job := ""
var _cup := ""
var _mixed := false
var _resume := false
var _resume_home := false
var has_recording := false
var _settings: Dictionary
var _save: SaveSystemService
var _session: GameSessionService
var _surface: Control
var _initial := ""
var _note: Label
var _display_font := FontVariation.new()
var _bold_font := FontVariation.new()

func _ready() -> void:
	_save = get_node_or_null("/root/SaveSystem") as SaveSystemService
	_session = get_node_or_null("/root/GameSession") as GameSessionService
	_display_font.base_font = ThemeDB.fallback_font
	_display_font.variation_transform = Transform2D(Vector2(1, 0.18), Vector2.DOWN, Vector2.ZERO)
	_display_font.variation_embolden = 1.15
	_bold_font.base_font = ThemeDB.fallback_font
	_bold_font.variation_embolden = 0.65
	_show("home", return_focus)

func _profile() -> Dictionary:
	return _save.profile if _save else {}

func _active() -> Dictionary:
	if _session and _session.championship.get("active", false):
		return _session.championship
	return {}

func _access(id: String) -> Dictionary:
	return GameDatabase.championship_access(id, _profile().get("stats", {}), _active())

func refresh() -> void:
	_show(_page, _initial)

func restore_focus() -> void:
	var target := _surface.find_child(_initial, true, false) as Button
	if target and not target.disabled:
		target.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func _back() -> void:
	match _page:
		"convoy": _show("modes", "Convoy")
		"convoy_brief": _show("convoy", "Leg_" + _leg.id)
		"convoy_craft": _show("convoy_brief", "ChangeCraft")
		"convoy_reset": _show("convoy", "ResetConvoy")
		"contracts": _show(_contract_from, "Contracts")
		"contract": _show("contracts", "Job_" + _job)
		"modes": _show("home", "Play")
		"categories":
			if _from_season: _show("career", "SeasonRace")
			else: _show("modes", "Mode_" + _mode)
		"tracks": _show("categories", "Open" if _mixed else "Craft_" + _craft)
		"brief":
			if _from_masteries: _show("masteries", "Master_" + _craft)
			elif _resume_home and _from_season: _show("career", "SeasonRace")
			elif _resume_home: _show("home", "GrandPrixButton")
			elif _mode == "grand_prix": _show("categories", "Open" if _mixed else "Craft_" + _craft)
			else: _show("tracks", "Track_" + _track)
		"replace": _show("brief")
		"options": _show("home", "Options")
		"controls": _show("options", "Controls")
		"career": _show("home", "Career")
		"history": _show("career", "History")
		"masteries": _show("career", "Masteries")
		"sponsors": _show("career", "Team_" + _team)
		"sign": _show("sponsors", "Sponsor_" + _sponsor)
		"quit": _show("home", "Quit")
		_: restore_focus()

# Every step owns its controls. An old page cannot retain focus or intercept a tap.
func _show(page: String, preferred: String = "") -> void:
	if _surface:
		remove_child(_surface)
		_surface.queue_free()
	_page = page
	# Delay background work until the player enters race selection.
	if page in ["modes", "categories", "tracks", "brief"] and (OS.has_feature("web") or OS.has_feature("mobile")):
		preload("res://scripts/visual/grid_warmup.gd").request(self)
	_initial = ""
	_note = null
	_settings = _profile().get("settings", {})
	theme = UI.create_theme(_settings)
	_surface = Control.new()
	add_child(_surface)
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_image(COVER, Rect2(0, 0, 1920, 1080))
	var contrast := bool(_settings.get("high_contrast", false))
	var shade := Gradient.new()
	shade.colors = PackedColorArray([Color(INK, 0.98 if contrast else 0.92), Color(INK, 0.08 if page == "home" else 0.94 if contrast else 0.8)])
	shade.offsets = PackedFloat32Array([0.16, 0.6])
	var shadow := GradientTexture2D.new()
	shadow.gradient = shade
	_image(shadow, Rect2(0, 0, 1920, 1080))
	if page != "home":
		_action("Back", "‹   RETOUR", Rect2(80, 56, 240, 80), _back)
		_label("MECHA  /  OVERDRIVE", Rect2(1370, 53, 460, 84), 28, ICE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	match page:
		"convoy": _convoy_routes()
		"convoy_brief": _convoy_brief()
		"convoy_reset": _convoy_reset()
		"contracts": _contracts()
		"contract": _contract_brief()
		"home": _home()
		"modes": _modes()
		"categories", "convoy_craft": _categories()
		"tracks": _tracks()
		"brief": _brief()
		"replace", "quit": _confirm()
		"career": _career()
		"history": _history()
		"masteries": _masteries()
		"sponsors": _sponsors()
		"sign": _signature()
		"options": _options()
		"controls": _controls()
	if preferred != "" and _surface.find_child(preferred, true, false):
		_initial = preferred
	restore_focus()
	if UI.motion_duration(_settings) > 0.0:
		_surface.modulate.a = 0.65
		_surface.create_tween().tween_property(_surface, "modulate:a", 1.0, 0.14)

func _put(node: Control, rect: Rect2, parent: Control = null) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else _surface).add_child(node)
	node.position = rect.position
	node.size = rect.size

func _image(texture: Texture2D, rect: Rect2, parent: Control = null) -> TextureRect:
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.texture = texture
	_put(picture, rect, parent)
	return picture

func _label(words: String, rect: Rect2, pixels: int, tint: Color = WHITE, display: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, parent: Control = null) -> Label:
	var label := Label.new()
	label.text = words
	label.clip_text = true
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if display:
		label.add_theme_font_override("font", _display_font)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", _font_size(pixels))
	_put(label, rect, parent)
	return label

func _font_size(pixels: int) -> int:
	return roundi(pixels * 1.14) if pixels < 42 and _settings.get("large_text", false) else pixels

func _style(bg: Color, edge: Color, thickness: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(thickness)
	style.content_margin_left = 20
	style.content_margin_right = 20
	return style

func _action(id: String, title: String, rect: Rect2, handler: Callable, primary: bool = false, card: bool = false, pixels: int = 31) -> Button:
	var button := Button.new()
	button.name = id
	button.text = title
	button.clip_text = true
	button.add_theme_font_override("font", _bold_font)
	button.add_theme_font_size_override("font_size", _font_size(pixels))
	var dark := Color("#0b1928") if _settings.get("high_contrast", false) else Color("#0b1928ee")
	var normal := _style(GOLD if primary else dark, Color("#374757"), 0 if primary else 2)
	if not card and not primary:
		normal.border_width_left = 6
		normal.border_color = Color("#47758e")
	var over := _style(WHITE if primary else Color("#214361"), ICE, 4)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", over)
	button.add_theme_stylebox_override("pressed", _style(ICE if primary else Color("#155470"), WHITE, 4))
	var focus := _style(Color.TRANSPARENT, WHITE if primary else GOLD, 5)
	focus.set_expand_margin_all(4)
	button.add_theme_stylebox_override("focus", focus)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK if primary else WHITE)
	_put(button, rect)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pressed.connect(handler)
	return button

func _title(words: String, step: String) -> void:
	_label(step, Rect2(362, 58, 980, 80), 27, ICE)
	_label(" " + words, Rect2(66, 156, 1790, 114), 69, WHITE, true)

func _home() -> void:
	_from_season = false
	_from_masteries = false
	var active := _active()
	var pilot := String(_profile().get("pilot_name", "PILOTE 01"))
	_label("L I G U E    I N T E R G A L A C T I Q U E     /     0 3", Rect2(104, 63, 850, 50), 24, ICE)
	_label(" MECHA", Rect2(90, 110, 860, 147), 115, WHITE, true)
	_label(" OVERDRIVE", Rect2(72, 222, 965, 152), 115, GOLD, true)
	_label("%s     /     %s CR" % [pilot, _profile().get("credits", 0)], Rect2(102, 392, 800, 54), 28)
	_initial = "Play"
	var y := 500
	if not active.is_empty():
		_initial = "GrandPrixButton"
		var resume := _action(_initial, "REPRENDRE    /    MANCHE %d/%d" % [int(active.round_index) + 1, Array(active.tracks).size()], Rect2(104, 471, 652, 89), _resume_saved, true)
		resume.owner = self
		resume.unique_name_in_owner = true
		resume.tooltip_text = String(active.get("name", "Championnat")) + " • grille et points sauvegardés"
		y = 576
	_action("Play", "JOUER     ›", Rect2(104, y, 652, 92), _show.bind("modes"), active.is_empty())
	_action("WalkButton", "HANGAR À PIED", Rect2(104, y + 108, 318, 88), screen_requested.emit.bind(&"dock"), false, false, 27)
	_action("GarageButton", "ATELIER", Rect2(438, y + 108, 318, 88), screen_requested.emit.bind(&"garage"))
	_action("Career", "CARRIÈRE", Rect2(104, y + 212, 318, 88), _show.bind("career"))
	_action("CodexButton", "CODEX", Rect2(438, y + 212, 318, 88), screen_requested.emit.bind(&"codex"))
	var web := OS.has_feature("web")
	_action("Options", "OPTIONS", Rect2(104, y + 316, 652 if web else 318, 88), _show.bind("options"))
	if not web:
		_action("Quit", "QUITTER", Rect2(438, y + 316, 318, 88), _show.bind("quit"))
	if has_recording:
		_action("NexusTV", "NEXUS TV    /    DERNIÈRE COURSE     ›", Rect2(1124, 883, 700, 106), screen_requested.emit.bind(&"nexus"), false, false, 29)


func recording_unavailable() -> void:
	var button := _surface.find_child("NexusTV", false, false) as Button
	if button:
		button.text = "NEXUS TV    /    ARCHIVE ILLISIBLE"
		button.disabled = true
		restore_focus()

func _card(id: String, title: String, picture: Texture2D, rect: Rect2, action: Callable, detail: String, art_height: float, description: String = "") -> void:
	var card := _action(id, "", rect, action, false, true)
	card.accessibility_name = title
	card.accessibility_description = detail
	var art := _image(picture, Rect2(7, 7, rect.size.x - 14, art_height), card)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if id.begins_with("Craft_") else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_label(title, Rect2(10, art_height + 11, rect.size.x - 20, 57), 28, WHITE, false, HORIZONTAL_ALIGNMENT_CENTER, card).add_theme_font_override("font", _bold_font)
	if description != "":
		var body := _label(description, Rect2(28, art_height + 84, rect.size.x - 56, 165), 26, ICE, false, HORIZONTAL_ALIGNMENT_LEFT, card)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if _note:
		card.focus_entered.connect(_hint.bind(detail))
		card.mouse_entered.connect(_hint.bind(detail))
		card.mouse_exited.connect(_focus_hint)

func _focus_hint() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused and _note:
		_hint(focused.accessibility_description)

func _hint(words: String) -> void:
	if _note:
		_note.text = words

func _modes() -> void:
	_title("ÉPREUVE", "01    /    FORMAT DE COURSE")
	_initial = "Mode_" + _mode
	var index := 0
	for key: String in MODES:
		var entry: Array = MODES[key]
		_card("Mode_" + key, entry[0], Art.picture(&"tracks", entry[2]), Rect2(80 + index * 446, 335, 420, 570), _choose_mode.bind(key), entry[1], 308, entry[1])
		index += 1
	_contract_link(Rect2(80, 935, 866, 96))
	var state := Convoy.read(_profile().get("convoy"))
	var label := "LES CONVOIS LIBRES    /    ÉTAPE %d SUR 4" % (state.step + 1)
	var link := _action("Convoy", label, Rect2(972, 935, 866, 96), open_convoy, false, false, 27)
	_image(Art.picture(&"pilots", Convoy.offers(state)[0].pilot), Rect2(12, 8, 80, 80), link)

func _contract_link(rect: Rect2) -> void:
	var label := "CONTRATS DE K-17     /     %d SUR 3" % int(_profile().get("k17_completed", 0))
	var link := _action("Contracts", label, rect, _open_contracts, false, false, 27)
	_image(Art.picture(&"pilots", "k17"), Rect2(12, 8, 80, 80), link)

func _open_contracts() -> void:
	_contract_from = _page
	_show("contracts")

func _contracts() -> void:
	var completed := int(_profile().get("k17_completed", 0))
	_title("CONTRATS DE K-17", "FREE RELAY    /    %d SUR 3" % completed)
	_initial = "Job_" + K17.IDS[mini(completed, 2)]
	for i in K17.IDS.size():
		var id := String(K17.IDS[i])
		var job: Dictionary = K17.JOBS[id]
		var track := GameDatabase.get_track(job.track)
		var craft := GameDatabase.get_chassis(job.craft)
		var x := 80 + i * 594
		var status := "VALIDÉ    /    REJOUER" if i < completed else "OUVRIR    /    %d CR" % job.credits
		if i > completed:
			status = "VERROUILLÉ    /    FINIR LE %02d" % i
		var card := _action("Job_" + id, "", Rect2(x, 309, 568, 576), _select_contract.bind(id), false, true)
		card.disabled = i > completed
		card.accessibility_name = "%s. %s. %s. %s" % [job.title, track.name, craft.name, status]
		var image := _image(Art.picture(&"tracks", job.track), Rect2(8, 8, 552, 308), card)
		if card.disabled:
			image.modulate = Color(0.39, 0.46, 0.53)
		_label("%02d    /    %s" % [i + 1, track.name], Rect2(26, 329, 515, 51), 26, ICE, false, HORIZONTAL_ALIGNMENT_LEFT, card)
		_label(job.title, Rect2(23, 381, 528, 57), 32, WHITE, true, HORIZONTAL_ALIGNMENT_LEFT, card)
		_label(String(craft.name).to_upper(), Rect2(26, 440, 516, 48), 24, ICE, false, HORIZONTAL_ALIGNMENT_LEFT, card)
		_label(status, Rect2(26, 501, 521, 53), 25, WHITE if card.disabled else GOLD, false, HORIZONTAL_ALIGNMENT_LEFT, card)
	_label("Solo   /   Machines de série   /   Une prime par contrat   /   Teinte Givre au dernier signal", Rect2(84, 923, 1750, 81), 29, ICE)

func _select_contract(id: String) -> void:
	if K17.unlocked(id, _profile()):
		_job = id
		_show("contract")

func _contract_brief() -> void:
	var job: Dictionary = K17.JOBS[_job]
	var index := K17.IDS.find(_job)
	_title(String(job.title).to_upper(), "FREE RELAY    /    CONTRAT %02d SUR 03" % (index + 1))
	_image(Art.picture(&"tracks", job.track), Rect2(80, 300, 922, 516))
	_label(GameDatabase.get_track(job.track).name, Rect2(80, 834, 940, 80), 46, WHITE, true)
	_label("%s DE SÉRIE   /   2 TOURS EN SOLO" % String(GameDatabase.get_chassis(job.craft).name).to_upper(), Rect2(80, 930, 920, 60), 26, ICE)
	_image(Art.picture(&"pilots", "k17"), Rect2(1060, 304, 128, 128))
	_label("K-17 SOL", Rect2(1218, 309, 600, 60), 39, GOLD, true)
	_label("NAVIGATEUR    /    KHEPRI", Rect2(1218, 369, 595, 53), 24, ICE)
	var story := _label("« %s »" % job.story, Rect2(1060, 446, 781, 164), 26)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var replay := index < int(_profile().get("k17_completed", 0))
	var bounty := "PRIME DÉJÀ REÇUE" if replay else "%d CR" % job.credits + ("  +  GIVRE" if _job == "beacon" else "")
	_label("OBJECTIF     /     " + bounty, Rect2(1060, 633, 780, 48), 25, GOLD)
	var goal := _label(job.goal, Rect2(1060, 693, 781, 180), 26)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_initial = "StartContract"
	_action(_initial, "REJOUER     ›" if replay else "ACCEPTER LE CONTRAT     ›", Rect2(1060, 893, 780, 102), _launch_contract, true)

func _launch_contract() -> void:
	var config := _session.configure({"k17_id": _job})
	if config.is_empty():
		_show("contracts")
		return
	race_requested.emit(config)

func open_convoy() -> void:
	_show("convoy")

func _convoy_routes() -> void:
	var state := Convoy.read(_profile().get("convoy"))
	var locked: bool = state.locked != ""
	_title("LES CONVOIS LIBRES", "ÉTAPE %d SUR 4     /     %d SECOURS     /     VICTOIRES   %d" % [state.step + 1, state.spares, state.clears])
	if locked or state.step > 0:
		_action("ResetConvoy", "ABANDONNER LA TOURNÉE", Rect2(1300, 170, 540, 84), _show.bind("convoy_reset"), false, false, 26)
	var x := 80
	for leg: Dictionary in Convoy.offers(state):
		var id := "Leg_" + String(leg.id)
		if _initial.is_empty(): _initial = id
		var card := _action(id, "", Rect2(x, 294, 864, 548), _select_leg.bind(leg), false, true)
		var place := "%s    /    %s" % [GameDatabase.get_track(leg.track).name, GameDatabase.get_pilot(leg.pilot).name]
		var part: Dictionary = Convoy.PARTS.get(leg.part, {})
		var prize := "%s    /    %d CR de base" % [part.get("name", "Finale"), leg.bounty]
		var detail := String(part.get("detail", "Victoire en finale • Echo proposera le Cimetière Orbital après la Canopée lors d’une prochaine tournée."))
		card.accessibility_name = "%s. %s" % [leg.title, place]
		card.accessibility_description = "%s. %s. %s" % [leg.goal, prize, detail]
		_image(Art.picture(&"tracks", leg.track), Rect2(8, 8, 848, 204), card).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_image(Art.picture(&"pilots", leg.pilot), Rect2(24, 178, 148, 148), card)
		_label(leg.title + "    ›", Rect2(194, 215, 648, 63), 36, WHITE, true, HORIZONTAL_ALIGNMENT_LEFT, card)
		_label(place, Rect2(194, 275, 648, 48), 25, ICE, false, HORIZONTAL_ALIGNMENT_LEFT, card)
		_label(leg.goal, Rect2(28, 330, 808, 84), 26, WHITE, false, HORIZONTAL_ALIGNMENT_LEFT, card).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_label(prize, Rect2(28, 416, 808, 50), 27, GOLD, false, HORIZONTAL_ALIGNMENT_LEFT, card)
		_label(detail, Rect2(28, 463, 808, 76), 23, ICE, false, HORIZONTAL_ALIGNMENT_LEFT, card).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x += 896
	if locked or state.step == 3:
		var caption := "ÉTAPE ENGAGÉE" if locked else "DERNIÈRE ÉTAPE"
		_label(caption, Rect2(1030, 320, 810, 70), 40, GOLD, true)
		var briefing := "Reprenez la même route avec le châssis et la prime du départ." if locked else "Choisissez votre dernier châssis. Les trois pièces de la tournée vous accompagnent."
		_label(briefing, Rect2(1030, 404, 800, 136), 29).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for i in Array(state.parts).size():
			var part: Dictionary = Convoy.PARTS[state.parts[i]]
			_label("%s  /  %s" % [part.name, part.detail], Rect2(1030, 548 + 95 * i, 800, 90), 24, ICE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		var kit := PackedStringArray()
		for key: String in state.parts:
			kit.append(Convoy.PARTS[key].name)
		var text := "Livrez les outils du Hangar 08. Chaque route fournit une pièce pour la suite." if kit.is_empty() else "À bord    /    " + "    •    ".join(kit)
		if state.clears > 0 and state.step == 1:
			text += "     •     Passez par la Canopée pour retrouver Echo."
		_label(text, Rect2(80, 857, 1760, 74), 29, ICE)
	_label("Chaque échec coûte un secours. À zéro, la tournée recommence sans les pièces.", Rect2(80, 941, 1760, 78), 28)

func _select_leg(leg: Dictionary) -> void:
	var state := Convoy.read(_profile().get("convoy"))
	_leg = leg
	_risk = state.locked != "" and state.risk
	_craft = state.craft if state.locked != "" else _profile().get("selected_chassis", "biped")
	_show("convoy_brief")

func _convoy_brief() -> void:
	var state := Convoy.read(_profile().get("convoy"))
	var locked: bool = state.locked != ""
	_title(String(_leg.title).to_upper(), "LES CONVOIS LIBRES     /     ÉTAPE %d SUR 4     /     %d SECOURS" % [state.step + 1, state.spares])
	_image(Art.picture(&"pilots", _leg.pilot), Rect2(80, 300, 128, 128))
	_label(GameDatabase.get_pilot(_leg.pilot).name, Rect2(236, 300, 705, 62), 37, GOLD, true)
	var laps := "1 tour" if _leg.laps == 1 else "%d tours" % _leg.laps
	_label("%s    /    %s    /    Grille mixte" % [GameDatabase.get_track(_leg.track).name, laps], Rect2(236, 369, 710, 54), 26, ICE)
	_label("« %s »" % _leg.line, Rect2(80, 438, 858, 170), 28).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("OBJECTIF", Rect2(80, 635, 858, 52), 27, GOLD)
	_label(_leg.goal, Rect2(80, 698, 858, 128), 30).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tip := "Avarie ? Relâchez gaz et boost en roulant pour réparer. La vitesse baisse de 12 %."
	if _craft == "tracked":
		tip += "\nPod à deux leviers en option. F ou LT à gauche, J ou RT à droite. Poussez les deux pour filer droit."
	_label(tip, Rect2(80, 802, 858, 226), 25, ICE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_image(Art.picture(&"chassis", _craft), Rect2(1000, 275, 840, 204)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var machine := "%s    /    %s" % [GameDatabase.get_race_category_for_chassis(_craft).name, GameDatabase.get_chassis(_craft).name]
	if locked:
		_label(machine, Rect2(1000, 488, 840, 85), 30, WHITE, false, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_action("ChangeCraft", machine + "    /    CHANGER", Rect2(1000, 488, 840, 85), _show.bind("convoy_craft"), false, false, 26)
	var paid := int(Dictionary(state.best).get(_leg.id, 0))
	_label("PRIME    /    %d CR DÉJÀ REÇUS" % paid, Rect2(1000, 595, 840, 53), 25, ICE)
	for risk: bool in [false, true]:
		if locked and risk != _risk: continue
		var id := "Podium" if risk else "Standard"
		var gain := Convoy.gain(state, _leg, risk, 1)
		var text := "%s\n+%d CR" % ["Objectif + podium" if risk else "Objectif validé", gain]
		if locked:
			_label(text, Rect2(1000, 656, 840, 93), 30, GOLD)
		else:
			var choice := _action(id, text, Rect2(1000 + int(risk) * 431, 656, 409, 93), _choose_bounty.bind(risk), risk == _risk, false, 24)
			choice.accessibility_name = text + (", sélectionné" if risk == _risk else "")
	var hint := "Prime majorée de 50 % sur le podium, 0 CR sinon." if _risk else "La prime dépend uniquement de l’objectif."
	hint += " Seul le complément est versé." if paid > 0 else ""
	_label(hint, Rect2(1000, 755, 840, 95), 24).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_initial = "StartConvoy"
	_action(_initial, "REPRENDRE L’ÉTAPE     ›" if locked else "CONFIRMER ET COURIR     ›", Rect2(1000, 870, 840, 100), _launch_convoy, true)
	_note = _label("Route, châssis et prime fixés au départ.", Rect2(1000, 971, 840, 70), 24, ICE)

func _choose_bounty(risk: bool) -> void:
	_risk = risk
	_show("convoy_brief", "Podium" if risk else "Standard")

func _launch_convoy() -> void:
	var config := _session.configure({"convoy_id": _leg.id, "risk": _risk, "category_chassis_id": _craft})
	if config.is_empty():
		_hint("Départ refusé. Vérifiez la sauvegarde et la route.")
		return
	race_requested.emit(config)

func _convoy_reset() -> void:
	_title("ABANDONNER LA TOURNÉE ?", "LES CONVOIS LIBRES")
	_label("Retour à la première étape. Les pièces de la tournée seront perdues.\nVous garderez vos crédits et vos victoires en finale.", Rect2(80, 355, 1760, 215), 36)
	_initial = "Cancel"
	_action("Cancel", "ANNULER", Rect2(80, 700, 630, 107), _back, true)
	_action("Confirm", "ABANDONNER LA TOURNÉE", Rect2(740, 700, 780, 107), _reset_convoy)
	_note = _label("", Rect2(80, 831, 1760, 96), 28, UI.RED)

func _reset_convoy() -> void:
	if _save.reset_convoy():
		open_convoy()
	else:
		_hint("Impossible d’enregistrer. Votre tournée est conservée.")

func _choose_mode(key: String) -> void:
	_mode = key
	_resume_home = false
	_resume = false
	_craft = String(_profile().get("selected_chassis", "biped"))
	_show("categories")

func _categories() -> void:
	var convoy := _page == "convoy_craft"
	var gp := not convoy and _mode == "grand_prix"
	_title("COUPE DE CATÉGORIE" if gp else "CATÉGORIE", "LES CONVOIS LIBRES" if convoy else "02    /    " + String(MODES[_mode][0]).to_upper())
	_initial = "Craft_" + _craft
	_note = _label("", Rect2(80, 837, 1758, 72), 28, ICE, false, HORIZONTAL_ALIGNMENT_CENTER)
	for i in GameDatabase.RACE_CATEGORIES.size():
		var category: Dictionary = GameDatabase.RACE_CATEGORIES[i]
		var key := String(category.chassis_id)
		var heading := String(category.name)
		if gp and _access(GameDatabase.get_championship_for_chassis(key).id).resume:
			heading += "  •  Suite"
		_card("Craft_" + key, heading, Art.picture(&"chassis", key), Rect2(80 + i % 5 * 356, 280 + floori(i / 5.0) * 280, 336, 258), _choose_craft.bind(key), String(category.feel), 182)
	if convoy or _mode == "time_trial":
		return
	var current := String(_profile().get("selected_chassis", "biped"))
	var invitation := _access("nexus_open")
	var caption := "OPEN    /    Toutes catégories avec " + String(GameDatabase.get_chassis(current).name)
	if gp:
		if invitation.resume: caption = "REPRENDRE LE GRAND OPEN    /    Manche %d sur 8" % (int(_active().round_index) + 1)
		elif invitation.available: caption = "GRAND OPEN    /    Invitation acquise    •    Huit manches toutes catégories"
		else: caption = "GRAND OPEN VERROUILLÉ    /    Remportez une coupe de catégorie"
	var open := _action("Open", caption, Rect2(80, 924, 1760, 94), _choose_craft.bind(current, true), false, false, 29)
	open.disabled = gp and not invitation.available
	open.add_theme_color_override("font_disabled_color", UI.MUTED)
	open.add_theme_stylebox_override("disabled", _style(INK, Color("#415267"), 2))
	if gp:
		open.tooltip_text = "Reprendre le championnat sauvegardé" if invitation.resume else (invitation.unlocked_tooltip if invitation.available else invitation.locked_tooltip)
	open.accessibility_description = "La grille accepte les dix catégories. Vous pilotez le châssis équipé au hangar."
	open.focus_entered.connect(_hint.bind(open.accessibility_description))

func _choose_craft(id: String, mixed: bool = false) -> void:
	if _page == "convoy_craft":
		_craft = id
		_show("convoy_brief", "ChangeCraft")
		return
	if _mode == "grand_prix":
		var cup_id := "nexus_open" if mixed else String(GameDatabase.get_championship_for_chassis(id).id)
		var access := _access(cup_id)
		if not access.available:
			_hint(access.locked_tooltip)
			return
		if access.resume:
			_resume_saved(false)
			return
		_cup = cup_id
		_track = String(GameDatabase.get_championship(_cup).track_ids[0])
	_resume = false
	_resume_home = false
	_craft = id
	_mixed = mixed
	_show("brief" if _mode == "grand_prix" else "tracks")

func _resume_saved(from_home: bool = true) -> void:
	var active := _active()
	if active.is_empty():
		_show("home")
		return
	_mode = "grand_prix"
	_cup = active.championship_id
	_track = active.tracks[int(active.round_index)]
	_mixed = bool(GameDatabase.get_championship(_cup).mixed_divisions)
	var entrants: Array = active.get("entrants", [])
	_craft = String(entrants[0].chassis_id) if not entrants.is_empty() else String(active.get("category_chassis_id", "biped"))
	_resume_home = from_home
	_resume = true
	_show("brief")

func _record(id: String, mode: String) -> String:
	var seconds := Echo.best(_profile(), _key_for(id, mode))
	if _page == "history":
		seconds = float(Dictionary(Dictionary(_profile().get("records", {})).get(id, {})).get(mode, 0.0))
	if seconds <= 0.0:
		return "—"
	var ms := roundi(seconds * 1000)
	return "%02d:%02d.%03d" % [floori(ms / 60000.0), floori(ms / 1000.0) % 60, ms % 1000]

func _tracks() -> void:
	_title("CIRCUIT", "03    /    " + String(MODES[_mode][0]).to_upper() + "    /    " + _grid_name())
	_initial = "Track_" + _track
	_note = _label("", Rect2(80, 938, 1760, 96), 27, ICE, false, HORIZONTAL_ALIGNMENT_CENTER)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in GameDatabase.TRACKS.size():
		var entry: Dictionary = GameDatabase.TRACKS[i]
		var key := String(entry.id)
		var summary := "%s    /    %s    /    Difficulté %d sur 5    /    Record  %s" % [entry.region, "   •   ".join(entry.tags), entry.difficulty, _record(key, _mode)]
		_card("Track_" + key, entry.name, Art.picture(&"tracks", key), Rect2(80 + i % 4 * 446, 285 + floori(i / 4.0) * 332, 420, 308), _choose_track.bind(key), summary, 231)

func _grid_name() -> String:
	if _mixed: return "OPEN"
	return String(GameDatabase.get_race_category_for_chassis(_craft).get("name", "")).to_upper()

func _choose_track(id: String) -> void:
	_track = id
	_show("brief")


func _key_for(id: String, mode: String) -> String:
	var track := GameDatabase.get_track(id)
	var rules := "open_mixed" if _mixed else "division_locked"
	return Echo.bracket({"track_id": id, "mode": mode, "category_chassis_id": _craft,
		"ruleset_id": rules, "drive_damage": _drive_damage and DriveCondition.allowed(mode),
		"laps": track.get("default_laps", 3)}, _profile())


func _toggle_ghost() -> void:
	_show_ghost = not _show_ghost
	_show("brief", "Ghost")


func _toggle_damage() -> void:
	_drive_damage = not _drive_damage
	_show("brief", "DriveDamage")

func _brief() -> void:
	var gp := _mode == "grand_prix"
	var title := String(GameDatabase.get_championship(_cup).name) if gp else String(MODES[_mode][0])
	var track := GameDatabase.get_track(_track)
	_title(title.to_upper(), "AVANT-COURSE    /    " + _grid_name())
	_image(Art.picture(&"tracks", _track), Rect2(80, 300, 922, 516))
	_label(track.name, Rect2(80, 838, 944, 74), 48, WHITE, true)
	_label("    •    ".join(track.tags), Rect2(80, 925, 922, 66), 28, ICE)
	var forecast := preload("res://scripts/visual/weather_front.gd").new(_track, _mode, false)
	forecast.advance(8.5)
	var report := forecast.traction_label() if _mode != "time_trial" else forecast.label + "   /   CHRONO STABLE"
	_label("PRÉVISION    •    " + report, Rect2(80, 986, 955, 55), 24, GOLD)
	var machine := GameDatabase.get_chassis(_craft)
	_label("%s     /     %d TOURS" % [String(machine.name).to_upper(), track.default_laps], Rect2(1060, 289, 785, 66), 30, GOLD)
	var copy := String(track.description)
	if gp:
		var calendar: Array = _active().tracks if _resume else GameDatabase.get_championship(_cup).track_ids
		var stage := int(_active().round_index) if _resume else 0
		var names := PackedStringArray()
		for circuit: String in calendar:
			names.append(GameDatabase.get_track(circuit).name)
		copy = "MANCHE %d/%d\n%s" % [stage + 1, calendar.size(), "   ›   ".join(names)]
	else:
		copy += ("\n" if DriveCondition.allowed(_mode) else "\n\n") + "Record personnel    " + _record(_track, _mode)
	var info := _label(copy, Rect2(1060, 378, 768, 284), 28)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if DriveCondition.allowed(_mode):
		var status := "OUI" if _drive_damage else "NON"
		var tip := "Levez le pied ou visez les ateliers verts." if _drive_damage else "Aucune perte de poussée après un choc."
		_action("DriveDamage", "AVARIES MOTEUR    /    " + status, Rect2(1060, 543, 780, 78), _toggle_damage, false, false, 28)
		_label(tip, Rect2(1060, 624, 780, 40), 24, ICE)
		info.add_theme_font_size_override(&"font_size", _font_size(25))
		info.size.y = 160.0
	if _mode != "time_trial" and not _resume:
		_label("NIVEAU DES RIVAUX", Rect2(1060, 667, 744, 52), 25, ICE)
		for i in GameDatabase.DIFFICULTIES.size():
			var difficulty: Dictionary = GameDatabase.DIFFICULTIES[i]
			_action("Level_" + difficulty.id, difficulty.name, Rect2(1060 + i * 266, 729, 248, 84), _select_level.bind(difficulty.id), _level == difficulty.id)
	elif _resume:
		_label("Grille et points conservés   /   " + String(GameDatabase.get_difficulty(_active().difficulty).name), Rect2(1060, 730, 780, 80), 30, ICE)
	else:
		var echoes: Dictionary = _profile().get("echoes", {})
		if echoes.has(_key_for(_track, _mode)):
			_action("Ghost", "FANTÔME PERSONNEL    /    " + ("OUI" if _show_ghost else "NON"), Rect2(1060, 715, 780, 94), _toggle_ghost, false, false, 29)
		else:
			var hint := "Terminez pour enregistrer votre fantôme."
			if Echo.best(_profile(), _key_for(_track, _mode)) > 0.0:
				hint = "Battez votre record pour recréer le fantôme."
			_label(hint, Rect2(1060, 729, 780, 80), 29, ICE)
	_initial = "Start"
	_action("Start", "REPRENDRE     ›" if _resume else "PRENDRE LE DÉPART     ›", Rect2(1060, 853, 780, 107), _request_start, true)
	_note = _label("", Rect2(1060, 973, 782, 75), 24, UI.RED)

func _select_level(id: String) -> void:
	_level = id
	_show("brief", "Level_" + id)

func _request_start() -> void:
	if _mode == "grand_prix" and not _resume and not _active().is_empty():
		_show("replace")
		return
	_launch()

func _confirm() -> void:
	var leaving := _page == "quit"
	_title("QUITTER LE JEU ?" if leaving else "REMPLACER LA COUPE ?", "CONFIRMATION")
	var message := "Fermer MECHA OVERDRIVE ?" if leaving else "La nouvelle coupe effacera la progression en cours.\n\n%s    /    Manche %d sur %d" % [_active().name, int(_active().round_index) + 1, Array(_active().tracks).size()]
	_label(message, Rect2(88, 339, 1740, 295), 40)
	_initial = "Cancel"
	_action("Cancel", "ANNULER", Rect2(88, 734, 635, 108), _back, true)
	_action("Confirm", "QUITTER" if leaving else "REMPLACER ET COURIR", Rect2(754, 734, 755, 108), _accept)

func _accept() -> void:
	if _page == "quit": quit_requested.emit()
	else: _launch()

func _launch() -> void:
	if not _session: return
	var config := _session.configure({
		"mode": _mode, "track_id": _track, "category_chassis_id": _craft,
		"show_ghost": _show_ghost,
		"drive_damage": _drive_damage,
		"division_id": GameDatabase.get_chassis(_craft).get("division_id", "command"),
		"difficulty": _level, "grid_policy": "mixed" if _mixed else "division",
		"championship_id": _cup, "new_championship": not _resume,
	})
	if config.is_empty():
		_show("brief")
		_hint("Départ refusé. Vérifiez la sauvegarde et l’accès à la coupe.")
		return
	race_requested.emit(config)

func _career() -> void:
	var state := Season.read(_profile().get("season"))
	_action("History", "PALMARÈS ET RECORDS", Rect2(80, 935, 785, 96), _show.bind("history"), false, false, 27)
	_contract_link(Rect2(885, 935, 955, 96))
	if state.team != "":
		_season_hub(state)
		return
	_title("CHOISISSEZ VOTRE ÉCURIE", "SAISON 03     /     LE PRIX DE LA CHARTE")
	_initial = "Team_relay"
	var x := 80
	for key: String in Season.TEAMS:
		var line: Dictionary = Season.TEAMS[key]
		var pilot := GameDatabase.get_pilot(line.lead)
		var other := GameDatabase.get_pilot(line.rival)
		var intro := "%s    /    Face à %s\n%s" % [pilot.name, other.name, line.cause]
		var card := _action("Team_" + key, "", Rect2(x, 309, 568, 568), _choose_partner.bind(key), false, true)
		card.accessibility_name = pilot.team
		card.accessibility_description = intro
		_image(Art.picture(&"pilots", line.lead), Rect2(126, 16, 316, 316), card)
		_label(String(pilot.team).to_upper(), Rect2(24, 330, 520, 64), 38, Color(pilot.paint), true, HORIZONTAL_ALIGNMENT_CENTER, card)
		var pitch := _label(intro, Rect2(22, 400, 524, 152), 25, WHITE, false, HORIZONTAL_ALIGNMENT_CENTER, card)
		pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x += 596

func _choose_partner(key: String) -> void:
	_team = key
	_show("sponsors")

func _sponsors() -> void:
	var pilot := GameDatabase.get_pilot(Season.TEAMS[_team].lead)
	_title("CHOISISSEZ VOTRE SPONSOR", "SAISON 03     /     " + String(pilot.team).to_upper())
	_initial = "Sponsor_courier"
	var x := 80
	for key: String in Season.SPONSORS:
		var offer: Dictionary = Season.SPONSORS[key]
		var pitch := "%s\nPrime unique de %d CR" % [offer.goal, offer.credits]
		_card("Sponsor_" + key, String(offer.name).to_upper(), Art.picture(&"tracks", offer.art), Rect2(x, 327, 568, 558), _choose_sponsor.bind(key), pitch, 317, pitch)
		x += 596
	_label("Seuls les championnats comptent. Votre prochaine étape sera la signature.", Rect2(80, 910, 1760, 96), 28, ICE, false, HORIZONTAL_ALIGNMENT_CENTER)

func _choose_sponsor(key: String) -> void:
	_sponsor = key
	_show("sign")

func _signature() -> void:
	var pilot := GameDatabase.get_pilot(Season.TEAMS[_team].lead)
	var offer: Dictionary = Season.SPONSORS[_sponsor]
	_title("ENGAGEMENT DE SAISON", "HANGAR 08     /     SAISON 03")
	_image(Art.picture(&"tracks", offer.art), Rect2(80, 312, 894, 512))
	_label(String(pilot.team).to_upper(), Rect2(1035, 310, 800, 83), 47, WHITE, true)
	_label("%s      /      %d CR" % [offer.name, offer.credits], Rect2(1035, 403, 800, 72), 36, GOLD)
	var info := _label("%s.\n\nCe choix vous engage pour toute la saison 03. Vos Coupes déjà disputées restent au palmarès. Chaque prime ne sera versée qu’une fois." % offer.goal, Rect2(1035, 480, 800, 328), 30)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note = _label("", Rect2(85, 865, 896, 110), 28, GOLD)
	_initial = "Sign"
	_action(_initial, "SIGNER    /    SAISON 03", Rect2(1035, 859, 800, 111), _sign, true)

func _sign() -> void:
	if _save and _save.sign_season(_team, _sponsor):
		_show("career")
	else:
		_hint("Échec de la sauvegarde. Réessayez la signature.")

func _season_hub(state: Dictionary) -> void:
	var line: Dictionary = Season.TEAMS[state.team]
	var pilot := GameDatabase.get_pilot(line.lead)
	var rival_id := Season.rival(state, _active().get("entrants", []))
	var rival := GameDatabase.get_pilot(Season.rival(state) if rival_id.is_empty() else rival_id)
	var deals := Season.goals(state)
	var sponsor: Dictionary = Season.SPONSORS[state.sponsor]
	var y := 346
	var completed := 0
	for stat: String in deals:
		var goal: Dictionary = deals[stat]
		var count := mini(int(state[stat]), int(goal.target))
		var done := count == int(goal.target)
		completed += int(done)
		_label(goal.goal, Rect2(902, y, 602, 88), 27)
		_label("%d / %d" % [count, goal.target], Rect2(1510, y, 100, 88), 26, ICE)
		_label("VERSÉE" if done else "%d CR" % goal.credits, Rect2(1620, y, 205, 88), 27, ICE if done else GOLD, false, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 89
	_title("CHARTE LIBRE" if state.open else "LE PRIX DE LA CHARTE", "SAISON 03     /     %s     /     %s" % [String(pilot.team).to_upper(), sponsor.name])
	_action("Masteries", "MAÎTRISES    /    %d SUR 10" % Array(state.masteries).size(), Rect2(1260, 164, 580, 92), _show.bind("masteries"), false, false, 27)
	_label("PRIMES DE SAISON      /      %d SUR 4" % completed, Rect2(902, 277, 904, 70), 28, ICE)
	_image(Art.picture(&"pilots", rival.id), Rect2(80, 284, 360, 360))
	_label("RIVAL    /    " + rival.callsign, Rect2(476, 300, 385, 60), 26, Color(rival.paint))
	_label(rival.name, Rect2(476, 369, 400, 84), 44, WHITE, true)
	_label(rival.team, Rect2(476, 450, 395, 62), 30, ICE)
	_label("1 duel gagné" if state.duels == 1 else "%d duels gagnés" % state.duels, Rect2(476, 545, 398, 69), 27, GOLD)
	var bio := _label(rival.bio, Rect2(80, 675, 762, 194), 27)
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var caption := "CHOISIR UNE COUPE     ›"
	var hint := "Gagnez une coupe pour accéder au Grand Open."
	if _access("nexus_open").unlocked:
		hint = "Grand Open accessible dans le choix des Coupes."
	if state.open:
		hint = "La Charte est protégée. La grille vous reste ouverte."
	if not _active().is_empty():
		caption = "REPRENDRE    /    MANCHE %d SUR %d" % [int(_active().round_index) + 1, Array(_active().tracks).size()]
		hint = String(_active().name)
	_label(hint, Rect2(902, 712, 936, 67), 26, ICE)
	_initial = "SeasonRace"
	_action(_initial, caption, Rect2(895, 790, 945, 111), _season_race, true)

func _season_race() -> void:
	_from_season = true
	_from_masteries = false
	if _active().is_empty():
		_choose_mode("grand_prix")
	else:
		_resume_saved()

func _masteries() -> void:
	var earned: Array = _profile().season.masteries
	_title("MAÎTRISES DE CATÉGORIE", "SAISON 03     /     %d SUR 10" % earned.size())
	_initial = "Master_" + String(_profile().selected_chassis)
	for i in GameDatabase.RACE_CATEGORIES.size():
		var category: Dictionary = GameDatabase.RACE_CATEGORIES[i]
		var id := String(category.chassis_id)
		var won := earned.has(id)
		var caption := "%s    /    %s" % [category.name, "OR" if won else "%d CR" % Season.MASTERY_BONUS]
		var x := 80 + i % 5 * 356
		var y := 304 + floori(i / 5.0) * 280
		var nameplate := _action("Master_" + id, "", Rect2(x, y, 336, 258), _mastery_cup.bind(id), false, true)
		nameplate.accessibility_name = caption
		_image(Art.picture(&"chassis", id), Rect2(8, 8, 320, 175), nameplate).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_label(caption, Rect2(5, 177, 326, 77), 23, GOLD if won else WHITE, false, HORIZONTAL_ALIGNMENT_CENTER, nameplate)
	var hint := "Chaque premier titre de catégorie rapporte %d CR. Sélectionnez une machine pour disputer sa Coupe." % Season.MASTERY_BONUS
	_label(hint, Rect2(80, 884, 1760, 112), 26, ICE, false, HORIZONTAL_ALIGNMENT_CENTER)

func _mastery_cup(id: String) -> void:
	_from_season = true
	_from_masteries = true
	_mode = "grand_prix"
	_choose_craft(id)

func _history() -> void:
	_title("PALMARÈS", "SAISON 03     /     " + String(_profile().get("pilot_name", "PILOTE 01")))
	var stats: Dictionary = _profile().get("stats", {})
	var metrics := {"races": "Départs", "wins": "Victoires", "podiums": "Podiums", "championships": "Titres"}
	var index := 0
	for key: String in metrics:
		var x := 90 + index % 2 * 386
		var y := 307 + floori(index / 2.0) * 195
		_label(metrics[key], Rect2(x, y, 366, 53), 31, ICE)
		_label(" " + str(stats.get(key, 0)), Rect2(x, y + 50, 366, 119), 75, WHITE, true)
		index += 1
	var unlocked := bool(_access("nexus_open").unlocked)
	_label("INVITATION ACQUISE" if unlocked else "PROCHAIN OBJECTIF", Rect2(90, 753, 800, 54), 31, GOLD)
	var objective := _label("Disputez le Grand Open sur les huit mondes." if unlocked else "Remportez une coupe de catégorie pour entrer au Grand Open.", Rect2(90, 818, 763, 135), 32)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("CHRONO    /    HISTORIQUE TOUTES CLASSES", Rect2(952, 310, 895, 66), 29, ICE)
	for i in GameDatabase.TRACKS.size():
		var track: Dictionary = GameDatabase.TRACKS[i]
		var y := 404 + i * 72
		_label(track.name, Rect2(952, y, 535, 61), 29)
		_label(_record(track.id, "time_trial"), Rect2(1490, y, 340, 61), 31, GOLD, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_initial = "Back"

func _options() -> void:
	_label(" OPTIONS", Rect2(360, 43, 970, 96), 49, WHITE, true)
	_label("QUALITÉ 3D", Rect2(80, 175, 320, 115), 38, ICE, true)
	var modes := {"auto": "Auto", "eco": "Éco", "balanced": "Équilibré", "ultra": "Ultra"}
	var descriptions := {
		"auto": "La résolution 3D s’adapte en course. Les instruments restent nets.",
		"eco": "3D fixe à 70 % pour alléger le rendu. Instruments à pleine résolution.",
		"balanced": "3D fixe à 85 % pour préserver les détails. Instruments à pleine résolution.",
		"ultra": "3D fixe à 100 % pour le maximum de détails. Plus exigeant sur mobile.",
	}
	var selected := String(_settings.get("render_quality", "auto"))
	var column := 0
	for mode: String in modes:
		var id := "Quality_" + mode
		var active := selected == mode
		var action := _action(id, modes[mode], Rect2(410 + column * 363, 170, 341, 124), _set_quality.bind(mode), active, true, 35)
		if active:
			# The bundled Web font lacks a checkmark. Draw it independently
			# so the label stays centred even with the accessible type size.
			var check := Line2D.new()
			check.name = "Selected"
			check.points = PackedVector2Array([Vector2(24,62), Vector2(32,70), Vector2(48,52)])
			check.width = 5.0
			check.default_color = INK
			action.add_child(check)
		action.accessibility_name = "Qualité 3D, " + modes[mode] + (", sélectionné" if active else "")
		action.accessibility_description = descriptions[mode]
		column += 1
	_label(descriptions[selected], Rect2(80, 298, 1760, 83), 31, WHITE, false, HORIZONTAL_ALIGNMENT_CENTER)
	var switches := {"camera_view": "Caméra au départ", "high_contrast": "Contraste renforcé", "large_text": "Texte agrandi", "reduced_motion": "Animations réduites"}
	var index := 0
	for key: String in switches:
		var status := "Oui" if _settings.get(key, false) else "Non"
		if key == "camera_view": status = "Interne" if _settings.get(key) == "fps" else "Externe"
		_action(key, "%s    /    %s" % [switches[key], status], Rect2(80, 390 + index * 130, 815, 110), _toggle.bind(key), false, false, 32)
		index += 1
	var volumes := {"master_volume": "Général", "effects_volume": "Effets", "music_volume": "Musique"}
	index = 0
	for key: String in volumes:
		var y := 390 + index * 130
		_action(key + "_down", "−", Rect2(1010, y, 118, 110), _volume.bind(key, -0.1))
		_label("%s     %d %%" % [volumes[key], roundi(float(_settings.get(key, 0.8)) * 100)], Rect2(1140, y, 565, 110), 34, WHITE, false, HORIZONTAL_ALIGNMENT_CENTER)
		_action(key + "_up", "+", Rect2(1722, y, 118, 110), _volume.bind(key, 0.1))
		index += 1
	_action("Controls", "COMMANDES     ›", Rect2(1010, 780, 830, 110), _show.bind("controls"), true)
	var lighting := "Dynamiques" if _settings.get("dynamic_shadows", not OS.has_feature("web")) else "De contact"
	_action("dynamic_shadows", "Ombres en piste    /    " + lighting, Rect2(80, 910, 815, 110), _toggle.bind("dynamic_shadows"), false, false, 32)
	var phase_names := {"cycle": "Cycle", "day": "Jour", "sunset": "Couchant", "night": "Nuit"}
	var phase := String(_settings.get("sun_phase", "cycle"))
	_action("sun_phase", "Soleil    /    " + phase_names[phase], Rect2(1010, 910, 424, 110), _toggle.bind("sun_phase"), false, false, 29)
	var voice := "Oui" if _settings.get("tv_voice", false) else "Non"
	var toggle := _action("tv_voice", "Voix TV    /    " + voice, Rect2(1450, 910, 390, 110), _toggle.bind("tv_voice"), false, false, 29)
	toggle.tooltip_text = "Commentaires avec la voix française de l’appareil, si disponible."
	toggle.accessibility_description = toggle.tooltip_text
	_note = _label("", Rect2(80, 1024, 1760, 54), 28, UI.RED)
	_initial = "Quality_" + selected

func _set_quality(mode: String) -> void:
	if mode != _settings.get("render_quality", "auto"):
		_update_setting("render_quality", mode, "Quality_" + mode)

func _toggle(key: String) -> void:
	var value: Variant
	if key == "camera_view":
		value = "tps" if _settings.get(key) == "fps" else "fps"
	elif key == "dynamic_shadows":
		value = not bool(_settings.get(key, not OS.has_feature("web")))
	elif key == "sun_phase":
		var phases := SaveSystemService.SUN_PHASES
		value = phases[(phases.find(_settings.get(key, "cycle")) + 1) % phases.size()]
	else:
		value = not bool(_settings.get(key, false))
	_update_setting(key, value, key)

func _volume(key: String, delta: float) -> void:
	_update_setting(key, clampf(float(_settings.get(key, 0.8)) + delta, 0, 1), key + ("_down" if delta < 0 else "_up"))

func _update_setting(key: String, value: Variant, preferred: String) -> void:
	var changes := {}
	changes[key] = value
	if _save and _save.update_settings(changes):
		_show("options", preferred)
	else:
		_hint("Enregistrement impossible. Le réglage précédent est conservé.")

func _controls() -> void:
	_title("COMMANDES", "OPTIONS    /    PILOTAGE")
	var rows := [
		["ACTION", "CLAVIER", "MANETTE"],
		["Accélérer  /  Freiner", "Z ou W  /  S", "RB  /  LB"],
		["Direction", "Q ou A  /  D", "Stick gauche"],
		["Déraper  /  Boost", "Ctrl  /  Maj", "B  /  X"],
		["Utiliser un objet", "E ou Espace", "A"],
		["Changer de vue", "V ou Tab", "Y"],
		["Retour sur piste", "R", "—"],
		["Pause", "Échap ou P", "Start"],
		["Convoi · Pod gauche / droit", "F  /  J", "LT  /  RT"],
	]
	for i in rows.size():
		for j in 3:
			_label(rows[i][j], Rect2(86 + 600 * j, 291 + i * 70, 559, 68), 30, ICE if i == 0 else WHITE)
	_label("Écran tactile    /    Les commandes apparaissent en course. Jouez en mode paysage.", Rect2(86, 935, 1745, 76), 29, GOLD)
	_initial = "Back"
