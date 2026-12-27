extends Control
## The overhead plan and elevation strip sample exactly the same baked route
## as the race. A dim baseline makes detours legible when switching layouts.
const Variants := preload("res://scripts/data/track_variants.gd")
const Fork := preload("res://scripts/world/foundry_junction.gd")
const Cut := preload("res://scripts/world/shortcut.gd")
const CYAN := Color("71eaf9")
const GOLD := Color("ffdb58")
const EMBER := Color("ff8555")
const MINT := Color("6cf8b6")
const PAPER := Color("e2effd")
const INK := Color("061422")
const FIELD := Rect2(50,35,908,397)
const GRAPH := Rect2(46,501,916,78)
const N := 360
var length := 0.0
var lift := 0.0
var gates := 0
var split := 0.0
var cut := 0.0
var _path := PackedVector2Array()
var _heights := PackedVector2Array()
var _past := PackedVector2Array()
var _floor := 0.0
var _peak := 0.0
var _fork_end := 0.0
var _hazards: Array[Dictionary] = []
var _progress := 0.0
var _auto := false
var _pin := -1
var _text_scale := 0
var _map_center := Vector2.ZERO
var _scale := 1.0


func survey(track: Dictionary, trial: bool, settings: Dictionary) -> void:
	_text_scale = 2 if settings.get("large_text",false) else 0
	_path.clear()
	_heights.clear()
	_past.clear()
	var curve := TrackFactory._build_curve(track)
	length = curve.get_baked_length()
	split = Fork.split_for(track)
	var fork: Dictionary = Fork.SECTORS.get(track.id,{"span":Fork.MERGE-Fork.SPLIT})
	_fork_end = split + float(fork.span)
	var shutter := Cut.briefing(track.id,track.variant)
	cut = 0.0 if trial else float(shutter.get("metres",float(shutter.fraction)*length))
	_hazards = TrackHazardSystem.zones(track,length)
	gates = _hazards.size()
	var bounds := Rect2(Vector2.ZERO,Vector2.ZERO)
	_floor = INF
	_peak = -INF
	# All four share a fixed projection and origin on a given planet.
	for layout in 4:
		var route := curve if layout==track.variant else TrackFactory._build_curve(Variants.spec(track.id,layout))
		for p in route.get_baked_points():
			bounds = bounds.expand(Vector2(p.x,p.z))
			_floor = minf(_floor,p.y)
			_peak = maxf(_peak,p.y)
	_map_center = bounds.get_center()
	_scale = minf(FIELD.size.x/maxf(1,bounds.size.x),FIELD.size.y/maxf(1,bounds.size.y))
	if track.variant:
		var original := TrackFactory._build_curve(Variants.spec(track.id))
		for i in N+1:
			_past.append(_project(original.sample_baked(i*original.get_baked_length()/N,true)))
	var lowest := INF
	var highest := -INF
	for i in N+1:
		var p := curve.sample_baked(i*length/N,true)
		lowest = minf(lowest,p.y)
		highest = maxf(highest,p.y)
		_path.append(_project(p))
		_heights.append(Vector2(GRAPH.position.x+i*GRAPH.size.x/N,GRAPH.end.y-(p.y-_floor)*GRAPH.size.y/maxf(0.1,_peak-_floor)))
	lift = highest-lowest
	_pin = -1
	_auto = not settings.get("reduced_motion",false)
	_progress = 0.0
	set_process(_auto)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	queue_redraw()


func _project(p: Vector3) -> Vector2:
	return FIELD.get_center() + (Vector2(p.x,p.z)-_map_center)*_scale


