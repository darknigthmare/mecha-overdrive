extends Control
## A common survey chart, always north-up on the planning screen. In race
## the compass tracks the heading and exposes the alternative line in gold.
const Survey := preload("res://scripts/data/migration.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Navigator := preload("res://scripts/race/frontier_navigation.gd")
var _nav: Navigator
var guided:=true
const Course := preload("res://scripts/world/frontier_course.gd")
const Rush := preload("res://scripts/race/frontier_rush.gd")
const Spans := preload("res://scripts/world/frontier_crossings.gd")
const MINT := Color("79ffb0")
const ICE := Color("6cf3ff")
const GOLD := Color("ffcd65")
const HIGH := Color("ff6989")
const VIOLET := Color("ea9bff")
const INK := Color("061422")
var itinerary: Array[int] = []
var bearing := ""
var stops := PackedVector2Array()
var prior := 0
var chart: Course
var free_mode := false
var found: Array = []
var car := {}
var rivals: Array = []
var zoom := 1.0
var trip := ""
var destination := Course.VOID
var mini := false
var planning := false
const Convoy := preload("res://scripts/race/frontier_escort.gd")
const Gates := preload("res://scripts/data/frontier_gates.gd")
var freight_page := false
const Wind := preload("res://scripts/data/wind_wells.gd")
var weather_page := false
var draw_legend := false
var touch := false
var _center := Vector2.ZERO
var _scale := 1.0
var _dir := 0.0
var _origin := Vector2.ZERO
var _radius := 0.0
var _terrain: Texture2D
static var _plates := {}


func set_chart(layout: Course, roam: bool, visited: Array, compact := false) -> void:
	if chart!=layout: _nav=null
	chart = layout
	free_mode = roam
	found = visited
	mini = compact
	if not mini:
		_terrain = _topography()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func update_state(sample: Dictionary, grid: Array, visited: Array, target: Vector2, explanation: String) -> void:
	car = sample
	rivals = grid
	found = visited
	destination = target
	trip = explanation
	queue_redraw()


# Bake a relief map once per territory directly from its driving surface.
# No readback from the game camera. Contours match the actual waterline.
func _topography() -> Texture2D:
	if _plates.has(chart.zone):
		return _plates[chart.zone]
	const N := 196
	var canvas := Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	var accent := Color(chart.world.accent)
	var base := Color("102034")
	var ink := Color("12273c").lerp(accent,0.22)
	var channel := Color("10405a" if chart.climate_index==1 else "223f63")
	var heights := PackedFloat32Array()
	heights.resize(N*N)
	var range_step := 7.0 if chart.climate_index==0 else 3.9
	for z in N:
		for x in N:
			var p := Vector2(x,z)*(Atlas.LIMIT*2.0/(N-1.0))-Vector2.ONE*Atlas.LIMIT
			var h := chart.bed(p)
			var shade := chart.loose(p,h)
			var v := z*N+x
			heights[v] = h
			var a := heights[v-1] if x>0 else h
			var b := heights[v-N] if z>0 else h
			var contour := floori(h/range_step)
			var tint := base.lerp(ink,0.35+0.35*shade+0.20*clampf((h-a)+(h-b),-1,1))
			if chart.climate_index in [1,2,5] and h<=0:
				tint = base.lerp(channel,0.67+0.26*clampf(-h/10.0,0.0,1.0))
			elif contour!=floori(a/range_step) or contour!=floori(b/range_step):
				tint = tint.lerp(accent,0.16 if contour==0 else 0.089)
			canvas.set_pixel(x,z,tint)
	_plates[chart.zone] = ImageTexture.create_from_image(canvas)
	return _plates[chart.zone]


func _plot(p: Vector2) -> Vector2:
	return _center + (p-_origin).rotated(_dir)*_scale


func _diamond(p: Vector2, color: Color, r: float) -> void:
	var shape := PackedVector2Array([p+Vector2(-r,0),p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r)])
	draw_colored_polygon(shape,color)


