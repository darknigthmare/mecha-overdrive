extends Control
## Projection of the surveyed curve. The card and live radar use the same
## metres, bearings, charge coordinates and building footprints.
const Route := preload("res://scripts/race/town_race.gd")
const Square := preload("res://scripts/world/town_square.gd")
const Visor := preload("res://scripts/ui/visor_hud.gd")
const MINT := Visor.ICE
const GOLD := Visor.AMBER
const INK := Visor.NIGHT
const WHITE := Visor.WHITE
const GRAY := Color("c2d5df")
const RED := Color("ff745c")
const ORIGIN := Vector2(1718,650)
const FROM := 0.79*PI
const SWEEP := 1.42*PI

var route: Route
var street: Square
var high := false
var camera: Camera3D
var large := false
var _paints: Array[Color] = [WHITE]
var live := false
var _scale := 1.0
var _zero := Vector2.ZERO
var _path := PackedVector2Array()

func setup(town: Square,r: Route,racing: bool,big: bool) -> void:
	street = town
	route = r
	large = big
	live = racing
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var area := Vector2(342,166) if live else size
	_scale = minf(area.x/100,area.y/61)
	_zero = (Vector2(219,274) if live else area*0.5)-Vector2(0,6)*_scale
	_path.clear()
	_paints.resize(1)
	if live:
		for i in range(1,route.field.size()):
			_paints.append(Color(GameDatabase.get_pilot(route.field[i].pilot_id).paint))
	for i in 145:
		var p := route.point(i*route.length/144)
		_path.append(_map(Vector2(p.x,p.z)))
	queue_redraw()

func _map(p: Vector2) -> Vector2:
	return _zero+p*_scale

func _car(d: float,lane: float) -> Vector2:
	var p := route.point(d,lane)
	return _map(Vector2(p.x,p.z))

func _line(words: String,x: int,y: int,px: int,color: Color,span: int) -> void:
	draw_string(get_theme_default_font(),Vector2(x,y),words,HORIZONTAL_ALIGNMENT_LEFT,span,px+(3 if large else 0),color)

func _draw() -> void:
	if live:
		Visor.shade(self,Rect2(0,0,1920,203),Color(INK,0.87),Color(INK,0))
		Visor.shade(self,Rect2(0,807,1920,273),Color(INK,0),Color(INK,0.91))
		Visor.plate(self,Rect2(38,142,362,202),Color(INK,0.93),Color(INK,0.96 if high else 0.51))
	else:
		Visor.plate(self,Rect2(Vector2.ZERO,size),Color("0f1d29"),INK)
		for j in 17:
			var x := 18+j*34
			draw_line(Vector2(x,0),Vector2(x,size.y),Color(MINT,0.075),1.3)
		for j in 12:
			var y := 18+j*34
			draw_line(Vector2(0,y),Vector2(size.x,y),Color(MINT,0.075),1.3)
	for room in street.obstacles:
		draw_rect(Rect2(_map(room.position),room.size*_scale),Color("3b5166"))
	draw_polyline(_path,Color("3c667f"),_scale*8,true)
	draw_polyline(_path,MINT,_scale*0.71,true)
	for i in 2:
		var p := _map(route.stops[i])
		draw_circle(p,9 if live else 15,INK)
		draw_circle(p,7 if live else 11,GOLD)
	var start := _map(Route.START)
	draw_line(start+Vector2.UP*17,start+Vector2.DOWN*17,Color.WHITE,4,true)
	var next := _car(4.0,0)
	var dir := (next-start).normalized()
	draw_colored_polygon(PackedVector2Array([next+dir*11,next+dir.orthogonal()*7,next-dir.orthogonal()*7]),Color.WHITE)
	if not live:
		for i in 2:
			var corner := _map(route.stops[i+2])
			draw_circle(corner,19,INK)
			draw_string(get_theme_default_font(),corner+Vector2(-15,8),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,30,22,Color.WHITE)
		_line("NORD    /    TRIBUNES",27,42,23,GRAY,398)
		return
	_line("TRIBUNES",58,180,21,GRAY,210)
	for i: int in [3,2,1,0]:
		var rival := route.field[i]
		var point := _car(rival.distance,rival.lane*3.15)
		draw_circle(point,10 if i==0 else 8,INK)
		draw_circle(point,8 if i==0 else 6,_paints[i])
	var hero := route.field[0]
	_classification(hero)
	_charge(hero)
	_instruments(hero)
	if route.elapsed<=0.52 or route.finish>=0 or route.elapsed>=Route.LAP_LIMIT: _start()

func _classification(hero: RacerState) -> void:
	Visor.plate(self,Rect2(38,29,442,109),Color("122332"),Color(INK,0.86))
	draw_line(Vector2(38,29),Vector2(38,146),GOLD,6)
	_line("%02d" % (1+route.order.find(0)),58,113,73,WHITE,119)
	_line("/ 4",169,113,26,GRAY,70)
	_line("TOUR    %d / %d" % [hero.lap,Route.LAPS],249,72,25,MINT,212)
	_line("%05.2f s" % maxf(0,route.elapsed),249,118,35,WHITE,222)
	for i in 4:
		var j := route.order[i]
		var driver := route.field[j]
		var y := 358+i*49
		var tint := _paints[j].lightened(0.25)
		draw_rect(Rect2(38,y,238,47),Color(INK,0.92 if high or j==0 else 0.69))
		draw_rect(Rect2(38,y,5,47),GOLD if j==0 else tint)
		_line("%02d" % (i+1),58,y+33,24,GRAY,52)
		_line(driver.display_name.to_upper(),115,y+33,26,WHITE if j==0 else tint,154)

