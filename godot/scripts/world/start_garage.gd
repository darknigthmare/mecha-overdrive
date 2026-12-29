extends Node3D
## Shared race-day box, used for the driver's departure, return and rival inspections.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Factory := preload("res://scripts/mecha/mecha_factory.gd")
const Worker := preload("res://scripts/world/dock_pilot.gd")
const Repair := preload("res://scripts/world/dock_repair.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const Salvage := preload("res://scripts/data/salvage.gd")
const GOLD := Color("ffcd56")
const STEEL := Color("536f88")
const INK := Color("101e32")
const AQUA := Color("73f5ee")
var vehicle: RacerVisual
var camera:=Camera3D.new()
var lift:Node3D
var gear: Array[Node3D]=[]
var crew: Array[Worker]=[]
var gate := Node3D.new()
var repair: Repair
var quiet := false
var clock := 0.0
var canopy: Node3D
var visor:=Transform3D.IDENTITY
var chair:=Vector3.ZERO
var service:=Vector3.ZERO
var finish:=Vector3.ZERO
var bay: Node3D
var grid_offset:=0.0
var _head: Node3D

func build(profile: Dictionary, open_lane: bool, slot: int = 0, back := false) -> void:
	quiet=bool(profile.settings.reduced_motion)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("2a4765")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d4ebff")
	env.ambient_light_energy=0.87
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	add_child(camera)
	camera.current=true
	camera.environment=env
	camera.fov=52
	for i in 2:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=Vector3(-52 if i==0 else -26,35 if i==0 else 156,0)
		light.light_color=Color("fff0d6") if i==0 else Color("96dfff")
		light.light_energy=1.44 if i==0 else .87
		add_child(light)
	var metal:=Batch.new()
	var lit:=Batch.new()
	metal.box(Vector3(0,-.17,-1),Vector3(26,.34,23),Color("223750"))
	metal.box(Vector3(0,.14,0),Vector3(8,.28,8),STEEL)
	for j in range(-4,5):
		metal.box(Vector3(j*2.7,.008,0),Vector3(.028,.016,20),INK)
	for side: int in [-1,1]:
		metal.box(Vector3(12.6*side,2,-1),Vector3(.45,4.0,23),INK)
		lit.box(Vector3(12.3*side,3.8,-1),Vector3(.16,.19,23),AQUA)
		for j in 9:
			lit.box(Vector3(3.76*side,.296,3.46-.84*j),Vector3(.23,.023,.55),GOLD,Vector3(0,-side*.5,0))
		for j in 5:
			var x:=side*(5.2+j*1.63)
			metal.box(Vector3(x,3,-10),Vector3(1.62,6,1.3),Color("324964"))
			lit.box(Vector3(x,2.1,-9.33),Vector3(1.51,.18,.05),GOLD)
			metal.box(Vector3(x,4.72,-9.3),Vector3(1.25,1.3,.16),INK)
			lit.box(Vector3(x,5.24,-9.18),Vector3(1.1,.08,.07),AQUA)
	metal.box(Vector3(0,6.6,-10),Vector3(25.5,1.2,1.7),INK)
	letter("08    /    "+("RETOUR AU BOX" if back else "SORTIE PADDOCK" if open_lane else "ATELIER DE LIGUE"),Vector3(0,6.6,-9.1),AQUA,.014)
	add_child(gate)
	var door:=Batch.new()
	for i in 10: door.box(Vector3(0,.32+i*.59,-10.0),Vector3(9.2,.56,.45),STEEL if i>0 else GOLD)
	door.mount(gate,"Rideau",Batch.coating())
	if open_lane:
		_lane(metal,lit,slot,back)
		for i in 7:
			var k:float=4.0-float(i)*1.12
			metal.box(Vector3(-10,1.46,k),Vector3(1.5,2.92,1.08),Color("304e67"))
			lit.box(Vector3(-9.24,2.53,k),Vector3(.04,.1,.79),GOLD if i==0 else AQUA)
			metal.box(Vector3(-9.21,1.56,k),Vector3(.09,.31,.08),INK)
		letter("VESTIAIRES   /   08",Vector3(-9,3.39,3.6),GOLD,.008)
		for i in 2:
			var arm:=Node3D.new()
			add_child(arm)
			var frame:=Batch.new()
			frame.box(Vector3(0,1.52,0),Vector3(.45,3,.46),STEEL)
			frame.box(Vector3(0,2.18,0),Vector3(1.95,.27,.39),GOLD)
			frame.box(Vector3(0,.28,0),Vector3(1.4,.46,1.94),INK)
			frame.mount(arm,"Vérin",Batch.coating())
			gear.append(arm)
		lift=Node3D.new()
		add_child(lift)
		var deck:=Batch.new()
		deck.box(Vector3(0,-.10,0),Vector3(1.75,.2,1.66),GOLD)
		deck.mount(lift,"Nacelle",Batch.coating())
	metal.mount(self,"ZoneTechnique",Batch.coating())
	lit.mount(self,"Repères",Batch.coating(true))

func _lane(m:Batch,l:Batch,slot:int,back:bool)->void:
	grid_offset=-62.0-(7-clampi(slot,0,7))*5.0
	finish=Vector3(-2.2 if slot%2==0 else 2.2,0,grid_offset)
	m.box(Vector3(0,-.19,-64),Vector3(25,.36,110),Color("2e4052"))
	for k in 8:
		var x:float=-2.2 if k%2==0 else 2.2
		var z:float=-62.0-(7-k)*5.0
		l.box(Vector3(x,.016,z-2.95),Vector3(4.3,.024,.20),GOLD if k==slot else Color.WHITE)
		for side:int in [-1,1]:
			l.box(Vector3(x+2.07*side,.016,z),Vector3(.13,.024,5.8),GOLD if k==slot else Color.WHITE)
		letter("%02d"%(k+1),Vector3(x,.045,z+1.6),GOLD if k==slot else AQUA,.025,true)
	for side: int in [-1,1]:
		m.box(Vector3(8.5*side,.65,-65),Vector3(.6,1.30,108),INK)
		for j in 18:
			var z:float=-14.0-j*6.0
			m.box(Vector3(11.9*side,1.86,z),Vector3(6,3.8,5.92),STEEL)
			m.box(Vector3(10.85*side,4.61,z),Vector3(4,1.76,5.72),INK)
			l.box(Vector3(8.81*side,4.94,z),Vector3(.15,.55,4.63),AQUA if j%2==0 else GOLD)
			l.box(Vector3(side*6.66,.018,z),Vector3(.15,.05,4),AQUA)
			if j<8:
				l.box(Vector3(side*.62,.018,z),Vector3(.17,.032,1.6),GOLD,Vector3(0,side*(.8 if not back else -.8),0))
		for z:int in [-26,-56,-103]:
			m.box(Vector3(side*7.9,4.1,z),Vector3(.6,8.2,.8),INK)
	for z:int in [-26,-56,-103]:
		m.box(Vector3(0,8.2,z),Vector3(17,1.5,.87),INK)
		l.box(Vector3(0,7.36,z),Vector3(16,.15,.86),AQUA)
		letter("LIGUE    /    "+("DÉPART" if z==-103 else "PIT LANE"),Vector3(0,8.2,z+.49),Color.WHITE,.016)

func letter(words:String,where:Vector3,color:Color,pixel:float,flat:=false)->void:
	var label:=Label3D.new()
	label.position=where
	label.pixel_size=pixel
	label.font_size=54
	label.text=words
	label.modulate=color
	label.outline_size=5
	if flat:label.rotation.x=-PI*.5
	add_child(label)

func mount_machine(profile:Dictionary,id:String,driver:String="",paint:=AQUA,damage:Dictionary={})->void:
	if bay:
		remove_child(bay)
		bay.queue_free()
	bay=Node3D.new()
	add_child(bay)
	crew.clear()
	repair=null
	var spec:=GameDatabase.get_chassis(id)
	var kit:Dictionary=Dictionary(spec.default_loadout).duplicate(true)
	if driver=="":
		kit=Dictionary(profile.loadouts[id]).duplicate(true)
		kit.locomotion_id=profile.locomotions[id]
		kit.style=Style.for_chassis(profile,id)
		paint=Color(String(profile.paints[id]))
		var serial:=Salvage.selected(profile)
		if serial!="":
			kit.style=Salvage.series(serial)
			paint=Color(Salvage.SITES[serial][2])
	else:
		kit.style=Style.rival(driver)
	vehicle=Factory.build(spec,paint,false,kit)
	bay.add_child(vehicle)
	vehicle.set_accessibility(quiet)
	vehicle.set_camera_mode("tps")
	vehicle.set_motion(0,0,false,0)
	var bounds:=AABB()
	var inverse:=bay.global_transform.affine_inverse()
	for node in vehicle.find_children("*","MeshInstance3D",true,false):
		var part:=node as MeshInstance3D
		if not part.mesh or not part.visible: continue
		var box: AABB=(inverse*part.global_transform)*part.get_aabb()
		bounds=bounds.merge(box) if bounds.has_volume() else box
	var factor:=minf(1.0,6.0/maxf(1.0,maxf(bounds.size.z,bounds.size.x)))
	vehicle.scale*=factor
	vehicle.position.y=.36-bounds.position.y*factor
	service=vehicle.position
	chair=vehicle.to_global(spec.cockpit_offset)
	canopy=null
	for part_name: String in ["PilotGlass","CompoundVisor","Visor","OrbitGlass","WindDeflector"]:
		canopy=vehicle.find_child(part_name+"_*",true,false) as Node3D
		if canopy: break
	_head=vehicle.get_node_or_null("CockpitCanopy/Headset") as Node3D
	if canopy:
		visor=canopy.transform
		chair=canopy.global_position-Vector3.UP*.13
	if not damage.is_empty(): apply_damage(damage)

func apply_damage(damage:Dictionary)->void:
	if damage.is_empty():return
	vehicle.set_drive_condition(Vector2(damage.left,damage.right),Vector2.ZERO,false)
	vehicle.set_motion(0,0,false,float(damage.hull))

func fix(damage:Dictionary)->void:
	if repair or Repair.read(damage).is_empty(): return
	repair=Repair.new()
	vehicle.add_child(repair)
	repair.setup(vehicle,damage,quiet)

func hatch(progress:float)->void:
	if _head: _head.visible=progress>.66
	if canopy:
		canopy.transform=visor
		canopy.position+=Vector3(0,1.08,.63)*(1.0-progress)
		canopy.rotation.x-=.67*(1.0-progress)

func raise_gate(f:float)->void:
	gate.position.y=f*6.15
	for j in gear.size():
		var side:=1 if j==1 else -1
		gear[j].position=Vector3((3.45+f*3.1)*side,0,-1.85)

func technician(x:float,z:float,i:int,tint:Color)->void:
	var npc:=Worker.new()
	bay.add_child(npc)
	npc.fit(i%6,i%4,tint,quiet)
	npc.position=Vector3(x,.32 if absf(x)<4 else .02,z)
	npc.rotation.y=signf(x)*PI*.5
	crew.append(npc)

func advance(dt:float)->void:
	clock+=dt
	if repair:repair.advance(dt)
	for j in crew.size():crew[j].pose(Vector2.ZERO,0,clock+j,true)
