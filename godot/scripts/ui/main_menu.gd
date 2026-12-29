extends Control
class_name MainMenuScreen

signal race_requested(config: Dictionary)
signal screen_requested(screen_id: StringName)
signal quit_requested
signal return_requested
var departure := ""

const Purse := preload("res://scripts/systems/race_purse.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const MapView := preload("res://scripts/ui/frontier_map.gd")
const OUTLANDS := preload("res://assets/textures/openai/outlands.png")
const Table := preload("res://scripts/systems/league_table.gd")
var _raid := ""
var _land := false
var _roam := false
const Gates := preload("res://scripts/data/frontier_gates.gd")
const Survey:=preload("res://scripts/data/migration.gd")
var _observed:=0
var _watching:=false
var _tracing:=false
var _chapter:=0
var _visit := -1
var _mail := ""
var _escort := false
var _entry := 0
const Book := preload("res://scripts/world/frontier_roadbook.gd")
const Planner := preload("res://scripts/ui/frontier_planner.gd")
var _book_slot := 0
var _special := ""
var _drafts := {}
var _map_editor: Planner
var _code_edit: LineEdit
var _reading: Label
var _saved_reading: Label
var _zone := "kharis"
var _world_from := "home"
var return_course := {}
const Art = preload("res://scripts/ui/league_art.gd")
const UI = preload("res://scripts/ui/ui_theme.gd")
const Entry := preload("res://scripts/ui/stand_entry.gd")
const Console := preload("res://scripts/ui/stand_console.gd")
const Licence := preload("res://scripts/ui/pilot_licence.gd")
var _trial := -1
var _licence_home := false
var _catalogue_index := -1
const Showroom := preload("res://scripts/ui/stand_showroom.gd")
const Workshop := preload("res://scripts/data/workshop_style.gd")
var _panel: Console
var _viewer: Showroom
var _relay := preload("res://scripts/ui/stand_sound.gd").new()
var _rebuilding := false
var _pad_armed: Button
const COVER = preload("res://assets/stand/atelier.webp")
const MODES := {
	"quick": ["Course rapide", "Choisissez parmi 32 tracés et affrontez sept rivaux.", "foundry"],
	"grand_prix": ["Championnat", "Gagnez une coupe pour accéder au Grand Open des huit mondes.", "orbital"],
	"time_trial": ["Contre-la-montre", "Battez votre fantôme sur 32 tracés, en solo et sans armes.", "glacier"],
	"elimination": ["Élimination", "Le dernier est éliminé après 42 secondes, puis toutes les 32 secondes.", "caldera"],
}
const INK := Color("#060e15")
const WHITE := Color("#f6fbff")
const GOLD := Color("#ffac46")
const ICE := Color("#9ee8ef")
var return_focus := ""
const FrameBudget := preload("res://scripts/visual/render_quality.gd")
const FrameStrip := preload("res://scripts/ui/frame_strip.gd")
var frame_report: FrameBudget
var _page := "home"
var _mode := "quick"
var _craft := "biped"
const RaceRules := preload("res://scripts/systems/race_rules.gd")
var _class_id := "tuned"
var _preview_class := "tuned"
var _track := "foundry"
const Variants := preload("res://scripts/data/track_variants.gd")
const LayoutChart := preload("res://scripts/ui/circuit_survey.gd")
var _layout := 0
var _history_layout := 0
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
var _twin_touch := false
var _pad := false
var _listening := ""
var _note: Label
var _display_font := FontVariation.new()
var _bold_font := FontVariation.new()

func _ready() -> void:
	_save = get_node_or_null("/root/SaveSystem") as SaveSystemService
	_session = get_node_or_null("/root/GameSession") as GameSessionService
	_display_font.base_font = Entry.SPEED
	_bold_font.base_font = Entry.TYPE
	add_child(_relay)
	if return_course.get("track_id","") in Atlas.ROUTES:
		_track = return_course.track_id
		_zone = Atlas.ROUTES[_track][0]
		_roam = return_course.get("roam",false)
		_level = return_course.get("difficulty","pilot")
		_class_id = return_course.get("performance_class_id","tuned") if not return_course.has("raid") else "tuned"
		_craft = return_course.get("category_chassis_id","biped")
		if Atlas.bearing_valid(_track,return_course.get("bearing")):
			_presets[_track]=return_course.bearing
		if return_course.has("special") and Book.valid_request(return_course):
			for i in Book.SLOTS:
				if Book.slot(_profile(),_zone,i)==return_course.special:
					_book_slot=i
					break
			_book_slot=clampi(int(return_course.get("book_slot",_book_slot)),0,Book.SLOTS-1)
			_drafts[_slot_key()]=return_course.special
			_open_book()
		elif return_course.has("raid"):
			_raid = return_course.raid
			_show("raids")
		else:
			_show("routes")
	elif departure!="":
		_enter_worlds()
	else:
		if OS.has_feature("web") and return_focus.is_empty():
			var bridge:=JavaScriptBridge.get_interface("frontierCopy")
			if bridge and bridge.get("expedition") is String:
				var token:=String(bridge.get("expedition"))
				bridge.set("expedition","")
				if _atlas_link(token): return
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
	if not is_visible_in_tree(): return
	if pad and pad.button_index==JOY_BUTTON_A and not pad.is_action(&"ui_accept"):
		# A platform with keyboard-only ui_accept still validates on release.
		# Never forward the release to a newly built page.
		var target := get_viewport().gui_get_focus_owner() as Button
		if not target or not is_ancestor_of(target) or target.disabled:
			_pad_armed=null
			return
		get_viewport().set_input_as_handled()
		if pad.pressed:
			_pad_armed=target
		elif _pad_armed==target:
			_pad_armed=null
			target.pressed.emit()
		return
	if _viewer and pad and pad.pressed and pad.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		get_viewport().set_input_as_handled()
		_viewer.turn(-PI*0.25 if pad.button_index==JOY_BUTTON_LEFT_SHOULDER else PI*0.25)
		return
	if (event.is_action_pressed(&"ui_cancel") or (pad!=null and pad.pressed and pad.button_index==JOY_BUTTON_B)):
		get_viewport().set_input_as_handled()
		_back()

func _back() -> void:
	match _page:
		"worlds":
			if departure!="": return_requested.emit()
			else: _show(_world_from, "Frontier")
		"memories": _show("worlds","Passages")
		"species": _show("worlds","Species")
		"raids": _show("worlds","Raids")
		"routes": _show("worlds", "Zone_"+_zone)
		"bearings": _show("brief","Bearing")
		"plan": _show("routes","PlannerLink")
		"archives": _show("routes","Journal")
		"mail": _show("routes","Mail")
		"convoy": _show("modes", "Convoy")
		"convoy_brief": _show("convoy", "Leg_" + _leg.id)
		"convoy_craft": _show("convoy_brief", "ChangeCraft")
		"convoy_reset": _show("convoy", "ResetConvoy")
		"contracts": _show(_contract_from, "Contracts")
		"contract": _show("contracts", "Job_" + _job)
		"modes": _show("home", "Play")
		"showroom": _show("home","InspectRig")
		"licences":
			if _licence_home: _show("home","Licences")
			else: _show("showroom","FaceView")
		"categories":
			if _raid!="": _show("raids")
			elif not _special.is_empty(): _show("plan","SpecialSolo" if _mode=="time_trial" else "SpecialPack")
			elif _land and _watching: _show("species","Observe")
			elif _land and _tracing: _show("memories","Trace")
			elif _land and _escort: _show("routes","Escort")
			elif _land and _mail!="": _show("mail","Job_"+_mail)
			elif _land and _visit>=0 and _visit<6: _show("archives","Visit")
			elif _land: _show("routes")
			elif _from_season: _show("career", "SeasonRace")
			else: _show("modes", "Mode_" + _mode)
		"tracks": _show("categories", "Open" if _mixed else "Craft_" + _craft)
		"layouts": _show("tracks","Track_"+_track)
		"brief":
			if _raid!="" and _resume_home: _show("worlds","ResumeRaid")
			elif _land: _show("categories", "Open" if _mixed else "Craft_"+_craft)
			elif _from_masteries: _show("masteries", "Master_" + _craft)
			elif _resume_home and _from_season: _show("career", "SeasonRace")
			elif _resume_home: _show("home", "GrandPrixButton")
			elif _mode == "grand_prix": _show("categories", "Open" if _mixed else "Craft_" + _craft)
			elif _has_layouts(): _show("layouts","Layout_"+str(_layout))
			else: _show("tracks", "Track_" + _track)
		"replace": _show("brief")
		"inspect": _show("brief","Regulations")
		"options": _show("home", "Options")
		"fluidity": _show("options","FrameReport")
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
	_rebuilding=true
	_pad_armed=null
	_panel=null
	_viewer=null
	if _surface:
		remove_child(_surface)
		_surface.queue_free()
	if page=="licences" and _page!="licences":
		_licence_home = _page=="home"
		_catalogue_index = -1
	_page = page
	if page not in ["showroom","licences"]: _trial = -1
	if page in ["home","modes","worlds","routes","plan"]:
		_special=""
	if page in ["home","modes","worlds","routes"]:
		_mail = ""
		_escort = false
		_tracing = false
		_watching = false
		_land = false
		_raid = ""
	if page in ["worlds","routes","raids"]:
		_mode = "quick"
		_land = false
	_initial = ""
	_note = null
	_settings = _profile().get("settings", {})
	theme = UI.create_theme(_settings)
	_relay.configure(_settings)
	_surface = Control.new()
	add_child(_surface)
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if page not in ["home","showroom","licences"]:
		var art := OUTLANDS if page in ["worlds","raids","memories","species"] else Art.picture(&"tracks",_track) if _land or page in ["routes","archives","mail","layouts"] else COVER
		var backing := _image(art, Rect2(0, 0, 1920, 1080))
		backing.name="Scenery"
		backing.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var contrast := bool(_settings.get("high_contrast",false))
		var shade := Gradient.new()
		shade.colors = PackedColorArray([Color(INK, 0.99 if contrast else 0.94), Color(INK, 0.95 if contrast else 0.49 if page=="modes" else 0.81)])
		shade.offsets = PackedFloat32Array([0.12,0.96])
		var shadow := GradientTexture2D.new()
		shadow.width = 256
		shadow.height = 2
		shadow.gradient = shade
		_image(shadow,Rect2(0,0,1920,1080))
		var hairline := ColorRect.new()
		hairline.color=Color(ICE,0.31)
		_put(hairline, Rect2(80,149,1760,2))
		var back := "‹   "+departure.to_upper() if page=="worlds" and departure!="" else "‹   RETOUR"
		_action("Back", back, Rect2(80, 56, 240, 80), _back,false,false,27 if departure!="" else 31)
		_image(Console.MARK,Rect2(1582,56,253,68))
	match page:
		"worlds": _worlds()
		"memories": _memories()
		"species": _species()
		"raids": _raids()
		"routes": _routes()
		"plan": _plan()
		"bearings": _preview_bearings()
		"archives": _archives()
		"mail": _dispatches()
		"convoy": _convoy_routes()
		"convoy_brief": _convoy_brief()
		"convoy_reset": _convoy_reset()
		"contracts": _contracts()
		"contract": _contract_brief()
		"home": _home()
		"showroom": _showroom()
		"licences": _licences()
		"modes": _modes()
		"categories", "convoy_craft": _categories()
		"tracks": _tracks()
		"layouts": _layouts()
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
		"fluidity": _fluidity()
		"offline": _offline()
		"controls": _controls()
	if preferred != "" and _surface.find_child(preferred, true, false):
		_initial = preferred
	restore_focus()
	_rebuilding=false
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
	var dark := Color("#06111c") if _settings.get("high_contrast", false) else Color("#12212bb8")
	var normal := _style(GOLD if primary else dark, Color("#7190998c"), 0 if primary else 1)
	if not card and not primary:
		normal.border_width_left = 3
		normal.border_color = Color("#7db9bd96")
	var over := _style(WHITE if primary else Color("#24404b"), ICE, 2)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", over)
	button.add_theme_stylebox_override("pressed", _style(ICE if primary else Color("#155470"), WHITE, 4))
	var focus := _style(Color.TRANSPARENT, WHITE if primary else GOLD, 2)
	focus.border_width_left=7
	focus.set_expand_margin_all(2)
	button.add_theme_stylebox_override("focus", focus)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK if primary else WHITE)
	_put(button, rect)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_entered.connect(_keytone)
	button.pressed.connect(_keytone.bind(true))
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