func _arrow(p: Vector2, heading: float, color: Color, r: float) -> void:
	var points := PackedVector2Array()
	for v: Vector2 in [Vector2(1.0,0),Vector2(-0.88,0.68),Vector2(-0.52,0),Vector2(-0.88,-0.68)]:
		points.append(p+v.rotated(heading)*r)
	draw_colored_polygon(points,color)


func _spring(p: Vector2, width: float, goal := false) -> void:
	for i in 2:
		var y := (i-0.5)*width*0.72
		var lines := PackedVector2Array([p+Vector2(-1,y/width+0.32)*width,p+Vector2(0,y/width-0.37)*width,p+Vector2(1,y/width+0.32)*width])
		draw_polyline(lines,INK,width*0.67,true)
		draw_polyline(lines,MINT if goal else VIOLET,width*0.36,true)


func _draw() -> void:
	if not chart:
		return
	if mini and car.is_empty():
		return
	var small := size.x < 1400
	_radius = (99.0 if touch else 117.0) if mini else minf(size.x,size.y)*0.46
	_center = Vector2(_radius+36,155+_radius) if mini else size*0.5
	if mini and small:
		_radius = minf(_radius,0.138 * minf(size.x,size.y))
		_center = Vector2(18+_radius,110+_radius)
	_origin = car.xz if mini else Vector2.ZERO
	_scale = _radius / ((675.0 if free_mode else 406.0)*zoom if mini else Atlas.LIMIT)
	_dir = -float(car.heading)-PI/2 if mini else 0.0
	var tint := Color(chart.world.accent)
	if mini:
		draw_circle(_center,_radius+7,Color("061221c9"))
		draw_arc(_center,_radius+4,0,TAU,64,Color(ICE,0.56),2,true)
		draw_arc(_center,_radius*0.55,0,TAU,48,Color(ICE,0.17),1.6,true)
		for j in 12:
			var ray := Vector2.from_angle(j*PI/6+_dir)
			draw_line(_center+ray*(_radius-6),_center+ray*_radius,Color.WHITE if j==9 else Color(ICE,0.48),2,true)
		var a := Vector2.UP.rotated(_dir)
		_arrow(_center+a*(_radius-5),a.angle(),Color.WHITE,6)
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color("061522e6"))
		var box := Rect2(_center-Vector2.ONE*_radius,Vector2.ONE*_radius*2.0)
		draw_texture_rect(_terrain,box,false)
		draw_rect(box,Color(tint,0.44),false,1.7)
		for roof in chart.galleries:
			var area := PackedVector2Array()
			for edge: int in [-1,1]:
				for i in 25:
					var u := edge*(i/12.0-1.0)
					var slice := roof.section(u)
					area.append(_plot(roof.point(roof.half*u,slice.x+edge*slice.y)))
			draw_colored_polygon(area,Color("14142cc9"))
			area.append(area[0])
			draw_polyline(area,Color(tint,0.64),1.6,true)
		for pair: Array in Spans.SPANS[chart.zone]:
			var a := chart.obstacles[pair[0]]
			var b := chart.obstacles[pair[1]]
			var v := _plot(Vector2(a.x,a.y))
			var w := _plot(Vector2(b.x,b.y))
			draw_line(v,w,INK,7,true)
			draw_line(v,w,Color(tint,0.58),2.6,true)
		for i in range(-4,5):
			var line := 192.0*i
			draw_line(_plot(Vector2(-960,line)),_plot(Vector2(960,line)),Color(tint,0.13),1.3)
			draw_line(_plot(Vector2(line,-960)),_plot(Vector2(line,960)),Color(tint,0.13),1.3)
		draw_string(ThemeDB.fallback_font,Vector2(_center.x-7,21),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,16,tint)
	if free_mode:
		for rock in chart.obstacles:
			var at:=_plot(Vector2(rock.x,rock.y))
			var width:=rock.z*_scale
			if mini and at.distance_to(_center)>_radius-width: continue
			draw_circle(at,width,Color("020919bd"))
			draw_arc(at,width,0.0,TAU,12,Color(tint,0.46),1.1,true)
	if not chart.fords.is_empty(): _draw_channels()
	var crossed: Array=car.get("skyways",[])
	for k in chart.lanes.size():
		var high:=chart.lanes[k]
		var a:=_plot(high.start)
		var b:=_plot(high.end)
		if mini:
			# Clip both ends on the actual chord, including tangencies.
			var segment:=a.direction_to(b)
			var foot:=a+segment*segment.dot(_center-a)
			var half:=(_radius-4)*(_radius-4)-foot.distance_squared_to(_center)
			if half<=0 or Geometry2D.get_closest_point_to_segment(_center,a,b).distance_to(_center)>=_radius-4:
				continue
			if a.distance_to(_center)>_radius-4:
				a=foot-segment*sqrt(half)
			if b.distance_to(_center)>_radius-4:
				b=foot+segment*sqrt(half)
		var tone:=MINT if free_mode and k in crossed else HIGH
		draw_line(a,b,INK,5 if mini else 9,true)
		draw_line(a,b,tone,2.4 if mini else 4,true)
		if not mini:
			for p: Vector2 in [a,b]:
				draw_line(p+(a-b).normalized().orthogonal()*6,p-(a-b).normalized().orthogonal()*6,tone,3.8,true)
	# Obstacles are drawn at their actual radius, also on the miniature.
	for rock in chart.obstacles:
		var q := _plot(Vector2(rock.x,rock.y))
		var r := rock.z*_scale
		if mini and q.distance_to(_center) > _radius-r:
			continue
		draw_circle(q,r,Color(tint,0.28 if mini else 0.21),true,-1,true)
		if not mini:
			draw_arc(q,r*0.78,0,TAU,10,Color(tint,0.29),1.6,true)
	if planning:
		return
	if free_mode and car.has("fleet") and not weather_page:
		_draw_fleet()
	if free_mode and (weather_page or (mini and not freight_page and not car.has("mail") and not car.has("escort"))):
		var scores: Dictionary=car.get("wind_scores",{})
		for i in 4:
			var mark:=_plot(Wind.point(chart.zone,i))
			if mini and mark.distance_to(_center)>_radius-7.5: continue
			var speed:=int(scores.get(str(i),0))
			var ink:=GOLD if speed>=Wind.gold(chart.zone,i) else MINT if speed else Wind.TINT
			var r:=6.0 if mini else 15.0
			draw_circle(mark,r,INK)
			draw_arc(mark,r,-PI*0.88,PI*0.12,18,ink,2.4,true)
			draw_arc(mark,r,PI*0.22,PI*1.12,18,ink,2.4,true)
			if mini:
				draw_line(mark-Vector2(3.0,-2.0),mark+Vector2(3.0,-2.0),ink,2,true)
			else:
				draw_string(ThemeDB.fallback_font,mark+Vector2(-6,7),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,19,ink)
	if free_mode and not freight_page and not weather_page:
		for i in 3:
			var spot:=_plot(Gates.point(chart.zone,i))
			if not mini or spot.distance_to(_center)<_radius-7:
				_port(spot,8 if mini else 13)
		var sites: Array = chart.world.sites
		for i in sites.size():
			var circle := _plot(sites[i][0])
			if mini and circle.distance_to(_center)>_radius:
				continue
			if i==Survey.SITES[chart.zone][0]:
				draw_arc(circle,9.5 if mini else 15.0,0,TAU,22,Color("ffbfe1"),2.6,true)
			_diamond(circle,MINT if i in found else GOLD,6 if mini else 9)
			if not i in found:
				_diamond(circle,INK,2.4 if mini else 4)
		var springs: Array = Atlas.FLIGHTS[chart.zone]
		var scores: Dictionary = car.get("jump_records",{})
		for i in springs.size():
			var ring := _plot(springs[i][0])
			if mini and ring.distance_to(_center)>_radius-7.5:
				continue
			_spring(ring,7.5 if mini else 11.0,scores.get(str(i),0)>=springs[i][2])
	if free_mode and not freight_page and not weather_page:
		for p: Vector2 in chart.starts.values():
			var v := _plot(p)
			if mini and v.distance_to(_center)>_radius:
				continue
			draw_circle(v,8.0 if mini else 11.0,MINT)
			_arrow(v,0,INK,4.5 if mini else 6.0)
	elif freight_page or weather_page:
		pass
	elif chart.rush:
		_draw_rush()
	elif mini:
		var gate := int(car.gate)
		if gate < chart.route.size():
			if chart.forks.has(gate):
				var extra := _center+(_plot(chart.forks[gate])-_center).limit_length(_radius)
				draw_line(_center,extra,GOLD,2.7,true)
				_diamond(extra,GOLD,8.5)
				_diamond(extra,INK,4)
			var mark := _center+(_plot(chart.route[gate])-_center).limit_length(_radius)
			draw_line(_center,mark,Color(ICE,0.86),3.0,true)
			draw_circle(mark,Course.GATE*_scale,Color(ICE,0.22))
			draw_arc(mark,Course.GATE*_scale,0,TAU,24,ICE,2.6,true)
			if chart.pads[gate] != Course.VOID and car.pad < gate:
				var station := _plot(chart.pads[gate])
				if station.distance_to(_center)<_radius:
					draw_dashed_line(_center,station,Color(GOLD,0.81),2,7)
					if chart.springs[gate]>=0:
						_spring(station,9)
					else:
						_diamond(station,GOLD,7.5)
			if gate+1 < chart.route.size() and not chart.forks.has(gate+1):
				var leg := chart.route[gate].direction_to(chart.route[gate+1]).rotated(_dir)
				var endpoint := mark+leg*36.0
				draw_line(mark,endpoint,Color(ICE,0.82),2,true)
				_arrow(endpoint,leg.angle(),ICE,6)
	else:
		var path := PackedVector2Array()
		for q in chart.route:
			path.append(_plot(q))
		for i in range(1,chart.pads.size()):
			if chart.pads[i] == Course.VOID or i < int(car.get("gate",1)):
				continue
			var cell := _plot(chart.pads[i])
			draw_dashed_line(path[i-1],cell,Color(GOLD,0.76),1.85,5.6)
			draw_dashed_line(cell,path[i],Color(GOLD,0.76),1.85,5.6)
			if chart.springs[i]>=0:
				_spring(cell,11)
			else:
				_diamond(cell,GOLD,7.8)
				_diamond(cell,INK,3.8)
		draw_polyline(path,INK,11.0,true)
		draw_polyline(path,ICE,4.2,true)
		for index: int in chart.forks:
			var other:=_plot(chart.forks[index])
			var branch:=PackedVector2Array([path[index-1],other,path[index+1]])
			draw_polyline(branch,INK,10.0,true)
			draw_polyline(branch,GOLD,4.2,true)
			_diamond(other,GOLD,10.5)
			_diamond(other,INK,4.2)
			for k in 2:
				_arrow(branch[k].lerp(branch[k+1],0.54),branch[k].angle_to_point(branch[k+1]),GOLD,8.0)
		if not bearing.is_empty() and not chart.forks.is_empty():
			var line:=PackedVector2Array()
			for dest in Atlas.bearing_path(chart.id,bearing):
				line.append(_plot(dest))
			draw_polyline(line,INK,10.0,true)
			draw_polyline(line,MINT,5.0,true)
			for index: int in chart.forks:
				draw_arc(line[index],16,0,TAU,32,MINT,3,true)
		if car.has("gate") and car.gate>1:
			var passed:=path.slice(0,int(car.gate))
			for index: int in chart.forks:
				if index<passed.size():
					passed[index]=_plot(chart.point(index,int(car.get("choices",0))))
			draw_polyline(passed,Color("528b8e"),5,true)
		for i in path.size():
			if i>0:
				_arrow(path[i-1].lerp(path[i],0.54),path[i-1].angle_to_point(path[i]),Color.WHITE,8)
			var tip := i==0 or i==path.size()-1
			var tone := MINT if i==0 else GOLD if i==path.size()-1 else ICE
			draw_circle(path[i],18.0 if tip else 7.5,tone)
			draw_circle(path[i],13.1 if tip else 3.2,INK)
			if tip:
				var label := "D" if i==0 else "A"
				draw_string(ThemeDB.fallback_font,path[i]+Vector2(-7.3,7.5),label,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color.WHITE)
	if not mini:
		if not stops.is_empty():
			_draw_delivery()
		if draw_legend:
			_legend()
		for other: Dictionary in rivals:
			if other.is_player or other.finished or not other.has("xz"):
				continue
			var at := _plot(other.xz)
			draw_circle(at,8,INK)
			draw_circle(at,5.6,Color("ff825d"))
		if car.has("xz"):
			var where := _plot(car.xz)
			if destination!=Course.VOID:
				var chosen := _plot(destination)
				if free_mode and guided and not freight_page:
					if _nav==null: _nav=Navigator.new(chart)
					var last:=where
					var course:=_nav.follow(car.xz,destination)
					for turn in course:
						var at:=_plot(turn)
						draw_line(last,at,INK,7.0,true)
						draw_line(last,at,GOLD,3.6,true)
						if turn!=destination: draw_circle(at,5.3,GOLD)
						last=at
				else:
					draw_dashed_line(where,chosen,GOLD,3.8,9)
				draw_arc(chosen,18,0,TAU,32,GOLD,3,true)
			_arrow(where,car.heading,INK,18)
			_arrow(where,car.heading,Color.WHITE,13.4)
		return
	for other: Dictionary in rivals:
		if other.is_player or other.finished or not other.has("xz"):
			continue
		var q := _plot(other.xz)
		if q.distance_to(_center)<_radius:
			draw_circle(q,4.6,Color("ff825d"))
	_arrow(_center,-PI/2,INK,15)
	_arrow(_center,-PI/2,Color.WHITE,11.5)
	if destination != Course.VOID:
		var bends:PackedVector2Array=car.get("guidance",PackedVector2Array())
		var offset:=_plot(bends[0] if not bends.is_empty() else destination)-_center
		var heading := offset.angle()
		if free_mode and bends.is_empty():
			draw_dashed_line(_center,_center+offset.limit_length(_radius),Color(GOLD,0.8),2.2,7.0)
		elif not bends.is_empty():
			var last:=_center
			for turn in bends:
				var at:=_plot(turn)
				if at.distance_squared_to(_center)>_radius*_radius:
					var d:=last.direction_to(at)
					var delta:=last-_center
					var b:=d.dot(delta)
					at=last+d*(sqrt(maxf(0.0,b*b+_radius*_radius-delta.length_squared()))-b)
					draw_line(last,at,GOLD,2.4,true)
					break
				draw_line(last,at,GOLD,2.4,true)
				draw_circle(at,3.3,GOLD)
				last=at
		var tone := HIGH if free_mode and car.get("skyway",-1)>=0 else VIOLET if free_mode and car.get("ramp",-1)>=0 else GOLD if free_mode or chart.rush else ICE
		if int(car.get("choices",0)) & 8:
			tone=GOLD
		if car.has("escort"):
			tone=MINT if car.charging else Convoy.TINT
		elif car.has("mail"):
			tone=MINT
		elif car.has("at_gate") or car.get("portal",-1)>=0:
			tone=Gates.TINT
		if not free_mode and int(car.get("gate",0))==chart.route.size()-1:
			tone = MINT
		if not chart.rush or free_mode:
			_arrow(_center+offset.limit_length(_radius),heading,tone,8)
		else:
			draw_dashed_line(_center,_center+offset.limit_length(_radius-12),tone,1.8,5.7)
		var target := Vector2(size.x*0.5,160.0 if not small else 124.0)
		var rect := Rect2(target-Vector2(169,32),Vector2(338,64))
		draw_rect(rect,Color("04101ce3"))
		draw_rect(Rect2(rect.position,Vector2(rect.size.x,3.0)),tone)
		if car.has("jump_goal"):
			_spring(target+Vector2(-136,0),14,car.flight_m>=car.jump_goal)
			var progress := minf(1,car.flight_m/float(car.jump_goal))
			draw_rect(Rect2(rect.position+Vector2(0,rect.size.y-6),Vector2(rect.size.x*progress,6)),MINT if progress>=1 else VIOLET)
		else:
			_arrow(target+Vector2(-136,0),heading,tone,16.0)
		draw_string(ThemeDB.fallback_font,target+Vector2(-104,9),trip,HORIZONTAL_ALIGNMENT_LEFT,266,24,Color.WHITE)
		if car.has("escort") and not car.has("jump_goal"):
			var at := target+Vector2(0,62)
			var copy := "MAINTENIR LES GAZ" if car.charging else "VISER LE SILLAGE"
			if car.escort==3:
				copy="ENREGISTREMENT"
			draw_rect(Rect2(at-Vector2(169,22),Vector2(338,47)),Color("061422ee"))
			draw_rect(Rect2(at+Vector2(-169,21),Vector2(338.0*car.link,6)),tone)
			draw_string(ThemeDB.fallback_font,at+Vector2(-165,7),copy,HORIZONTAL_ALIGNMENT_CENTER,330,21,tone)
		elif car.has("tide") and not car.has("jump_goal"):
			var at := target+Vector2(0,62)
			var hue := GOLD if car.ford_tip=="DIGUE OR" else MINT
			draw_rect(Rect2(at-Vector2(203,25),Vector2(406,48)),Color("061422ee"))
			draw_string(ThemeDB.fallback_font,at+Vector2(-193,8),car.tide+"    ›    "+car.ford_tip,HORIZONTAL_ALIGNMENT_CENTER,386,20,hue)
		elif not free_mode and not chart.forks.is_empty() and _split_tip(target):
			return
		elif not free_mode and not chart.rush:
			_next_turn(target)


