extends Control
## Animated broadcast of the real racing line in the mode selector.
## Project world elevation into a low oblique camera, preserving route length.
const Entry := preload("res://scripts/ui/stand_entry.gd")
const SAMPLES := 256
const WHITE := Entry.WHITE
const AMBER := Entry.WARM
const ICE := Entry.COOL
const DARK := Color("061221")
var title := ""
var id := ""
var distance := 0.0
var lift := 0.0
var points := PackedVector2Array()
var profile := PackedVector2Array()
var _elapsed := 0.0
var _last := -1
var _phase := 0.0
var _large := false

func watch(track_id: String, settings: Dictionary) -> void:
	if id==track_id: return
	id = track_id
	var track := GameDatabase.get_track(id)
	var curve := TrackFactory._build_curve(track)
	distance = curve.get_baked_length()
	title = String(track.name).to_upper()
	_large = settings.get("large_text",false)
	_elapsed=0.0
	_last=-1
	_phase=0.0
	points.clear()
	profile.clear()
	var bounds := Rect2()
	var low := INF
	var high := -INF
	for i in SAMPLES+1:
		var p := curve.sample_baked(i*distance/SAMPLES)
		var q := Vector2(p.x*0.94+p.z*0.342, (p.z*0.94-p.x*0.342)*0.63-p.y)
		low=minf(p.y,low)
		high=maxf(p.y,high)
		bounds=bounds.expand(q) if i else Rect2(q,Vector2.ZERO)
		points.append(q)
		profile.append(Vector2(50.0+i*(864.0/SAMPLES),p.y))
	lift = high-low
	var factor := minf(810/maxf(1,bounds.size.x),345/maxf(1,bounds.size.y))
	for i in points.size():
		points[i]=(points[i]-bounds.get_center())*factor+Vector2(482,287)
		profile[i]=Vector2(profile[i].x,591-(profile[i].y-low)*51/maxf(1,lift))
	set_process(not settings.get("reduced_motion",false))
	queue_redraw()

func _process(dt: float) -> void:
	_elapsed+=dt
	_phase=fposmod(_elapsed/16.0,1.0)*SAMPLES
	if _last!=int(_phase*2):
		_last=int(_phase*2)
		queue_redraw()

func _draw() -> void:
	if points.is_empty(): return
	var dark := Color(DARK,0.82)
	var faint := Color(ICE,0.32)
	var px := 30 if _large else 26
	draw_rect(Rect2(24,22,6,47),AMBER)
	draw_string(Entry.TYPE,Vector2(50,56),"APERÇU    /    "+title,HORIZONTAL_ALIGNMENT_LEFT,884,px+5,WHITE)
	draw_line(Vector2(25,88),Vector2(946,88),faint,2)
	draw_line(Vector2(25,501),Vector2(946,501),faint,2)
	for j in 17:
		for i in 7:
			draw_circle(Vector2(50+j*54,134+i*51),2,faint)
	for i in 33:
		var x := 50.0+i*27
		draw_line(Vector2(x,596),Vector2(x,607 if i%4==0 else 600),faint,2)
	draw_polyline(points,dark,23,true)
	draw_polyline(points,Color(ICE,0.35),13,true)
	draw_polyline(points,WHITE,6,true)
	draw_polyline(profile,dark,8,true)
	draw_polyline(profile,ICE,3,true)
	var spot := int(_phase)
	for i in 30:
		var a := posmod(spot+i-29,SAMPLES)
		draw_line(points[a],points[a+1],Color(AMBER,(i+1.0)/30.0),7,true)
	var cursor := points[spot].lerp(points[spot+1],_phase-spot)
	draw_circle(cursor,24,Color(AMBER,0.21))
	draw_circle(cursor,14,DARK)
	draw_circle(cursor,10,AMBER)
	draw_circle(profile[spot],7,AMBER)
	draw_string(Entry.TYPE,Vector2(49,650),"TOUR     %d M"%roundi(distance),HORIZONTAL_ALIGNMENT_LEFT,400,px,WHITE)
	draw_string(Entry.TYPE,Vector2(465,650),"AMPLITUDE VERTICALE     %d M"%roundi(lift),HORIZONTAL_ALIGNMENT_RIGHT,449,px,WHITE)
