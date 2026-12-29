extends Node3D
## Eight walkable compartments, separated by the transverse passage.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Orbit := preload("res://scripts/world/ship_orbit.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Factory := preload("res://scripts/mecha/mecha_factory.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const Fleet := preload("res://scripts/data/ship_fleet.gd")
const Salvage := preload("res://scripts/data/salvage.gd")
const Team := preload("res://scripts/data/dock_team.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const ROOM := ["Atelier","Cockpit","Baie panoramique","Hangar","Cabine","Équipage","Salle tactique","Soute"]
const ACTION := ["Banc de montage","Table de navigation","Observer l’orbite","Parc de méchas","Décorer la cabine","Parler à l’équipe","Étudier les rivaux","Registre des épaves"]
const WALL := Color("233650")
const FLOOR := Color("304761")
const METAL := Color("9ab7c8")
const NIGHT := Color("091626")
const GOLD := Color("ffcd74")
var orbit := Orbit.new()
var stations: Array[Vector2] = []
var obstacles: Array[Rect2] = []
var crew: Array[Pilot] = []
var bounds: Rect2
var _bay := Node3D.new()
var _cargo := Node3D.new()
var _holo := Node3D.new()
var _save: SaveSystemService
var _ship: Dictionary
var _trim: Color
var _quiet: bool
var _clock := 0.0
var _base := Batch.new()
var _glow := Batch.new()
var _pads: Array[Dictionary] = []
var _cargo_machine: RacerVisual
var _selected := ""


func build(save: SaveSystemService, quiet: bool) -> void:
	_save=save
	_ship=Fleet.read(save.profile.get("ship"))
	_trim=Fleet.PAINTS[_ship.paint].color
	_quiet=quiet
	_light()
	add_child(orbit)
	orbit.install(_ship,save.profile.port_id,quiet)
	add_child(_bay)
	add_child(_cargo)
	add_child(_holo)
	_corridor()
	_workshop()
	_bridge()
	_panorama()
	_hangar()
	_cabin()
	_mess()
	_tactical()
	_hold()
	_base.mount(self,"Pont",Batch.coating())
	_glow.mount(self,"Balises",Batch.coating(true))


func _light() -> void:
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("050c1b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cbe4ff")
	env.ambient_light_energy = .84
	preload("res://scripts/visual/scene_light.gd").new().install(self,env,"ship","orbital")
	sky.environment=env
	add_child(sky)
	for i in 2:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees=Vector3(-56 if i==0 else -24,23 if i==0 else 158,0)
		lamp.light_color=Color("fff0d6") if i==0 else Color("75ccff")
		lamp.light_energy=1.48 if i==0 else .97
		add_child(lamp)


func _text(words: String,pos: Vector3,tint: Color,pixel := .009,flat := false) -> void:
	var line := Label3D.new()
	line.text=words
	line.position=pos
	line.font_size=54
	line.pixel_size=pixel
	line.outline_size=3 if flat else 8
	line.modulate=tint
	line.visibility_range_end=26
	if flat: line.rotation.x=-PI*.5
	add_child(line)


func _wall(x: float,z: float,w: float,d: float,h: float,col:=WALL) -> void:
	obstacles.append(Rect2(x-w*.5,z-d*.5,w,d).grow(.36))
	_base.box(Vector3(x,h*.5,z),Vector3(w,h,d),col)
	_glow.box(Vector3(x,h+.014,z),Vector3(w*.94,.028,d*.70),_trim.darkened(.44))


func _corridor() -> void:
	var east := 32.0+4.0*(Fleet.berths(_ship)-2)
	var west := -38.0 if "garden" in _ship.kits else -32.0
	bounds=Rect2(west+.5,-15.5,east-west-1,31)
	_base.box(Vector3((west+east)/2,-.20,0),Vector3(east-west,.32,32),NIGHT)
	for ix in range(int(west/2),int(east/2)):
		for iz in range(-8,8):
			var col := FLOOR if posmod(ix+iz,2)==0 else FLOOR.darkened(.10)
			if iz in [-1,0]: col=METAL.darkened(.48)
			_base.box(Vector3(2*ix+1,-.05,2*iz+1),Vector3(1.973,.1,1.975),col)
		for edge: int in [-1,1]:
			_glow.box(Vector3(ix*2+1,.014,edge*2.08),Vector3(1.88,.022,.053),_trim)
			_base.box(Vector3(ix*2+1,.09,edge*15.90),Vector3(2,.18,.18),WALL)
	for side: int in [-1,1]:
		var north:=side<0
		for i in 4:
			var x := -24.0+16*i
			var id := i if north else i+4
			var z:=side*3.0
			stations.append(Vector2(x, -9.0 if north else 10.0))
			for dir: int in [-1,1]:
				_wall(x+dir*5.15,z,5.7,.34,.64)
				_wall(x+dir*2.37,z,.34,.50,1.24,METAL)
				_glow.box(Vector3(x+dir*2.04,.02,side*5.15),Vector3(.082,.04,4.7),_trim)
			_text(String(ROOM[id]).to_upper(),Vector3(x,.06,side*1.35),Color.WHITE,.009,true)
			for k in 18:
				var a:=k*TAU/18.0
				_glow.box(Vector3(x+sin(a),.045,stations[id].y+cos(a)),Vector3(.28,.025,.063),GOLD,Vector3(0,a,0))
		for x: int in [-16,0,16]:
			_wall(x,side*9.5,.37,13,1.22)
			for n in 4:
				_wall(x,side*(3.25+n*4),.56,.54,2.38)
		_wall(west,side*8,.32,16,1.3)
		_wall(east,side*8,.32,16,1.3)
		_wall(0.0,side*15.91,64,.28,.7)
	for x: int in [-16,16]:
		_base.box(Vector3(x,.018,0),Vector3(1.33,.034,.15),METAL)
		for half: int in [-1,1]:
			_glow.box(Vector3(x+signi(x)*.51,.02,half*.21),Vector3(.73,.04,.13),GOLD,Vector3(0,half*signi(x)*.71,0))
	if east>32:
		_wall((east+32)/2,3,east-32,.35,.87)
		_wall((east+32)/2,9.5,east-32,12.7,.15)
		_wall((east+32)/2,-3,east-32,.35,.87)
		_wall((east+32)/2,-15.9,east-32,.28,.7)
	if west< -32:
		_wall(-35,-9.5,6,12.7,.15)
		_wall(-35,3,6,.35,.89)
		_wall(-35,15.9,6,.28,.7)
	_text("08    /    "+String(Fleet.HULLS[_ship.model].name).to_upper(),Vector3(0,.05,0),_trim,.012,true)


func _terminal(x: float,z: float,width: float,tint: Color) -> void:
	_wall(x,z,width,1.22,1.08,NIGHT)
	for i in 3:
		var screen := Vector3(x+width*(i-1)*.31,1.40,z-.20)
		_base.box(screen,Vector3(width*.3,.67,.09),METAL,Vector3(-.32,0,0))
		_glow.box(screen+Vector3(0,.020,.064),Vector3(width*.27,.54,.037),tint.darkened(.51),Vector3(-.32,0,0))
		for n in 3:
			_glow.box(screen+Vector3(-.05,.14-.11*n,.105+.04*n),Vector3(width*(.12+.026*n),.042,.016),tint)
		_glow.box(screen+Vector3(0,-.303,.57),Vector3(width*.26,.03,.13),GOLD if i==1 else tint)


func _seat(x: float,z: float,tint: Color) -> void:
	_wall(x,z,1.04,1.0,.62,NIGHT)
	_base.box(Vector3(x,.69,z),Vector3(1.11,.16,1.12),tint)
	_base.box(Vector3(x,1.12,z+.47),Vector3(1.11,.89,.24),tint)


func _worker(at: Vector3,skin: int,suit: int,tint: Color,caption: String,tool: String="") -> void:
	var npc := Pilot.new()
	add_child(npc)
	npc.fit(skin,suit,tint,_quiet)
	npc.position=at
	npc.rotation.y=PI
	crew.append(npc)
	if tool!="": _equip(npc,tool,tint)
	obstacles.append(Rect2(at.x-.76,at.z-.71,1.52,1.42))
	_text(caption,at+Vector3(0,2.53,0),tint,.008)


func _equip(npc: Pilot,tool: String,tint: Color) -> void:
	var prop:=Batch.new()
	match tool:
		"wrench":
			prop.box(Vector3(0,0,-.17),Vector3(.035,.032,.47),METAL)
			for dir: int in [-1,1]:
				prop.box(Vector3(.083*dir,0,-.45),Vector3(.08,.11,.21),GOLD,Vector3(0,-dir*.31,0))
		"tablet":
			prop.box(Vector3(-.224,0,0),Vector3(.48,.034,.31),NIGHT)
			for i in 4:
				prop.box(Vector3(-.384+i*.095,.022,-.032+i*.016),Vector3(.065,.01,.101+.03*i),tint)
		"gauge":
			prop.box(Vector3(0,0,-.12),Vector3(.037,.034,.35),NIGHT)
			prop.piston(Vector3(0,0,-.25),.19,.12,METAL)
			prop.piston(Vector3(0,.067,-.25),.16,.03,NIGHT)
			prop.box(Vector3(.036,.086,-.29),Vector3(.036,.01,.18),GOLD,Vector3(0,-.58,0))
	var item:=prop.mount(npc.arms[1],tool,Batch.coating())
	item.position=Pilot.Grip.socket(1.0)
	item.rotation.x=0.56-PI/2 if tool=="tablet" else 0.56
	npc.set_grip(1,0.9)
	npc.set_meta("tool",tool)


func _work(npc: Pilot,t: float,at: Vector2) -> void:
	var tool:=String(npc.get_meta("tool",""))
	npc.pose(Vector2.ZERO,0,t)
	var cycle:=0.0 if _quiet else sin(t*1.83)
	if tool!="": npc.set_grip(1,0.9,-0.07+0.05*cycle)
	match tool:
		"tablet":
			for arm in npc.arms: arm.rotation.x=1.05+cycle*.12
			var display := npc.arms[1].get_node("tablet") as Node3D
			npc.touch_panel(display.to_global(Vector3(-0.29,0.029,-0.021)),smoothstep(-0.84,0.18,cycle))
			npc.head.rotation.x=-.26+cycle*.08
		"wrench":
			npc.arms[1].rotation.x=.94+.15*cycle
			npc.arms[1].rotation.y=.26+cycle*.33
			npc.arms[0].rotation.x=.92
			npc.head.rotation.x=-.22
		"gauge":
			npc.arms[1].rotation.x=.92+.38*cycle
			npc.head.rotation.x=-.34+cycle*.18
		_:
			var towards:=at-Vector2(npc.position.x,npc.position.z)
			if not _quiet and towards.length_squared()<18 and towards.y>0:
				npc.head.rotation.y=clampf(atan2(towards.x,towards.y),-.68,.68)
				npc.arms[0].rotation.x=1.92+.19*cycle


func _window(x: float) -> void:
	for i in 5:
		var dx := x+(i-2)*3.86
		_base.box(Vector3(dx,2.97,-15.85),Vector3(.18,5.8,.29),METAL,Vector3(0,0,.09*(i-2)))
		_glow.box(Vector3(dx,1.47,-15.64),Vector3(.10,1.22,.053),_trim)
	_base.box(Vector3(x,5.98,-15.85),Vector3(16,.40,.65),WALL)
	_glow.box(Vector3(x,5.76,-15.45),Vector3(15.82,.047,.07),_trim)


func _bridge() -> void:
	_window(-8)
	_terminal(-8,-11.8,5.4,_trim)
	for dir: int in [-1,1]:
		_terminal(-8+dir*5.1,-13,3.8,GOLD)
		_seat(-8+dir*5.1,-11.1,NIGHT)
		_glow.box(Vector3(-8+dir*3.4,.03,-9),Vector3(.08,.035,9),_trim)
	_text("NAVIGATION",Vector3(-8,2.22,-12.1),_trim)


func _panorama() -> void:
	_window(8)
	for dx: int in [-1,1]:
		_wall(8+dx*4.8,-7,4.7,1.62,.50)
		_base.box(Vector3(8+dx*4.8,.67,-7),Vector3(4.5,.31,1.61),_trim.darkened(.48))
		_base.box(Vector3(8+dx*4.8,1.20,-6.32),Vector3(4.5,1.22,.25),NIGHT)
	_terminal(8,-11.23,2.48,_trim)


func _workshop() -> void:
	_terminal(-24,-11.46,4.7,GOLD)
	_text("FABRICATION",Vector3(-24,2.27,-11.5),GOLD)
	for dir: int in [-1,1]:
		for i in 2:
			var x: float = -24.0+dir*5.25
			var z: float = -12.4+i*5.59
			_wall(x,z,3.34,3.34,.38)
			_base.piston(Vector3(x,1.45,z),1.01,2.10,NIGHT)
			for n in 5:
				_base.piston(Vector3(x,.58+n*.4,z),1.19,.18,METAL)
			_glow.piston(Vector3(x,2.52,z),.94,.09,GOLD)
			_base.piston(Vector3(x,2.85,z),.48,.65,WALL)
			_base.box(Vector3(x,3.47,z),Vector3(2.84,.28,.72),GOLD)


func _hangar() -> void:
	for i in Fleet.berths(_ship):
		var x := 20.25+i*4.0
		var point:=Vector3(x,.36,-12.9)
		var id := String(_ship.lineup[i])
		var chassis := GameDatabase.get_chassis(id)
		_wall(x,point.z,3.84,4.11,.16,NIGHT)
		_base.piston(point-Vector3.UP*.1,1.97,.2,WALL)
		_glow.piston(point,1.94,.025,_trim)
		_base.piston(point+Vector3.UP*.027,1.83,.042,NIGHT)
		_text(chassis.name,point+Vector3(0,.55,2.17),_trim,.007)
		_pads.append({"point":point,"id":id})
	_worker(Vector3(29,0,-6),3,2,GOLD,"Levage","tablet")


func _cabin() -> void:
	var tint: Color=Fleet.CABINS[_ship.decor].color
	_wall(-29,11.44,3.3,5.4,.44,NIGHT)
	_base.box(Vector3(-29,.63,11.44),Vector3(3.21,.38,5.3),Color("eaefff"))
	_base.box(Vector3(-29,.85,12.16),Vector3(3.22,.12,3.61),tint)
	_base.box(Vector3(-29,.92,9.58),Vector3(2.04,.28,1.16),Color.WHITE)
	_terminal(-24,7.36,3.4,tint)
	_wall(-18.45,11.36,2.33,6.35,1.73)
	for n in 4:
		_base.box(Vector3(-19.68,1.03,9.21+n*1.42),Vector3(.22,1.51,1.27),tint.darkened(.44))
	var id:=String(_ship.souvenir)
	if id in Ports.PORTS:
		var shade: Color=Ports.PORTS[id].color
		_glow.dome(Vector3(-24,2.51,7.35),Vector3.ONE*.61,shade)
		_text(Ports.PORTS[id].name,Vector3(-24,3.47,7.35),shade)
	var team: Dictionary=_save.profile.team
	if team.display!="":
		var metal: Color=Team.MEDALS[int(team.awards[team.display])]
		_wall(-20.3,6.32,1.9,1.9,.76)
		_base.piston(Vector3(-20.3,1.01,6.32),.47,.40,metal,Vector3.ZERO,.38)
		_base.piston(Vector3(-20.3,1.52,6.32),.18,.74,metal,Vector3.ZERO,3.8)
		_glow.piston(Vector3(-20.3,1.92,6.32),.71,.12,metal)
	if "garden" in _ship.kits:
		for z: int in [5,14]:
			_wall(-35,z,4.16,1.92,.47)
			for n in 7:
				var p:=Vector3(-36.67+.55*n,1.21,z)
				_base.piston(p,.08,1.55,Color("895333"))
				_base.dome(p+Vector3.UP*(.60+.35*sin(n)),Vector3(.46,.79,.51),Color("73da7b"))
		_wall(-36.84,9.57,1.14,3.86,.46)
		_base.box(Vector3(-36.86,.64,9.57),Vector3(1.12,.33,3.74),tint)
		for n in 5:
			_base.box(Vector3(-37.92,2.21,4+n*2.76),Vector3(.16,4.26,.19),METAL)


func _mess() -> void:
	_terminal(-8,6.11,4.04,_trim)
	_worker(Vector3(-6,0,7.77),0,1,_trim,"Noor")
	for side: int in [-1,1]:
		var x: float=-8.0+side*5.57
		_terminal(x,7.13,3,GOLD)
		_seat(x,12.41,GOLD.darkened(.37))
		_wall(x,10.72,2.91,1,.61)
	var team: Dictionary=_save.profile.team
	for i in (team.active as Array).size():
		var member: Dictionary=Team.CREW[team.active[i]]
		_worker(Vector3(-8+(-5 if i==0 else 5),0,8.52),member.species,member.suit,Team.COLORS[team.sign],member.name,member.tool)


func _tactical() -> void:
	_wall(8,6.47,5.34,3.1,.78,NIGHT)
	_terminal(3.14,7.56,2.90,GOLD)
	_terminal(13.13,7.56,2.90,GOLD)
	_holo.position=Vector3(8,1.86,6.47)
	var shape := Batch.new()
	shape.dome(Vector3.ZERO,Vector3.ONE*.77,_trim.darkened(.36))
	for i in 40:
		var angle := TAU*i/40.0
		shape.box(Vector3(1.98*cos(angle),.34*sin(angle*2.0),1.32*sin(angle)),Vector3(.16,.06,.12),GOLD if i%5==0 else _trim)
	shape.mount(_holo,"Trajectoires",Batch.coating(true))


func _hold() -> void:
	_wall(24,6.69,5.2,4.30,.22,NIGHT)
	_base.piston(Vector3(24,.24,6.69),2.10,.18,METAL)
	for dir: int in [-1,1]:
		var x:=24.0+dir*5.44
		_wall(x,9.7,3.4,9.3,.24)
		for i in 4:
			for n in 1+posmod(i+dir,2):
				var center := Vector3(x,1+n*1.62,6.6+i*2.15)
				_base.box(center,Vector3(3.0,1.56,1.80),Color("995538") if i%2==0 else WALL)
				for s: int in [-1,1]:
					_base.box(center+Vector3(s*.86,0,0),Vector3(.19,1.62,1.88),METAL)
				_glow.box(center+Vector3(0,.32,.916),Vector3(.44,.16,.03),GOLD)


func display(id: String) -> void:
	if _selected==id: return
	if is_instance_valid(_cargo_machine): _cargo_machine.queue_free()
	_selected=id
	if id not in Salvage.SITES: return
	_cargo_machine=_model(_cargo,Salvage.SITES[id][1],Vector3(24,.30,6.69),4.0,id)


func _model(parent: Node3D,id: String,point: Vector3,span: float, serial: String="") -> RacerVisual:
	var chassis:=GameDatabase.get_chassis(id)
	var kit:=_save.get_loadout(id)
	kit.locomotion_id=_save.get_locomotion(id)
	kit.style=Style.for_chassis(_save.profile,id)
	var paint:=Color(String(Dictionary(_save.profile.paints).get(id,chassis.paint)))
	if serial!="":
		kit.style=Salvage.series(serial)
		paint=Color(Salvage.SITES[serial][2])
	var model:=Factory.build(chassis,paint,false,kit)
	parent.add_child(model)
	model.set_motion(0.0,0.0,false,0.0)
	model.set_accessibility(_quiet)
	model.set_camera_mode("tps")
	var driver:=model.get_node_or_null("CockpitCanopy/Headset") as MeshInstance3D
	if driver: driver.hide()
	model.rotation.y=PI-.14
	var box:=AABB()
	for node: Node in model.find_children("*","MeshInstance3D",true,false):
		var part:=node as MeshInstance3D
		if part.mesh and part.visible:
			var piece: AABB=(parent.global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
			box=box.merge(piece) if box.has_volume() else piece
	var f:=minf(.86,span/maxf(.1,maxf(box.size.z,box.size.x)))
	model.scale*=f
	model.position=point+Vector3(0,.067-box.position.y*f,0)
	return model


func advance(dt: float,at: Vector2,exterior: bool,flight: float) -> void:
	if not _quiet: _clock+=dt
	orbit.advance(dt,exterior,flight)
	_holo.rotation.y=_clock*.44
	_bay.visible=not exterior and at.x>=10 and at.y<3
	_cargo.visible=not exterior and at.x>=10 and at.y> -3
	if _bay.visible and _bay.get_child_count()<_pads.size():
		var pad:=_pads[_bay.get_child_count()]
		var tag:=Salvage.selected(_save.profile)
		_model(_bay,pad.id,pad.point,3.54,tag if pad.id==_save.profile.selected_chassis else "")
	for i in crew.size():
		var actor:=crew[i]
		actor.visible=not exterior and Vector2(actor.position.x,actor.position.z).distance_squared_to(at)<276
		if actor.visible: _work(actor,_clock+i*1.7,at)