func _command(id: String,word: String,pict: String,at: Rect2,cb: Callable,detail: String,number := 0,compact := false,caption := "") -> Entry:
	var button := Entry.new()
	button.equip(id,word,pict,number,_settings,compact,caption)
	_put(button,at)
	button.mouse_filter = MOUSE_FILTER_STOP
	button.accessibility_description = detail
	button.focus_entered.connect(_keytone)
	button.pressed.connect(_keytone.bind(true))
	if _panel: button.focus_entered.connect(_panel.message.bind(detail))
	button.pressed.connect(cb)
	return button

func _keytone(accept := false) -> void:
	if not _rebuilding: _relay.tick(accept)

func _stand_page(display: bool, licences := false) -> void:
	if display:
		_viewer = Showroom.new()
		_viewer.name = "Cabine"
		_put(_viewer,Rect2(0,0,1920,1080))
		_viewer.open(_fitting())
		_scrim(Rect2(0,0,1080,1080),_surface)
		var lower := ColorRect.new()
		lower.color=Color("050c12d9")
		_put(lower,Rect2(0,961,1920,119))
	_panel=Console.new()
	_panel.name = "Console08"
	_put(_panel,Rect2(0,0,1920,1080))
	_panel.display(_profile(),_settings,display or licences)

func _home() -> void:
	_from_season = false
	_from_masteries = false
	_stand_page(false)
	var active := _active()
	_initial = "Play" if active.is_empty() else "GrandPrixButton"
	var entries: Array[Control] = []
	var y := 366.0
	var h := 101.0 if active.is_empty() else 86.0
	if not active.is_empty():
		var lap := "MANCHE %d / %d"%[int(active.round_index)+1,Array(active.tracks).size()]
		var resume := _command(_initial,"REPRENDRE","resume",Rect2(108,y,583,h-3),_resume_saved,String(active.get("name","Championnat"))+"   /   "+lap,1,false,lap)
		resume.owner=self
		resume.unique_name_in_owner=true
		entries.append(resume)
		y+=h
	entries.append(_command("Play","JOUER","race",Rect2(108,y,583,h-3),_show.bind("modes"),"Course rapide, championnat, chrono ou élimination.",entries.size()+1))
	entries.append(_command("WalkButton","HANGAR À PIED","bay",Rect2(108,y+h,583,h-3),screen_requested.emit.bind(&"dock"),"Rejoindre les équipes sur les quais de "+_panel.port.capitalize()+".",entries.size()+1))
	entries.append(_command("GarageButton","ATELIER","shop",Rect2(108,y+h*2,583,h-3),screen_requested.emit.bind(&"garage"),"Préparer le "+GameDatabase.get_chassis(_profile().get("selected_chassis","biped")).name+" et choisir sa livrée.",entries.size()+1))
	entries.append(_command("Frontier","TERRES LIBRES","world",Rect2(108,y+h*3,583,h-3),_enter_worlds,"Six territoires à explorer et 36 départs de course.",entries.size()+1))
	entries.append(_command("Career","CARRIÈRE","cup",Rect2(108,y+h*4,583,h-3),_show.bind("career"),"Suivre les résultats de la saison et les accords avec les sponsors.",entries.size()+1))
	var rail: Array[Control] = []
	rail.append(_command("Options","OPTIONS","settings",Rect2(92,975,208,78),_show.bind("options"),"Réglages de pilotage, affichage, son et accessibilité.",0,true))
	rail.append(_command("CodexButton","CODEX","book",Rect2(323,975,190,78),screen_requested.emit.bind(&"codex"),"Consulter les dossiers de la Ligue.",0,true))
	if OS.has_feature("web"):
		rail.append(_command("Offline","HORS LIGNE","local",Rect2(539,975,238,78),_show.bind("offline"),"Consulter la copie locale du jeu.",0,true))
	else:
		rail.append(_command("Quit","QUITTER","quit",Rect2(539,975,238,78),_show.bind("quit"),"Fermer le jeu.",0,true))
	if has_recording:
		rail.append(_command("NexusTV","NEXUS TV","resume",Rect2(799,975,230,78),screen_requested.emit.bind(&"nexus"),"Revoir la dernière course enregistrée.",0,true))
	rail.append(_command("Licences","PILOTES","book",Rect2(1115,975,254,78),_show.bind("licences"),"Parcourir les dix-huit licences et essayer un pilote en 3D.",0,true))
	rail.append(_command("InspectRig","INSPECTION  3D","inspect",Rect2(1486,975,338,78),_show.bind("showroom"),"Observer le pilote, sa combinaison et son mécha.   /   I",0,true))
	_link_rows(entries,rail)

func _link_rows(items: Array[Control],rail: Array[Control]) -> void:
	UI.connect_focus_chain(items)
	UI.connect_focus_chain(rail,true)
	items[-1].focus_neighbor_bottom = items[-1].get_path_to(rail.front())
	items[0].focus_neighbor_top = items[0].get_path_to(rail.back())
	for button in items:
		button.focus_neighbor_right = button.get_path_to(rail.back())
		button.focus_neighbor_left = button.get_path_to(rail.front())
	for button in rail:
		button.focus_neighbor_top = button.get_path_to(items.back())
		button.focus_neighbor_bottom = button.get_path_to(items.front())
	var all := items+rail
	for i in all.size():
		var button := all[i]
		button.focus_next = button.get_path_to(all[(i+1)%all.size()])
		button.focus_previous = button.get_path_to(all[(i-1+all.size())%all.size()])

func _fitting() -> Dictionary:
	if _trial<0: return _profile()
	var demo := _profile().duplicate(true)
	var id := String(demo.get("selected_chassis","biped"))
	var kit := Workshop.for_chassis(demo,id)
	kit.pilot = _trial
	demo.styles = {id:kit}
	return demo

func _browse(page:int) -> void:
	var photo := _surface.get_node("Licence") as Licence
	_catalogue_index = posmod(page,3)*6+photo.current%6
	if _catalogue_index==photo.current:
		(_surface.get_node("Pilot%d"%photo.current) as Control).grab_focus()
		return
	_show("licences")

func _licences() -> void:
	var id := String(_profile().get("selected_chassis","biped"))
	var assigned := int(Workshop.for_chassis(_profile(),id).pilot)
	var fill := ColorRect.new()
	fill.color = Color("080d12")
	_put(fill,Rect2(0,0,1920,1080))
	var photo := Licence.new()
	photo.name = "Licence"
	_put(photo,Rect2(0,0,1920,1080))
	photo.registered = assigned
	photo.choose(_catalogue_index if _catalogue_index>=0 else (_trial if _trial>=0 else assigned))
	var page := int(photo.current/6)
	_stand_page(false,true)
	_label(" PILOTES",Rect2(86,108,619,108),82,WHITE,true)
	var count := _label("%02d   /   18"%(photo.current+1),Rect2(519,129,200,70),34,Entry.WARM,false,HORIZONTAL_ALIGNMENT_RIGHT)
	count.add_theme_font_override("font",Entry.SPEED)
	var tabs: Array[Control] = []
	for n in 3:
		var x := int([105,321,508][n])
		var w := int([190,166,268][n])
		var tab := _command("Group%d"%n,Licence.Traits.GROUP[n],"book",Rect2(x,218,w,70),_browse.bind(n),"Ouvrir les licences du groupe "+Licence.Traits.GROUP[n],0,true)
		tabs.append(tab)
		if page==n:
			var bar := ColorRect.new()
			bar.color = Entry.WARM
			_put(bar,Rect2(x,288,w,4))
	var controls: Array[Control] = []
	for row in 6:
		var i := page*6+row
		var title := Licence.identity(i)
		var detail := Licence.origin(i)+("    /    EN SERVICE" if i==assigned else "")
		var b := _command("Pilot%d"%i,title,"inspect",Rect2(106,309+106*row,621,100),_try_pilot.bind(i),"Essayer "+title+" en 3D. "+String(Licence.Traits.IDENTITY[i][2]),i+1,false,detail)
		b.focus_entered.connect(photo.choose.bind(i))
		b.focus_entered.connect(func() -> void: count.text = "%02d   /   18"%(photo.current+1))
		controls.append(b)
	var back := _command("Back","RETOUR","quit",Rect2(94,978,222,75),_back,"Retour à l’accueil" if _licence_home else "Retour à l’inspection",0,true)
	var hint := _label("Changer de groupe    ‹    ›    /    LB    RB",Rect2(370,974,635,81),28,ICE)
	hint.add_theme_font_override("font",Entry.TYPE)
	var help := _label("Validez une licence pour essayer le pilote en 3D.",Rect2(1030,974,774,81),29,WHITE,false,HORIZONTAL_ALIGNMENT_RIGHT)
	help.add_theme_font_override("font",Entry.TYPE)
	var rail: Array[Control] = [back]
	_link_rows(controls,rail)
	UI.connect_focus_chain(tabs,true)
	for tab in tabs:
		tab.focus_neighbor_top = tab.get_path_to(back)
		tab.focus_neighbor_bottom = tab.get_path_to(controls.front())
	controls[0].focus_neighbor_top = controls[0].get_path_to(tabs[page])
	back.focus_neighbor_bottom = back.get_path_to(tabs[page])
	var chain := tabs+controls+rail
	for k in chain.size():
		chain[k].focus_next = chain[k].get_path_to(chain[(k+1)%chain.size()])
		chain[k].focus_previous = chain[k].get_path_to(chain[(k-1+chain.size())%chain.size()])
	_initial = "Pilot%d"%photo.current

func _try_pilot(index: int) -> void:
	var id := String(_profile().get("selected_chassis","biped"))
	_trial = -1 if index==Workshop.for_chassis(_profile(),id).pilot else index
	_show("showroom","SuitView" if index>=6 else "FaceView")

func _adopt_pilot(header: Label) -> void:
	if not _save or _trial<0: return
	if _save.assign_pilot(_trial):
		var mode := "SuitView" if _trial>=6 else "FaceView"
		_trial = -1
		_show("showroom",mode)
	else:
		header.text = "ÉCHEC DE LA SAUVEGARDE"
		header.add_theme_color_override("font_color",GOLD)

