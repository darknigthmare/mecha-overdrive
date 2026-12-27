extends "res://scripts/ui/frontier_map.gd"
## Pins are native buttons for keyboard, gamepad, touch and accessibility.
## They use exactly the same projection as the terrain and tide map.
signal revised(path: String)
const Book := preload("res://scripts/world/frontier_roadbook.gd")
const DIAMETER := 64
var path := ""
var hint: Label
var _pins: Array[Button] = []
var _over := -1
var _available := PackedInt32Array()


func build(zone: String, draft: String, notice: Label) -> void:
	planning = true
	set_chart(Course.new(Book.base(zone)),false,[])
	hint = notice
	for i in Book.LETTERS.length():
		var pin := Button.new()
		pin.name="Pin_"+Book.LETTERS[i]
		pin.flat=true
		pin.size=Vector2.ONE*DIAMETER
		pin.position=_pin_center(i)-pin.size*0.5
		pin.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		for state: String in ["normal","focus","pressed","hover","disabled"]:
			pin.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		pin.pressed.connect(_take.bind(i))
		pin.focus_entered.connect(_hover.bind(i))
		pin.focus_exited.connect(_leave.bind(i))
		pin.mouse_entered.connect(_hover.bind(i))
		pin.mouse_exited.connect(_leave.bind(i))
		pin.draw.connect(_render_pin.bind(i))
		_pins.append(pin)
		add_child(pin)
	set_path_text(draft)


# Consume the gesture before BaseButton sees its release. The other input
# devices can still activate the same pins via their normal pressed signal.
const MOUSE := -2
var _pointer := -1
var _before := ""
var _anchor := -1
var _took := false


func _nearest(pos: Vector2, radius: float) -> int:
	var found:=-1
	var closest:=radius*radius
	for i in _pins.size():
		var d:=pos.distance_squared_to(_pin_center(i))
		if d<closest:
			found=i
			closest=d
	return found


func _start(index: int, owner: int) -> void:
	_before=path
	_anchor=index
	_pointer=owner
	_took=false
	_pins[index].grab_focus()
	# Wait for release before removing the last point. Dragging from it
	# extends the current itinerary instead of deleting the starting pin.
	if index in _available:
		_take(index)
		_took=true


func _sweep(index: int) -> void:
	if index<0 or index==_anchor: return
	if not _took:
		var earlier:=path.find(Book.LETTERS[_anchor])
		if earlier<0: return
		var branch:=path.left(earlier+1)
		if not Book.possible(chart.zone,branch,index): return
		set_path_text(branch)
	if index in _available:
		_take(index)
		_took=true
		_pins[index].grab_focus()


func _release(cancelled: bool) -> void:
	if _pointer==-1: return
	_pointer=-1
	if cancelled:
		set_path_text(_before)
	elif not _took:
		_take(_anchor)
	_anchor=-1
	_before=""


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release(true)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not chart: return
	var touch:=event as InputEventScreenTouch
	var slide:=event as InputEventScreenDrag
	var click:=event as InputEventMouseButton
	var move:=event as InputEventMouseMotion
	if not (touch or slide or click or move): return
	if click and click.button_index!=MOUSE_BUTTON_LEFT: return
	# Only the initiating finger or mouse can modify this draft.
	var owner:=touch.index if touch else slide.index if slide else MOUSE
	if _pointer!=-1 and _pointer!=owner:
		get_viewport().set_input_as_handled()
		return
	var pos:=touch.position if touch else slide.position if slide else click.position if click else move.position
	var local:=get_global_transform_with_canvas().affine_inverse()*pos
	if _pointer==-1:
		if not ((touch and touch.pressed) or (click and click.pressed)): return
		var index:=_nearest(local,36.0)
		if index<0: return
		_start(index,owner)
	elif touch or click:
		if event.is_pressed(): return
		_release(event.is_canceled())
	else:
		_sweep(_nearest(local,29.0))
	get_viewport().set_input_as_handled()


func _pin_center(index: int) -> Vector2:
	var point: Vector2=chart.world.nodes[index]
	return size*0.5+point*minf(size.x,size.y)*0.46/Atlas.LIMIT


func _hover(index: int) -> void:
	_over=index
	hint.text=_explain(index)
	queue_redraw()
	_pins[index].queue_redraw()


func _leave(index: int) -> void:
	if _over!=index:
		return
	_over=-1
	_message()
	_pins[index].queue_redraw()
	queue_redraw()


