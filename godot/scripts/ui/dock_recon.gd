extends Control
## A navigation-table survey. Only the baked curve and route parameters are
## read. No session, random stream, race body or reward is created.
const Fork := preload("res://scripts/world/foundry_junction.gd")
const Lines := preload("res://scripts/world/track_lines.gd")
const Cut := preload("res://scripts/world/shortcut.gd")
const GOLD := Color("ffdb54")
const LIGHT := Color("a4c6df")
const BLUE := Color("68eeff")
const DANGER := Color("ff8948")
const INK := Color("0d2032")
const CHART := Rect2(0,0,586,430)
const ROAD := Rect2(645,265,580,105)
var curve: Curve3D
var length: float
var sectors: Array[Dictionary] = []
var sector := 0
var fraction := 0.0
var playing := false
var _center: Vector2
var _scale: float
var _hazards: Array[Dictionary] = []
var _loop := PackedVector2Array()
var _path := Vector4()
var _offset := Vector4()
var _text_scale := 0

func survey(track: Dictionary, large: bool) -> void:
	_text_scale = 2 if large else 0
	sector = 0
	fraction = 0.0
	playing = false
	_loop.clear()
	var root := TrackFactory.begin_track(track)
	curve = root.get_meta("curve")
	length = TrackFactory.track_length(root)
	root.free()
	_hazards = TrackHazardSystem.zones(track,length)
	var bounds := Rect2(_xz(0), Vector2.ZERO)
	for n in 361:
		bounds = bounds.expand(_xz(n*length/360.0))
	_center = bounds.get_center()
	_scale = minf(492.0/bounds.size.x,334.0/bounds.size.y)
	for n in 361:
		_loop.append(_point(n*length/360.0))
	var fork: Dictionary = Fork.SECTORS.get(track.id,{"name":"LE PONT","split":Fork.SPLIT,"span":Fork.MERGE-Fork.SPLIT,"odd":"CHARGE","even":"CHARGE"})
	var split := Fork.split_for(track)
	var cut := Cut.briefing(track.id,int(track.get("variant",0)))
	var line: Dictionary = Lines.PROFILES[track.id]
	_path = line.path
	_offset = Lines.FINAL_OFFSET if track.id=="caldera" else Lines.OFFSET
	var entrance := float(cut.get("metres",float(cut.fraction)*length))
	var service: float = _offset.z if track.id=="caldera" else _offset.y
	sectors = [
		{"title":fork.name,"kind":"BIFURCATION","start":split,"end":split+float(fork.span),"lane":Fork.CENTRE,
			"tip":"À droite, coupe le virage. Sur le pont à gauche, tu reçois %s aux tours impairs et %s aux tours pairs." % [fork.odd,fork.even]},
		{"title":line.name,"kind":"TRAJECTOIRE","start":_offset.x*length,"end":_offset.w*length,"lane":0.0,"tip":line.hint,"aid":service},
		{"title":cut.name,"kind":"GRILLE","start":entrance,"end":entrance+float(cut.span),"lane":cut.lane,"tip":cut.hint},
	]
	sectors.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.start<b.start)
	queue_redraw()

func select(index: int) -> void:
	sector = posmod(index,sectors.size())
	fraction = 0.0
	playing = false
	queue_redraw()

func _process(dt: float) -> void:
	if not playing: return
	fraction = fposmod(fraction+minf(0.1,dt)/6.0,1.0)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	if mouse and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		if CHART.has_point(mouse.position):
			var best := INF
			for i in sectors.size():
				var s := sectors[i]
				for n in 41:
					var d := mouse.position.distance_squared_to(_point(lerpf(s.start,s.end,n/40.0)))
					if d < best:
						best = d
						sector = i
						fraction = n/40.0
			queue_redraw()
		elif ROAD.grow(18).has_point(mouse.position):
			fraction = clampf((mouse.position.x-ROAD.position.x)/ROAD.size.x,0,1)
			queue_redraw()
		accept_event()

func _xz(m: float) -> Vector2:
	var p := curve.sample_baked(m,true)
	return Vector2(p.x,p.z)

func _point(m: float) -> Vector2:
	return CHART.get_center()+(_xz(m)-_center)*_scale