func _showroom() -> void:
	_initial="SuitView"
	_stand_page(true)
	_label(" HANGAR 08",Rect2(86,168,751,104),86,WHITE,true)
	var title := "INSPECTION     /     "+_panel.port if _trial<0 else "ESSAI     /     "+Licence.identity(_trial)
	var header := _label(title,Rect2(105,265,685,54),30,ICE)
	var id := String(_profile().get("selected_chassis","biped"))
	var kit := Workshop.for_chassis(_fitting(),id)
	var controls: Array[Control] = []
	for i in 3:
		var words := String(["MORPHOLOGIE","CAPTEURS","MÉCHA"][i] if kit.pilot>=6 else ["COMBINAISON","PORTRAIT","MÉCHA"][i])
		var detail := String([Workshop.CHOICES.suit[kit.suit],Workshop.CHOICES.pilot[kit.pilot],_panel.rig][i]).to_upper()
		if i==0 and kit.pilot>=6: detail = Licence.identity(kit.pilot)+"    /    "+detail
		var key := String(["SuitView","FaceView","ChassisView"][i])
		var b := _command(key,words,"inspect",Rect2(106,325+112*i,575,104),_viewer.select.bind(i),words+"   /   "+detail,i+1,false,detail)
		# Moving the pointer down to "Test" must not activate each view
		# crossed on the way. Focus navigation and clicks still select it.
		b.mouse_entered.disconnect(b._select)
		b.focus_entered.connect(_viewer.select.bind(i))
		controls.append(b)
	var test := _command("TestRig","ESSAI DES GANTS","timer",Rect2(106,675,575,102),_viewer.run_test,"Lancer ou couper l’essai sur le banc",4,false,"T   /   X")
	controls.append(test)
	var dial := ColorRect.new()
	dial.color = Entry.WARM
	_put(dial,Rect2(111,784,0,4))
	var channel := _label("",Rect2(108,792,628,70),28,WHITE)
	channel.add_theme_font_override("font",Entry.TYPE)
	channel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_viewer.readout.connect(func(action: String, detail: String, level: float) -> void:
		if test.text!=action:
			test.text = action
			test.accessibility_name = action
		if channel.text!=detail: channel.text = detail
		dial.size.x = 560.0*level
	)
	_viewer.refresh_readout()
	for i in 3:
		controls[i].focus_entered.connect(func() -> void:
			test.focus_neighbor_left = test.get_path_to(controls[i])
		)
	var rail: Array[Control] = []
	rail.append(_command("Back","RETOUR","quit",Rect2(94,978,222,75),_back,"Retour à l’accueil",0,true))
	rail.append(_command("GarageButton","ATELIER","shop",Rect2(345,978,225,75),screen_requested.emit.bind(&"garage"),"Modifier l’équipement",0,true))
	rail.append(_command("Licences","PILOTES","inspect",Rect2(615,978,224,75),_show.bind("licences"),"Voir les dix-huit licences et essayer un pilote",0,true))
	if _trial>=0:
		rail.append(_command("Assign","AFFECTER","race",Rect2(875,978,256,75),_adopt_pilot.bind(header),"Enregistrer le pilote sur ce châssis sans dépense",0,true))
	rail.append(_command("Left","TOURNER  G.","inspect",Rect2(1220,978,277,75),_viewer.turn.bind(-PI*0.25),"Faire pivoter vers la gauche",0,true))
	rail.append(_command("Right","TOURNER  D.","inspect",Rect2(1522,978,305,75),_viewer.turn.bind(PI*0.25),"Faire pivoter vers la droite",0,true))
	_link_rows(controls,rail)
	for i in 3:
		controls[i].focus_neighbor_right = controls[i].get_path_to(test)
	test.focus_neighbor_left = test.get_path_to(controls[0])
	_label("Rotation    /    Glisser, J et L ou LB et RB",Rect2(106,865,690,39),25,ICE)
	_label("Zoom    /    Molette, pincement ou stick droit",Rect2(106,904,705,39),25,ICE)

func recording_unavailable() -> void:
	var button := _surface.find_child("NexusTV", false, false) as Button
	if button:
		button.text = "FILM ILLISIBLE"
		button.accessibility_name = "Nexus TV, archive illisible"
		button.disabled = true
		restore_focus()

