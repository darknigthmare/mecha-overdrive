extends SceneTree

var failures := 0
var moulds := {}

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _test() -> void:
	root.set_meta(&"weather_quality",2)
	for spec: Dictionary in GameDatabase.CHASSIS:
		for hero: bool in [true,false]:
			var rig := MechaFactory.build(spec, Color("168e82"),hero)
			root.add_child(rig)
			_exercise(rig,hero)
			rig.free()
	root.remove_meta(&"weather_quality")
	_check(moulds.size()==2 and moulds[true]!=moulds[false],"Two shared moulds")
	print("COOLING | 10 chassis, 2 LODs, 2 banks, actuator travel, braking, seek, cockpit and eco | %d errors"%failures)
	quit(1 if failures else 0)

func _exercise(rig: RacerVisual, hero: bool) -> void:
	var vent := rig.find_child("HeatVent*",true,false) as MeshInstance3D
	var lamp := rig.get_node("TailLights") as MeshInstance3D
	var label := String(rig.name)
	_check(vent!=null,label+" vent fitted")
	if not vent: return
	if not moulds.has(hero): moulds[hero] = vent.mesh
	_check(vent.mesh==moulds[hero] and vent.mesh.get_surface_count()==1,label+" one draw")
	var tri := vent.mesh.get_faces().size()/3
	_check(tri<=(1250 if hero else 400),label+" mould budget")
	var bound := vent.transform*vent.mesh.get_aabb()
	var rear := lamp.transform*lamp.mesh.get_aabb()
	_check(bound.position.y>rear.end.y and bound.end.z>rear.end.z,label+" stop light clearance")
	var data := vent.mesh.surface_get_arrays(0)
	var joints: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var pivots := {}
	var types := {}
	for p in joints:
		types[int(p.x)] = true
		if int(p.x)==1: pivots[p.y] = true
	_check(pivots.size()==3 and types.has(5),label+" three pivots and radiator")
	_check(types.has(2)==hero and types.has(3)==hero and types.has(4)==hero,label+" linkage LOD")
	var vent_drive := rig.cooling
	_check(vent_drive.material==vent.material_override and vent_drive.material.get_shader_parameter("servo")!=null,label+" authored material")
	rig.set_module_inputs(1,0,false)
	rig.set_motion(0.6,0,false,0,0)
	rig._process(0.01)
	_check(vent_drive.state.x>0.0 and vent_drive.state.x<0.18,label+" pressure ramp")
	var progress := vent_drive.state
	rig._process(0.0)
	_check(vent_drive.state==progress,label+" pause")
	for i in 12: rig._process(0.05)
	var cruise := vent_drive.state
	rig.set_motion(0.65,0,true,0,0)
	for i in 12: rig._process(0.05)
	_check(vent_drive.state.x>cruise.x+0.4,label+" boost")
	rig.set_process(false)
	rig.set_module_inputs(0,0,false)
	rig.set_motion(0.35,0,false,0,1.0)
	rig._process(0.0)
	_check(vent_drive.state.x>0.3,label+" brake")
	rig.set_drive_condition(Vector2.ZERO,Vector2(1,0))
	rig.set_motion(0.0,0,false,0,0.0)
	rig.settle_feet()
	var left := vent_drive.state
	_check(left.x>0.7 and left.y==0 and left.z==1 and left.w==0,label+" thermal isolation")
	rig.set_drive_condition(Vector2.ZERO,Vector2(0,1))
	rig.settle_feet()
	_check(vent_drive.state.x==0 and vent_drive.state.y==left.x,label+" reverse seek")
	rig.set_module_inputs(1,1,false)
	rig.set_motion(0.9,0,true,0,0)
	rig._process(0.0)
	_check(vent_drive.state==Vector4.ONE,label+" shaft end stops")
	rig.set_camera_mode("fps")
	_check(not vent.visible,label+" cockpit clear")
	rig.set_accessibility(true)
	rig.set_camera_mode("tps")
	_check(vent.visible and vent_drive.state==Vector4.ZERO,label+" reduced motion")
	rig.set_accessibility(false)
	root.set_meta(&"weather_quality",0)
	rig._process(0.03)
	_check(vent_drive.state==Vector4.ZERO,label+" eco")
	root.set_meta(&"weather_quality",2)