func _explain(index: int) -> String:
	var letter:=Book.LETTERS[index]
	var order:=path.find(letter)
	if order>=0:
		return "Retirer "+letter if order==path.length()-1 else "Repartir de "+letter+" et retirer la suite"
	if index in _available:
		if path.is_empty():
			return "Partir du point "+letter
		var point: Vector2=chart.world.nodes[Book.LETTERS.find(path[-1])]
		return "%s   ›   %s       + %d m"%[path[-1],letter,roundi(point.distance_to(chart.world.nodes[index]))]
	return "Limite de 15 points atteinte" if path.length()==Book.MAX_POINTS else "Liaison fermée. Choisissez un point en blanc."


func _message() -> void:
	if path.is_empty():
		hint.text="Touchez un point, puis glissez vers le suivant."
	elif _available.is_empty() and path.length()<Book.MIN_POINTS:
		hint.text="Impasse. Retirez le dernier point pour bifurquer."
	elif path.length()<Book.MIN_POINTS:
		hint.text="Ajoutez encore %d points en blanc."%(Book.MIN_POINTS-path.length()) if path.length()<3 else "Ajoutez un dernier point en blanc."
	elif _available.is_empty():
		hint.text="Arrivée fixée. Prêt pour le départ."
	else:
		hint.text="Choisissez un point blanc ou prenez le départ."


func set_path_text(value: String) -> void:
	path=value
	_available.clear()
	for i in _pins.size():
		if Book.possible(chart.zone,path,i):
			_available.append(i)
		var pin:=_pins[i]
		pin.accessibility_name="Balise "+Book.LETTERS[i]+". "+_explain(i)
		pin.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if i in _available or path.contains(Book.LETTERS[i]) else Control.CURSOR_ARROW
		pin.queue_redraw()
	_message()
	queue_redraw()
	revised.emit(path)


func _take(index: int) -> void:
	var letter:=Book.LETTERS[index]
	var at:=path.find(letter)
	if at>=0:
		set_path_text(path.left(at if at==path.length()-1 else at+1))
	elif index in _available:
		set_path_text(path+letter)
	else:
		hint.text=_explain(index)


func _draw() -> void:
	super()
	if not chart or path.is_empty():
		return
	var route:=PackedVector2Array()
	for c in path:
		route.append(_pin_center(Book.LETTERS.find(c)))
	if route.size()>1:
		draw_polyline(route,Color(INK,0.78),15,true)
		draw_polyline(route,ICE,5.4,true)
		for i in range(1,route.size()):
			var middle:=route[i-1].lerp(route[i],0.5)
			var heading:=route[i-1].angle_to_point(route[i])
			_arrow(middle,heading,INK,16)
			_arrow(middle,heading,Color.WHITE,11)
	for i in _available:
		var tint:=GOLD if _over==i else Color(ICE,0.34)
		draw_dashed_line(route[-1],_pin_center(i),tint,4.0 if _over==i else 2.5,9.0,true,true)


func _render_pin(index: int) -> void:
	var pin:=_pins[index]
	var center:=pin.size*0.5
	var letter:=Book.LETTERS[index]
	var at:=path.find(letter)
	var active:=pin.has_focus() or _over==index
	var open:=index in _available
	var selected:=at>=0
	var radius:=26.0 if selected or active else 23.0 if open else 17.0
	var tint:=MINT if at==0 else GOLD if selected and at==path.length()-1 else ICE if selected else Color.WHITE if open else Color("8ba3b5")
	if active:
		pin.draw_circle(center,33,INK,true,-1,true)
		pin.draw_arc(center,31,0,TAU,32,GOLD,4.5,true)
	pin.draw_circle(center,radius+2.6,INK,true,-1,true)
	pin.draw_circle(center,radius,tint,true,-1,true)
	if not selected:
		pin.draw_circle(center,radius-(3.0 if open else 1.5),Color("0c2436") if open else Color("1b3444"),true,-1,true)
	var font:=ThemeDB.fallback_font
	var pixels:=27 if selected or open or active else 19
	pin.draw_string(font,Vector2(0,center.y+pixels*0.35),letter,HORIZONTAL_ALIGNMENT_CENTER,pin.size.x,pixels,INK if selected else tint)
	if selected:
		var mark:=center+Vector2(23,-22)
		pin.draw_circle(mark,13.2,INK,true,-1,true)
		pin.draw_string(font,mark+Vector2(-16,6),str(at+1),HORIZONTAL_ALIGNMENT_CENTER,32,17,tint)