func _card(id: String, title: String, picture: Texture2D, rect: Rect2, action: Callable, detail: String, art_height: float, description: String = "") -> void:
	var card := _action(id, "", rect, action, false, true)
	card.accessibility_name = title
	card.accessibility_description = detail
	var art := _image(picture, Rect2(7, 7, rect.size.x - 14, art_height), card)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if id.begins_with("Craft_") else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var heading := _label(title, Rect2(10, art_height + 11, rect.size.x - 20, 57), 28, WHITE, false, HORIZONTAL_ALIGNMENT_CENTER, card)
	heading.add_theme_font_override("font", _bold_font)
	var pixels:=heading.get_theme_font_size("font_size")
	while pixels>22 and _bold_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>heading.size.x-4:
		pixels-=1
	heading.add_theme_font_size_override("font_size",pixels)
	if id.begins_with("Craft_") or id.begins_with("Track_"):
		# Filmstrip selection: animate the art itself and mark focus twice
		# (shape and luminance), including under colour vision deficiencies.
		card.clip_contents=true
		var craft:=id.begins_with("Craft_")
		art.pivot_offset=art.size*0.5
		art.modulate=Color("a7b6c1")
		var normal:=_style(Color("071023") if craft else Color("0d1924"),Color("607887"),0)
		normal.border_width_bottom=2
		card.add_theme_stylebox_override("normal",normal)
		var bar:=ColorRect.new()
		bar.color=GOLD
		_put(bar,Rect2(0,art_height+12,rect.size.x,rect.size.y-art_height-12),card)
		bar.hide()
		card.move_child(bar,heading.get_index())
		heading.text=title.to_upper()
		heading.add_theme_font_override("font",Entry.SPEED)
		while pixels>18 and Entry.SPEED.get_string_size(heading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>heading.size.x-6:
			pixels-=1
		heading.add_theme_font_size_override("font_size",pixels)
		card.mouse_entered.connect(card.grab_focus)
		card.focus_entered.connect(_frame_image.bind(art,heading,bar,true))
		card.focus_exited.connect(_frame_image.bind(art,heading,bar,false))
	if description != "":
		var body := _label(description, Rect2(28, art_height + 84, rect.size.x - 56, 165), 26, ICE, false, HORIZONTAL_ALIGNMENT_LEFT, card)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_fit_paragraph(body)
	if _note:
		card.focus_entered.connect(_hint.bind(detail))
		card.mouse_entered.connect(_hint.bind(detail))
		card.mouse_exited.connect(_focus_hint)

func _frame_image(art: TextureRect,heading: Label,bar: ColorRect,selected: bool) -> void:
	bar.visible=selected
	heading.add_theme_color_override("font_color",INK if selected else WHITE)
	art.modulate=Color.WHITE if selected else Color("a7b6c1")
	var factor:=Vector2.ONE*(1.053 if selected else 1.0)
	var running:=art.get_meta("scale_tween",null) as Tween if art.has_meta("scale_tween") else null
	if running: running.kill()
	if _settings.get("reduced_motion",false):
		art.scale=factor
	else:
		var tween:=art.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(art,"scale",factor,0.17)
		art.set_meta("scale_tween",tween)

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
	var circuit := preload("res://scripts/ui/stand_route.gd").new()
	circuit.name="RaceLine"
	_put(circuit,Rect2(860,189,966,690))
	var description:=_label("",Rect2(94,765,675,139),32,WHITE)
	description.add_theme_font_override("font",Entry.TYPE)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var commands: Array[Control]=[]
	for key: String in MODES:
		var entry: Array = MODES[key]
		var icon := String(["race","cup","timer","eliminate"][index])
		var b:=_command("Mode_"+key,String(entry[0]).to_upper(),icon,Rect2(99,312+index*109,617,104),_choose_mode.bind(key),entry[1],index+1)
		b.focus_entered.connect(func()->void:
			circuit.watch(entry[2],_settings)
			description.text=entry[1]
			(_surface.get_node("Scenery") as TextureRect).texture=Art.picture(&"tracks",entry[2])
		)
		commands.append(b)
		index += 1
	var initial: Array = MODES.get(_mode,MODES.quick)
	circuit.watch(initial[2],_settings)
	description.text=initial[1]
	(_surface.get_node("Scenery") as TextureRect).texture=Art.picture(&"tracks",initial[2])
	var rule := ColorRect.new()
	rule.color=Color(ICE,0.28)
	_put(rule,Rect2(80,923,1760,2))
	var state := Convoy.read(_profile().get("convoy"))
	var rail: Array[Control]=[]
	rail.append(_command("Contracts","CONTRATS  K-17     /     %d SUR 3"%int(_profile().get("k17_completed",0)),"book",Rect2(80,948,513,92),_open_contracts,"Contrats de K-17",0,true))
	rail.append(_command("Frontier","TERRES LIBRES","world",Rect2(732,948,402,92),_enter_worlds,"Explorer les six territoires",0,true))
	rail.append(_command("Convoy","CONVOIS LIBRES     /     %d SUR 4"%(state.step+1),"bay",Rect2(1300,948,540,92),open_convoy,"Ouvrir les convois libres",0,true))
	_link_rows(commands,rail)
	var back := _surface.get_node("Back") as Button
	back.focus_neighbor_bottom=back.get_path_to(commands[0])
	commands[0].focus_neighbor_top=commands[0].get_path_to(back)
	for button in commands:
		button.focus_neighbor_left=button.get_path_to(back)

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
	_action("Raids","12 RAIDS     ›",Rect2(1390 if not has_raid else 966,169,450 if not has_raid else 330,87),_open_raids,false,false,28)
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
		var card := _action("Zone_"+zone,"",Rect2(80+(index%3)*593,290+floori(index/3.0)*352,574,332),_select_world.bind(zone),false,true)
		card.accessibility_name = world.name
		card.accessibility_description = world.intro
		var art := Rect2(6,6,562,234)
		var image := _image(Art.picture(&"tracks",Atlas.routes_for(zone)[0]),art,card)
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_scrim(art,card,true)
		var stripe := ColorRect.new()
		stripe.color = accent
		_put(stripe,Rect2(6,237,562,3),card)
		_label("%02d    /    %s" % [index+1,world.region],Rect2(24,128,530,43),21,accent,false,HORIZONTAL_ALIGNMENT_LEFT,card)
		_label(" "+String(world.name).to_upper(),Rect2(14,167,534,67),50,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT,card)
		_label(world.surface,Rect2(24,244,531,41),22,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,card)
		var crossed := Array(Dictionary(_profile().get("skyways",{})).get(zone,[])).size()
		var counters := ["RELAIS %d/6" % _finds(zone).size(),"SAUTS %d/6" % _jumps(zone),"VOIES %d/4" % crossed,"PTS %d/18" % total]
		var colors := [accent,MapView.VIOLET,MapView.HIGH,GOLD]
		for k in counters.size():
			var x: float = [23,159,299,433][k]
			_label(counters[k],Rect2(x,282,133,40),19,colors[k],false,HORIZONTAL_ALIGNMENT_LEFT,card)
		card.accessibility_description += "    "+", ".join(counters)
		index += 1
	var saved:=_profile()
	_action("Passages","LA TREIZIÈME PLACE     /     %d SUR 6 CHAPITRES      ›"%Gates.count(saved),Rect2(80,984,972,78),_read_plates,false,false,24)
	_action("Species","CARNET DU CIEL     /     %d SUR 6 ESPÈCES      ›"%Dictionary(saved.get("album",{})).size(),Rect2(1072,984,764,78),_open_species,false,false,24)
	_label("TRANSIT   /   %d SUR 9"%Gates.links(saved.get("passages",[])),Rect2(661,167,282,88),21,ICE,false,HORIZONTAL_ALIGNMENT_RIGHT)


func _open_species() -> void:
	var book:Dictionary=_profile().get("album",{})
	_observed=0
	for i in 6:
		if int(Dictionary(book.get(Gates.CIRCUIT[i],{})).get("stars",0))<3:
			_observed=i
			break
	_show("species")


func _page_species(index:int) -> void:
	_observed=index
	_show("species","Species%d"%index)


func _guide_species() -> void:
	_zone=Gates.CIRCUIT[_observed]
	_track=Atlas.routes_for(_zone)[0]
	_land=true
	_mode="quick"
	_mixed=false
	_roam=true
	_watching=true
	_visit=-1
	_show("categories")


func _species() -> void:
	var book:Dictionary=_profile().get("album",{})
	var total:=Survey.tally(book)
	var zone:String=Gates.CIRCUIT[_observed]
	var details:Array=Survey.SITES[zone]
	var card:Dictionary=book.get(zone,{})
	var stars:=int(card.get("stars",0))
	_title("CARNET DU CIEL","OBSERVATIONS    /    %d SUR 6    •    %d SUR 18 ÉTOILES"%[book.size(),total])
	_initial="Observe"
	for i in 6:
		var region:String=Gates.CIRCUIT[i]
		var count:=int(Dictionary(book.get(region,{})).get("stars",0))
		var label:=String(Atlas.WORLDS[region].name).to_upper()+"     "+("★".repeat(count) if count else "—")
		var tab:=_action("Species%d"%i,label,Rect2(80+i*296,278,278,86),_page_species.bind(i),i==_observed,false,23)
		tab.accessibility_name=String(Atlas.WORLDS[region].name)+"    %d sur 3 étoiles"%count
		tab.focus_neighbor_bottom=NodePath("../Observe")
	var photo:Texture2D=Survey.picture(String(card.shot)) if stars else null
	var viewport:=Rect2(80,401,844,522)
	var primary:Texture2D=photo if photo else Art.species(zone)
	_image(primary,viewport).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_label("VOTRE CLICHÉ    /    %d SUR 3 ÉTOILES"%stars if photo else "ILLUSTRATION DE REPÉRAGE",Rect2(83,931,840,51),24,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER)
	_label(" "+String(details[1]).to_upper(),Rect2(968,400,868,73),46,WHITE,true)
	var hint:=String(details[3]) if stars>0 else "Rejoignez le poste d’observation. Ouvrez le studio photo depuis la pause, puis visez l’animal et inscrivez votre cliché au carnet."
	var story:=_label(hint,Rect2(977,489,846,166),28,ICE)
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	story.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_fit_paragraph(story)
	_label("LIEU     /     "+Survey.title(zone).to_upper(),Rect2(977,664,839,56),25,WHITE)
	_label("PHOTO     /     "+String(Survey.ADVICE[details[2]]).to_upper()+"    •    Sujet entier et centré",Rect2(977,718,865,60),25,GOLD)
	var reward:="Six espèces pour Camélia   •   18 étoiles pour Iris"
	if book.size()==6:
		reward="Camélia et Iris disponibles au hangar" if total==18 else "Camélia débloquée   •   Visez 18 étoiles pour Iris"
	_label(reward,Rect2(977,783,846,56),24,UI.GREEN)
	var go:=_action("Observe","GUIDER VERS L’OBSERVATOIRE    ›",Rect2(969,870,871,98),_guide_species,true,false,27)
	go.focus_neighbor_top=NodePath("../Species%d"%_observed)


func _read_plates() -> void:
	_chapter=Gates.next_chapter(_profile())
	_show("memories")


func _plate_index(index: int) -> void:
	_chapter=index
	_show("memories","Plate%d"%index)


func _track_plate() -> void:
	_zone=Gates.CIRCUIT[_chapter]
	_track=Atlas.routes_for(_zone)[0]
	_land=true
	_mode="quick"
	_mixed=false
	_roam=true
	_tracing=true
	_visit=-1
	_show("categories")


func _memories() -> void:
	var profile:=_profile()
	var total:=Gates.count(profile)
	var stamps:Array=profile.get("passages",[])
	var zone:String=Gates.CIRCUIT[_chapter]
	var other:=Gates.destination(zone,0)
	var plate:Array=Gates.STORYLINE[zone]
	var world:Dictionary=Atlas.WORLDS[zone]
	var known:=Gates.read(zone,profile)
	var found:bool=plate[0] in _finds(zone)
	var through:bool=(zone+"/"+other) in stamps
	_title("LA TREIZIÈME PLACE","PLAQUE DES DOUZE     /     %d SUR 6 CHAPITRES"%total)
	_initial="Trace"
	for i in 6:
		var region:String=Gates.CIRCUIT[i]
		var prefix:="✓" if Gates.read(region,profile) else "%02d"%(i+1)
		var heading:=prefix+"    "+String(Atlas.WORLDS[region].name).to_upper()
		_action("Plate%d"%i,heading,Rect2(80+i*296,278,278,86),_plate_index.bind(i),i==_chapter,false,25)
	var art:=Rect2(80,405,828,548)
	_image(Art.chapter(zone),art).stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_scrim(art,_surface,true)
	_label(String(plate[2])+"     /     "+String(world.region),Rect2(111,864,765,60),22,WHITE)
	_label(" "+String(plate[1]).to_upper(),Rect2(948,393,888,78),44,WHITE,true)
	var story:String=plate[4] if known else plate[3]
	if total==6 and _chapter==5: story+="\n\n"+Gates.ENDING
	var copy:=_label(story,Rect2(956,480,862,225),30)
	copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	copy.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_fit_paragraph(copy)
	_label(("RELAIS TROUVÉ" if found else "RELAIS À TROUVER")+"    /    "+String(world.sites[plate[0]][1]),Rect2(956,727,877,58),26,UI.GREEN if found else GOLD)
	var gate:=String(world.name)+"    ›    "+String(Atlas.WORLDS[other].name)
	_label(("PORTE FRANCHIE" if through else "PORTE À FRANCHIR")+"    /    "+gate,Rect2(956,786,877,55),26,UI.GREEN if through else ICE)
	var action:="REFAIRE LE TRAJET" if known else "GUIDER VERS LA PORTE" if found else "GUIDER VERS LE RELAIS"
	_action("Trace",action+"      ›",Rect2(956,865,880,96),_track_plate,true)
	_label("%d / 6 chapitres pour Verre     •     %d / 9 liaisons pour Stellaire"%[total,Gates.links(stamps)],Rect2(80,973,1744,71),24,ICE,false,HORIZONTAL_ALIGNMENT_CENTER)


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


func _raid_set(index: int) -> void:
	_raid = String(Atlas.RAIDS.keys()[index*5])
	_show("raids")


func _raids() -> void:
	_title("RAIDS","02    /    TERRES LIBRES")
	var page := maxi(0,floori(Atlas.RAIDS.keys().find(_raid)/5.0))
	var keys := Atlas.RAIDS.keys().slice(page*5,page*5+5)
	for i in 3:
		var tab := _action("RaidSet%d"%i,["01 – 05    ORIGINES","06 – 10    RIVAGES","11 – 12    DELTAS"][i],Rect2(825+i*343,167,329,89),_raid_set.bind(i),page==i,false,24)
		tab.accessibility_description = "Quatre étapes, catégorie unique"
		if i==page: tab.focus_neighbor_bottom = NodePath("../Raid_"+_raid)
	var titles: Dictionary = _profile().get("raid_titles",{})
	var active := _active()
	var idx := 0
	_initial = "Raid_"+_raid
	for key: String in keys:
		var raid: Dictionary = Atlas.RAIDS[key]
		var frame := _action("Raid_"+key,"",Rect2(80,295+idx*135,838,119),_take_raid.bind(key),false,true)
		if idx==0:
			frame.focus_neighbor_top = NodePath("../RaidSet%d"%((page+1)%3))
		var count := Array(titles.get(key,[])).size()
		var progress := "%d / 10" % count
		var resumed: bool = key==active.get("raid")
		var tier := String(GameDatabase.get_performance_class(raid["class"]).name).to_upper()
		var sub := ("REPRENDRE   •   ÉTAPE %d / 4"%(int(active.round_index)+1)) if resumed else tier+("    /    3 DELTAS" if Atlas.delta(raid.routes[0]) else "    /    4 RUÉES" if Atlas.rush(raid.routes[0]) else "    /    4 SPRINTS")
		frame.accessibility_name = raid.name
		frame.accessibility_description = sub+"    /    "+String(raid.intro)
		_label("%02d"%(page*5+idx+1),Rect2(22,16,75,80),40,Color(raid.paint),true,HORIZONTAL_ALIGNMENT_CENTER,frame)
		_label(raid.name,Rect2(121,8,563,55),31,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,frame).add_theme_font_override("font",_bold_font)
		_label(sub,Rect2(121,60,555,47),23,GOLD if resumed else ICE,false,HORIZONTAL_ALIGNMENT_LEFT,frame)
		_label(progress,Rect2(648,24,164,72),25,GOLD if count else UI.MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT,frame)
		idx += 1
	var board := Control.new()
	board.name = "Preview"
	_put(board,Rect2(968,295,872,675))
	for key: String in keys:
		var frame := _surface.find_child("Raid_"+key,true,false) as Button
		var view := _preview_raid.bind(key,board)
		frame.focus_entered.connect(view)
		frame.mouse_entered.connect(view)
		frame.mouse_exited.connect(_focus_raid.bind(board))
	_label("4 étapes dans une seule catégorie. Décrochez le premier titre du raid pour sa peinture.",Rect2(85,976,1760,70),25,ICE,false,HORIZONTAL_ALIGNMENT_CENTER)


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
	_label("%.1f KM%s"%[km," MIN." if Atlas.rush(raid.routes[0]) else ""],Rect2(650,578,219,71),27,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT,board)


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
	var amount := Purse.quote(_track, _craft, GameDatabase.get_track(_track).default_laps, _mode, level,1,_route_index())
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
	_label("%d / 18 LIVRAISONS     •     %d / 18 SCEAUX"%[tally.x,tally.y],Rect2(1060,177,767,77),27,MapView.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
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
	_label("12 livraisons  /  Malachite      •      12 sceaux  /  Cuivre\n18 livraisons  /  Nectar            •      18 sceaux  /  Cobalt",Rect2(808,948,1020,69),23,ICE)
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
	_label("02    /    ITINÉRAIRES",Rect2(362,58,472,80),27,ICE)
	var workshop:=_action("PlannerLink","TRACER UNE SPÉCIALE    ›",Rect2(865,53,565,82),_open_book,true,false,26)
	workshop.accessibility_description="Créez un itinéraire sur cette carte, puis courez seul ou à huit."
	_label(" "+String(world.name).to_upper(),Rect2(66,152,824,113),75,WHITE,true)
	var stamps := Atlas.mail_progress(_zone,_profile().get("mail",{}))
	var record := int(Dictionary(_profile().get("escorts",{})).get(_zone,0))
	var band := "    /    OR" if record>0 and record<=Atlas.FREIGHT[_zone].goal*1000 else "    /    OK" if record>0 else "    ›"
	var guard := _action("Escort","ESCORTE"+band,Rect2(725,160,301,89),_take_escort,false,false,24)
	guard.accessibility_description=Atlas.FREIGHT[_zone].brief
	_action("Mail","COURRIER    /    %d SUR 3"%stamps.x,Rect2(1045,160,386,89),_show.bind("mail"),false,false,24)
	_action("Journal","JOURNAL    /    %d SUR 6" % _finds(_zone).size(),Rect2(1450,160,388,89),_open_archives,false,false,24)
	var available := Atlas.routes_for(_zone)
	if not _track in available:
		_track = available[0]
	_initial = "Roam" if _roam else "Route_"+_track
	var badges: Dictionary = _profile().get("rally_badges",{})
	var map := MapView.new()
	map.name = "TerritoryMap"
	_put(map,Rect2(83,305,646,646))
	var note := _label("",Rect2(800,809,1032,109),26,ICE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	map.draw_legend = true
	for i in available.size()+1:
		var roam := i == available.size()
		var id := _track if roam else available[i]
		var line: Array = Atlas.ROUTES[id]
		var b := _action("Roam" if roam else "Route_"+id,"",Rect2(794,285+i*74,1046,67),_confirm_route.bind(id,roam),false,true)
		var rush := Atlas.rush(id) and not roam
		var split := Atlas.delta(id) and not roam
		var label := "Exploration libre" if roam else String(line[1]) if rush or split else "%02d      %s" % [i+1,line[1]]
		b.accessibility_name = label
		b.accessibility_description = world.intro if roam else line[2]
		_label(label,Rect2(25,0,530,67),27,accent if roam else GOLD if rush else ICE if split else WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,b).add_theme_font_override("font",_bold_font)
		var detail := "%d / 6 relais" % _finds(_zone).size() if roam else "4 signaux libres" if rush else "Delta    /    3 fourches" if split else "%.2f km     •     %d balises" % [Atlas.length_for(id)/1000.0,Array(line[4]).size()-1]
		_label(detail,Rect2(535,0,308,67),23,ICE,false,HORIZONTAL_ALIGNMENT_RIGHT,b)
		if roam:
			_label("SOLO",Rect2(859,0,167,67),23,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER,b)
		else:
			var grade := int(badges.get(id,0))
			for j in 3:
				var dash := ColorRect.new()
				dash.color = GOLD if grade > j else Color("304356")
				_put(dash,Rect2(891+j*38,29,31,9),b)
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
	if roam:
		var records: Dictionary = Dictionary(_profile().get("wind_records",{})).get(_zone,{})
		note.text+="\nCarte › Météo    •    %s    /    %d sur 4"%[MapView.Wind.TYPES[_zone],records.size()]
		map.weather_page=true
		map.car.wind_scores=records
	else:
		map.weather_page=false
	_fit_paragraph(note)
	if not roam and Atlas.delta(id):
		note.text = "%.2f km au plus court. À chaque fourche, visez la porte bleue ou faites le plein sous la porte dorée."%(Atlas.length_for(id)/1000.0)


func _confirm_route(id: String, free: bool) -> void:
	_track = id
	_roam = free
	_land = true
	_mixed = false
	_show("categories")


func _take_escort() -> void:
	_escort=true
	_confirm_route(Atlas.FREIGHT[_zone].start,true)


func _escort_brief() -> void:
	var job: Dictionary = Atlas.FREIGHT[_zone]
	var scores: Dictionary = _profile().get("escorts",{})
	var record:=int(scores.get(_zone,0))
	var medals:=Atlas.escort_tally(scores)
	_title(String(job.name).to_upper(),"04    /    "+String(Atlas.WORLDS[_zone].name).to_upper()+"    /    ESCORTE")
	_image(Art.freighter(_zone),Rect2(80,292,905,597))
	_label("%d / 6 escortes    •    %d / 6 médailles d’or"%[medals.x,medals.y],Rect2(80,914,926,76),29,GOLD)
	var machine:=String(GameDatabase.get_chassis(_craft).name).to_upper()
	_label(machine+"    /    SOLO",Rect2(1040,283,790,56),28,ICE)
	var story := _label(job.end if record else job.brief,Rect2(1040,354,794,154),30,WHITE)
	story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_fit_paragraph(story)
	var copy := _label("Restez %d s dans le sillage orange de chaque cargo. Gardez les gaz pour suivre son allure. Après la liaison, activez le boost pour rejoindre le suivant."%job.link,Rect2(1040,526,794,169),26,ICE)
	copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_fit_paragraph(copy)
	var best := "%.2f s"%(record*0.001) if record else "—"
	_label("OR   /   %d s       •       RECORD   /   %s"%[job.goal,best],Rect2(1040,713,794,58),27,GOLD)
	var pay := "650 CR à l’arrivée    •    500 CR au premier or" if not record else "500 CR au premier or" if record>job.goal*1000 else "Or obtenu    /    Champion du fret"
	_label(pay,Rect2(1040,771,794,58),25,WHITE)
	_initial="Start"
	_action("Start","REJOINDRE LE CONVOI    ›",Rect2(1040,863,794,104),_launch,true)


func _open_book() -> void:
	_track=Book.base(_zone)
	_roam=false
	_land=true
	_mixed=false
	_show("plan")


func _slot_key() -> String:
	return _zone+str(_book_slot)


func _draft() -> String:
	return _drafts.get(_slot_key(),Book.slot(_profile(),_zone,_book_slot))


func _plan() -> void:
	_initial="Slot"+str(_book_slot)
	_label("02    /    ATELIER DE SPÉCIALES    /    "+String(Atlas.WORLDS[_zone].name).to_upper(),Rect2(362,58,1000,80),26,ICE)
	_map_editor=Planner.new()
	_map_editor.name="Planner"
	_put(_map_editor,Rect2(78,159,862,862))
	_label(" TRACÉ LIBRE",Rect2(970,153,867,92),61,WHITE,true)
	_label("4 à 15 points    /    Départ vert    /    Arrivée or",Rect2(988,244,850,52),25,ICE)
	for i in Book.SLOTS:
		var caption: String=["COURT","SINUEUX","LONG"][i]
		var id:=_zone+str(i)
		var saved:=Book.slot(_profile(),_zone,i)
		if saved!=Book.DEFAULTS[_zone][i] or _drafts.get(id,saved)!=saved:
			caption="PERSO"
		_action("Slot"+str(i),"0%d     /     %s"%[i+1,caption],Rect2(988+288*i,310,274,77),_switch_plan.bind(i),i==_book_slot,false,24)
	_reading=_label("",Rect2(988,403,849,64),32,WHITE)
	_note=_label("",Rect2(988,465,851,58),25,GOLD)
	_action("UndoPoint","RETIRER",Rect2(988,542,208,75),_undo_plan,false,false,23)
	_action("Reverse","INVERSER",Rect2(1208,542,201,75),_reverse_plan,false,false,23)
	_action("Clear","VIDER",Rect2(1421,542,174,75),_empty_plan,false,false,23)
	_action("Example","MODÈLE",Rect2(1607,542,230,75),_example_plan,false,false,23)
	_code_edit=LineEdit.new()
	_code_edit.name="RouteCode"
	_code_edit.accessibility_name="Code de partage du parcours"
	_code_edit.placeholder_text=Book.code(_zone,"…")
	_code_edit.max_length=28
	_code_edit.select_all_on_focus=true
	_code_edit.virtual_keyboard_enabled=true
	_code_edit.add_theme_font_size_override("font_size",26)
	_code_edit.add_theme_color_override("font_color",WHITE)
	_code_edit.add_theme_stylebox_override("normal",_style(Color("0b1928"),ICE,2))
	_code_edit.add_theme_stylebox_override("focus",_style(Color.TRANSPARENT,GOLD,4))
	_put(_code_edit,Rect2(988,636,455,79))
	_code_edit.mouse_filter=Control.MOUSE_FILTER_STOP
	_code_edit.text_submitted.connect(_read_plan)
	_action("Import","CHARGER",Rect2(1454,636,187,79),_read_plan,false,false,22)
	_action("Copy","COPIER",Rect2(1653,636,184,79),_copy_plan,false,false,22)
	_action("SaveCard","ENREGISTRER",Rect2(988,736,364,79),_save_plan,false,false,25)
	_saved_reading=_label("",Rect2(1377,736,462,77),23,ICE)
	_action("SpecialSolo","CHRONO    ›",Rect2(988,848,415,112),_race_plan.bind(true),true,false,31)
	_action("SpecialPack","GRILLE DE 8    ›",Rect2(1421,848,416,112),_race_plan.bind(false),false,false,29)
	_label("Records personnels    •    Hors championnat et sans prime",Rect2(988,973,850,55),23,ICE)
	_map_editor.revised.connect(_edit_plan)
	_map_editor.build(_zone,_draft(),_note)


func _switch_plan(slot: int) -> void:
	if _book_slot==slot:
		return
	_book_slot=slot
	_show("plan")


func _edit_plan(path: String) -> void:
	_drafts[_slot_key()]=path
	_code_edit.text=Book.code(_zone,path)
	var valid:=Book.approved(_zone,path)
	var original:=Book.slot(_profile(),_zone,_book_slot)
	var changed:=path!=original
	_reading.text="%02d / 15 points    •    %.2f km"%[path.length(),Book.metres(_zone,path)/1000.0]
	_saved_reading.text="Brouillon    /    non enregistré" if changed else "Modèle d’origine" if original==Book.DEFAULTS[_zone][_book_slot] else "Enregistré sur ce profil"
	var current:=_surface.find_child("Slot"+str(_book_slot),true,false) as Button
	current.text="0%d     /     %s"%[_book_slot+1,"PERSO" if changed or original!=Book.DEFAULTS[_zone][_book_slot] else ["COURT","SINUEUX","LONG"][_book_slot]]
	for id: String in ["SpecialSolo","SpecialPack","SaveCard","Copy","UndoPoint","Clear","Reverse"]:
		var button:=_surface.find_child(id,true,false) as Button
		var off:=not valid
		if id=="SaveCard": off=off or not changed
		if id in ["UndoPoint","Clear","Reverse"]: off=path.length()<(2 if id=="Reverse" else 1)
		if off and button.has_focus():
			current.grab_focus()
		button.disabled=off
		button.add_theme_color_override("font_disabled_color",Color("8ca2b5"))
		button.add_theme_stylebox_override("disabled",_style(Color("071523"),Color("31475a"),2))


func _undo_plan() -> void:
	_map_editor.set_path_text(_draft().left(-1))


func _reverse_plan() -> void:
	_map_editor.set_path_text(_draft().reverse())


func _empty_plan() -> void:
	_map_editor.set_path_text("")
	(_surface.find_child("Pin_M",true,false) as Button).grab_focus()


func _example_plan() -> void:
	_map_editor.set_path_text(Book.DEFAULTS[_zone][_book_slot])


func _read_plan(value: String = "") -> void:
	if value=="": value=_code_edit.text
	var path:=Book.parse(_zone,value)
	if path=="":
		_hint("Code invalide. Région "+Book.code(_zone,"")+" et 4 à 15 points autorisés.")
		return
	_map_editor.set_path_text(path)
	_hint("Code chargé. Enregistrez pour le conserver.")
	(_surface.find_child("SpecialSolo",true,false) as Button).grab_focus()


func _copy_plan() -> void:
	var code:=Book.code(_zone,_draft())
	_code_edit.text=code
	_code_edit.grab_focus()
	_code_edit.select_all()
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(code)
		_hint("Copie du code    /    "+code)
	else:
		_hint("Sélectionnez le code puis copiez-le pour le partager.")


func _save_plan() -> void:
	var value:=_draft()
	if not _save or not _save.save_card(_zone,_book_slot,value):
		_hint("Échec de l’écriture. Votre brouillon reste disponible.")
		return
	_edit_plan(value)
	_hint("Tracé enregistré dans l’emplacement 0%d."%(_book_slot+1))


func _race_plan(solo: bool) -> void:
	if not Book.approved(_zone,_draft()):
		return
	_special=_draft()
	_mode="time_trial" if solo else "quick"
	_mixed=false
	_show("categories")


func _special_brief() -> void:
	var solo:=_mode=="time_trial"
	_title("CONTRE-LA-MONTRE" if solo else "GRILLE DE 8","SPÉCIALE    /    "+String(Atlas.WORLDS[_zone].name).to_upper()+"     /     "+_grid_name())
	var chart:=Book.layout(_zone,_special)
	var map:=MapView.new()
	map.name="SpecialMap"
	_put(map,Rect2(121,276,724,724))
	map.set_chart(chart,false,[])
	map.draw_legend=true
	var id:=Book.key({"track_id":_track,"special":_special,"mode":_mode,"difficulty":_level,"category_chassis_id":_craft,"performance_class_id":_class_for_grid(),"grid_policy":"mixed" if _mixed else "division"},bool(_settings.get("reduced_motion",false)))
	var best:=Book.best(_profile(),id)
	var has_ghost:=Dictionary(_profile().get("special_ghosts",{})).has(id)
	_label(Book.code(_zone,_special),Rect2(948,292,890,76),44,GOLD,true)
	_label("%.2f km     /     %d balises     /     %s"%[chart.length/1000.0,_special.length()-1,String(GameDatabase.get_chassis(_craft).name)],Rect2(956,380,885,64),28,WHITE)
	var tip:=_label("Passez les balises dans l’ordre. Entre deux points, choisissez votre ligne. Les détours dorés rechargent le boost.\n\nSans prime ni insigne. Votre temps reste associé à ce code et à cette catégorie.",Rect2(956,456,885,190),27,ICE)
	tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_fit_paragraph(tip)
	_label("RECORD PERSONNEL      /      "+(_clock(best) if best>0 else "—"),Rect2(956,653,882,60),26,WHITE)
	if solo:
		if has_ghost:
			_action("Ghost","FANTÔME     /     "+("ACTIF" if _show_ghost else "MASQUÉ"),Rect2(956,733,880,81),_toggle_ghost,false,false,27)
		else:
			_label("Terminez pour enregistrer votre fantôme.",Rect2(956,733,878,81),27,GOLD)
	else:
		for i in GameDatabase.DIFFICULTIES.size():
			var difficulty: Dictionary=GameDatabase.DIFFICULTIES[i]
			_action("Level_"+difficulty.id,difficulty.name,Rect2(956+i*298,733,279,81),_select_level.bind(difficulty.id),_level==difficulty.id)
	_initial="Start"
	_action("Start","LANCER LA SPÉCIALE     ›",Rect2(956,854,882,106),_launch,true)
	_note=_label("",Rect2(956,973,882,75),24,UI.RED)


static func waypoint_name(zone: String,index: int) -> String:
	if index>=30: return MapView.Wind.WELLS[zone][index-30][1]
	if index>=26: return Atlas.WORLDS[Gates.destination(zone,index-26)].name
	if index>=18: return Atlas.SKYWAYS[zone][index-18][4]
	if index>=12: return Atlas.FLIGHTS[zone][index-12][1]
	return Atlas.WORLDS[zone].sites[index][1]


var _presets: Dictionary = {}
var _draft_bearing := ""


## A shared link is only an invitation. No slot is written and no race is
## launched until the player confirms on the existing local screens.
func _atlas_link(link: String) -> bool:
	if link.is_empty() or link.length()>48: return false
	for world: String in Gates.CIRCUIT:
		if link.to_upper().begins_with(Book.code(world,"")):
			var path:=Book.parse(world,link)
			if not Book.approved(world,path): return false
			_zone=world
			for i in Book.SLOTS:
				var own:=Book.slot(_profile(),world,i)
				if own==path:
					_book_slot=i
					break
				if own==Book.DEFAULTS[world][i]: _book_slot=i
			_drafts[_slot_key()]=path
			_open_book()
			_hint("Tracé reçu. Enregistrez pour le conserver.")
			return true
	var fields:=link.split(".")
	if fields.size()<2 or fields.size()>3: return false
	var action:=fields[0]
	var key:=fields[1]
	var value:=fields[2] if fields.size()==3 else ""
	if action=="race" and key in Atlas.ROUTES:
		if fields.size()==3:
			if not Atlas.bearing_valid(key,value): return false
			_presets[key]=value
		_zone=Atlas.ROUTES[key][0]
		_confirm_route(key,false)
		return true
	if action=="raid" and key in Atlas.RAIDS and fields.size()==2:
		_raid=key
		_show("raids")
		return true
	if key not in Gates.CIRCUIT: return false
	if action=="mail" and not Atlas.mail_item(key,value).is_empty():
		_zone=key
		_track=Book.base(key)
		_take_dispatch(value)
		return true
	if action=="free":
		var destination:=-1
		if fields.size()==3:
			if not value.is_valid_int() or value.length()>2: return false
			destination=int(value)
			if not Atlas.waypoint_allowed(destination): return false
			_visit=destination
		_zone=key
		_entry=destination if destination>=0 and destination<6 else 0
		_confirm_route(Book.base(key),true)
		return true
	if fields.size()!=2 or action not in ["guide","ship","story","wild"]: return false
	_zone=key
	_track=Book.base(key)
	match action:
		"guide": _select_world(key)
		"ship": _take_escort()
		"wild": _page_species(Gates.CIRCUIT.find(key))
		"story": _plate_index(Gates.CIRCUIT.find(key))
	return true


func _open_bearings() -> void:
	_draft_bearing=_presets.get(_track,"")
	_show("bearings")


func _preview_bearings() -> void:
	var is_rush:=Atlas.rush(_track)
	var value:=_draft_bearing if _draft_bearing!="" else "ABCD" if is_rush else "BBB"
	var map:=MapView.new()
	_put(map,Rect2(78,159,862,862))
	map.set_chart(MapView.Course.new(_track),false,[])
	map.bearing=value
	map.draw_legend=true
	if is_rush:
		for i in 4: map.itinerary.append(value.unicode_at(i)-64)
		map.itinerary.append(5)
		map.car={"rush_target":map.itinerary[0]}
	var heading:=String(Atlas.ROUTES[_track][1])
	_label("05    /    NAVIGATION",Rect2(362,58,760,80),27,ICE)
	_label(" "+("SIGNAL PAR SIGNAL" if is_rush else "LES TROIS FOURCHES"),Rect2(962,165,886,95),55,WHITE,true)
	_label(heading,Rect2(989,257,852,54),31,Color(Atlas.WORLDS[_zone].accent))
	var metres:=Atlas.bearing_metres(_track,value)
	_label("%.2f KM     /     %s"%[metres*0.001,"AUTOMATIQUE" if _draft_bearing=="" else "   ›   ".join(value.split(""))],Rect2(988,321,849,74),32,GOLD)
	var words:="Touchez un signal pour le placer en tête de liste. Seul le guidage change. Chaque signal reste libre." if is_rush else "Choisissez votre ligne à chaque fourche. Les deux portes restent ouvertes. Votre passage fait foi."
	var note:=_label(words,Rect2(989,408,838,121),25,ICE)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_fit_paragraph(note)
	if is_rush:
		for i in 4:
			var letter:String="ABCD"[i]
			var rank:=value.find(letter)+1
			var key:=_action("Signal"+letter,"%s    /    N° %d"%[letter,rank],Rect2(988+214*i,537,201,101),_change_bearing.bind(i),rank==1,false,25)
			key.accessibility_name="Placer le signal "+letter+" en tête. Position "+str(rank)
		_action("ReverseOrder","INVERSER",Rect2(988,660,342,83),_flip_order,false,false,24)
		_action("Shortest","AU PLUS COURT",Rect2(1346,660,492,83),_short_order,false,false,24)
		_initial="SignalA"
	else:
		for i in 3:
			var gold:=value[i]=="O"
			var extra:=Atlas.detour(_track,i*3+2)
			var label:="0%d    /    "%(i+1)+("OR      +%d m     /     RECHARGE"%roundi(extra) if gold else "BLEUE     /     VOIE COURTE")
			_action("Fork"+str(i),label,Rect2(988,525+79*i,850,69),_change_bearing.bind(i),gold,false,25)
		_initial="Fork0"
	_label("Distances entre balises, hors relief et évitements.",Rect2(988,777,854,67),24,ICE)
	_action("AutoLine","AUTO",Rect2(988,867,244,105),_auto_order,false,false,28)
	_action("ApplyLine","VALIDER     ›",Rect2(1248,867,590,105),_apply_order,true,false,30)


func _change_bearing(index:int) -> void:
	if Atlas.rush(_track):
		var letter:String="ABCD"[index]
		var current:=_draft_bearing if _draft_bearing!="" else "ABCD"
		_draft_bearing=letter+current.replace(letter,"")
		_show("bearings","Signal"+letter)
	else:
		if _draft_bearing=="": _draft_bearing="BBB"
		_draft_bearing[index]="B" if _draft_bearing[index]=="O" else "O"
		_show("bearings","Fork"+str(index))


func _flip_order() -> void:
	_draft_bearing=(_draft_bearing if _draft_bearing!="" else "ABCD").reverse()
	_show("bearings","ReverseOrder")


func _short_order() -> void:
	var chart:=MapView.Course.new(_track)
	var best:=MapView.Rush.best_order(chart)
	_draft_bearing=""
	for i: int in best:
		if i<5: _draft_bearing+="ABCD"[i-1]
	_show("bearings","Shortest")


func _auto_order() -> void:
	_draft_bearing=""
	_show("bearings","AutoLine")


func _apply_order() -> void:
	_presets[_track]=_draft_bearing
	_show("brief","Start")


func _rally_brief() -> void:
	if not _special.is_empty():
		_special_brief()
		return
	if _escort:
		_escort_brief()
		return
	var track := GameDatabase.get_track(_track)
	var world: Dictionary = Atlas.WORLDS[_zone]
	var slots := Array(Atlas.ROUTES[_track][4]).size()-1
	_title("OBSERVATION" if _watching else "EXPLORATION LIBRE" if _roam else String(track.name).to_upper(),"04    /    "+String(world.name).to_upper()+"     /     "+_grid_name())
	_image(Art.species(_zone) if _watching else Art.picture(&"tracks",_track),Rect2(80,292,930,499)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_label(world.surface,Rect2(80,818,931,66),31,Color(world.accent))
	var weather := preload("res://scripts/visual/weather_front.gd").new(world.climate,"quick",false)
	weather.advance(8.5)
	_label("PRÉVISION     /     "+weather.traction_label(),Rect2(80,897,940,66),25,WHITE)
	var machine := String(GameDatabase.get_chassis(_craft).name).to_upper()
	_label(machine + ("   •   SOLO" if _roam else "    /    8 PILOTES"),Rect2(1060,291,782,67),30,GOLD)
	var text := "Trouvez les six relais dorés pour gagner la peinture %s. Visez les sauts violets et les voies hautes roses.\n\n%s pour cibler le relais suivant ou lancer la course dans un départ vert." % [world.beacon,Bindings.prompt(_settings.get("bindings",{}),"item")] if _roam else "Passez les %d balises cyan dans l’ordre. Or pour le boost, violet pour sauter dès 87 km/h. Les voies roses rechargent le réacteur en sortie.\n\n%.2f km    /    Record    %s" % [slots,Atlas.length_for(_track)/1000.0,_record(_track,"quick")]
	var rush := not _roam and Atlas.rush(_track)
	var split := not _roam and Atlas.delta(_track)
	var preset:=String(_presets.get(_track,"")) if split or rush else ""
	if split:
		text = "Trois fourches, huit chemins. Visez une porte au choix à chaque séparation. La bleue est plus proche. La dorée recharge le boost et refroidit le réacteur."
	if rush:
		text = "Prenez les quatre signaux dans l’ordre de votre choix. Le dernier ouvre l’arrivée verte. Guidage    /    %s ou Cible." % Bindings.prompt(_settings.get("bindings",{}),"item")
	if split or rush:
		var distance:="%.2f km min."%[Atlas.length_for(_track)*0.001] if split else "Ordre libre"
		if preset!="": distance="%.2f km sur ce tracé"%[Atlas.bearing_metres(_track,preset)*0.001]
		text+="\n\n%s    /    Record    %s"%[distance,_record(_track,"quick")]
	var order := Atlas.mail_item(_zone,_mail)
	if not order.is_empty():
		text = "%s    /    %s\nSuivez le faisceau vert pâle. Au sol, passez à moins de %d m du relais.\n\nSceau    /    %s"%[order.client,order.cargo,Atlas.RELAY_RANGE,Atlas.seal(order)]
	if _tracing:
		text="Rejoignez le relais « %s » puis visez le triangle cyan vers %s. Sous la porte, utilisez %s ou Passer et confirmez la traversée.\n\nLes deux indices sont sauvegardés séparément."%[world.sites[Gates.STORYLINE[_zone][0]][1],Atlas.WORLDS[Gates.destination(_zone,0)].name,Bindings.prompt(_settings.get("bindings",{}),"item")]
	if _watching:
		text = "Rejoignez « %s ». À moins de %d m, ouvrez le studio photo depuis la pause.\n\nChoisissez Faune, réglez la lumière et appuyez sur Carnet."%[Survey.title(_zone),Survey.DISTANCE]
	var copy := _label(text,Rect2(1060,382,779,271),27)
	copy.name="FrontierBrief"
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_fit_paragraph(copy)
	if split or rush:
		var subtitle:="AUTO" if preset=="" else "   ›   ".join(preset.split(""))
		_action("Bearing","NAVIGATION    /    "+subtitle+"     ›",Rect2(80,968,931,87),_open_bearings,false,false,27)
	if _roam:
		var goal := "CIBLE   /   "+waypoint_name(_zone,_visit).to_upper() if Atlas.waypoint_allowed(_visit) else "FREIN MAINTENU   /   MARCHE ARRIÈRE"
		if _watching:
			goal=String(Survey.SITES[_zone][1]).to_upper()+"    /    "+String(Survey.ADVICE[Survey.SITES[_zone][2]]).to_upper()
		if _tracing:
			goal=String(Gates.STORYLINE[_zone][1]).to_upper()+"     /     "+String(Gates.STORYLINE[_zone][2])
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
	_action("Start","PRENDRE LA MISSION    ›" if _mail!="" else "PARTIR EXPLORER    ›" if _roam else "LANCER LA RUÉE    ›" if rush else "LANCER LE DELTA    ›" if split else "LANCER LE SPRINT    ›",Rect2(1060,854,780,106),_launch,true)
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
	_layout = 0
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
		var board := mode if _history_layout==0 else "%s/v%d"%[mode,_history_layout]
		seconds = float(Dictionary(Dictionary(_profile().get("records", {})).get(id, {})).get(board, 0.0))
	if seconds <= 0.0:
		return "—"
	return _clock(seconds)


func _clock(seconds: float) -> String:
	var ms := roundi(seconds * 1000)
	return "%02d:%02d.%03d" % [floori(ms / 60000.0), floori(ms / 1000.0) % 60, ms % 1000]

func _tracks() -> void:
	_title("MONDE   /   4 TRACÉS" if _has_layouts() else "CIRCUIT", "03    /    " + String(MODES[_mode][0]).to_upper() + "    /    " + _grid_name())
	_initial = "Track_" + _track
	_note = _label("", Rect2(80, 938, 1760, 96), 27, ICE, false, HORIZONTAL_ALIGNMENT_CENTER)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in GameDatabase.TRACKS.size():
		var entry: Dictionary = GameDatabase.TRACKS[i]
		var key := String(entry.id)
		var summary := "%s    /    %s    /    Difficulté %d sur 5    /    Record  %s" % [entry.region, "   •   ".join(entry.tags), entry.difficulty, _record(key, _mode)]
		if _has_layouts(): summary = "%s    /    Principal    •    Court    •    Endurance    •    Technique" % entry.region
		_card("Track_" + key, entry.name, Art.picture(&"tracks", key), Rect2(80 + i % 4 * 446, 285 + floori(i / 4.0) * 332, 420, 308), _choose_track.bind(key), summary, 231)

func _grid_name() -> String:
	if _mixed: return "OPEN"
	return String(GameDatabase.get_race_category_for_chassis(_craft).get("name", "")).to_upper()

func _has_layouts() -> bool:
	return _mode in ["quick","time_trial"] and not _land and _track in Variants.ROUTES


func _choose_track(id: String) -> void:
	if _track!=id: _layout = 0
	_track = id
	_show("layouts" if _has_layouts() else "brief")


func _route_index() -> int:
	if _page=="history": return _history_layout
	return _layout if _has_layouts() and _page not in ["tracks","categories"] else 0


func _layouts() -> void:
	var planet := GameDatabase.get_track(_track)
	_title(String(planet.region).to_upper(), "04    /    TRACÉ    /    "+String(MODES[_mode][0]).to_upper())
	var art := ColorRect.new()
	art.color=Color("071220d8")
	_put(art,Rect2(80,292,1008,652))
	var map := LayoutChart.new()
	map.name="Survey"
	_put(map,Rect2(80,292,1008,652))
	var record := _label("",Rect2(85,954,1005,72),27,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER)
	var choice := _label("",Rect2(1112,816,728,102),24,ICE)
	choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in Variants.TITLES.size():
		var entry := Variants.spec(_track,i)
		var title := String(Variants.TITLES[i])
		var card := _action("Layout_"+str(i),"",Rect2(1118,292+i*131,722,116),_pick_layout.bind(i),false,true)
		var icon := _image(Art.picture(&"tracks",_track), Rect2(7,7,130,102),card)
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		icon.modulate=Color("8190ad")
		var n := _label("0"+str(i+1),Rect2(10,9,121,99),49,WHITE,true,HORIZONTAL_ALIGNMENT_CENTER,card)
		n.add_theme_color_override("font_shadow_color",INK)
		n.add_theme_constant_override("shadow_offset_x",3)
		n.add_theme_constant_override("shadow_offset_y",3)
		var desc := "%s    /    %s    /    %d sur 5"%[title,entry.tags[2],entry.difficulty]
		_label(entry.name,Rect2(165,7,539,54),31,WHITE,false,HORIZONTAL_ALIGNMENT_LEFT,card)
		_label(desc,Rect2(165,60,539,46),24,ICE,false,HORIZONTAL_ALIGNMENT_LEFT,card)
		card.accessibility_name = title+" • "+String(entry.name)
		card.accessibility_description=desc
		card.focus_entered.connect(_preview_layout.bind(i,map,record,choice))
		if not DisplayServer.is_touchscreen_available():
			card.mouse_entered.connect(_preview_layout.bind(i,map,record,choice))
			card.mouse_exited.connect(_focus_layout.bind(map,record,choice))
	_action("SelectLayout","AVANT-COURSE    ›",Rect2(1118,929,722,95),_show.bind("brief"),true)
	_initial = "Layout_"+str(_layout)
	_preview_layout(_layout,map,record,choice)


func _focus_layout(map: LayoutChart, record: Label, choice: Label) -> void:
	if _page!="layouts" or not map.is_inside_tree(): return
	var target := get_viewport().gui_get_focus_owner()
	if target and String(target.name).begins_with("Layout_"):
		_preview_layout(int(String(target.name).get_slice("_",1)),map,record,choice)


func _preview_layout(index: int, map: LayoutChart, record: Label, choice: Label) -> void:
	if _page!="layouts" or not map.is_inside_tree(): return
	if index==_layout and map.length>0: return
	_layout=index
	var track := Variants.spec(_track,index)
	map.survey(track,_mode=="time_trial",_settings)
	var record_label := _record(_track,_mode)
	record.text = "%s    /    %d tours    /    Record   %s"%[track.name,track.default_laps,record_label]
	choice.text = [
		"La ligne de départ de la ligue. Comparez vos temps avec les autres tracés du même monde.",
		"Une traversée intérieure. Gardez du boost pour la sortie du pont.",
		"Un détour par la périphérie. Économisez vos réserves pour la dernière relance.",
		"Des virages rapprochés. Placez la machine avant d’accélérer à la sortie.",
	][index]
	for i in 4:
		var b := _surface.get_node("Layout_"+str(i)) as Button
		b.add_theme_stylebox_override("normal",_style(Color("18384e") if i==index else Color("0b1928ee"),ICE if i==index else Color("374757"),4 if i==index else 2))
		(b.get_child(0) as TextureRect).modulate=Color.WHITE if i==index else Color("8190ad")


func _pick_layout(index: int) -> void:
	_layout=index
	_show("brief")


func _key_for(id: String, mode: String) -> String:
	var track := GameDatabase.get_track(id)
	var rules := "open_mixed" if _mixed else "division_locked"
	return Echo.bracket({"track_id": id, "mode": mode, "variant":_route_index(), "category_chassis_id": _craft,
		"ruleset_id": rules, "performance_class_id":_class_for_grid(), "drive_damage": not _land and _drive_damage and DriveCondition.allowed(mode),
		"laps": track.get("default_laps", 3)}, _profile()) + (Atlas.timing_suffix(id) if _land else "")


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
	var track := Variants.spec(_track,_route_index())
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
		copy += "\nRecord personnel    " + _record(_track, _mode)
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
	if not gp:
		_fit_paragraph(info)
	if _mode != "time_trial" and not _resume:
		_label(_reward_heading(), Rect2(1060, 667, 780, 52), 25, ICE)
		for i in GameDatabase.DIFFICULTIES.size():
			var difficulty: Dictionary = GameDatabase.DIFFICULTIES[i]
			_action("Level_" + difficulty.id, difficulty.name, Rect2(1060 + i * 266, 729, 248, 84), _select_level.bind(difficulty.id), _level == difficulty.id)
	elif _resume:
		_label(_reward_heading(),Rect2(1060,660,780,52),25,GOLD)
		_label("Grille et points conservés   /   " + String(GameDatabase.get_difficulty(_active().difficulty).name), Rect2(1060, 730, 780, 80), 30, ICE)
	else:
		info.add_theme_font_size_override(&"font_size", _font_size(25))
		info.size.y = 191.0
		var payout := Purse.quote(_track, _craft, track.default_laps, _mode, _level,1,_route_index())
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

func _fit_paragraph(label: Label) -> void:
	var font := label.get_theme_font("font")
	var pixels := label.get_theme_font_size("font_size")
	while pixels>22 and font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,label.size.x-5,pixels).y>label.size.y-6:
		pixels-=1
	label.add_theme_font_size_override("font_size",pixels)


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
	var request := {
		"mode": _mode, "track_id": _track, "variant":_route_index(), "category_chassis_id": _craft,
		"show_ghost": _show_ghost,
		"performance_class_id":_class_for_grid(),
		"roam": _land and _roam,
		"visit": _visit if _land and _roam else -1,
		"mail": _mail if _land and _roam else "",
		"escort": _zone if _land and _roam and _escort else "",
		"chapter": _zone if _land and _roam and _tracing else "",
		"observation": _zone if _land and _roam and _watching else "",
		"drive_damage": _drive_damage,
		"division_id": GameDatabase.get_chassis(_craft).get("division_id", "command"),
		"difficulty": _level, "grid_policy": "mixed" if _mixed else "division",
		"championship_id": _cup, "new_championship": not _resume,
	}
	if _land and not _roam and _raid=="" and _mode=="quick" and Atlas.bearing_valid(_track,_presets.get(_track)):
		request["bearing"]=_presets[_track]
	if not _special.is_empty():
		for field: String in ["chapter","escort","visit","mail","championship_id","new_championship"]:
			request.erase(field)
		request["special"]=_special
		request["book_slot"]=_book_slot
	var config:=_session.configure(request)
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
		var pitch := _label(intro, Rect2(22, 399, 524, 161), 25, WHITE, false, HORIZONTAL_ALIGNMENT_CENTER, card)
		pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_fit_paragraph(pitch)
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

func _history_tab(index: int) -> void:
	_history_layout = index
	_show("history","History_"+str(index))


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
	_label("CHRONO    /    TOUTES CLASSES", Rect2(952, 187, 891, 70), 28, ICE)
	for i in 4:
		_action("History_"+str(i),Variants.TITLES[i],Rect2(952+i*225,291,211,85),_history_tab.bind(i),i==_history_layout,false,23)
	for i in GameDatabase.TRACKS.size():
		var track := Variants.spec(GameDatabase.TRACKS[i].id,_history_layout)
		var y := 404 + i * 72
		_label(track.name, Rect2(952, y, 535, 61), 26)
		_label(_record(track.id, "time_trial"), Rect2(1490, y, 340, 61), 31, GOLD, false, HORIZONTAL_ALIGNMENT_RIGHT)
	_initial = "Back"


# Only the Web shell owns the offline copy. No pilot file is accessed by
# the service worker. Poll while this screen is visible, never in a race.
func _offline() -> void:
	_label(" HORS LIGNE",Rect2(356,42,970,98),52,WHITE,true)
	_image(OUTLANDS,Rect2(80,198,823,469)).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_label("TERRES LIBRES",Rect2(80,700,822,93),54,GOLD,true)
	_label("6 territoires    /    36 épreuves    /    12 raids",Rect2(80,810,814,68),30,ICE)
	var status := _label("",Rect2(984,192,847,124),34,GOLD)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var help := _label("Installez le jeu complet sur ce navigateur. Sans réseau, rouvrez la même adresse pour jouer.\n\nPrévoyez 100 Mo libres. Le retrait conserve votre progression. Le navigateur peut effacer la copie par manque de place.",Rect2(984,320,849,326),29,WHITE)
	help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var bridge := JavaScriptBridge.get_interface("frontierCopy") if OS.has_feature("web") else null
	if bridge and bool(bridge.get("portable")):
		help.text="Conservez ce fichier HTML pour rejouer. Les sauvegardes sont stockées dans le profil du navigateur. Gardez le même emplacement et le même navigateur pour retrouver votre pilote."
		status.text="Édition autonome    /    Déjà disponible hors ligne"
		_initial="Back"
		return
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
	_label(" OPTIONS", Rect2(360, 43, 435, 96), 49, WHITE, true)
	_action("FrameReport","FLUIDITÉ   ›",Rect2(820,52,450,86),_show.bind("fluidity"),false,false,29)
	_label("QUALITÉ 3D", Rect2(80, 175, 320, 115), 38, ICE, true)
	var modes := {"auto": "Auto", "eco": "Éco", "balanced": "Équilibré", "ultra": "Ultra"}
	var descriptions := {
		"auto": "La 3D s’adapte au garage, à pied et en course. Les instruments restent nets.",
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
	_action("Controls", "COMMANDES     ›", Rect2(1010, 780, 424, 110), _edit_controls, true)
	var radio:="Oui" if _settings.get("engineer", true) else "Non"
	_action("engineer","Radio équipe  /  "+radio,Rect2(1450,780,390,110),_toggle.bind("engineer"),false,false,29)
	var lighting := "Dynamiques" if _settings.get("dynamic_shadows", not OS.has_feature("web")) else "De contact"
	_action("dynamic_shadows", "Ombres en piste    /    " + lighting, Rect2(80, 910, 815, 110), _toggle.bind("dynamic_shadows"), false, false, 32)
	var phase_names := {"cycle": "Cycle", "day": "Jour", "sunset": "Couchant", "night": "Nuit"}
	var phase := String(_settings.get("sun_phase", "cycle"))
	_action("sun_phase", "Soleil    /    " + phase_names[phase], Rect2(1010, 910, 424, 110), _toggle.bind("sun_phase"), false, false, 29)
	var voice := "Oui" if _settings.get("tv_voice", false) else "Non"
	var toggle := _action("tv_voice", "Voix TV + radio / " + voice, Rect2(1450, 910, 390, 110), _toggle.bind("tv_voice"), false, false, 29)
	toggle.tooltip_text = "Voix française de l’appareil pour la TV et la radio, si disponible."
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
	_twin_touch = bool(_settings.get("twin_touch",false))
	_pad = false
	_show("controls")


func _controls() -> void:
	_listening = ""
	_title("COMMANDES", "OPTIONS    /    PILOTAGE")
	for pad: bool in [false,true]:
		_action("Pad" if pad else "Keys", "MANETTE" if pad else "CLAVIER",
			Rect2(829 + int(pad)*289,170,276,86), _device.bind(pad), pad==_pad)
	_action("DefaultControls","RÉTABLIR LA MANETTE" if _pad else "RÉTABLIR LE CLAVIER",Rect2(1407,170,432,86),_reset_device,false,false,24)
	var twin := "POD TACTILE    /    DEUX RÉACTEURS" if _twin_touch else "POD TACTILE    /    CLASSIQUE"
	_action("TwinTouch",twin,Rect2(1230,268,609,61),_toggle_twin,_twin_touch,false,24)
	_label("Chaque pouce dose son réacteur. Appuyez des deux côtés pour filer droit." if _twin_touch else "Choisissez une commande à modifier. Les deux réacteurs sont propres au Pod.",Rect2(86,263,1134,72),25,ICE).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var saved: Dictionary = _settings.get("bindings",{})
	var i := 0
	for id: String in Bindings.LABELS:
		var col := 0 if i<7 else 1
		var point := Vector2(80+902*col,344+(i%7)*78)
		var changed := Bindings.codes(saved,id,_pad)!=Bindings.codes(_binding_plan,id,_pad)
		_label(Bindings.LABELS[id],Rect2(point+Vector2(7,0),Vector2(413,68)),26,GOLD if changed else WHITE)
		var text := Bindings.label(_binding_plan,id,_pad,true)
		var b := _action("Bind_"+id,text,Rect2(point+Vector2(422,0),Vector2(435,68)),_listen.bind(id),false,false,26)
		b.accessibility_name = Bindings.LABELS[id]+", "+text
		i += 1
	_note = _label("Échap et Start ouvrent toujours la pause. Retour annule les modifications.",Rect2(85,903,1210,132),27,ICE)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action("ApplyControls","ENREGISTRER",Rect2(1330,917,507,102),_commit_controls,true)
	_initial = "Bind_accelerate"


func _toggle_twin() -> void:
	_twin_touch = not _twin_touch
	_show("controls","TwinTouch")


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
	if _save and _save.update_settings({"bindings":_binding_plan,"twin_touch":_twin_touch}):
		Bindings.install(_binding_plan)
		_show("options","Controls")
	else:
		_note.add_theme_color_override("font_color",UI.RED)
		_hint("Échec de l’écriture. Vos anciennes commandes restent actives.")


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and _page=="licences" and event.is_pressed() and not event.is_echo():
		var tab_key := event as InputEventKey
		var pad_key := event as InputEventJoypadButton
		var direction := 0
		var focused := get_viewport().gui_get_focus_owner()
		var list := focused and String(focused.name).begins_with("Pilot")
		if pad_key and pad_key.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			direction = -1 if pad_key.button_index==JOY_BUTTON_LEFT_SHOULDER else 1
		elif tab_key and tab_key.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
			direction = -1 if tab_key.keycode==KEY_PAGEUP else 1
		elif list and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
			direction = -1 if event.is_action_pressed("ui_left") else 1
		if direction!=0:
			get_viewport().set_input_as_handled()
			var photo := _surface.get_node("Licence") as Licence
			_browse(int(photo.current/6)+direction)
			return
	if is_visible_in_tree() and _page in ["home","showroom"] and event.is_pressed() and not event.is_echo():
		var key_event := event as InputEventKey
		var joy_event := event as InputEventJoypadButton
		if _viewer and ((key_event and key_event.keycode==KEY_T) or (joy_event and joy_event.button_index==JOY_BUTTON_X)):
			get_viewport().set_input_as_handled()
			_viewer.run_test()
			return
		if (key_event and key_event.keycode==KEY_I) or (joy_event and joy_event.button_index==JOY_BUTTON_Y):
			get_viewport().set_input_as_handled()
			if _page=="home": _show("showroom")
			else: _back()
			return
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

func _fluidity() -> void:
	_label(" FLUIDITÉ",Rect2(360,43,930,96),49,WHITE,true)
	_label("Session en cours   /   Jusqu’à 240 images par activité",Rect2(86,155,1720,62),31,WHITE)
	var titles := ["ACTIVITÉ","QUALITÉ 3D","IMAGES","IMAGES/S","MÉDIANE","P95","> 33 ms","DURÉE"]
	var x := [110,412,721,890,1080,1270,1450,1600,1816]
	for j in titles.size():
		_label(titles[j],Rect2(x[j],222,x[j+1]-x[j]-8,48),21,ICE)
	var names := ["Atelier","À pied","Ville en course","Ligue","Atlas","Inspection 3D"]
	var tiers := ["Éco","Équilibré","Ultra"]
	var worst := 0.0
	var slow := -1
	var lower := -1
	var count := 0
	for i in FrameBudget.CONTEXTS.size():
		var y := 279+83*i
		var row := ColorRect.new()
		row.color = Color("11181bf2") if i%2==0 else Color("21292bef")
		_put(row,Rect2(80,y,1755,77))
		_label(names[i],Rect2(110,y,295,77),28,WHITE)
		var report := frame_report.report(FrameBudget.CONTEXTS[i]) if frame_report else {}
		if report.is_empty():
			_label("En attente d’une partie",Rect2(412,y,810,77),25,Color("abc3d2"))
			continue
		var p95 := float(report.p95_ms)
		var enough := int(report.frames)>=60
		var tint := WHITE if not enough else GOLD if p95>33.34 else ICE
		if enough and p95>worst:
			worst = p95
			slow = i
			lower = int(report.high)
		count += int(report.frames)
		var setting: String = tiers[report.low]
		if report.low!=report.high: setting += " – "+String(tiers[report.high])
		var text := [setting,str(report.frames),"%.1f"%report.fps,"%.1f ms"%report.median_ms,"%.1f ms"%p95,str(report.over_33)]
		for j in text.size():
			_label(String(text[j]).replace(".",","),Rect2(x[j+1],y,x[j+2]-x[j+1]-8,77),23 if j==0 else 26,tint if j==4 else WHITE)
		var strip := FrameStrip.new()
		strip.samples = report.trace
		strip.ink = tint
		_put(strip,Rect2(1600,y+9,204,59))
	_label("P95 couvre 95 % des images. Le compteur indique combien dépassent 33,3 ms.",Rect2(86,794,1750,64),27,ICE)
	var note := "Le conseil apparaît après 60 images dans une activité."
	if slow>=0:
		if worst<=16.7: note = "95 % des images tiennent en 16,7 ms dans chaque activité évaluée."
		elif worst<=33.34: note = "95 % des images tiennent en 33,3 ms dans chaque activité évaluée."
		elif lower==0: note = "%s   /   Déjà en Éco. Ferme les autres applications et refais un essai."%names[slow]
		else: note = "%s   /   Essaie le réglage Éco puis compare sur le même trajet."%names[slow]
	_label(note,Rect2(86,877,1270,85),26,WHITE)
	if count>0:
		_action("ResetFrames","EFFACER LES MESURES",Rect2(1360,878,475,88),_reset_report,false,false,24)
	_label("Les mesures sont locales. Un changement de qualité démarre une nouvelle série.",Rect2(86,970,1750,66),23,Color("b8cedc"))
	_initial = "Back"

func _reset_report() -> void:
	frame_report.clear_report()
	_show("fluidity")
