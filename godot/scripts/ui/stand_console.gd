extends Control
const Entry := preload("res://scripts/ui/stand_entry.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const TYPE := Entry.TYPE
const SPEED := Entry.SPEED
const WARM := Entry.WARM
const COOL := Entry.COOL
const PAPER := Entry.WHITE
const MARK := preload("res://assets/stand/overdrive.svg")
const ART := preload("res://assets/stand/avant-grille.png")
const LIGHT := preload("res://scripts/ui/stand_light.gdshader")
var pilot := ""
var credits := ""
var port := ""
var rig := ""
var stats := ""
var brief := ""
var _quiet := false
var _tick := 0.0
var _phase := 0.0
var _screen := false
var _large := false
var _scale := 1.0

func display(data: Dictionary, settings: Dictionary, exhibition: bool) -> void:
	_screen = exhibition
	_quiet = settings.get("reduced_motion",false)
	_large = settings.get("large_text",false)
	_scale = 1.14 if _large else 1.0
	var key := String(data.get("selected_chassis","biped"))
	port = String(Ports.get_port(data.get("port_id","foundry")).name).to_upper()
	rig = String(GameDatabase.get_chassis(key).name).to_upper()
	pilot = String(data.get("pilot_name","PILOTE 01")).to_upper()
	credits = "%d CR"%int(data.get("credits",0))
	stats = String(GameDatabase.get_race_category_for_chassis(key).name).to_upper()
	if not _screen:
		var photo := TextureRect.new()
		photo.name = "Visière"
		photo.texture = ART
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.size = size
		photo.mouse_filter = MOUSE_FILTER_IGNORE
		var lights := ShaderMaterial.new()
		lights.shader = LIGHT
		lights.set_shader_parameter("contrast",settings.get("high_contrast",false))
		lights.set_shader_parameter("still",_quiet)
		var liveries := Dictionary(data.get("paints",{}))
		if liveries.has(key):
			lights.set_shader_parameter("repaint",true)
			lights.set_shader_parameter("paint",Color(liveries[key]))
		photo.material = lights
		photo.show_behind_parent = true
		add_child(photo)
	set_process(not _quiet)

func message(detail: String) -> void:
	brief = detail
	queue_redraw()

func _process(dt: float) -> void:
	_tick+=dt
	if _tick<0.042: return
	_phase+=_tick
	_tick = 0.0
	queue_redraw()

func _print(value: String,p: Vector2,width: float,px: int,ink: Color,end := false,slant := false) -> void:
	var font: Font = SPEED if slant else TYPE
	var point := roundi(px*_scale) if px<=30 else px
	while point>18 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>width: point-=1
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_RIGHT if end else HORIZONTAL_ALIGNMENT_LEFT,width,point,ink)

func _draw() -> void:
	if not _screen:
		draw_texture_rect(MARK,Rect2(94,149,648,174),false)
		for j in 35:
			var x := 560.0+fposmod(j*403.7+_phase*(2.5+j%6),1250.0)
			var y := 921.0-fposmod(j*107.85+_phase*(13+j%11),781.0)
			var opacity := (0.22+0.18*cos(_phase*1.6+j*4.6))*smoothstep(140.0,300.0,y)
			draw_line(Vector2(x,y),Vector2(x+0.7,y-1.6-j%4),Color(WARM,opacity),1.25+j%3*0.36,true)
		var pin := Vector2(1510,768)
		draw_arc(pin,9,0,TAU,28,Color(PAPER,0.87),1.4,true)
		draw_circle(pin,3,WARM)
		draw_polyline([pin+Vector2(7,7),Vector2(1567,825),Vector2(1821,825)],Color(PAPER,0.59),1.6,true)
		_print("HANGAR  08    /    "+port,Vector2(1280,859),538,26,COOL,true)
		_print(rig,Vector2(1130,919),689,65,PAPER,true,true)
		_print(brief,Vector2(100,935),1040,28,Color("dce5e8"))
	for j in 3:
		draw_line(Vector2(102+j*16,75),Vector2(115+j*16,46),WARM,10,true)
	_print("NEXUS   /   GRAND LEAGUE",Vector2(173,71),295,29,PAPER)
	draw_line(Vector2(488,47),Vector2(488,74),Color(PAPER,0.4),2)
	_print("SAISON  03     RIVAGES",Vector2(521,71),360,26,WARM)
	draw_line(Vector2(96,102),Vector2(1824,102),Color(PAPER,0.26),1.6)
	draw_rect(Rect2(97,100,92,4),WARM)
	_print(pilot,Vector2(1180,71),378,28,PAPER,true)
	draw_line(Vector2(1599,48),Vector2(1599,74),Color(PAPER,0.6),2)
	_print(credits,Vector2(1615,72),206,32,WARM,true,true)
	draw_line(Vector2(96,964),Vector2(1824,964),Color(PAPER,0.31),1.6)
	if not _screen:
		_print(stats,Vector2(1130,949),689,22,Color("bdd4d8"),true)
