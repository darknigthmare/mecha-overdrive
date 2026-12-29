extends Control
## Lens shared by the quays and streets. Route samples refer to the current
## A* path. The lens never owns a waypoint, input event or navigation state.
signal device_changed

const Bindings := preload("res://scripts/input/pilot_bindings.gd")
const AMBER := Color("ffb13b")
const ICE := Color("95e9f1")
const WHITE := Color("fff9ed")
const NIGHT := Color("071019")
const BORDER := Color("8baebb")
const SAFE := Rect2(48,180,1824,730)
const DIAL := ["N","NE","E","SE","S","SO","O","NO"]

var pad_active := false
var contrast := false
var large := false
var _heading := 0.0
var _aim := INF
var _trace := PackedVector2Array()
var _contact := Vector2.INF
var _nav := false
var _screen := false
var _action: Button
var _ink := Color.WHITE

static func shade(canvas: CanvasItem, area: Rect2, top: Color, bottom: Color) -> void:
	var a := area.position
	var b := area.end
	canvas.draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),PackedColorArray([top,top,bottom,bottom]))

static func plate(canvas: CanvasItem, rect: Rect2, upper: Color, lower: Color, bevel := 18.0) -> void:
	var a := rect.position
	var b := rect.end
	canvas.draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),Vector2(b.x,b.y-bevel),Vector2(b.x-bevel,b.y),Vector2(a.x,b.y)]),
		PackedColorArray([upper,upper,lower,lower,lower]))

static func sheet(parent: Control, rect: Rect2, high: bool) -> void:
	var pane := Control.new()
	pane.name = "Terminal"
	pane.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(pane)
	pane.position = rect.position
	pane.size = rect.size
	pane.draw.connect(_screen_plate.bind(pane,high))

static func _screen_plate(pane: Control,high: bool) -> void:
	var extent := pane.size
	plate(pane,Rect2(Vector2.ZERO,extent),Color("112637") if not high else Color.BLACK,Color(NIGHT,0.98),24.0)
	var trim := Color(ICE,0.58)
	pane.draw_line(Vector2.ZERO,Vector2(extent.x,0),trim,3.0)
	pane.draw_polyline(PackedVector2Array([Vector2(0,extent.y),extent-Vector2(24,0),extent-Vector2(0,24),Vector2(extent.x,0)]),Color(ICE,0.27),1.6,true)
	for j in 3:
		var dot := Vector2(12+j*12,18)
		pane.draw_line(dot,dot+Vector2(6,-10),AMBER,5.0,true)

func mount(layer: Control, settings: Dictionary, tint: Color) -> void:
	name = "Visière"
	contrast = bool(settings.get("high_contrast",false))
	large = bool(settings.get("large_text",false))
	_ink = tint.lerp(WHITE,0.2)
	mouse_filter = MOUSE_FILTER_IGNORE
	layer.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

# Head-up actions retain native focus, press and repeat semantics. A physical
# switch legend is painted in the left inset instead of entering the caption.
func _input(event: InputEvent) -> void:
	var using_pad := pad_active
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value)>0.42):
		using_pad = true
	elif event is InputEventKey or event is InputEventScreenTouch or event is InputEventMouseButton:
		using_pad = false
	if pad_active!=using_pad:
		pad_active = using_pad
		device_changed.emit()

