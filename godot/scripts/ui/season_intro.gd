extends Control
class_name SeasonIntroScreen

signal completed(mark_seen: bool)

const ThemeFactory = preload("res://scripts/ui/ui_theme.gd")

const Entry := preload("res://scripts/ui/stand_entry.gd")
const Art := preload("res://scripts/ui/league_art.gd")
const HANGAR := preload("res://assets/stand/avant-grille.png")
const STEEL := Color("bdcbd3")

const CHAPTERS: Array[Dictionary] = [
	{
		"stage": "PROLOGUE     /     LES PORTES DU NEXUS",
		"heading": "LA COURONNE\nDES HUIT MONDES",
		"narrative": "Les Portes du Nexus relient huit mondes à travers trois galaxies. Une fois par cycle, elles s’ouvrent aux meilleurs pilotes de la Ligue.",
		"role": "HUIT CIRCUITS. CINQ DIVISIONS. UN SEUL GRAND OPEN.",
	},
	{
		"stage": "DOSSIER RIVAL     /     MERIDIAN APEX",
		"heading": "MARA VEX\nVISE LE TRIPLÉ",
		"narrative": "Mara Vex a déjà remporté deux Couronnes. Si elle gagne encore, son écurie pourra imposer le même châssis à tous les pilotes de la Ligue.",
		"role": "DIX CYCLES D’EXCLUSIVITÉ POUR MERIDIAN APEX.",
	},
	{
		"stage": "LICENCE OUVERTE     /     HANGAR 08",
		"heading": "À VOUS DE\nDÉFIER VEX",
		"narrative": "Le Hangar 08, dernière écurie à licence ouverte, vous confie sa seule place. Construisez votre machine, remportez une Coupe et traversez les huit mondes.",
		"role": "LA COURONNE SE JOUERA SUR CIRCUIT ZERO.",
	},
]

@onready var skip_button: Entry = %SkipButton
@onready var continue_button: Entry = %ContinueButton
@onready var artwork: TextureRect = $CeremonialArtwork
@onready var rival: TextureRect = $Rival
@onready var shade: ShaderMaterial = ($Atmosphere as ColorRect).material
@onready var canvas: Control = $Lines
@onready var story: VBoxContainer = $Story

var _chapter_index := 0
var _finished := false
var _duration := 0.0
var _transition: Tween
var _pad_target: Button


func _ready() -> void:
	var settings := _settings()
	var large := bool(settings.get("large_text", false))
	var contrast := bool(settings.get("high_contrast", false))
	_duration = ThemeFactory.motion_duration(settings, 0.32)
	shade.set_shader_parameter("contrast", contrast)
	canvas.draw.connect(_draw_marks)
	_style($Transmission, 32 if large else 27, Entry.WHITE)
	_style($ProgressValue, 38 if large else 32, Entry.WHITE, true)
	_style($Story/StageLabel, 37 if large else 31, Entry.WARM)
	_style($Story/Heading, 116 if large else 104, Entry.WHITE, true)
	_style($Story/Narrative, 42 if large else 36, Entry.WHITE)
	_style($Story/RoleLabel, 34 if large else 29, Entry.WARM, true)
	_style($Hint, 32 if large else 27, Color.WHITE if contrast else STEEL)
	skip_button.equip("SkipButton", "PASSER", "quit", 0, settings, true)
	continue_button.equip("ContinueButton", "CONTINUER", "race", 1, settings, true)
	skip_button.pressed.connect(_finish.bind(true))
	continue_button.pressed.connect(_advance)
	ThemeFactory.connect_focus_chain([skip_button, continue_button], true)
	_show_chapter(0, false)
	continue_button.call_deferred(&"grab_focus")


func _style(label: Label, pixels: int, color: Color, italic := false) -> void:
	label.add_theme_font_override(&"font", Entry.SPEED if italic else Entry.TYPE)
	label.add_theme_font_size_override(&"font_size", pixels)
	label.add_theme_color_override(&"font_color", color)


func _draw_marks() -> void:
	var line := Color(Entry.WHITE, 0.34)
	canvas.draw_line(Vector2(388, 54), Vector2(388, 104), line, 2)
	for y: int in [146, 926]:
		canvas.draw_line(Vector2(96, y), Vector2(1824, y), line, 2)
	for i in CHAPTERS.size():
		var ink := Entry.WARM if i <= _chapter_index else line
		canvas.draw_rect(Rect2(96 + i * 91, 143, 82, 6), ink)


func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	# Continue uses the focused Button release. Handling ui_accept on key-down
	# would leak its key-up into MainMenu and immediately launch Quick Race.
	var pad := event as InputEventJoypadButton
	if event.is_action_pressed(&"ui_cancel") or (pad and pad.pressed and pad.button_index == JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		_finish(true)
	elif pad and pad.button_index == JOY_BUTTON_A:
		# Some platforms bind only Enter and Space to ui_accept. Honour the
		# same press/release semantics as the focused native button.
		get_viewport().set_input_as_handled()
		if pad.pressed:
			_pad_target = skip_button if skip_button.has_focus() else continue_button
		elif _pad_target:
			var target := _pad_target
			_pad_target = null
			if target.has_focus():
				target.pressed.emit()


func complete_now(mark_seen: bool = true) -> void:
	## Public seam used by automated flow verification and accessibility tools.
	_finish(mark_seen)


func _advance() -> void:
	if _chapter_index >= CHAPTERS.size() - 1:
		_finish(true)
		return
	_show_chapter(_chapter_index + 1, true)


func _show_chapter(index: int, animate: bool) -> void:
	_chapter_index = clampi(index, 0, CHAPTERS.size() - 1)
	var chapter := CHAPTERS[_chapter_index]
	var last := _chapter_index == CHAPTERS.size() - 1
	($Story/StageLabel as Label).text = chapter.stage
	($Story/Heading as Label).text = chapter.heading
	($Story/Narrative as Label).text = chapter.narrative
	($Story/RoleLabel as Label).text = chapter.role
	($ProgressValue as Label).text = "TRANSMISSION     %02d / %02d" % [_chapter_index + 1, CHAPTERS.size()]
	canvas.queue_redraw()
	if _chapter_index == 1:
		rival.texture = Art.picture(&"pilots", "vex")
	rival.visible = _chapter_index == 1
	shade.set_shader_parameter("rival", rival.visible)
	if last:
		artwork.texture = HANGAR
		continue_button.text = "ENTRER DANS LA LIGUE"
		continue_button.accessibility_name = continue_button.text
		continue_button.queue_redraw()
	if not animate or _duration <= 0.0:
		return
	if _transition:
		_transition.kill()
	var plate := rival if rival.visible else artwork
	plate.modulate = Color(0.46, 0.46, 0.46)
	story.modulate.a = 0.0
	story.position.x = 78.0
	_transition = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_transition.tween_property(story, "position:x", 96.0, _duration)
	_transition.tween_property(story, "modulate:a", 1.0, _duration)
	_transition.tween_property(plate, "modulate", Color.WHITE, _duration)


func _finish(mark_seen: bool) -> void:
	if _finished:
		return
	_finished = true
	completed.emit(mark_seen)


func _settings() -> Dictionary:
	var save := get_node_or_null("/root/SaveSystem")
	if save == null:
		return {}
	var profile_value: Variant = save.get("profile")
	if profile_value is Dictionary:
		var settings_value: Variant = Dictionary(profile_value).get("settings", {})
		return Dictionary(settings_value).duplicate(true) if settings_value is Dictionary else {}
	return {}