func _charge(hero: RacerState) -> void:
	var gate := route.next_plate(hero.distance)
	var side := route.goals[gate]
	var gap := route.offset(hero.distance,gate)
	var cue := "Ligne droite    /    Accélération auto"
	if absf(route.bend(hero.distance))>0.42: cue = route.condition+"   /   Serrez la corde"
	if route.cue_left>0: cue = route.cue
	if absf(hero.lane)>hero.offroad_lane and hero.speed<4.0:
		cue = "Braquez à gauche pour repartir" if hero.lane>0 else "Braquez à droite pour repartir"
	Visor.plate(self,Rect2(603,29,715,111),Color(INK,0.95),Color(INK,0.96 if high else 0.64))
	_line("RECHARGE    /    %s    %d m" % ["GAUCHE" if side<0 else "DROITE",ceili(gap)],701,73,30,GOLD,605)
	_line(cue,701,117,25,WHITE,609)
	for i in 2:
		var point := Vector2(648+side*(i*19-9),84)
		var offset := Vector2(side*16,0)
		draw_polyline(PackedVector2Array([point-offset*0.5-Vector2(0,18),point+offset*0.5,point-offset*0.5+Vector2(0,18)]),GOLD,6,true)
	var proximity := 1.0-clampf(gap/(0.5*route.length),0,1)
	draw_line(Vector2(607,139),Vector2(607+688*proximity,139),GOLD,3)
	# Lock to the actual charge plate while it is ahead and near the pilot.
	# In steep bends stay on the instruments rather than drawing through roofs.
	if not camera or gap>27 or gap<4 or route.elapsed<0.0 or absf(route.bend(hero.distance))>0.44: return
	var target := route.point(route.plates[gate],side*Route.PLATE)+Vector3.UP*0.83
	if camera.is_position_behind(target): return
	var p := camera.unproject_position(target)
	if not Rect2(480,298,1020,305).has_point(p): return
	var marker := PackedVector2Array([p+Vector2(-20,-8),p+Vector2(0,5),p+Vector2(20,-8)])
	draw_polyline(marker,INK,10,true)
	draw_polyline(marker,GOLD,5,true)

func _instruments(hero: RacerState) -> void:
	var ratio := clampf(hero.speed/maxf(1,hero.top_speed*1.30),0.0,1.0)
	var warning := hero.heat>=0.96
	var paint := RED if warning else (GOLD if hero.boosting else MINT)
	draw_circle(ORIGIN,141,Color(INK,0.97 if high else 0.79),true,-1,true)
	draw_arc(ORIGIN,131,FROM,FROM+SWEEP,64,Color("3e5565"),10,true)
	if ratio>0.0:
		draw_arc(ORIGIN,131,FROM,FROM+SWEEP*ratio,64,paint,10,true)
	for j in 31:
		var at := Vector2.from_angle(FROM+SWEEP*j/30.0)
		var tick := Color(WHITE,0.8) if j<24 else GOLD
		draw_line(ORIGIN+at*118,ORIGIN+at*(104 if j%5==0 else 112),tick,3,true)
	var needle := Vector2.from_angle(FROM+SWEEP*ratio)
	draw_line(ORIGIN+needle*97,ORIGIN+needle*139,WHITE,5,true)
	var word := "SURCHAUFFE" if warning else ("BOOST" if hero.boosting else ("DÉRIVE" if hero.drift_active else "AUTO"))
	_center(word,606,20,paint)
	_center(str(roundi(3.6*hero.speed)),685,78,WHITE)
	_center("km/h",723,25,GRAY)
	_bar(767,"BOOST",hero.boost_energy,MINT)
	_bar(823,"TEMP.",hero.heat,RED if hero.heat>0.8 else GOLD)

func _center(word: String,y: int,px: int,ink: Color) -> void:
	draw_string(get_theme_default_font(),Vector2(ORIGIN.x-120,y),word,HORIZONTAL_ALIGNMENT_CENTER,240,px+(3 if large else 0),ink)

func _bar(y: int,label: String,ratio: float,tint: Color) -> void:
	draw_rect(Rect2(1526,y,357,52),Color(INK,0.97 if high else 0.82))
	_line(label,1541,y+34,22,WHITE,98)
	for i in 10:
		var rect := Rect2(1642+14*i,y+15,10,22)
		draw_rect(rect,Color("394958"))
		var amount := clampf(ratio*10-i,0,1)
		if amount<=0: continue
		rect.position.y += (1-amount)*22
		rect.size.y *= amount
		draw_rect(rect,tint)
	draw_string(get_theme_default_font(),Vector2(1778,y+34),"%d%%" % roundi(ratio*100),HORIZONTAL_ALIGNMENT_RIGHT,93,26 if large else 23,tint)

func _start() -> void:
	var words := "PARTEZ"
	var tint := MINT
	if route.elapsed< -3.1: words = "Évacuation des rues"
	elif route.elapsed< -2.0: words = "Pose des barrières"
	elif route.elapsed<0:
		words = "Départ dans %d" % ceili(-route.elapsed)
		tint = GOLD
	elif route.finish>=0 or route.elapsed>=Route.LAP_LIMIT: words = "Réouverture du quartier"
	Visor.plate(self,Rect2(636,184,648,92),Color(INK,0.84),Color(INK,0.97))
	draw_string(get_theme_default_font(),Vector2(636,245),words,HORIZONTAL_ALIGNMENT_CENTER,648,44 if large else 40,tint)
	if route.elapsed> -3 and route.elapsed<=0.52:
		for i in 3:
			var point := Vector2(914+46*i,185)
			draw_circle(point,17,INK)
			draw_circle(point,11,tint if route.elapsed>=-3+i else Color("485365"))