func skin(button: Button,settings: Dictionary,heads_up: bool,accent: Color) -> void:
	var high := bool(settings.get("high_contrast",false))
	var id := String(button.name)
	var pad := id.begins_with("race_")
	var use := id=="Use"
	var legend := ""
	var joy := ""
	var plan: Dictionary = settings.get("bindings",{})
	if heads_up:
		match id:
			"View","StreetView":
				legend = Bindings.label(plan,"camera",false)
				joy = Bindings.label(plan,"camera",true)
			"Use":
				legend = Bindings.label(plan,"item",false) if plan.has("key.item") else "E"
				joy = Bindings.label(plan,"item",true)
			"Context": legend = "G"
			"Map":
				legend = Bindings.label(plan,"map",false)
				joy = Bindings.label(plan,"map",true)
	if legend=="Entrée": legend = "Ent."
	if legend=="Espace": legend = "Esp."
	if legend.length()>4: legend = ""
	if joy=="Select": joy = "Sel."
	if joy.length()>4: joy = ""
	var length := maxi(legend.length(),joy.length())
	var inset := (85.0 if length>1 else 72.0) if length>0 else 9.0
	var control_color := AMBER if use else accent
	var normal := Color(NIGHT,0.9 if use else (0.53 if heads_up else 0.40))
	var hover := Color("244656")
	if high: normal = Color.BLACK
	if pad: normal = Color(NIGHT,0.96 if high else 0.68)
	var line := AMBER if use else (ICE if accent==Color.WHITE else accent)
	for state: String in ["normal","hover","pressed","disabled","focus","hover_pressed"]:
		var shape := StyleBoxFlat.new()
		var focus := state=="focus"
		var hit := state=="pressed" or state=="hover_pressed"
		var over := state=="hover" or focus or hit
		shape.bg_color = line if hit else (hover if over else normal)
		shape.draw_center = not focus
		shape.border_color = AMBER if focus else (line if over or use else Color(line,0.45 if not high else 0.91))
		shape.border_width_bottom = 4 if over or use else (3 if pad else 2)
		if focus: shape.set_border_width_all(4)
		shape.skew = Vector2(-0.085 if pad else -0.045,0)
		shape.content_margin_left = inset
		shape.content_margin_right = 9
		shape.content_margin_top = 0
		shape.content_margin_bottom = 0
		button.add_theme_stylebox_override(state,shape)
	button.add_theme_color_override("font_color",control_color)
	button.add_theme_color_override("font_hover_color",WHITE)
	button.add_theme_color_override("font_focus_color",WHITE)
	button.add_theme_color_override("font_pressed_color",NIGHT)
	button.add_theme_color_override("font_hover_pressed_color",NIGHT)
	if length>0:
		device_changed.connect(button.queue_redraw)
		button.draw.connect(_switch.bind(button,legend,joy,inset,line))
	if heads_up:
		button.focus_mode = Control.FOCUS_NONE

func _switch(button: Button, legend: String, joy: String, inset: float, color: Color) -> void:
	var key := joy if pad_active else legend
	if key=="": return
	var mode := button.get_draw_mode()
	var hit := mode==BaseButton.DRAW_PRESSED or mode==BaseButton.DRAW_HOVER_PRESSED
	var box := Rect2(15,(button.size.y-44)*0.5,inset-25,44)
	plate(button,box,NIGHT if hit else color,NIGHT if hit else color.darkened(0.13),7.0)
	var px := 28 if key.length()==1 else (22 if key.length()<4 else 19)
	button.draw_string(button.get_theme_font("font"),box.position+Vector2(0,22+px*0.35),key,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,px,WHITE if hit else NIGHT)

func guide(camera: Camera3D,pilot: Vector3,path: PackedVector2Array,step: int,action: Button,contact: Vector2,ground := Callable(),context := false) -> void:
	var front := -camera.global_basis.z
	_heading = atan2(front.x,-front.z)
	_aim = INF
	_screen = context
	_action = action
	_nav = not path.is_empty() and step<path.size()
	_trace.clear()
	_contact = Vector2.INF
	if _nav:
		# Only project the visible first few metres, with floor elevation on
		# the access ramps. Camera clipping prevents a line across the sky.
		var turn := path[mini(step+3,path.size()-1)]-Vector2(pilot.x,pilot.z)
		_aim = atan2(turn.x,-turn.y)
		for j in range(step,mini(path.size(),step+34)):
			var anchor := project(camera,path[j],ground,0.11)
			if not SAFE.has_point(anchor):
				if not _trace.is_empty(): break
				continue
			_trace.append(anchor)
	elif action.visible:
		_contact = project(camera,contact,ground,0.18)
		# Keep the action on the side of the pilot. The lens, rather than a
		# moving button, tracks the interaction point while turning.
		action.position = Vector2(1196,764)
	queue_redraw()

