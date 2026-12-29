extends Control
## League credentials. The studio portraits are separate from the 3D
## heads. The two share the same persistent Workshop IDs.
const Workshop := preload("res://scripts/data/workshop_style.gd")
const Entry := preload("res://scripts/ui/stand_entry.gd")
const PORTRAITS := preload("res://assets/stand/licences.webp")
const SHORES := preload("res://assets/stand/terrestres.webp")
const PELAGIC := preload("res://assets/stand/pelagiques.webp")
const Traits := preload("res://scripts/data/pilot_traits.gd")
var current := -1
var registered := -1

static func identity(i: int) -> String:
	return String(Workshop.CHOICES.pilot[i]).get_slice(" · ",1).to_upper()

static func origin(i: int) -> String:
	return String(Workshop.CHOICES.pilot[i]).get_slice(" · ",0).to_upper()

static func atlas(i:int) -> Texture2D:
	return PORTRAITS if i<6 else SHORES if i<12 else PELAGIC

static func region(i: int) -> Rect2:
	# Two pixels of bleed protection at full resolution.
	var cell := atlas(i).get_size()/Vector2(3,2)
	return Rect2(cell*Vector2(i%3,(i%6)/3),cell).grow(-2.0)

func choose(i: int) -> void:
	if i==current: return
	current = i
	queue_redraw()

func _draw() -> void:
	if current<0: return
	var shade := Color("080d12")
	var clear := Color(shade,0.0)
	if current>=6:
		_creature(shade,clear)
		return
	draw_texture_rect_region(PORTRAITS,Rect2(935,76,967,967),region(current))
	draw_polygon([Vector2(934,0),Vector2(1148,0),Vector2(1148,1080),Vector2(934,1080)],[shade,clear,clear,shade])
	draw_polygon([Vector2(1770,0),Vector2(1903,0),Vector2(1903,1080),Vector2(1770,1080)],[clear,shade,shade,clear])
	draw_polygon([Vector2(840,75),Vector2(1920,75),Vector2(1920,153),Vector2(840,153)],[shade,shade,clear,clear])
	draw_polygon([Vector2(840,708),Vector2(1920,708),Vector2(1920,1044),Vector2(840,1044)],[clear,clear,shade,shade])
	var callsign := identity(current)
	draw_string(Entry.SPEED,Vector2(926,918),callsign,HORIZONTAL_ALIGNMENT_LEFT,545,152,Entry.WHITE)
	var text := "EN SERVICE" if current==registered else "ESSAI LIBRE"
	draw_string(Entry.TYPE,Vector2(1430,852),text,HORIZONTAL_ALIGNMENT_RIGHT,388,31,Entry.WARM)
	draw_string(Entry.TYPE,Vector2(1410,910),origin(current),HORIZONTAL_ALIGNMENT_RIGHT,408,50,Entry.WHITE)
	draw_line(Vector2(936,766),Vector2(1034,766),Entry.WARM,5.0)

func _creature(shade: Color, clear: Color) -> void:
	var target := Rect2(924,110,825,825)
	draw_texture_rect_region(atlas(current),target,region(current))
	draw_polygon([Vector2(923,110),Vector2(987,110),Vector2(987,936),Vector2(923,936)],[shade,clear,clear,shade])
	draw_polygon([Vector2(1692,110),Vector2(1750,110),Vector2(1750,936),Vector2(1692,936)],[clear,shade,shade,clear])
	draw_polygon([Vector2(924,109),Vector2(1749,109),Vector2(1749,153),Vector2(924,153)],[shade,shade,clear,clear])
	draw_polygon([Vector2(924,715),Vector2(1749,715),Vector2(1749,936),Vector2(924,936)],[clear,clear,shade,shade])
	draw_string(Entry.SPEED,Vector2(845,883),identity(current),HORIZONTAL_ALIGNMENT_LEFT,548,116,Entry.WHITE)
	draw_string(Entry.TYPE,Vector2(1310,822),"EN SERVICE" if current==registered else "ESSAI LIBRE",HORIZONTAL_ALIGNMENT_RIGHT,490,28,Entry.WARM)
	draw_string(Entry.TYPE,Vector2(1290,876),String(Traits.IDENTITY[current][0]),HORIZONTAL_ALIGNMENT_RIGHT,510,38,Entry.WHITE)
	var caption := String(Traits.IDENTITY[current][2])
	var px := 30
	while px>22 and Entry.TYPE.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>970: px-=1
	draw_string(Entry.TYPE,Vector2(848,935),caption,HORIZONTAL_ALIGNMENT_LEFT,970,px,Entry.COOL)
