extends Control
class_name MainMenuScreen

signal race_requested(config: Dictionary)
signal screen_requested(screen_id: StringName)
signal quit_requested

const Purse := preload("res://scripts/systems/race_purse.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const MapView := preload("res://scripts/ui/frontier_map.gd")
const OUTLANDS := preload("res://assets/textures/openai/outlands.png")
const Table := preload("res://scripts/systems/league_table.gd")
var _raid := ""
var _land := false
var _roam := false
var _visit := -1
var _mail := ""
var _entry := 0
var _zone := "kharis"
var _world_from := "home"
var return_course := {}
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
const RaceRules := preload("res://scripts/systems/race_rules.gd")
var _class_id := "tuned"
var _preview_class := "tuned"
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
const Bindings := preload("res://scripts/input/pilot_bindings.gd")
var _binding_plan := {}
var _pad := false
var _listening := ""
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
	if return_course.get("track_id","") in Atlas.ROUTES:
		_track = return_course.track_id
		_zone = Atlas.ROUTES[_track][0]
		_roam = return_course.get("roam",false)
		_level = return_course.get("difficulty","pilot")
		_class_id = return_course.get("performance_class_id","tuned") if not return_course.has("raid") else "tuned"
		_craft = return_course.get("category_chassis_id","biped")
		if return_course.has("raid"):
			_raid = return_course.raid
			_show("raids")
		else:
			_show("routes")
	else:
		_show("home", return_focus)

func _profile() -> Dictionary:
	return _save.profile if _save else {}

func _active() -> Dictionary:
	if _session:
		var slot := _session.raid if _raid!="" else _session.cup
		if slot.get("active",false):
			return slot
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
	var pad := event as InputEventJoypadButton
	if is_visible_in_tree() and (event.is_action_pressed(&"ui_cancel") or (pad!=null and pad.pressed and pad.button_index==JOY_BUTTON_B)):
		get_viewport().set_input_as_handled()
		_back()

func _back() -> void:
	match _page:
		"worlds": _show(_world_from, "Frontier")
		"raids": _show("worlds","Raids")
		"routes": _show("worlds", "Zone_"+_zone)
		"archives": _show("routes","Journal")
		"mail": _show("routes","Mail")
		"convoy": _show("modes", "Convoy")
		"convoy_brief": _show("convoy", "Leg_" + _leg.id)
		"convoy_craft": _show("convoy_brief", "ChangeCraft")
		"convoy_reset": _show("convoy", "ResetConvoy")
		"contracts": _show(_contract_from, "Contracts")
		"contract": _show("contracts", "Job_" + _job)
		"modes": _show("home", "Play")
		"categories":
			if _raid!="": _show("raids")
			elif _land and _mail!="": _show("mail","Job_"+_mail)
			elif _land and _visit>=0: _show("archives","Visit")
			elif _land: _show("routes")
			elif _from_season: _show("career", "SeasonRace")
			else: _show("modes", "Mode_" + _mode)
		"tracks": _show("categories", "Open" if _mixed else "Craft_" + _craft)
		"brief":
			if _raid!="" and _resume_home: _show("worlds","ResumeRaid")
			elif _land: _show("categories", "Open" if _mixed else "Craft_"+_craft)
			elif _from_masteries: _show("masteries", "Master_" + _craft)
			elif _resume_home and _from_season: _show("career", "SeasonRace")
			elif _resume_home: _show("home", "GrandPrixButton")
			elif _mode == "grand_prix": _show("categories", "Open" if _mixed else "Craft_" + _craft)
			else: _show("tracks", "Track_" + _track)
		"replace": _show("brief")
		"inspect": _show("brief","Regulations")
		"options": _show("home", "Options")
		"offline": _show("home","Offline")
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
	if page in ["home","modes","worlds","routes"]:
		_mail = ""
		_land = false
		_raid = ""
	if page in ["worlds","routes","raids"]:
		_mode = "quick"
		_land = false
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
	var art := OUTLANDS if page in ["worlds","raids"] else Art.picture(&"tracks",_track) if _land or page in ["routes","archives","mail"] else COVER
	_image(art, Rect2(0, 0, 1920, 1080)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var contrast := bool(_settings.get("high_contrast", false))
	var shade := Gradient.new()
	shade.colors = PackedColorArray([Color(INK, 0.98 if contrast else 0.92), Color(INK, 0.08 if page == "home" else 0.94 if contrast else 0.8)])
	shade.offsets = PackedFloat32Array([0.16, 0.6])
	var shadow := GradientTexture2D.new()
	shadow.width = 256
	shadow.height = 2
	shadow.gradient = shade
	_image(shadow, Rect2(0, 0, 1920, 1080))
	if page != "home":
		_action("Back", "‹   RETOUR", Rect2(80, 56, 240, 80), _back)
		_label("MECHA  /  OVERDRIVE", Rect2(1370, 53, 460, 84), 28, ICE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	match page:
		"worlds": _worlds()
		"raids": _raids()
		"routes": _routes()
		"archives": _archives()
		"mail": _dispatches()
		"convoy": _convoy_routes()
		"convoy_brief": _convoy_brief()
		"convoy_reset": _convoy_reset()
		"contracts": _contracts()
		"contract": _contract_brief()
		"home": _home()
		"modes": _modes()
		"categories", "convoy_craft": _categories()
		"tracks": _tracks()
		"brief":
			_brief()
			_inspection_button()
		"inspect": _inspection()
		"replace", "quit": _confirm()
		"career": _career()
		"history": _history()
		"masteries": _masteries()
		"sponsors": _sponsors()
		"sign": _signature()
		"options": _options()
		"offline": _offline()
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
	var wide := 1215 if _page=="brief" else 1790
	var title := _label(" " + words, Rect2(66, 156, wide, 114), 69, WHITE, true)
	if _page=="brief":
		var pixels := 69
		while pixels>39 and _display_font.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>wide-18:
			pixels -= 2
		title.add_theme_font_size_override("font_size",pixels)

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
	_action("Options", "OPTIONS", Rect2(104, y + 316, 318, 88), _show.bind("options"))
	if web:
		_action("Offline", "HORS LIGNE", Rect2(438, y + 316, 318, 88), _show.bind("offline"),false,false,27)
	else:
		_action("Quit", "QUITTER", Rect2(438, y + 316, 318, 88), _show.bind("quit"))
	_explore_card()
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
	_contract_link(Rect2(80, 935, 568, 96))
	var link := _action("Frontier","TERRES LIBRES    ›",Rect2(676,935,568,96),_enter_worlds,false,false,27)
	_image(OUTLANDS,Rect2(10,8,105,80),link).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var state := Convoy.read(_profile().get("convoy"))
	var label := "CONVOIS LIBRES   /   %d sur 4" % (state.step + 1)
	var convoy_link := _action("Convoy", label, Rect2(1272, 935, 568, 96), open_convoy, false, false, 23)
	_image(Art.picture(&"pilots", Convoy.offers(state)[0].pilot), Rect2(12, 8, 80, 80), convoy_link)

func _contract_link(rect: Rect2) -> void:
	var label := "CONTRATS K-17   /   %d sur 3" % int(_profile().get("k17_completed", 0))
	var link := _action("Contracts", label, rect, _open_contracts, false, false, 23 if rect.size.x<600 else 27)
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


func _enter_worlds() -> void:
	_world_from = _page
	_mode = "quick"
	_from_masteries = false
	_from_season = false
	_resume = false
	_resume_home = false
	_mixed = false
	_craft = String(_profile().get("selected_chassis","biped"))
	_show("worlds")


func _explore_card() -> void:
	var link := _action("Frontier","",Rect2(1124,648,700,208),_enter_worlds,false,true)
	link.accessibility_name = "Terres libres"
	link.accessibility_description = "Quatre territoires à explorer, seize sprints de point à point et quatre ruées"
	_image(OUTLANDS,Rect2(6,6,688,196),link).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_scrim(Rect2(6,6,688,196),link)
	_label("4 TERRITOIRES   /   20 ÉPREUVES",Rect2(35,25,614,41),22,ICE,false,HORIZONTAL_ALIGNMENT_LEFT,link)
	_label(" TERRES LIBRES",Rect2(23,65,620,74),49,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT,link)
	_label("Explorer     ›",Rect2(37,141,612,43),26,GOLD,false,HORIZONTAL_ALIGNMENT_LEFT,link).add_theme_font_override("font",_bold_font)


func _scrim(area: Rect2, parent: Control, down := false) -> void:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(INK,0.98),Color(INK,0.66),Color(INK,0.06)])
	gradient.offsets = PackedFloat32Array([0.0,0.42,1.0])
	var tex := GradientTexture2D.new()
	tex.width = 2 if down else 256
	tex.height = 256 if down else 2
	tex.gradient = gradient
	if down:
		tex.fill_from = Vector2.DOWN
		tex.fill_to = Vector2.ZERO
	_image(tex,area,parent)


func _jumps(zone: String) -> int:
	return Atlas.marks(zone,Dictionary(_profile().get("jump_records",{})).get(zone,{}))


func _finds(zone: String) -> Array:
	return Dictionary(_profile().get("relays",{})).get(zone,[])


func _worlds() -> void:
	_title("TERRES LIBRES","01    /    CHOISIR UN TERRITOIRE")
	_initial = "Zone_" + _zone
	var has_raid: bool = _session!=null and _session.raid.get("active",false)
	_action("Raids","5 RAIDS     ›",Rect2(1390 if not has_raid else 966,169,450 if not has_raid else 330,87),_open_raids,false,false,28)
	if has_raid:
		_action("ResumeRaid","SUITE DU RAID    /    %d SUR 4"%(int(_session.raid.round_index)+1),Rect2(1321,169,519,87),_resume_raid,true,false,26)
	var index := 0
	var badges: Dictionary = _profile().get("rally_badges",{})
	for zone: String in Atlas.WORLDS:
		var world: Dictionary = Atlas.WORLDS[zone]
		var accent := Color(world.accent)
		var total := 0
		for id in Atlas.routes_for(zone):
			total += int(badges.get(id,0))
		var card := _action("Zone_"+zone,"",Rect2(80+index*446,310,421,636),_select_world.bind(zone),false,true)
		card.accessibility_name = world.name
		card.accessibility_description = world.intro
		var art := Rect2(7,7,407,404)
		var image := _image(Art.picture(&"tracks",Atlas.routes_for(zone)[0]),art,card)
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_scrim(art,card,true)
		_label("%02d    /    %s" % [index+1,world.region],Rect2(22,263,387,44),20,accent,false,HORIZONTAL_ALIGNMENT_LEFT,card)
		_label(" "+String(world.name).to_upper(),Rect2(13,306,394,86),56,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT,card)
		var sub := _label(world.surface,Rect2(22,414,380,95),25,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,card)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		var crossed := Array(Dictionary(_profile().get("skyways",{})).get(zone,[])).size()
		var counters := ["RELAIS  %d/6" % _finds(zone).size(),"SAUTS  %d/6" % _jumps(zone),"VOIES  %d/4" % crossed,"INSIGNES  %d/15" % total]
		var colors := [accent,MapView.VIOLET,MapView.HIGH,GOLD]
		for k in counters.size():
			var left := k%2==0
			var rect := Rect2(21 if left else 188,516+floori(k*0.5)*50,165 if left else 212,50)
			_label(counters[k],rect,20,colors[k],false,HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT,card)
		card.accessibility_description += "    "+", ".join(counters)
		index += 1
	_label("Sprint   •   Ruée en ordre libre   •   Exploration sans chrono",Rect2(80,967,1760,62),26,ICE,false,HORIZONTAL_ALIGNMENT_CENTER)


func _resume_raid() -> void:
	_raid = _session.raid.raid
	_land = true
	_roam = false
	_resume_saved()


func _open_raids() -> void:
	_from_masteries = false
	_from_season = false
	_raid = String(_session.raid.get("raid",_raid)) if _session else _raid
	if _raid not in Atlas.RAIDS:
		_raid = "pioneers"
	_show("raids")


func _raids() -> void:
	_title("RAIDS","02    /    TERRES LIBRES")
	_label("4 ÉTAPES    /    UNE SEULE CATÉGORIE",Rect2(875,162,952,91),28,ICE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var titles: Dictionary = _profile().get("raid_titles",{})
	var active := _active()
	var idx := 0
	_initial = "Raid_"+_raid
	for key: String in Atlas.RAIDS:
		var raid: Dictionary = Atlas.RAIDS[key]
		var frame := _action("Raid_"+key,"",Rect2(80,295+idx*135,838,119),_take_raid.bind(key),false,true)
		var count := Array(titles.get(key,[])).size()
		var progress := "%d / 10" % count
		var resumed: bool = key==active.get("raid")
		var tier := String(GameDatabase.get_performance_class(raid["class"]).name).to_upper()
		var sub := ("REPRENDRE   •   ÉTAPE %d / 4"%(int(active.round_index)+1)) if resumed else tier+("    /    4 RUÉES" if key=="blackout" else "    /    4 SPRINTS")
		frame.accessibility_name = raid.name
		frame.accessibility_description = sub+"    /    "+String(raid.intro)
		_label("%02d"%(idx+1),Rect2(22,16,75,80),40,Color(raid.paint),true,HORIZONTAL_ALIGNMENT_CENTER,frame)
		_label(raid.name,Rect2(121,8,563,55),31,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,frame).add_theme_font_override("font",_bold_font)
		_label(sub,Rect2(121,60,555,47),23,GOLD if resumed else ICE,false,HORIZONTAL_ALIGNMENT_LEFT,frame)
		_label(progress,Rect2(648,24,164,72),25,GOLD if count else UI.MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT,frame)
		idx += 1
	var board := Control.new()
	board.name = "Preview"
	_put(board,Rect2(968,295,872,675))
	for key: String in Atlas.RAIDS:
		var frame := _surface.find_child("Raid_"+key,true,false) as Button
		var view := _preview_raid.bind(key,board)
		frame.focus_entered.connect(view)
		frame.mouse_entered.connect(view)
		frame.mouse_exited.connect(_focus_raid.bind(board))
	_label("Un titre par catégorie. La première victoire du raid débloque sa peinture au hangar.",Rect2(85,976,1760,70),25,ICE,false,HORIZONTAL_ALIGNMENT_CENTER)


func _focus_raid(board: Control) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused and String(focused.name).begins_with("Raid_"):
		_preview_raid(String(focused.name).trim_prefix("Raid_"),board)


func _preview_raid(key: String, board: Control) -> void:
	if not is_instance_valid(board) or not board.is_inside_tree() or board.get_meta("raid","")==key:
		return
	board.set_meta("raid",key)
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()
	var raid: Dictionary = Atlas.RAIDS[key]
	var km := 0.0
	for i in 4:
		var id: String = raid.routes[i]
		var world: Dictionary = Atlas.WORLDS[Atlas.ROUTES[id][0]]
		var rect := Rect2(i%2*442,floori(i/2.0)*204,431,192)
		_image(Art.picture(&"tracks",id),rect,board).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_scrim(rect,board,true)
		_label("%02d   /   %s"%[i+1,String(world.name).to_upper()],Rect2(rect.position+Vector2(12,89),Vector2(400,41)),22,Color(world.accent),false,HORIZONTAL_ALIGNMENT_LEFT,board)
		_label(Atlas.ROUTES[id][1],Rect2(rect.position+Vector2(12,129),Vector2(415,50)),28,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,board)
		km += Atlas.length_for(id)*0.001
	var story := _label(raid.intro,Rect2(0,421,868,139),27,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,board)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var paint := ColorRect.new()
	paint.color = Color(raid.paint)
	_put(paint,Rect2(0,589,74,54),board)
	_label("PEINTURE   /   "+String(raid.prize).to_upper(),Rect2(99,578,559,71),24,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,board)
	_label("%.1f KM%s"%[km," MIN." if key=="blackout" else ""],Rect2(650,578,219,71),27,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT,board)


func _take_raid(key: String) -> void:
	_raid = key
	_mode = "grand_prix"
	_roam = false
	_land = true
	_mixed = false
	_visit = -1
	_resume_home = false
	_resume = false
	_track = Atlas.RAIDS[key].routes[0]
	_zone = Atlas.ROUTES[_track][0]
	if _active().get("raid")==key:
		_craft = _active().category_chassis_id
	_show("categories")


func _reward_heading() -> String:
	var level := String(_active().difficulty) if _resume else _level
	var amount := Purse.quote(_track, _craft, GameDatabase.get_track(_track).default_laps, _mode, level)
	var label := "VICTOIRE D’ÉTAPE" if _mode == "grand_prix" else "VICTOIRE"
	return ("NIVEAU    /    " if not _resume else "") + "%s   +%d CR" % [label, amount.base]


func _raid_brief() -> void:
	var raid: Dictionary = Atlas.RAIDS[_raid]
	var active := _active()
	var stage := int(active.round_index) if _resume else 0
	_title(String(raid.name).to_upper(),"RAID   /   "+_grid_name()+"   /   ÉTAPE %d SUR 4"%(stage+1))
	for i in 4:
		var id: String = raid.routes[i]
		var world: Dictionary = Atlas.WORLDS[Atlas.ROUTES[id][0]]
		var at := Vector2(80,289+i*146)
		var bar := ColorRect.new()
		bar.color = Color(world.accent) if i==stage else Color("#37537077")
		_put(bar,Rect2(at,Vector2(8,128)))
		_image(Art.picture(&"tracks",id),Rect2(at+Vector2(14,0),Vector2(308,128))).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var detail := "   /   TERMINÉ" if i<stage else "   /   DÉPART" if i==stage else ""
		_label("%02d   /   %s%s"%[i+1,String(world.name).to_upper(),detail],Rect2(at+Vector2(347,10),Vector2(571,49)),23,GOLD if i==stage else ICE)
		_label(Atlas.ROUTES[id][1],Rect2(at+Vector2(347,53),Vector2(594,63)),31,WHITE)
	var status := "Peinture à gagner    /    "+String(raid.prize)
	if _resume and stage==0:
		status = "Classement après la première étape"
	elif _resume:
		var table := Table.ordered(active.entrants)
		for i in table.size():
			if table[i].id=="player":
				status = "Votre place    %d / 8     •     %d pts     /     %s"%[i+1,table[i].points,Table.details(table[i])]
	_label(status,Rect2(80,895,956,77),27,GOLD)
	var level := String(GameDatabase.get_performance_class(raid["class"]).name)
	_label("CLASSE "+level.to_upper()+"    /    8 PILOTES",Rect2(1060,291,782,67),30,GOLD)
	_label(Table.POINTS,Rect2(1060,370,775,65),26,WHITE)
	var rules := _label(Table.RULE,Rect2(1060,444,772,127),26,WHITE)
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("Sauvegarde distincte de la Coupe",Rect2(1060,575,776,64),25,ICE)
	if _resume:
		_label(_reward_heading(),Rect2(1060,660,780,52),25,GOLD)
		_label("Grille et points conservés   /   "+String(GameDatabase.get_difficulty(active.difficulty).name),Rect2(1060,713,780,80),28,ICE)
	else:
		_label(_reward_heading(),Rect2(1060,660,780,52),25,ICE)
		for i in GameDatabase.DIFFICULTIES.size():
			var d: Dictionary = GameDatabase.DIFFICULTIES[i]
			_action("Level_"+d.id,d.name,Rect2(1060+i*266,729,248,84),_select_level.bind(d.id),_level==d.id)
	_initial = "Start"
	_action("Start","REPRENDRE LE RAID    ›" if _resume else "LANCER LE RAID    ›",Rect2(1060,854,780,106),_request_start,true)
	_note = _label("",Rect2(1060,973,782,75),24,UI.RED)


func _select_world(zone: String) -> void:
	_zone = zone
	_track = Atlas.routes_for(zone)[0]
	_roam = false
	_show("routes")


func _archives() -> void:
	var world: Dictionary = Atlas.WORLDS[_zone]
	var found := _finds(_zone)
	var slide: Array = world.sites[_entry]
	var known := _entry in found
	var story: Array = Atlas.TRANSMISSIONS[_zone][_entry]
	_title(String(slide[1]).to_upper(),"JOURNAL    /    %s    /    %02d SUR 06" % [String(world.name).to_upper(),_entry+1])
	_image(Art.transmission(_zone,_entry) if known else Art.picture(&"tracks",_track),Rect2(80,302,909,606)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_label(story[0] if known else "SIGNAL    /    EN ATTENTE",Rect2(1055,292,780,57),31,Color(world.accent))
	var body := _label("« %s »" % story[1] if known else "Suivez le signal en exploration libre. Entrez dans le cercle doré pour décoder la transmission et révéler son image.",Rect2(1055,380,775,337),32,WHITE)
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action("Visit","RETOURNER SUR PLACE" if known else "GUIDER VERS CE RELAIS",Rect2(1055,792,778,107),_plan_visit,true)
	_action("Previous","‹    PRÉCÉDENT",Rect2(80,940,396,87),_read_relay.bind(-1),false,false,26)
	_action("Next","SUIVANT    ›",Rect2(594,940,395,87),_read_relay.bind(1),false,false,26)
	for i in 6:
		var dot := ColorRect.new()
		dot.color = GOLD if i==_entry else UI.GREEN if i in found else Color("374964")
		_put(dot,Rect2(1055+i*130,966,114,10),_surface)
	_label("TRANSMISSIONS    %d / 6" % found.size(),Rect2(1055,985,760,50),23,ICE)
	_initial = "Next" if known else "Visit"


func _open_archives() -> void:
	var found := _finds(_zone)
	_entry = found[-1] if not found.is_empty() else 0
	_show("archives")


func _read_relay(delta: int) -> void:
	_entry = posmod(_entry+delta,6)
	_show("archives","Previous" if delta<0 else "Next")


func _plan_visit() -> void:
	_visit = _entry
	_land = true
	_roam = true
	_mixed = false
	_mode = "quick"
	_show("categories")


func _dispatches() -> void:
	var scores: Dictionary = _profile().get("mail",{})
	var area: Dictionary = Atlas.WORLDS[_zone]
	var tally := preload("res://scripts/race/frontier_mail.gd").total(scores)
	_title("COURRIER DES DOUZE","02    /    "+String(area.name).to_upper()+"    /    MISSIONS")
	_label("%d / 12 LIVRAISONS     •     %d / 12 SCEAUX"%[tally.x,tally.y],Rect2(1060,177,767,77),27,MapView.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var map := MapView.new()
	map.name="PostalMap"
	_put(map,Rect2(80,300,644,644))
	map.set_chart(MapView.Course.new(_track),true,_finds(_zone))
	map.draw_legend=true
	var copy := _label("",Rect2(808,599,1020,155),26)
	copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	copy.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var detail := _label("",Rect2(808,724,1023,99),24,MapView.MINT)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var pay := _label("",Rect2(808,842,1015,94),23,GOLD)
	pay.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_label("12 livraisons   /   Malachite       •       12 sceaux   /   Cuivre",Rect2(808,948,1020,69),23,ICE)
	var jobs: Array = Atlas.MAIL[_zone]
	_initial="Job_"+String(jobs[0].id)
	for i in jobs.size():
		var job: Dictionary = jobs[i]
		var status: String = ["À FAIRE","LIVRÉ","SCELLÉ"][int(scores.get(job.id,0))]
		var card := _action("Job_"+job.id,"",Rect2(800,299+i*91,1038,78),_take_dispatch.bind(job.id),false,true)
		var heading := "%02d    %s"%[i+1,job.name]
		_label(heading,Rect2(24,2,662,75),29,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,card)
		var spec := "%.1f km    /    %s"%[Atlas.mail_distance(_zone,job)*0.001,status]
		_label(spec,Rect2(668,2,348,74),23,MapView.MINT if scores.has(job.id) else GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT,card)
		card.accessibility_name = job.name+"    "+spec
		card.accessibility_description = job.brief+"    "+Atlas.seal(job)
		var focus := _plot_dispatch.bind(job,map,copy,detail,pay)
		card.focus_entered.connect(focus)
		card.mouse_entered.connect(focus)
		card.mouse_exited.connect(_restore_chart)
		if i==0:
			focus.call()


func _plot_dispatch(job: Dictionary, map: MapView, copy: Label, detail: Label, pay: Label) -> void:
	if not is_instance_valid(map):
		return
	map.show_delivery(job)
	var world: Dictionary=Atlas.WORLDS[_zone]
	var score := int(Dictionary(_profile().get("mail",{})).get(job.id,0))
	copy.text=job.client+"    /    "+(String(job.end).split("   /   ")[-1] if score==2 else job.brief)
	detail.text="Dépôt   %s     ›     %s\nSceau    /    %s"%[world.sites[job.sites[0]][1],world.sites[job.sites[-1]][1],Atlas.seal(job)]
	pay.text=["400 CR à la première livraison. +350 CR au premier sceau.","Livraison réglée. Le premier sceau vaut encore 350 CR.","Colis livré et scellé. Rejouer sans prime."][score]
	pay.text+="\nDistances à vol d’oiseau. Le trajet est libre."


func _take_dispatch(id: String) -> void:
	_mail=id
	_visit=-1
	_land=true
	_roam=true
	_mixed=false
	_show("categories")


func _routes() -> void:
	_visit = -1
	var world: Dictionary = Atlas.WORLDS[_zone]
	var accent := Color(world.accent)
	_label("02    /    ITINÉRAIRES",Rect2(362,58,980,80),27,ICE)
	_label(" "+String(world.name).to_upper(),Rect2(66,152,824,113),75,WHITE,true)
	var stamps := Atlas.mail_progress(_zone,_profile().get("mail",{}))
	_action("Mail","COURRIER    /    %d SUR 3"%stamps.x,Rect2(941,160,424,89),_show.bind("mail"),false,false,24)
	_action("Journal","JOURNAL    /    %d SUR 6" % _finds(_zone).size(),Rect2(1408,160,430,89),_open_archives,false,false,24)
	var available := Atlas.routes_for(_zone)
	if not _track in available:
		_track = available[0]
	_initial = "Roam" if _roam else "Route_"+_track
	var badges: Dictionary = _profile().get("rally_badges",{})
	var map := MapView.new()
	map.name = "TerritoryMap"
	_put(map,Rect2(83,305,646,646))
	var note := _label("",Rect2(800,808,1032,116),26,ICE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	map.draw_legend = true
	for i in available.size()+1:
		var roam := i == available.size()
		var id := _track if roam else available[i]
		var line: Array = Atlas.ROUTES[id]
		var b := _action("Roam" if roam else "Route_"+id,"",Rect2(794,292+i*83,1046,74),_confirm_route.bind(id,roam),false,true)
		var rush := Atlas.rush(id) and not roam
		var label := "Exploration libre" if roam else String(line[1]) if rush else "%02d      %s" % [i+1,line[1]]
		b.accessibility_name = label
		b.accessibility_description = world.intro if roam else line[2]
		_label(label,Rect2(25,3,530,68),28,accent if roam else GOLD if rush else WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,b).add_theme_font_override("font",_bold_font)
		var detail := "%d / 6 relais" % _finds(_zone).size() if roam else "4 signaux libres" if rush else "%.2f km     •     %d balises" % [Atlas.length_for(id)/1000.0,Array(line[4]).size()-1]
		_label(detail,Rect2(535,0,308,73),23,ICE,false,HORIZONTAL_ALIGNMENT_RIGHT,b)
		if roam:
			_label("SOLO",Rect2(859,4,167,73),23,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER,b)
		else:
			var grade := int(badges.get(id,0))
			for j in 3:
				var dash := ColorRect.new()
				dash.color = GOLD if grade > j else Color("304356")
				_put(dash,Rect2(891+j*38,36,31,9),b)
		var select := _plot_route.bind(id,roam,map,note)
		b.focus_entered.connect(select)
		b.mouse_entered.connect(select)
		b.mouse_exited.connect(_restore_chart)
	_label("1 insigne à l’arrivée   •   2 au podium   •   3 pour la victoire",Rect2(800,920,1030,46),23,GOLD)
	_label("6 relais trouvés    /    Peinture "+String(world.beacon),Rect2(800,969,1030,46),23,accent)


func _restore_chart() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focus) and _page in ["routes","mail"] and focus != _surface.find_child("Back",true,false):
		focus.focus_entered.emit()


func _plot_route(id: String, roam: bool, map: MapView, note: Label) -> void:
	if not is_instance_valid(map):
		return
	map.car = {"jump_records":Dictionary(_profile().get("jump_records",{})).get(_zone,{}),
		"skyways":Dictionary(_profile().get("skyways",{})).get(_zone,[])} if roam else {}
	map.set_chart(MapView.Course.new(id),roam,_finds(_zone))
	note.text = Atlas.WORLDS[_zone].intro if roam else Atlas.ROUTES[id][2]


func _confirm_route(id: String, free: bool) -> void:
	_track = id
	_roam = free
	_land = true
	_mixed = false
	_show("categories")


func _rally_brief() -> void:
	var track := GameDatabase.get_track(_track)
	var world: Dictionary = Atlas.WORLDS[_zone]
	var slots := Array(Atlas.ROUTES[_track][4]).size()-1
	_title("EXPLORATION LIBRE" if _roam else String(track.name).to_upper(),"04    /    "+String(world.name).to_upper()+"     /     "+_grid_name())
	_image(Art.picture(&"tracks",_track),Rect2(80,292,930,499)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_label(world.surface,Rect2(80,818,931,66),31,Color(world.accent))
	var weather := preload("res://scripts/visual/weather_front.gd").new(world.climate,"quick",false)
	weather.advance(8.5)
	_label("PRÉVISION     /     "+weather.traction_label(),Rect2(80,897,940,66),25,WHITE)
	var machine := String(GameDatabase.get_chassis(_craft).name).to_upper()
	_label(machine + ("   •   SOLO" if _roam else "    /    8 PILOTES"),Rect2(1060,291,782,67),30,GOLD)
	var text := "Trouvez les six relais dorés pour gagner la peinture %s. Visez les sauts violets et les voies hautes roses.\n\n%s pour cibler le relais suivant ou lancer la course dans un départ vert." % [world.beacon,Bindings.prompt(_settings.get("bindings",{}),"item")] if _roam else "Passez les %d balises cyan dans l’ordre. Or pour le boost, violet pour sauter dès 87 km/h. Les voies roses rechargent le réacteur en sortie.\n\n%.2f km    /    Record    %s" % [slots,Atlas.length_for(_track)/1000.0,_record(_track,"quick")]
	var rush := not _roam and Atlas.rush(_track)
	if rush:
		text = "Prenez les quatre signaux dans l’ordre de votre choix. Le dernier ouvre l’arrivée verte. Guidage    /    %s ou Cible\n\nRecord    %s" % [Bindings.prompt(_settings.get("bindings",{}),"item"),_record(_track,"quick")]
	var order := Atlas.mail_item(_zone,_mail)
	if not order.is_empty():
		text = "%s    /    %s\nSuivez le faisceau vert pâle. Au sol, passez à moins de %d m du relais.\n\nSceau    /    %s"%[order.client,order.cargo,Atlas.RELAY_RANGE,Atlas.seal(order)]
	var copy := _label(text,Rect2(1060,382,779,271),27)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if _roam:
		var goal := "CIBLE   /   "+String(world.sites[_visit][1]).to_upper() if _visit>=0 else "FREIN MAINTENU   /   MARCHE ARRIÈRE"
		if not order.is_empty():
			goal="DÉPÔT    /    "+String(world.sites[order.sites[0]][1]).to_upper()
		_label(goal,Rect2(1060,690,778,62),25,ICE)
		_label("%d / 6 relais     •     %d / 6 sauts     •     %d / 4 voies hautes"%[_finds(_zone).size(),_jumps(_zone),Array(Dictionary(_profile().get("skyways",{})).get(_zone,[])).size()],Rect2(1060,752,784,56),27,WHITE)
	else:
		_label(_reward_heading(),Rect2(1060,660,780,52),25,ICE)
		for i in GameDatabase.DIFFICULTIES.size():
			var difficulty: Dictionary = GameDatabase.DIFFICULTIES[i]
			_action("Level_"+difficulty.id,difficulty.name,Rect2(1060+i*266,729,248,84),_select_level.bind(difficulty.id),_level==difficulty.id)
	_initial = "Start"
	_action("Start","PRENDRE LA MISSION    ›" if _mail!="" else "PARTIR EXPLORER    ›" if _roam else "LANCER LA RUÉE    ›" if rush else "LANCER LE SPRINT    ›",Rect2(1060,854,780,106),_launch,true)
	_note = _label("",Rect2(1060,973,782,75),24,UI.RED)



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
		var plan: Dictionary = _settings.get("bindings",{})
		var keys := Bindings.pod_pair(plan,false)
		var pad := Bindings.pod_pair(plan,true)
		tip += "\nPod à deux leviers. Gauche   %s ou %s    /    Droite   %s ou %s. Poussez les deux pour filer droit." % [
			Bindings.title(keys[0],false),Bindings.title(pad[0],true),Bindings.title(keys[1],false),Bindings.title(pad[1],true)]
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
	if _track in Atlas.ROUTES: _track = "foundry"
	_mode = key
	_resume_home = false
	_resume = false
	_craft = String(_profile().get("selected_chassis", "biped"))
	_show("categories")

func _categories() -> void:
	var convoy := _page == "convoy_craft"
	var gp := not convoy and _mode == "grand_prix"
	var title := String(Atlas.RAIDS[_raid].name).to_upper() if _raid!="" else "COUPE DE CATÉGORIE" if gp else "CATÉGORIE"
	var step := "LES CONVOIS LIBRES" if convoy else "03    /    TERRES LIBRES" if _land else "02    /    " + String(MODES[_mode][0]).to_upper()
	_title(title,step)
	_initial = "Craft_" + _craft
	_note = _label("", Rect2(80, 837, 1758, 72), 28, ICE, false, HORIZONTAL_ALIGNMENT_CENTER)
	for i in GameDatabase.RACE_CATEGORIES.size():
		var category: Dictionary = GameDatabase.RACE_CATEGORIES[i]
		var key := String(category.chassis_id)
		var heading := String(category.name)
		if _raid!="" and _active().get("championship_id")==Atlas.raid_id(_raid,key):
			heading += "  •  Suite"
		elif _raid!="" and key in Dictionary(_profile().get("raid_titles",{})).get(_raid,[]):
			heading += "  •  Titre"
		elif gp and _access(GameDatabase.get_championship_for_chassis(key).id).resume:
			heading += "  •  Suite"
		_card("Craft_" + key, heading, Art.picture(&"chassis", key), Rect2(80 + i % 5 * 356, 280 + floori(i / 5.0) * 280, 336, 258), _choose_craft.bind(key), String(category.feel), 182)
	if _raid!="":
		_label("Une seule architecture pour les quatre étapes. Grille et points conservés entre les départs.",Rect2(80,919,1760,85),28,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	if convoy or _mode == "time_trial" or (_land and _roam):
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
		var cup_id := Atlas.raid_id(_raid,id) if _raid!="" else "nexus_open" if mixed else String(GameDatabase.get_championship_for_chassis(id).id)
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
	_show("brief" if _mode == "grand_prix" or _land else "tracks")

func _resume_saved(from_home: bool = true) -> void:
	var active := _active()
	if active.is_empty():
		_show("home")
		return
	_mode = "grand_prix"
	_cup = active.championship_id
	_track = active.tracks[int(active.round_index)]
	if _raid!="":
		_zone = Atlas.ROUTES[_track][0]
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
	return _clock(seconds)


func _clock(seconds: float) -> String:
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
		"ruleset_id": rules, "performance_class_id":_class_for_grid(), "drive_damage": not _land and _drive_damage and DriveCondition.allowed(mode),
		"laps": track.get("default_laps", 3)}, _profile()) + ("+rally1" if _land else "")


func _toggle_ghost() -> void:
	_show_ghost = not _show_ghost
	_show("brief", "Ghost")


func _toggle_damage() -> void:
	_drive_damage = not _drive_damage
	_show("brief", "DriveDamage")

func _class_for_grid() -> String:
	if _mode=="grand_prix":
		return String(GameDatabase.get_championship(_cup).get("performance_class_id","tuned"))
	return _class_id


func _preflight(tier: String) -> Dictionary:
	var entered := {}
	if _resume and _mode=="grand_prix":
		for row: Dictionary in _active().get("entrants",[]):
			if row.id=="player":
				entered = row
				break
	return RaceRules.report(_profile(),_craft,tier,entered)


func _inspection_button() -> void:
	var tier := _class_for_grid()
	var chosen := GameDatabase.get_performance_class(tier)
	var report := _preflight(tier)
	var label := String(chosen.name).to_upper()
	var count := int(report.changes)
	if count>0:
		label += "    /    %d AJUST."%count
	var key := _action("Regulations",label+"     ›",Rect2(1310,164,530,91),_open_inspection,false,false,27)
	key.accessibility_name = "Classe "+String(chosen.name)+". Contrôler les pièces avant le départ."
	key.tooltip_text = key.accessibility_name
	if count>0:
		key.add_theme_color_override("font_color",GOLD)


func _open_inspection() -> void:
	_preview_class = _class_for_grid()
	_show("inspect")


func _preview_tier(id: String) -> void:
	if _mode=="grand_prix":
		return
	_preview_class = id
	_show("inspect","Tier_"+id)


func _confirm_class() -> void:
	if _mode!="grand_prix":
		_class_id = _preview_class
	_show("brief","Regulations")


func _inspection() -> void:
	var fixed := _mode=="grand_prix"
	var tier := GameDatabase.get_performance_class(_preview_class)
	var check := _preflight(_preview_class)
	_title("HOMOLOGATION","AVANT-COURSE    /    "+String(GameDatabase.get_chassis(_craft).name).to_upper())
	if fixed:
		_label("CLASSE IMPOSÉE    /    "+String(tier.name).to_upper(),Rect2(932,162,904,105),32,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		for i in GameDatabase.PERFORMANCE_CLASSES.size():
			var option: Dictionary = GameDatabase.PERFORMANCE_CLASSES[i]
			_action("Tier_"+option.id,option.name,Rect2(962+i*298,171,282,84),_preview_tier.bind(option.id),_preview_class==option.id,false,29)
	var constraints := "Montage constructeur intégral" if _preview_class=="stock" else "Puissance    %d / %d    •    Modules jusqu’au rang %d    •    Améliorations jusqu’au niveau %d"%[check.total,tier.module_power_budget,tier.max_module_tier,tier.max_upgrade_level]
	_label(constraints,Rect2(82,279,1755,61),28,ICE)
	var heads := ["ÉLÉMENT","AU HANGAR","EN COURSE","DÉCISION"]
	var cols := [104,466,1008,1556,1841]
	for i in 4:
		_label(heads[i],Rect2(cols[i],352,cols[i+1]-cols[i],51),23,UI.MUTED)
	for i in Array(check.rows).size():
		var detail: Dictionary = check.rows[i]
		var y := 413+i*62
		var strip := ColorRect.new()
		strip.color = Color("342915e0" if detail.changed else "10263ad9" if i%2==0 else "0b1725dc")
		_put(strip,Rect2(80,y,1760,58))
		var values := [detail.name,detail.before,detail.after,detail.why]
		for k in 4:
			var tone := UI.MUTED if k==1 else GOLD if detail.changed and k>=2 else ICE if k==3 else WHITE
			var cell := _label(values[k],Rect2(cols[k],y+1,cols[k+1]-cols[k]-9,56),25,tone)
			cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			cell.accessibility_name = heads[k]+"   "+String(values[k])
	var label := "Le hangar reste intact. Les réglages s’appliquent à ce départ."
	if _resume:
		label = "Le montage de départ est conservé. Les améliorations restent plafonnées."
	var note := _label(label,Rect2(82,928,1056,100),26,ICE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_initial = "ApplyTier" if fixed else "Tier_"+_preview_class
	_action("ApplyTier","RETOUR AU DÉPART    ›" if fixed else "VALIDER LA CLASSE    ›",Rect2(1190,934,651,91),_confirm_class,true,false,29)


func _brief() -> void:
	if _raid!="":
		_raid_brief()
		return
	if _land:
		_rally_brief()
		return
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
	var info := _label(copy, Rect2(1060, 378, 768, 284), 25 if gp else 28)
	if gp:
		var countback := _label(Table.RULE,Rect2(1060,562,774,98),23,ICE)
		countback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.size.y = 182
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
		_label(_reward_heading(), Rect2(1060, 667, 780, 52), 25, ICE)
		for i in GameDatabase.DIFFICULTIES.size():
			var difficulty: Dictionary = GameDatabase.DIFFICULTIES[i]
			_action("Level_" + difficulty.id, difficulty.name, Rect2(1060 + i * 266, 729, 248, 84), _select_level.bind(difficulty.id), _level == difficulty.id)
	elif _resume:
		_label(_reward_heading(),Rect2(1060,660,780,52),25,GOLD)
		_label("Grille et points conservés   /   " + String(GameDatabase.get_difficulty(_active().difficulty).name), Rect2(1060, 730, 780, 80), 30, ICE)
	else:
		info.size.y = 191.0
		var payout := Purse.quote(_track, _craft, track.default_laps, _mode, _level)
		_label("ARRIVÉE   +%d CR" % payout.base, Rect2(1060,581,780,54),25,ICE)
		_label("CIBLE   %s     /     +%d CR" % [_clock(payout.target),payout.bonus], Rect2(1060,637,780,60),32,GOLD)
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
	_title("QUITTER LE JEU ?" if leaving else "REMPLACER LE RAID ?" if _raid!="" else "REMPLACER LA COUPE ?", "CONFIRMATION")
	var message := "Fermer MECHA OVERDRIVE ?" if leaving else "La nouvelle coupe effacera la progression en cours.\n\n%s    /    Manche %d sur %d" % [_active().name, int(_active().round_index) + 1, Array(_active().tracks).size()]
	if not leaving and _raid!="":
		message = "Le nouveau raid remplacera le raid en cours. Votre Coupe reste enregistrée.\n\n%s    /    Étape %d sur 4" % [_active().name,int(_active().round_index)+1]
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
		"performance_class_id":_class_for_grid(),
		"roam": _land and _roam,
		"visit": _visit if _land and _roam else -1,
		"mail": _mail if _land and _roam else "",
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


# Only the Web shell owns the offline copy. No pilot file is accessed by
# the service worker. Poll while this screen is visible, never in a race.
func _offline() -> void:
	_label(" HORS LIGNE",Rect2(356,42,970,98),52,WHITE,true)
	_image(OUTLANDS,Rect2(80,198,823,469)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_label("TERRES LIBRES",Rect2(80,700,822,93),54,GOLD,true)
	_label("4 territoires    /    20 épreuves    /    5 raids",Rect2(80,810,814,68),30,ICE)
	var status := _label("",Rect2(984,192,847,124),34,GOLD)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var help := _label("Installez le jeu complet sur ce navigateur. Sans réseau, rouvrez la même adresse pour jouer.\n\nLa copie utilise environ 80 Mo. Le retrait laisse vos sauvegardes intactes. Le navigateur peut libérer cet espace en cas de besoin.",Rect2(984,320,849,326),29,WHITE)
	help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var bridge := JavaScriptBridge.get_interface("frontierCopy") if OS.has_feature("web") else null
	var download := _action("Download","INSTALLER",Rect2(984,686,846,98),func() -> void:
		if bridge: bridge.call(&"request")
	,true)
	var launch := _action("Local","JOUER HORS LIGNE",Rect2(984,806,514,94),func() -> void:
		if bridge: bridge.call(&"launch")
	,false,false,27)
	var remove := _action("Remove","RETIRER",Rect2(1518,806,312,94),func() -> void:
		if bridge: bridge.call(&"remove")
	,false,false,28)
	var ticker := Timer.new()
	ticker.wait_time=0.25
	_surface.add_child(ticker)
	var sync := func() -> void:
		var allowed := bridge and bool(bridge.get("available")) and not bool(bridge.get("busy"))
		var cached := bridge and String(bridge.get("version"))!=""
		var active := bridge and bool(bridge.get("local"))
		status.text=String(bridge.get("text")) if bridge else "La copie hors ligne nécessite le lanceur Web."
		download.disabled=not allowed or active
		download.text="COPIE EN COURS D’UTILISATION" if active else "METTRE À JOUR" if cached else "INSTALLER"
		launch.text="REVENIR EN LIGNE" if active else "JOUER HORS LIGNE"
		launch.disabled=not active and (not cached or not allowed)
		remove.disabled=not cached or active or not allowed
		if not get_viewport().gui_get_focus_owner() and _page=="offline":
			if download.disabled:
				_surface.get_node("Back").call(&"grab_focus")
			else:
				download.grab_focus()
	ticker.timeout.connect(sync)
	sync.call()
	ticker.start()
	_initial="Back" if download.disabled else "Download"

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
	_action("Controls", "COMMANDES     ›", Rect2(1010, 780, 830, 110), _edit_controls, true)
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

func _edit_controls() -> void:
	_binding_plan = Dictionary(_settings.get("bindings",{})).duplicate()
	_pad = false
	_show("controls")


func _controls() -> void:
	_listening = ""
	_title("COMMANDES", "OPTIONS    /    PILOTAGE")
	for pad: bool in [false,true]:
		_action("Pad" if pad else "Keys", "MANETTE" if pad else "CLAVIER",
			Rect2(1014 + int(pad)*425,170,402,86), _device.bind(pad), pad==_pad)
	_label("Choisissez une commande à modifier. Le profil tactile reste disponible en course.",Rect2(86,263,1750,60),28,ICE)
	var saved: Dictionary = _settings.get("bindings",{})
	var i := 0
	for id: String in Bindings.LABELS:
		var col := 0 if i<6 else 1
		var point := Vector2(80+902*col,336+(i%6)*92)
		var changed := Bindings.codes(saved,id,_pad)!=Bindings.codes(_binding_plan,id,_pad)
		_label(Bindings.LABELS[id],Rect2(point+Vector2(7,0),Vector2(413,74)),28,GOLD if changed else WHITE)
		var text := Bindings.label(_binding_plan,id,_pad,true)
		var b := _action("Bind_"+id,text,Rect2(point+Vector2(422,0),Vector2(435,74)),_listen.bind(id),false,false,27)
		b.accessibility_name = Bindings.LABELS[id]+", "+text
		i += 1
	var pod := Bindings.pod_pair(_binding_plan,_pad)
	_label("Pod G / D    •    %s / %s"%[Bindings.title(pod[0],_pad), Bindings.title(pod[1],_pad)],Rect2(989,796,402,74),23,ICE).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_action("DefaultControls","RÉTABLIR LA MANETTE" if _pad else "RÉTABLIR LE CLAVIER",Rect2(1404,796,435,74),_reset_device,false,false,24)
	_note = _label("Échap et Start ouvrent toujours la pause. Retour annule les modifications.",Rect2(85,903,1210,132),27,ICE)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action("ApplyControls","ENREGISTRER",Rect2(1330,917,507,102),_commit_controls,true)
	_initial = "Bind_accelerate"


func _device(pad: bool) -> void:
	_pad = pad
	_show("controls","Pad" if pad else "Keys")


func _listen(id: String) -> void:
	_listening = id
	var button := _surface.find_child("Bind_"+id,true,false) as Button
	button.grab_focus()
	button.text = "EN ATTENTE…"
	_note.add_theme_color_override("font_color",GOLD)
	var choice := "un bouton ou un axe" if _pad else "une touche"
	_hint("%s    /    Appuyez sur %s. Échap, Start ou un clic annule." % [Bindings.LABELS[id],choice])


func _reset_device() -> void:
	Bindings.reset(_binding_plan,_pad)
	_show("controls","DefaultControls")
	_hint("Réglages d’origine rétablis pour ce périphérique. Enregistrez pour confirmer.")


func _commit_controls() -> void:
	if _save and _save.update_settings({"bindings":_binding_plan}):
		Bindings.install(_binding_plan)
		_show("options","Controls")
	else:
		_note.add_theme_color_override("font_color",UI.RED)
		_hint("Échec de l’écriture. Vos anciennes commandes restent actives.")


func _input(event: InputEvent) -> void:
	if _listening.is_empty() or _page!="controls" or not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		return
	# Capture before GUI input so the new key cannot also activate a button.
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	var focus := "Bind_"+_listening
	var motion := event as InputEventJoypadMotion
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	if motion:
		if not _pad or absf(motion.axis_value)<0.72:
			return
		_assign(-1-motion.axis*2-int(motion.axis_value>0))
		return
	if not event.is_pressed():
		return
	if (key and (key.keycode==KEY_ESCAPE or key.physical_keycode==KEY_ESCAPE)) or event is InputEventMouseButton or event is InputEventScreenTouch or (button and button.button_index==JOY_BUTTON_START):
		_show("controls",focus)
	elif _pad and button:
		_assign(button.button_index)
	elif not _pad and key:
		_assign(key.keycode if key.keycode!=0 else key.physical_keycode)


func _assign(code: int) -> void:
	var id := _listening
	var feedback := ""
	if not Bindings.valid(id,_pad,code):
		feedback = "Commande indisponible. Pour une action ponctuelle, choisissez un bouton."
	else:
		var other := Bindings.conflict(_binding_plan,id,_pad,code)
		if other!="":
			feedback = "Déjà attribué à « %s ». Modifiez d’abord cette commande." % Bindings.LABELS[other]
		else:
			_binding_plan[Bindings.slot(id,_pad)] = code
	_show("controls","Bind_"+id)
	if feedback!="":
		_note.add_theme_color_override("font_color",GOLD)
		_hint(feedback)
	else:
		_hint("Modification prête. Enregistrez pour l’appliquer en course.")