func _lane(s: Dictionary, t: float) -> float:
	if not s.has("aid"): return s.lane
	var at := lerpf(_offset.x,_offset.w,t)
	for i in 3:
		if at <= _offset[i+1]:
			return lerpf(_path[i],_path[i+1],smoothstep(_offset[i],_offset[i+1],at))
	return _path.w

func _spot(t: float, lane: float) -> Vector2:
	return ROAD.position+Vector2(t*ROAD.size.x,ROAD.size.y*(0.5+lane*0.44))

func _caption(pos: Vector2, words: String, px: int, color: Color) -> void:
	draw_string(get_theme_default_font(),pos,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px+_text_scale,color)

func _danger_icon(pos: Vector2) -> void:
	var shape := PackedVector2Array([pos+Vector2(0,-10),pos+Vector2(-10,8),pos+Vector2(10,8)])
	draw_colored_polygon(shape,DANGER)
	draw_line(pos+Vector2(0,-4),pos+Vector2(0,2),INK,2)
	draw_circle(pos+Vector2(0,5),1.3,INK)


func _draw() -> void:
	if sectors.is_empty(): return
	var s := sectors[sector]
	draw_rect(CHART,INK)
	for i in 12:
		draw_line(Vector2(24+i*49,0),Vector2(24+i*49,430),Color("1c3249"))
	for i in 9:
		draw_line(Vector2(0,18+i*49),Vector2(586,18+i*49),Color("1c3249"))
	draw_polyline(_loop,Color("071220"),20,true)
	draw_polyline(_loop,Color("54708d"),9,true)
	var origin := _loop[0]
	draw_rect(Rect2(origin-Vector2(6,6), Vector2(12,12)),Color.WHITE)
	for item: Dictionary in sectors:
		var points := PackedVector2Array()
		for i in 61:
			points.append(_point(lerpf(item.start,item.end,i/60.0)))
		draw_polyline(points,GOLD if item==s else BLUE,10,true)
		draw_circle(points[0],8,GOLD if item==s else BLUE)
	for zone in _hazards:
		_danger_icon(_point(zone.center_distance))
	_danger_icon(Vector2(24,411))
	_caption(Vector2(42,418),"%d zones de danger" % _hazards.size(),18,DANGER)
	var m := lerpf(s.start,s.end,fraction)
	draw_circle(_point(m),13,Color("091522"))
	draw_circle(_point(m),8,Color.WHITE)
	_caption(Vector2(16,31),"TOUR   /   %d m" % roundi(length),19,LIGHT)
	_caption(Vector2(622,26),"%02d   /   %s     •     %d – %d m" % [sector+1,s.kind,roundi(s.start),roundi(s.end)],24,BLUE)
	_caption(Vector2(622,79),s.title,38,GOLD)
	draw_multiline_string(get_theme_default_font(),Vector2(622,123),s.tip,HORIZONTAL_ALIGNMENT_LEFT,655,25+_text_scale,4,Color.WHITE)
	draw_rect(ROAD,INK)
	draw_dashed_line(_spot(0,0),_spot(1,0),Color("466680"),2,12)
	_caption(Vector2(645,254),"Gauche",19,LIGHT)
	_caption(Vector2(645,402),"Droite",19,LIGHT)
	var trace := PackedVector2Array()
	for i in 81: trace.append(_spot(i/80.0,_lane(s,i/80.0)))
	if s.kind=="BIFURCATION":
		draw_line(_spot(0,-Fork.CENTRE),_spot(1,-Fork.CENTRE),BLUE,8,true)
	elif s.has("aid"):
		var t := inverse_lerp(_offset.x,_offset.w,s.aid)
		draw_circle(_spot(t,-signf(_lane(s,t))*0.42),11,BLUE)
	else:
		draw_line(_spot(0,s.lane-Cut.WIDTH),_spot(0,s.lane+Cut.WIDTH),Color("ff7c42"),12)
	draw_polyline(trace,GOLD,7,true)
	var dot := _spot(fraction,_lane(s,fraction))
	draw_line(_spot(fraction,-1),_spot(fraction,1),Color("ffffff86"),2)
	draw_circle(dot,9,Color.WHITE)
	_caption(Vector2(848,402),"Repère   %d m    /    Alt.   %+.1f m" % [roundi(m),curve.sample_baked(m,true).y],21,BLUE)