# Sort by the signed turn from the incoming course. Keep both names
# stationary as the driver changes lanes, including on the touch HUD.
func _split_tip(center: Vector2) -> bool:
	var gate:=int(car.gate)
	var index:=gate if chart.forks.has(gate) else gate+1
	if not chart.forks.has(index):
		return false
	if gate!=index and destination.distance_to(car.xz)>clampf(float(car.speed)/3.6 * 4.1,164,335):
		return false
	var node:=chart.route[index-1]
	var gold:Vector2=chart.forks[index]
	var right:=(chart.route[index]-node).cross(gold-node)>0.0
	var x:=1.0 if right else -1.0
	for hint: int in 2:
		var active:=gate==index and (int(car.get("choices",0)) & 8 != 0)==(hint==1)
		var shade:=GOLD if hint else ICE
		var text:="RECHARGE" if hint else "COURT"
		var at:=center+Vector2(x*(87.0 if hint else -87.0),60.0)
		var rect:=Rect2(at-Vector2(82.5,23),Vector2(165.0,46))
		draw_rect(rect,shade if active else Color("061422ee"))
		var side:=1 if at.x>center.x else -1
		var ink:=INK if active else shade
		_arrow(at+Vector2(side*65,0),0.0 if side>0 else PI,ink,8.0)
		draw_string(ThemeDB.fallback_font,at+Vector2(-67-side*8,7.0),text,HORIZONTAL_ALIGNMENT_CENTER,134,20,ink)
	return true


