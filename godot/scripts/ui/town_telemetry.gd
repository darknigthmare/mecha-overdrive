extends Control
## Projection of the surveyed curve. The card and live radar use the same
## metres, bearings, charge coordinates and building footprints.
const Route := preload("res://scripts/race/town_race.gd")
const Square := preload("res://scripts/world/town_square.gd")
const DARK := Color("071727f2")
const MINT := Color("69f5e1")
const GOLD := Color("ffda66")
const INK := Color("0d1926")
const GRAY := Color("b8cce1")

var route: Route
var street: Square
var large := false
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
	var area := Vector2(365,188) if live else size
	_scale = minf(area.x/100,area.y/61)
	_zero = (Vector2(234,307) if live else area*0.5)-Vector2(0,6)*_scale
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
	draw_rect(Rect2(36,172,392,243) if live else Rect2(Vector2.ZERO,size),DARK.lightened(0.055))
	for room in street.obstacles:
		draw_rect(Rect2(_map(room.position),room.size*_scale),Color("526883"))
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
	_line("TRIBUNES",54,208,20,GRAY,300)
	for i: int in [3,2,1,0]:
		var rival := route.field[i]
		var point := _car(rival.distance,rival.lane*3.15)
		draw_circle(point,10 if i==0 else 8,INK)
		draw_circle(point,8 if i==0 else 6,Color.WHITE if i==0 else Color(GameDatabase.get_pilot(rival.pilot_id).paint))
	var hero := route.field[0]
	draw_rect(Rect2(36,28,1380,118),DARK)
	draw_rect(Rect2(36,28,8,118),MINT)
	_line("P%d / 4      TOUR %d / %d      %05.2f s" % [1+route.order.find(0),hero.lap,Route.LAPS,maxf(0,route.elapsed)],69,76,33,Color.WHITE,675)
	_line("%d km/h     •     BOOST %d %%     •     CHALEUR %d %%" % [roundi(hero.speed*3.6),roundi(100*hero.boost_energy),roundi(100*hero.heat)],69,121,24,GRAY,675)
	var gate := route.next_plate(hero.distance)
	var side := "GAUCHE" if route.goals[gate]<0 else "DROITE"
	var meters := ceili(route.offset(hero.distance,gate))
	_line("RECHARGE    /    %s    %d m" % [side,meters],762,76,28,GOLD,621)
	var cue := "Ligne droite    /    Accélération auto"
	if absf(route.bend(hero.distance))>0.42: cue = route.condition+"   /   Serrez la corde"
	if route.cue_left>0: cue = route.cue
	if absf(hero.lane)>hero.offroad_lane and hero.speed<4.0:
		cue = "Braquez à gauche pour repartir" if hero.lane>0 else "Braquez à droite pour repartir"
	_line(cue,762,121,25,MINT,623)
	for i in 4:
		var racer := route.field[route.order[i]]
		var ink := Color.WHITE if racer.is_player else Color(GameDatabase.get_pilot(racer.pilot_id).paint).lightened(0.4)
		draw_rect(Rect2(36,422+49*i,278,48),DARK)
		_line("%d    %s" % [i+1,racer.display_name],59,455+i*49,24,ink,248)
	if route.elapsed<=0.52 or route.finish>=0 or route.elapsed>=Route.LAP_LIMIT:
		var words := "PARTEZ"
		if route.elapsed< -3.1: words = "Évacuation des rues"
		elif route.elapsed< -2.0: words = "Pose des barrières"
		elif route.elapsed<0: words = "Départ dans %d" % ceili(-route.elapsed)
		elif route.finish>=0 or route.elapsed>=Route.LAP_LIMIT: words = "Réouverture du quartier"
		var pos := Rect2(572,192,776,94)
		draw_rect(pos,DARK)
		draw_string(get_theme_default_font(),Vector2(572,254),words,HORIZONTAL_ALIGNMENT_CENTER,776,41,GOLD)