static func project(camera: Camera3D,point: Vector2,ground: Callable,lift: float) -> Vector2:
	var h := float(ground.call(point)) if ground.is_valid() else 0.0
	var world := Vector3(point.x,h+lift,point.y)
	if camera.is_position_behind(world): return Vector2.INF
	return camera.unproject_position(world)

func _draw() -> void:
	var edge := Color(NIGHT,1.0 if contrast else 0.94)
	shade(self,Rect2(0,0,1920,182),edge,Color(NIGHT,0))
	shade(self,Rect2(0,901,1920,179),Color(NIGHT,0),edge)
	var panel := Color(NIGHT,0.98 if contrast else 0.69)
	plate(self,Rect2(40,34,664,102),panel,Color(NIGHT,0.93 if contrast else 0.52))
	draw_line(Vector2(40,34),Vector2(40,136),_ink,6)
	# Outlined shield and horizon mark indicate a walkable district.
	draw_polyline(PackedVector2Array([Vector2(68,68),Vector2(89,56),Vector2(110,68),Vector2(110,96),Vector2(89,109),Vector2(68,96),Vector2(68,68)]),_ink,4,true)
	draw_polyline(PackedVector2Array([Vector2(76,88),Vector2(89,71),Vector2(102,88)]),WHITE,4,true)
	draw_line(Vector2(89,72),Vector2(89,96),WHITE,3,true)
	if not _screen: _bearing()
	if _trace.size()>1:
		draw_polyline(_trace,Color(NIGHT,0.72),10.0,true)
		draw_polyline(_trace,Color(ICE,0.89),4.0,true)
		for j in range(1,_trace.size(),4):
			var arrow := _trace[j]
			var dir := (arrow-_trace[j-1]).normalized()
			if dir==Vector2.ZERO: continue
			var wing := dir.orthogonal()*9
			draw_polyline(PackedVector2Array([arrow-dir*9-wing,arrow,arrow-dir*9+wing]),WHITE,4.0,true)
	if SAFE.has_point(_contact) and is_instance_valid(_action):
		var end := _action.position+Vector2(0,_action.size.y*0.5)
		var heading := _contact.direction_to(end)
		if end.distance_to(_contact)>70:
			var connector := PackedVector2Array([_contact+heading*20,end-Vector2(44,0),end])
			draw_polyline(connector,Color(NIGHT,0.81),5,true)
			draw_polyline(connector,AMBER,2,true)
		draw_arc(_contact,17,0,TAU,5,NIGHT,9,true)
		draw_arc(_contact,17,0,TAU,5,AMBER,4,true)
		draw_circle(_contact,5,WHITE)
	draw_line(Vector2(60,960),Vector2(1860,960),Color(BORDER,0.48),1.5)
	draw_line(Vector2(60,960),Vector2(131,960),AMBER if _nav else _ink,4.0)

func _bearing() -> void:
	const POS := Vector2(780,94)
	# Clip to the free span between location and actions even in the town.
	plate(self,Rect2(715,35,142,88),Color(NIGHT,0.78),Color(NIGHT,0.56),10)
	var compass := roundi(_heading*4.0/PI)
	var label := String(DIAL[posmod(compass,8)])
	draw_string(get_theme_default_font(),Vector2(715,75),label,HORIZONTAL_ALIGNMENT_CENTER,142,29 if large else 26,WHITE)
	for i in range(-3,4):
		var tick := Vector2(POS.x+6+i*17,POS.y+10)
		draw_line(tick-Vector2(0,14 if i==0 else 8),tick,ICE if i==0 else BORDER,3)
	var turn := wrapf(_aim-_heading,-PI,PI) if _nav else wrapf(-_heading,-PI,PI)
	var x := 786.0+clampf(turn*43,-57,57)
	draw_colored_polygon(PackedVector2Array([Vector2(x,102),Vector2(x+8,114),Vector2(x-8,114)]),AMBER if _nav else ICE)
