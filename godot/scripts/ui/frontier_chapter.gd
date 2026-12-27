extends Control
## The first complete reading waits for the pilot. The next terrain is already
## ready behind the cover, with simulation, race input and weather paused.

signal closed
const Art := preload("res://scripts/ui/league_art.gd")
const Gates := preload("res://scripts/data/frontier_gates.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")

func _caption(text: String, area: Rect2, px: int, color: Color) -> Label:
	var line := Label.new()
	line.clip_text=true
	line.position=area.position
	line.size=area.size
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.add_theme_color_override("font_color",color)
	add_child(line)
	line.text=text
	var font:=line.get_theme_font("font")
	while px>22 and font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,area.size.x-8,px).y>area.size.y-6:
		px-=1
	line.add_theme_font_size_override("font_size",px)
	return line


func reveal(stamp: Dictionary) -> void:
	name="RecoveredPlate"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	var zone:=String(stamp.from)
	var plate:Array=Gates.STORYLINE[zone]
	var bg:=ColorRect.new()
	bg.color=Color("050f19")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art:=TextureRect.new()
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture=Art.chapter(zone)
	art.position=Vector2(76,262)
	art.size=Vector2(914,605)
	add_child(art)
	var line:=ColorRect.new()
	line.color=UI.YELLOW
	line.position=Vector2(76,867)
	line.size=Vector2(914,5)
	add_child(line)
	_caption("LA TREIZIÈME PLACE      /      %02d SUR 06"%stamp.stories,Rect2(76,78,936,61),29,UI.CYAN)
	_caption(String(plate[1]).to_upper(),Rect2(76,136,1578,87),64,Color.WHITE)
	_caption(plate[2]+"    /    "+String(Gates.Atlas.WORLDS[zone].name).to_upper(),Rect2(1053,247,782,69),29,UI.YELLOW)
	_caption(plate[4],Rect2(1053,317,770,339),34,Color.WHITE)
	var ending:=int(stamp.stories)==6
	_caption(Gates.ENDING if ending else "Transmission conservée. Retrouvez ce chapitre depuis la carte des Terres libres.",Rect2(1053,667,758,158),28,UI.CYAN)
	_caption("PEINTURE VERRE DISPONIBLE AU HANGAR" if ending else "PLAQUE DES DOUZE    /    TRANSMISSION RETROUVÉE",Rect2(76,919,944,72),25,UI.YELLOW)
	var resume:=Button.new()
	resume.name="Continue"
	resume.text="REPRENDRE LA ROUTE     ›"
	resume.position=Vector2(1053,853)
	resume.size=Vector2(779,114)
	resume.add_theme_font_size_override("font_size",32)
	resume.theme=UI.create_theme({})
	resume.pressed.connect(closed.emit,CONNECT_ONE_SHOT)
	add_child(resume)
	resume.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"race_pause"):
		get_viewport().set_input_as_handled()
		closed.emit()
