extends Node3D
## Metres in deck space. The open forecourt and service street are connected
## around both sides of each stall. A walkable route never crosses a counter.
signal delivery_completed

const District := preload("res://scripts/world/dock_district.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const Shift := preload("res://scripts/world/dock_shift.gd")
const Paint := preload("res://scripts/visual/dock_paint.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Hoist := preload("res://scripts/world/dock_hoist.gd")
const Ship := preload("res://scripts/world/dock_ship.gd")
const PAD := Vector2(-37,15)
const BOUNDS := Rect2(-47, -23, 138, 49)
const SHIPS := [-11, -33, 11, 33]
const OWNERS := ["HANGAR 08", "ROOK CALDER", "IRIS QUELL", "MARA VEX"]
const TINT := [Color("64efff"), Color("ffc45c"), Color("ff81da"), Color("ff586c")]
const CYAN := Color("5bdef6")
const GOLD := Color("ffcb51")
const STEEL := Color("536984")
const DARK := Color("132437")
const PALE := Color("ccdeec")
const MERCHANTS := ["PIÈCES NEUVES", "PC DE PISTE", "LA CASSE"]
const COUNTERS := [-21, 0, 21]
const COLORS := [Color("5af2b9"), Color("86ceff"), Color("ff914f")]
var hoists: Array[Hoist] = []
var district: District
var shift: Shift
var port: Dictionary = {}
var obstacles: Array[Rect2] = []
var locations: Array[Dictionary] = []
var traffic: Array[Pilot] = []
var workers: Array[Pilot] = []
var _hull := Batch.new()
var _lit := Batch.new()
var pad := Node3D.new()
var _quiet := false
var _time := 0.0
var shadows := false
var lit := true

func make(quiet: bool) -> void:
	_quiet = quiet
	Paint.light(self,port,shadows)
	_hall()
	for i in SHIPS.size():
		var bay := Node3D.new()
		bay.name = "Quai%d" % (i + 1)
		add_child(bay)
		var x := float(SHIPS[i])
		bay.position = Vector3(x, 0, -12)
		for obstacle: Rect2 in Ship.build(bay, i, TINT[i], OWNERS[i], quiet):
			obstacles.append(Rect2(obstacle.position + Vector2(x, -12), obstacle.size))
		locations.append({"pos":Vector2(x, -17.8), "label":OWNERS[i], "tint":TINT[i], "kind":"cab", "index":i})
		_marker(x, -17.8, TINT[i])
		_letter(self, OWNERS[i], Vector3(x, 5.85, -9.0), TINT[i], 0.013)
		_letter(self, ("%02d" % (i + 1)) + "     /     " + OWNERS[i], Vector3(x, 0.044, 0.12), TINT[i], 0.008, true)
		for s: float in [-1, 1]:
			_hull.box(Vector3(x + 8.92*s, 0.015, -11), Vector3(0.25, 0.014, 22), STEEL)
			for k in 6:
				_lit.box(Vector3(x + 8.92*s, 0.03, -1.6 - k*3.6), Vector3(0.12, 0.02, 2.72), TINT[i])
			for k in 4:
				_lit.box(Vector3(x + 0.29*s, 0.028, -1.04 - k*0.57), Vector3(0.66, 0.018, 0.105), TINT[i], Vector3(0, -s*0.50, 0))
		# Team chief by the ramp, leaving the central aisle accessible.
		var uniform := Style.rival(Shift.IDS[i]) if i>0 else {"pilot":0,"suit":0}
		var chief := _worker(Vector3(x - 2.6, 0.04, -1.4), uniform.pilot, uniform.suit, TINT[i])
		chief.rotation.y = PI + 0.52
		locations.append({"pos":Vector2(x - 2.38, -0.33), "label": "ATELIER" if i == 0 else OWNERS[i], "tint":TINT[i], "kind":"ramp", "index":i})
		obstacles.append(Rect2(x - 2.91, -1.64, 0.62, 0.56))
		var hoist := Hoist.new()
		add_child(hoist)
		hoist.install(x,i,TINT[i],_hull,_lit,quiet or not lit)
		hoists.append(hoist)
		obstacles.append(Rect2(x-4.77,-1.89,1.3,1.18))
	for i in 3:
		_stall(i)
	add_child(pad)
	pad.position = Vector3(PAD.x,0,PAD.y)
	_hull.piston(pad.position+Vector3.UP*0.095,4.62,0.19,DARK)
	_lit.piston(pad.position+Vector3.UP*0.21,4.49,0.049,GOLD)
	_hull.piston(pad.position+Vector3.UP*0.28,4.41,0.125,STEEL)
	for j in 28:
		var theta := TAU*j/28
		_lit.box(pad.position+Vector3(sin(theta)*4,0.35,cos(theta)*4),Vector3(0.45,0.015,0.124),GOLD,Vector3(0,theta,0))
	obstacles.append(Rect2(PAD-Vector2(4.5,4.5),Vector2(9,9)))
	locations.append({"pos":PAD+Vector2(0,6.1),"label":"MON MÉCHA","kind":"pad","index":0,"tint":GOLD})
	_marker(PAD.x,PAD.y+6.1,GOLD)
	_letter(self,"ATELIER     /     08",Vector3(PAD.x,0.042,PAD.y+7.13),GOLD,0.008,true)
	var structure := _hull.mount(self, "Structure", Batch.coating())
	Paint.finish(structure,"deck",port.color,shadows)
	var bays := PackedVector3Array()
	for i: int in [1,0,2,3]:
		var color: Color = TINT[i]
		if RenderingServer.get_current_rendering_method()!="gl_compatibility": color = color.srgb_to_linear()
		bays.append(Vector3(color.r,color.g,color.b))
	(structure.material_override as ShaderMaterial).set_shader_parameter("bay_color",bays)
	if lit:
		for i in 4:
			Paint.lamp(self,Vector3(SHIPS[i],2.65,-2.77),TINT[i],7.6,1.65)
			Paint.lamp(self,Vector3(SHIPS[i],3.2,-17.8),TINT[i],5.4,1.40)
		for i in 3:
			Paint.lamp(self,Vector3(COUNTERS[i],2.6,17.6),COLORS[i],5.6,1.75)
		Paint.lamp(self,Vector3(PAD.x,3.8,PAD.y),GOLD,9,1.92)
	_lit.mount(self, "Signalétique", Batch.coating(true))
	for i in 6:
		var walker := Pilot.new()
		add_child(walker)
		var cargo := i % 3 == 0
		# Two freight handlers keep the two-handed cargo rig. Other travellers
		# rotate by port, with both ground and airborne forms on each deck.
		var species := i if cargo else 6 + posmod(int(port.get("index",0))*2+i%3-1+(6 if i>2 else 0),12)
		walker.fit(species, i % 4, TINT[i%4], quiet, cargo, not cargo)
		walker.position = Vector3(-37 + i*14, 0.02, 2.2+i*1.35)
		walker.rotation.y = PI * 0.62
		traffic.append(walker)
	advance(0.0, Vector2(SHIPS[0], 4))

func add_district() -> void:
	district = District.new()
	add_child(district)
	district.install(port,obstacles,_quiet)
	locations.append({"pos":District.LOOKOUT,"label":"Belvédère","kind":"lookout","index":0,"tint":port.color})
	locations.append({"pos":district.counter,"label":"Comptoir Est","kind":"stall","index":0,"tint":port.color})
	locations.append({"pos":Vector2(-44,5),"label":"Ville","kind":"town","index":0,"tint":port.color})
	var gate := Batch.new()
	for side: int in [-1,1]:
		gate.box(Vector3(-46.8,1.9,5+side*2.56),Vector3(0.60,3.8,0.61),port.color)
	gate.box(Vector3(-46.8,3.78,5),Vector3(0.7,0.31,5.6),port.color)
	_marker(-44,5,port.color,gate)
	gate.mount(self,"PortiqueVille",Batch.coating(true))
	_letter(self,"VERS LA VILLE",Vector3(-43.8,0.09,6.6),port.color,0.008,true)
	_letter(district.counter_room,"PIÈCES   /   "+String(port.vendor).to_upper(),Vector3(0,0.56,1.67),port.color,0.005)
	_letter(self,"BELVÉDÈRE   ›",Vector3(42.4,0.043,4.0),port.color,0.009,true)
	_letter(self,String(port.site).to_upper(),Vector3(48.9,4.57,1.08),port.color,0.008)
	_letter(district,"ESSAIS    /    "+String(port.name).to_upper(),Vector3(75,0.047,-16.3),port.color,0.009,true)


func floor_at(at: Vector2) -> float:
	return district.floor_at(at) if district else 0.0


func frame_district(camera: Camera3D, at: Vector2, high: bool, orbit := false) -> void:
	if district: district.frame(camera,at,high,orbit)


func _hall() -> void:
	_hull.box(Vector3(0,-0.17,1), Vector3(100,0.3,54), Color("101a2b"))
	for ix in range(-12,13):
		for iz in range(-6,7):
			var col := Color("35455b") if (ix + iz) % 2 == 0 else Color("304156")
			if iz in [1,2]: col = Color("495566")
			_hull.box(Vector3(ix * 4,-0.06,iz * 4), Vector3(3.964,0.12,3.966), col)
	for z: float in [1.32, 9.16, 22.72]:
		_hull.box(Vector3(0,0.011,z), Vector3(96,0.014,0.26), DARK)
		for x in range(-47,48,3):
			_lit.box(Vector3(x,0.023,z), Vector3(1.78,0.01,0.073), PALE)
	for x in range(-45,46,6):
		for s: float in [-1,1]:
			_hull.box(Vector3(x+s*0.21,0.02,5.25), Vector3(0.16,0.016,0.92), GOLD, Vector3(0,s*0.44,0))
	# Windows, cross braces and a stack of freight decks beyond the berth.
	for x in range(-48,49,8):
		_hull.box(Vector3(x,7,-24.65), Vector3(0.82,14.4,1.05), STEEL)
		_hull.box(Vector3(x,9,-23.9), Vector3(0.42,5.7,0.21), DARK)
		_lit.box(Vector3(x,9,-23.76), Vector3(0.12,4.4,0.06), CYAN)
		_hull.box(Vector3(x,10,-22), Vector3(0.62,10.4,0.69), DARK, Vector3(0.79,0,0))
		if x > 22: continue
		var top := 7.0 + 2.7*sin(x)
		_hull.box(Vector3(x*1.3, -3, -47),Vector3(7,top*2,8),DARK)
		for k in 5:
			_lit.box(Vector3(x*1.3,top-4-k*1.1,-42.9),Vector3(5,0.16,0.14),CYAN if k!=1 else GOLD)
	for y: float in [0.42, 6.8, 11.6]:
		_hull.box(Vector3(0,y,-24.9), Vector3(100,0.94,1.3), DARK)
		_lit.box(Vector3(0,y,-24.15), Vector3(100,0.082,0.14), CYAN)
	for s: float in [-1,1]:
		if s<0:
			_hull.box(Vector3(48.9*s,3,1), Vector3(2,6,54), DARK)
		else:
			_hull.box(Vector3(48.9,3,-12.5),Vector3(2,6,27),DARK)
			_hull.box(Vector3(48.9,3,18.5),Vector3(2,6,19),DARK)
		for k in range(-22,27,4):
			if s>0 and k in [2,6]: continue
			_hull.box(Vector3(47.8*s,3,k), Vector3(0.5,6.6,0.42), STEEL)
			_lit.box(Vector3(47.45*s,2.1,k), Vector3(0.1,2.6,0.18), GOLD)
	_hull.box(Vector3(0,0.3,27.5),Vector3(100,0.6,1),STEEL)

func _letter(parent: Node3D, words: String, at: Vector3, tint: Color, pixels: float, ground := false) -> void:
	var text := Label3D.new()
	text.text = words
	text.font_size = 60
	text.outline_size = 9 if not ground else 1
	text.pixel_size = pixels
	text.position = at
	text.modulate = tint
	text.visibility_range_end = 48
	if ground:
		text.rotation.x = -PI/2
	parent.add_child(text)

func _marker(x: float, z: float, tint: Color, batch: Batch = _lit) -> void:
	for i in 12:
		var a := i * TAU / 12.0
		batch.box(Vector3(x+sin(a)*0.82,0.075,z+cos(a)*0.82),Vector3(0.34,0.012,0.064),tint,Vector3(0,a,0))

func _worker(at: Vector3, species: int, suit: int, paint: Color) -> Node3D:
	var person := Pilot.new()
	add_child(person)
	person.fit(species,suit,paint,_quiet)
	person.position = at
	person.rotation.y = PI
	workers.append(person)
	return person

func _crate(batch: Batch, at: Vector3, tint: Color) -> void:
	batch.box(at+Vector3.UP*0.48,Vector3(1.28,0.96,1.14),DARK)
	batch.box(at+Vector3.UP*0.54,Vector3(1.30,0.69,1.16),STEEL)
	for s: float in [-1, 1]:
		batch.box(at+Vector3(s*0.43,0.52,0), Vector3(0.085,0.985,1.18),tint)

func _stall(i: int) -> void:
	var x := float(COUNTERS[i])
	var tint: Color = COLORS[i]
	var room := Node3D.new()
	room.position.x = x
	add_child(room)
	var shell := Batch.new()
	var light := Batch.new()
	shell.box(Vector3(0,3.04,14.01),Vector3(7.23,0.87,0.16),DARK)
	shell.box(Vector3(0,1.76,12.76),Vector3(12,3.5,0.35),DARK)
	shell.box(Vector3(0,3.62,12.93),Vector3(12.37,0.43,1.36),STEEL)
	light.box(Vector3(0,3.64,13.65),Vector3(12.2,0.13,0.10),tint)
	_letter(room, MERCHANTS[i], Vector3(0, 3.03, 14.19), tint, 0.0105)
	shell.box(Vector3(0,0.51,16.42),Vector3(11.9,1.02,1.18),STEEL)
	shell.box(Vector3(0,0.99,16.42),Vector3(12.1,0.14,1.22),DARK)
	light.box(Vector3(0,0.73,17.04),Vector3(11.86,0.072,0.042),tint)
	for s: float in [-1,1]:
		shell.box(Vector3(5.7*s,1.74,14.42),Vector3(0.48,3.45,3.2),STEEL)
		light.box(Vector3(5.7*s,1.95,16.07),Vector3(0.23,2.81,0.09),tint)
		for y: float in [0.62,1.46,2.29]:
			shell.box(Vector3(3.74*s,y,13.56),Vector3(3.42,0.12,1),STEEL)
			for j in 3:
				var p := Vector3((2.69+j)*s,y+0.39,13.64)
				if i==0:
					shell.piston(p,0.258,0.64,PALE)
					light.piston(p+Vector3.UP*0.05,0.27,0.16,tint)
				elif i==2:
					shell.piston(p,0.327,0.46,DARK,Vector3(1.27,0,0.46*j))
					shell.piston(p+Vector3(0,0.05,0.21),0.17,0.29,GOLD,Vector3(1.27,0,0.46*j))
				else:
					shell.box(p,Vector3(0.86,0.59,0.1),DARK)
					light.box(p+Vector3(0,0.12*sin(j+y),0.072),Vector3(0.57,0.088,0.041),tint)
	if i==2:
		for j in 4:
			_crate(shell,Vector3(6.88+1.41*(j%2),0.02,13.53+1.44*(j/2)),GOLD)
		obstacles.append(Rect2(x+6.18,12.81,2.8,3.0))
	var till := -4.74 if i==2 else -2.87
	shell.box(Vector3(till,1.38,16.4), Vector3(1.54,0.64,0.19), DARK, Vector3(-0.2,0,0))
	light.box(Vector3(till,1.42,16.54), Vector3(1.25,0.19,0.04), tint)
	var species := int([2,0,4][i])
	var suit := i
	var paint := tint
	if i != 1 and not port.is_empty():
		var local := int(port.index)
		species = (species + local) % Pilot.Portrait.SKIN.size()
		suit = (suit + local) % Pilot.Wardrobe.COATS.size()
		paint = tint.lerp(port.color,0.71)
		var merchant := String(port.vendor if i==0 else port.breaker)
		shell.box(Vector3(0,2.38,14.01),Vector3(3.84,0.4,0.16),DARK)
		_letter(room,merchant,Vector3(0,2.38,14.15),paint.lightened(0.35),0.0058)
	shell.mount(room, "Stand", Batch.coating())
	light.mount(room, "Néons", Batch.coating(true))
	_worker(Vector3(x,0.02,15.46),species,suit,paint)
	obstacles.append(Rect2(x-6.1,12.51,12.2,4.6))
	locations.append({"pos":Vector2(x,18.55),"label":MERCHANTS[i],"tint":tint,"kind":"stall","index":i})
	_marker(x,18.55,tint)
	_letter(self, MERCHANTS[i], Vector3(x,0.044,10.86),tint,0.008,true)

func start_shift(result: Dictionary, offers: Array[Dictionary], delivery: bool) -> void:
	if is_instance_valid(shift):
		shift.release()
		shift.free()
	shift = Shift.new()
	shift.name = "Equipe"
	add_child(shift)
	shift.delivery_completed.connect(delivery_completed.emit)
	shift.setup(workers,TINT,result,offers,delivery,_quiet,locations[10].pos)


func rival_line(index: int) -> String:
	return shift.line(index) if shift else ""


func delivery_hint() -> String:
	return shift.hint() if shift else ""


func advance(delta: float, player: Vector2, walking := true) -> void:
	var tier := int(get_viewport().get_meta(&"weather_quality",1)) if is_inside_tree() else 1
	for hoist in hoists:
		hoist.advance(delta if walking else 0.0,player,tier)
	_time += delta
	pad.visible = player.distance_to(PAD)<27.0
	if district: district.advance(delta,player)
	if _quiet: return
	if shift: shift.advance(delta,player)
	for i in workers.size():
		if shift and i in [1,2,3]: continue
		workers[i].pose(Vector2.ZERO,0,_time+i,true)
	for i in traffic.size():
		var person := traffic[i]
		var cycle := _time*0.046 + i*1.72
		var next := 40.2 * sin(cycle)
		var dx := next - person.position.x
		person.pose(Vector2(signf(dx),0),absf(dx),_time)
		person.position.x = next
		var gap := maxf(0, 1.0-absf(next-player.x)*0.46)
		var lane := 2.2+i*1.35
		person.position.z = lane + gap * (1.0 if lane>=player.y else -1.0) * maxf(0,1.03-absf(lane-player.y))
