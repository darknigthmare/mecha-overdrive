extends SceneTree
const Square := preload("res://scripts/world/town_square.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)

func _run() -> void:
	var convoy: Array[RacerVisual] = []
	for i in 4:
		var actor := RacerVisual.new()
		actor.position = Vector3(3.2*i,0.15,0)
		actor.set_meta(&"works_paint",Color(0.1*i,1,1))
		actor.speed_ratio = 0.62
		actor.boosting = i==2
		convoy.append(actor)
	var silhouettes := {}
	for port: String in Ports.PORTS:
		var plaza := Square.new()
		root.add_child(plaza)
		root.set_meta(&"weather_quality",2)
		plaza.build(Ports.get_port(port),false,false)
		var stage := plaza.plant
		var air := plaza.weather
		silhouettes[stage.name] = true
		check(stage.position.x < Square.BOUNDS.position.x, "Outside road")
		check(air.field.visible and not air.wake.visible,"Walking state")
		var sky := air.field.material_override as ShaderMaterial
		check((sky.get_shader_parameter("shop") as PackedVector2Array).size()==8 and sky.get_shader_parameter("region")==plaza.port.index, "Climate and roofs")
		var full := air.field.multimesh.visible_instance_count
		plaza.road_weather(3.1,convoy,2)
		var pose := stage.rotor.global_transform
		check(sky.get_shader_parameter("anchor")==convoy[2].position,"Point of view")
		check(air.wake.visible and air.road.get_shader_parameter("convoy"),"Race")
		var poses: PackedVector4Array = air.road.get_shader_parameter("chassis")
		check(poses.size()==4 and is_equal_approx(poses[3].x,9.6),"Four projections")
		var paint: PackedVector4Array = air.road.get_shader_parameter("livery")
		check(paint[2].w==1.0 and paint[1].w==0.0,"Boost light")
		convoy[1].hide()
		plaza.lighting(true)
		plaza.road_weather(4.4,convoy,3)
		check((air.road.get_shader_parameter("chassis") as PackedVector4Array)[1].w<0 and sky.get_shader_parameter("luminance")>1.0,"Invisible racers and relighting")
		check(not stage.rotor.global_transform.is_equal_approx(pose),"Moving mechanism")
		convoy[1].show()
		plaza.road_weather(3.1,convoy,2)
		check(stage.rotor.global_transform.is_equal_approx(pose) and is_equal_approx(sky.get_shader_parameter("phase_time"),3.1),"Seek")
		root.set_meta(&"weather_quality",1)
		plaza.radiance.update_quality()
		plaza.advance(0.016,plaza.ENTRANCE,false)
		check(not air.wake.visible and not air.road.get_shader_parameter("convoy") and air.field.multimesh.visible_instance_count<full,"Race cleanup and balanced budget")
		root.set_meta(&"weather_quality",0)
		plaza.radiance.update_quality()
		plaza.road_weather(4.4,convoy,0)
		check(not air.wake.visible and not air.field.visible,"Eco")
		plaza.free()
	var still := Square.new()
	root.add_child(still)
	root.set_meta(&"weather_quality",2)
	still.build(Ports.get_port("abyss"),true,true)
	var before := still.plant.rotor.global_transform
	still.road_weather(5.3,convoy,2)
	check(still.plant.rotor.global_transform==before and not still.weather.field.multimesh and not still.weather.wake.visible and still.weather.road.get_shader_parameter("phase_time")==0.0,"Reduced motion")
	still.free()
	for actor in convoy: actor.free()
	check(silhouettes.size()==8,"Eight landmarks")
	print("STREET WEATHER | 8 districts, clocks, livery, shelters, budgets | %d errors"%errors)
	quit(1 if errors else 0)