func _process(dt: float) -> void:
	_progress = fposmod(_progress+dt*0.095,1.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	var move := event as InputEventMouseMotion
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if mouse and mouse.button_index==MOUSE_BUTTON_LEFT:
		_pin = 0 if mouse.pressed else -1
		if mouse.pressed: _seek(mouse.position)
	elif touch:
		_pin = touch.index if touch.pressed else -1
		if touch.pressed: _seek(touch.position)
	elif drag and _pin==drag.index: _seek(drag.position)
	elif move and _pin==0 and move.button_mask & MOUSE_BUTTON_MASK_LEFT: _seek(move.position)
	else: return
	accept_event()


func _seek(point: Vector2) -> void:
	if _path.is_empty(): return
	if point.y>GRAPH.position.y-36:
		_progress=clampf((point.x-GRAPH.position.x)/GRAPH.size.x,0,1)
	else:
		var best := INF
		for i in _path.size():
			var d := point.distance_squared_to(_path[i])
			if d<best:
				best=d
				_progress=float(i)/N
	set_process(false)
	queue_redraw()


func _at(d: float) -> Vector2:
	return _path[clampi(roundi(d*N/length),0,N)]


func _caption(point: Vector2, words: String, color: Color, px := 19) -> void:
	draw_string(get_theme_default_font(),point,words,HORIZONTAL_ALIGNMENT_LEFT,-1,px+_text_scale,color)


func _draw() -> void:
	if _path.is_empty(): return
	draw_rect(Rect2(Vector2.ZERO,size),Color("061827f8"))
	for i in 25:
		draw_line(Vector2(24+i*40,16),Vector2(24+i*40,449),Color("24405666"))
	for i in 11:
		draw_line(Vector2(16,28+i*40),Vector2(992,28+i*40),Color("24405666"))
	var index := clampi(roundi(_progress*N),0,N)
	if not _past.is_empty():
		draw_polyline(_past,Color("667f96"),4,true)
		_caption(Vector2(29,434),"Principal",Color("acc6dc"))
		draw_line(Vector2(28,399),Vector2(112,399),Color("7893af"),4,true)
	draw_polyline(_path,Color("020814"),23,true)
	draw_polyline(_path,Color("266280"),14,true)
	draw_polyline(_path,CYAN,7,true)
	var branch := _path.slice(roundi(split*N/length),roundi(_fork_end*N/length)+1)
	if branch.size()>=2: draw_polyline(branch,GOLD,11,true)
	if cut>0.0:
		var p := _at(cut)
		draw_rect(Rect2(p-Vector2(11,11),Vector2(22,22)),INK)
		draw_rect(Rect2(p-Vector2(8,8),Vector2(16,16)),MINT)
	for zone in _hazards:
		var p := _at(zone.center_distance)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-14),p+Vector2(14,11),p+Vector2(-14,11)]),EMBER)
		draw_line(p-Vector2(0,6),p+Vector2(0,2),INK,3)
		draw_circle(p+Vector2(0,6),1.7,INK)
	var tip := _path[0]
	draw_line(tip,tip-Vector2(0,40),PAPER,3)
	for j in 8:
		var corner := tip+Vector2(8*(j%4),-40+floori(j/4.0)*8)
		draw_rect(Rect2(corner,Vector2(8,8)),PAPER if j%2==int(j/4.0) else INK)
	for k: int in [12,108,205,315]:
		var dir := _path[k].direction_to(_path[k+3])
		var pos := _path[k]
		draw_colored_polygon(PackedVector2Array([pos+dir*11,pos-dir*6+dir.orthogonal()*7,pos-dir*6-dir.orthogonal()*7]),PAPER)
	draw_circle(_path[index],14,INK)
	draw_circle(_path[index],9,Color.WHITE)
	_caption(Vector2(28,43),"%04d m"%roundi(_progress*length),PAPER,23)
	var y := _heights[index].y
	var alt := _floor+(_peak-_floor)*(GRAPH.end.y-y)/GRAPH.size.y
	_caption(Vector2(28,78),"Alt.  %+.1f m"%alt,CYAN,21)
	draw_line(Vector2(16,458),Vector2(992,458),Color("26465c"),2)
	_caption(Vector2(44,489),"RELIEF   /   Écart de %.1f m"%lift,CYAN,18)
	_caption(Vector2(535,489),"Touchez le tracé pour placer le repère",PAPER,18)
	var fill := _heights.duplicate()
	fill.append(GRAPH.end+Vector2(0,4))
	fill.append(Vector2(GRAPH.position.x,GRAPH.end.y+4))
	draw_colored_polygon(fill,Color("194559"))
	draw_polyline(_heights,CYAN,3,true)
	draw_line(Vector2(_heights[index].x,GRAPH.position.y),Vector2(_heights[index].x,GRAPH.end.y+4),PAPER,2)
	draw_circle(_heights[index],6,PAPER)
	for zone in _hazards:
		var x := GRAPH.position.x+GRAPH.size.x*float(zone.center_distance)/length
		draw_line(Vector2(x,GRAPH.end.y-3),Vector2(x,GRAPH.end.y+8),EMBER,4)
	_caption(Vector2(45,625),"Dangers   ×%d"%gates,EMBER,20)
	_caption(Vector2(316,625),"Bifurcation   %d m"%roundi(split),GOLD,20)
	_caption(Vector2(703,625),("Grille   %d m"%roundi(cut)) if cut>0.0 else "Chrono stable",MINT,20)
