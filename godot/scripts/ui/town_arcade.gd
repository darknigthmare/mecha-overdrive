extends Control
signal finished(game: String,score: int)
const GOLD := Color("ffcb51")
const TEAL := Color("5de6ff")
const RED := Color("ff8368")
const GATES := [0.0,-0.43,0.41,0.0,0.46,-0.4,-0.4,0.43,0.0,-0.38]
var game := ""
var elapsed := 0.0
var green := 0
var delay := 0.0
var rider: RacerState
var gates := 0
var score := 0
var _turn := 0.0
var _buffer := 0.0
var _side := 1.0

func open(mode: String, port: Dictionary, profile: Dictionary) -> void:
	game = mode
	_side = -1.0 if int(port.index)%2==1 else 1.0
	delay = randf_range(1.7,3.8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if mode=="gates":
		var id := String(profile.selected_chassis)
		rider = RacerState.new()
		rider.configure({"is_player":true,"chassis_id":id,"locomotion_id":profile.locomotions[id],
			"upgrades":profile.upgrades[id],"track_length":1300.0,"total_laps":1,"track_width":36.0})

func turn(side: float) -> void:
	_turn = side

func _process(dt: float) -> void:
	if game=="": return
	elapsed += minf(dt,0.12)
	if game=="clock":
		if green==0 and elapsed>=delay: green = Time.get_ticks_msec()
		if green>0 and Time.get_ticks_msec()-green>4000:
			_finish(0)
			return
	else:
		var axis := _turn if not is_zero_approx(_turn) else Input.get_axis("ui_left","ui_right")
		if Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_A): axis = -1
		if Input.is_key_pressed(KEY_D): axis = 1
		advance(minf(dt,0.12),axis)
	queue_redraw()

func advance(dt: float,axis: float) -> void:
	_buffer += dt
	while _buffer>=1.0/60 and gates<10:
		_buffer -= 1.0/60
		rider.step(1.0/60,{"throttle":1.0,"steer":axis}, {"elapsed":elapsed,"speed_multiplier":0.86})
		if rider.distance>=_metres(gates):
			if absf(rider.lane-_side*float(GATES[gates]))<=0.235: score+=1
			gates+=1
			if gates==10:
				_finish(score)
				return

func _metres(i: int) -> float:
	return 72.0+62.0*i

func fire() -> void:
	if game!="clock": return
	var reaction := Time.get_ticks_msec()-green
	_finish(0 if green==0 or reaction>4000 else maxi(1,reaction))

func _finish(result: int) -> void:
	var mode := game
	game = ""
	finished.emit(mode,result)

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO,size),Color("0d2032"))
	if game=="clock":
		for i in 3:
			var p := Vector2(size.x*0.5+(i-1)*185,171)
			var col := Color("60ff90") if green>0 else RED
			draw_circle(p,76,col.darkened(0.65))
			draw_circle(p,61,col)
		draw_string(font, Vector2(0,321),"GO !" if green>0 else "ATTENDEZ LE VERT",HORIZONTAL_ALIGNMENT_CENTER,size.x,41,Color.WHITE)
		return
	if rider==null: return
	var center := size.x*0.5
	var stop := 360.0
	for x: float in [-460.0,460.0]:
		draw_line(Vector2(center+x,0),Vector2(center+x,size.y),TEAL,6)
	for i in range(gates,10):
		var y := stop-(_metres(i)-rider.distance)*2.1
		if y<0: break
		var goal := center+float(GATES[i])*_side*445.0
		draw_line(Vector2(center-453,y),Vector2(goal-105,y),RED,10)
		draw_line(Vector2(center+453,y),Vector2(goal+105,y),RED,10)
		draw_line(Vector2(goal-102,y),Vector2(goal+102,y),Color("5bb886"),3)
	draw_string(font,Vector2(12,65),"%d / 10"%score,HORIZONTAL_ALIGNMENT_CENTER,146,30,GOLD)
	draw_string(font,Vector2(size.x-176,65),"%d km/h"%roundi(rider.speed*3.6),HORIZONTAL_ALIGNMENT_CENTER,174,26,TEAL)
	var x := center+rider.lane*445.0
	draw_rect(Rect2(x-30,stop,60,37),TEAL)
	draw_rect(Rect2(x-20,stop-20,40,31),GOLD)
	for side: int in [-1,1]:
		draw_rect(Rect2(x+side*35-6,stop-13,12,53),Color.WHITE)