func _draw_fleet() -> void:
	var escort:=car.has("escort")
	if freight_page or (mini and escort):
		var last:=Vector2(INF,INF)
		for p: Vector2 in car.freight_line:
			var q:=_plot(p)
			if mini and q.distance_squared_to(_center)>_radius*_radius:
				last=Vector2(INF,INF)
				continue
			if last.is_finite():
				draw_line(last,q,Color(Convoy.TINT,0.65),1.9 if mini else 3.5,true)
			last=q
	for i in 3:
		var at := _plot(car.fleet[i])
		if mini and at.distance_to(_center)>_radius-7.5:
			continue
		var selected := i==int(car.get("escort",-1))
		var heading := Vector2(car.freight_way[i]).angle()+_dir
		var span := 10.0 if mini else 18.0
		if not selected: span*=0.73
		_arrow(at,heading,INK,span+2.6)
		_arrow(at,heading,MINT if selected and car.charging else Convoy.TINT,span)
		if selected:
			draw_arc(at,span+4,0,TAU,22,Color.WHITE,1.8,true)


func _draw_channels() -> void:
	var clock := float(car.get("tide_clock",0.0))
	for ford in chart.fords:
		var tone := Course.Tide.HOT if ford.water(clock)>=0.5 else Course.Tide.LOW
		for j in range(-9,10):
			var spot := _plot(ford.shoal(ford.reach*j/10.0))
			if not mini or spot.distance_to(_center)<_radius-4:
				draw_circle(spot,2.4 if mini else 3.2,GOLD)
		for j in range(-4,5):
			var spot := _plot(ford.center+ford.axis*j*28.5)
			if not mini or spot.distance_to(_center)<_radius-10:
				draw_circle(spot,6.0 if mini else 8.2,Color(tone,0.66))
		var at := _plot(ford.center)
		if not mini or at.distance_to(_center)<_radius-12:
			for j in 2:
				draw_line(at+Vector2(-8,j*5-3),at+Vector2(8,j*5-3),INK,3.8)
				draw_line(at+Vector2(-8,j*5-3),at+Vector2(8,j*5-3),Color.WHITE,1.9)


