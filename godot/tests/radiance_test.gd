extends SceneTree
const Town := preload("res://scripts/ui/dock_town.gd")
const Studio := preload("res://scripts/world/start_garage.gd")
const Quality := preload("res://scripts/visual/render_quality.gd")
const Jet := preload("res://scripts/mecha/exhaust_stream.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		errors+=1
		push_error(label)

func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var prev := save.profile
	save.profile = save._default_profile()
	save.profile.settings.reduced_motion = false
	save.profile.port_id = "abyss"
	var q := Quality.new(root)
	q.configure({"settings":{"render_quality":"auto"}})
	for i in 145: q.sample(0.05,"walk")
	check(q._tier==0 and q.stats("walk").p95_ms==50.0,"Walk has own budget")
	for i in 305: q.sample(1.0/60,"garage")
	check(q._tier>=1 and q.stats("garage").frames==240,"Garage isolation / bounded samples")
	q.sample(0.1,"walk")
	check(q._tier==0,"Walk tier restored")
	q.configure({"settings":{"render_quality":"ultra"}})
	for i in 200: q.sample(0.05,"urban")
	check(q._tier==2,"Ultra remains fixed")
	var bay := Studio.new()
	root.add_child(bay)
	bay.build(save.profile,true)
	bay.raise_gate(1)
	bay.advance(0.05)
	var light := bay.lighting
	check(light.env.sky!=null and light.env.glow_enabled and light.env.reflected_light_source==Environment.REFLECTION_SOURCE_SKY,"Box lighting")
	check(light.shafts[0].visible and light.env.tonemap_exposure<1.0,"Open shutter")
	check(light.pavement.get_shader_parameter("rain")==0.0,"Dry workshop")
	bay.raise_gate(0)
	bay.advance(0.05)
	check(not light.shafts[0].visible,"Closed shutter")
	var jet := Jet.new()
	jet.install(bay,true,Color.AQUA)
	jet.advance(0.06,1.0,1.0,0,0)
	check(jet._heat.size()==2 and jet._pool.visible and jet._heat[0].visible,"Hero exhaust")
	jet.suspend()
	check(not jet._pool.is_visible_in_tree(),"No light in cockpit")
	q.configure({"settings":{"render_quality":"eco"}})
	jet.advance(0.06,1.0,1.0,0,0)
	light.update_quality()
	check(not jet._pool.visible and not light.env.glow_enabled and not jet._heat[1].visible,"Eco")
	bay.free()
	var app := MechaOverdriveApp.new()
	root.add_child(app)
	app.set_process(false)
	var town := Town.new()
	root.add_child(town)
	town.set_process(false)
	app._active_screen = town
	check(app._visual_activity()=="walk","Walk in town")
	var day := town.square.radiance.env.sky
	town.square.lighting(true)
	var city := town.square.radiance
	check(city.env.sky!=day,"Distinct night reflection")
	town.square.lighting(false)
	check(city.env.sky==day,"Day reflection restored")
	town.square.lighting(true)
	check(city.night and city.env.sky!=null and city.pavement.get_shader_parameter("rain")>0.8,"Wet Néréide streets at night")
	check(city.lamps.size()==2,"Fixed street light budget")
	for room in town.square.houses:
		var row := 0 if room.position.z<0.0 else 1
		var point := room.position+Vector3(0,0,2.1)
		city.illuminate(0.0,point,0.0)
		var lamp := city.lamps[row]
		var fixed := lamp.position
		var hue: Color = room.get_meta(&"sign_color")
		check(fixed.is_equal_approx(room.position+Vector3(0,2.85,1.28)) and lamp.light_energy>2.0,"Lamp fixed to canopy")
		check(lamp.light_color.is_equal_approx(hue.lerp(Color.WHITE,0.19)),"Shop hue on client")
		city.illuminate(0.08,point+Vector3.RIGHT*2.7,0.0)
		check(lamp.position==fixed,"Lamp stays anchored when pilot moves")
	town._launch_street()
	check(app._visual_activity()=="","No timing on starting grid")
	town._course.route.elapsed = 1.0
	check(app._visual_activity()=="urban","Race overlay must not block measurements")
	town._paused = true
	check(app._visual_activity()=="","Street pause")
	town._paused = false
	q.configure({"settings":{"render_quality":"balanced"}})
	city.update_quality()
	for i in 20: city.illuminate(0.05,Vector3.ZERO,0.2,true,true)
	check(city.env.tonemap_exposure>1.18 and city.shafts[0].visible,"Gallery exposure")
	var before := city.env.tonemap_exposure
	city.illuminate(0.02,Vector3(22,0,0),0,true,false)
	check(not city.shafts[0].visible and city.env.tonemap_exposure<before and city.env.tonemap_exposure>1.1,"Smooth recovery")
	city.quiet = true
	city.illuminate(0.05,Vector3.ZERO,1.0,true,false)
	check(is_equal_approx(city.env.tonemap_exposure,1.08),"Reduced motion")
	town._course.motors.close()
	town.free()
	app.free()
	save.profile = prev
	await create_timer(0.35).timeout
	print("LIGHT | garage, wet street, gallery, jets and frame profiles | ",errors," errors")
	quit(1 if errors else 0)