func show_delivery(job: Dictionary, leg: int = 0) -> void:
	stops = Atlas.itinerary(chart.zone,job) if not job.is_empty() else PackedVector2Array()
	prior = leg
	queue_redraw()


func _draw_delivery() -> void:
	for i in stops.size():
		var p := _plot(stops[i])
		var color := MINT if i<prior else GOLD if i==prior else ICE
		if i<stops.size()-1:
			var b := _plot(stops[i+1])
			var dir := p.direction_to(b)
			draw_dashed_line(p+dir*15.0,b-dir*15.0,color,3.8,8.0)
			_arrow(p.lerp(b,0.64),dir.angle(),color,9)
		draw_circle(p,19.5,INK)
		draw_circle(p,16.0,color)
		draw_string(ThemeDB.fallback_font,p+Vector2(-6,7),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,22,INK)


func _port(at: Vector2, width: float) -> void:
	var left:=at+Vector2(-1,0.65)*width
	var right:=at+Vector2(1,0.65)*width
	var apex:=at-Vector2(0,1.08)*width
	var corners:=PackedVector2Array([left,right,apex,left])
	draw_colored_polygon(PackedVector2Array([left,right,apex]),INK)
	draw_polyline(corners,Gates.TINT,3.8 if width>10 else 2.45,true)


func _legend() -> void:
	var labels := ["Vous","Relais","Départ","Saut","Voie"] if free_mode else ["Vous","Rivaux","Voie","Arrivée"] if chart.rush else ["Vous","Rivaux","Boost","Saut","Voie","Arrivée"]
	if weather_page:
		draw_string(ThemeDB.fallback_font,Vector2(8,size.y+32),"Orange   /   À mesurer       •       Vert   /   Validé       •       Or   /   Objectif atteint",HORIZONTAL_ALIGNMENT_CENTER,size.x-16,20,Color.WHITE)
		return
	if freight_page:
		draw_string(ThemeDB.fallback_font,Vector2(8,size.y+28),"Blanc    /    Vous      •      Orange    /    Trajet des trois cargos",HORIZONTAL_ALIGNMENT_CENTER,size.x-16,23,Color.WHITE)
		return
	var planning := not car.has("xz")
	if planning:
		labels = ["Départ","Relais","Saut","Voie"] if free_mode else ["Départ","Signaux","Voie","Arrivée"] if chart.rush else ["Départ","Boost","Saut","Voie","Arrivée"]
	if free_mode: labels.append_array(["Porte","Faune"])
	elif not chart.forks.is_empty():
		labels = ["Départ","Court","Charge","Arrivée"] if planning else ["Vous","Rivaux","Court","Charge","Arrivée"]
	var font_size := 19 if labels.size()>6 else 21 if labels.size()>4 else 23
	for i in labels.size():
		var p := Vector2(17+i*size.x/labels.size(),size.y+44)
		match labels[i]:
			"Vous": _arrow(p,-PI*0.5,Color.WHITE,15)
			"Rivaux": draw_circle(p,8.0,Color("ff825d"))
			"Court": draw_circle(p,7.5,ICE)
			"Boost","Relais","Charge":
				_diamond(p,GOLD,12)
				_diamond(p,INK,5)
			"Saut": _spring(p,13)
			"Porte": _port(p,12)
			"Faune":
				draw_arc(p,12.0,0,TAU,22,Color("ffbfe1"),2.6,true)
				_diamond(p,GOLD,6)
			"Voie": draw_line(p+Vector2(-11,7),p+Vector2(11,-7),HIGH,6,true)
			"Signaux":
				draw_circle(p,14,ICE)
				draw_string(ThemeDB.fallback_font,p+Vector2(-6,6),"A",HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
			"Départ":
				draw_circle(p,14,MINT)
				_arrow(p,0,INK,8)
			"Arrivée":
				draw_circle(p,15,MINT if chart.rush else GOLD)
				if chart.rush:
					_checkers(p,15)
				else:
					draw_circle(p,12,INK)
					draw_string(ThemeDB.fallback_font,p+Vector2(-6,6),"A",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
		draw_string(ThemeDB.fallback_font,p+Vector2(21,8),labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color.WHITE)


func _checkers(p: Vector2, r: float) -> void:
	for m in 3:
		for n in 3:
			if (m+n)%2==0:
				draw_rect(Rect2(p+Vector2(m-1.5,n-1.5)*r*0.49,Vector2.ONE*r*0.49),INK)


func _next_turn(origin: Vector2) -> void:
	var gate := int(car.gate)
	if gate>=chart.route.size()-1 or destination.distance_to(car.xz)>clampf(float(car.speed)/3.6 * 3.1,120.0,255.0):
		return
	var after := destination.direction_to(chart.route[gate+1])
	var angle := Vector2(car.xz).direction_to(destination).angle_to(after)
	var degrees := absf(rad_to_deg(angle))
	if degrees<25:
		return
	var hue := Color("ff8b67") if degrees>95 else GOLD
	var side := 1.0 if angle>0 else -1.0
	var words := "ÉPINGLE" if degrees>=125 else "SERRÉ" if degrees>82 else "VIRAGE"
	words += "   D" if side>0 else "   G"
	var at := origin+Vector2(0,59)
	draw_rect(Rect2(at-Vector2(139,25),Vector2(278,48)),Color("061422eb"))
	var turn := Vector2.UP.rotated(angle)
	var elbow := at+Vector2(-104,-1)
	draw_line(elbow+Vector2.DOWN*13,elbow,hue,4.5,true)
	draw_line(elbow,elbow+turn*15.0,hue,4.5,true)
	_arrow(elbow+turn*19.0,turn.angle(),hue,9)
	draw_string(ThemeDB.fallback_font,at+Vector2(-64,8),words,HORIZONTAL_ALIGNMENT_LEFT,201,22,hue)


func _draw_rush() -> void:
	var bits := int(car.get("rush_mask",0))
	var chosen := int(car.get("rush_target",0))
	if not mini and not itinerary.is_empty() and (car.has("xz") or bearing!=""):
		var start := _plot(car.get("xz",chart.route[0]))
		for index in itinerary:
			var end := _plot(chart.route[index])
			var tone := GOLD if index==chosen else Color(ICE,0.93)
			draw_line(start,end,INK,7,true)
			draw_dashed_line(start,end,tone,3.8,10)
			_arrow(start.lerp(end,0.58),start.angle_to_point(end),tone,8)
			start = end
	if not mini:
		var grid := _plot(chart.route[0])
		draw_circle(grid,19,INK)
		_arrow(grid,chart.route[0].angle_to_point(chart.route[1]),MINT,15)
	for i in range(1,6):
		var finish := i==5
		var point := _plot(chart.route[i])
		var done := Rush.claimed(bits,i)
		if mini:
			if done or (finish and bits!=15):
				continue
			point = _center+(point-_center).limit_length(_radius-9)
		var shade := MINT if finish else Color("829ba9") if done else GOLD if i==chosen else ICE
		var r := 11.4 if mini else 18.0
		draw_circle(point,r+3.0,INK)
		draw_circle(point,r,shade)
		if finish:
			_checkers(point,r)
		else:
			draw_string(ThemeDB.fallback_font,point+Vector2(-0.49,0.51)*r,"ABCD"[i-1],HORIZONTAL_ALIGNMENT_LEFT,-1,16 if mini else 23,INK)
		if i==chosen:
			draw_arc(point,r+6.0,0,TAU,32,shade,2.7,true)
