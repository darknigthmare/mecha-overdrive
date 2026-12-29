extends SubViewportContainer
## Optional live inspection of the saved outfit, face and current build.
## The stage is created only on request and released with this menu page.
signal readout(action: String, detail: String, level: float)
const Traits := preload("res://scripts/data/pilot_traits.gd")
const Studio := preload("res://scripts/visual/workshop_light.gd")
const Face := preload("res://scripts/visual/pilot_portrait.gd")
const Radio := preload("res://scripts/ui/stand_radio.gd")
const ACTION := ["ESSAI DES GANTS","ESSAI RADIO","ESSAI MOTEUR"]
const Walk := preload("res://scripts/world/dock_pilot.gd")
const Gear := preload("res://scripts/data/workshop_style.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const INK := Color("111923")
var _back := ShaderMaterial.new()
var _floor := ShaderMaterial.new()
const ORANGE := Color("ff9f3c")
const ICE := Color("bde5f0")
var pilot := Walk.new()
var camera := Camera3D.new()
var rig: RacerVisual
var world := Node3D.new()
var pivot := Node3D.new()
var holder := Node3D.new()
var view := SubViewport.new()
var current := 0
var yaw := -0.5
var zoom := 1.0
var _pitch := 0.0
var _span := 1.0
var _centre := 1.0
var _dragging := false
var _fingers: Dictionary[int, Vector2] = {}
var _quiet := false
var _time := 0.0
var _angle := 0.0
var _key_light: DirectionalLight3D
var _tier := -1
var _width := -1
var _pad := -1
var _stick := Vector2.ZERO

var _settings: Dictionary
var _voice := Radio.new()
var _call_sign := ""
var _motor: AudioDirector
var _tone := 1.0
var _sound := 0
var _stroke := 0.0
var _elapsed := -1.0
var _close := false

func open(profile: Dictionary) -> void:
	stretch = true
	_settings = profile.get("settings",{})
	_quiet = _settings.get("reduced_motion",false)
	add_child(view)
	view.own_world_3d = true
	view.add_child(world)
	world.add_child(camera)
	world.add_child(pivot)
	pivot.add_child(holder)
	pivot.add_child(pilot)
	var id := String(profile.get("selected_chassis","biped"))
	var style := Gear.for_chassis(profile,id)
	var frame := GameDatabase.get_chassis(id)
	var paint := Color(Dictionary(profile.get("paints",{})).get(id,frame.paint))
	pilot.fit(style.pilot,style.suit,paint,_quiet)
	pilot.rotation.y = PI
	_call_sign = String(Gear.CHOICES.pilot[style.pilot]).get_slice(" · ",1)
	_sound = style.sfx
	_tone = AudioDirector.chassis_pitch(id)
	var shadow := pilot.get_node_or_null("Appui") as Node3D
	if shadow: shadow.hide()
	for part: Node in pilot.find_children("*","MeshInstance3D",true,false):
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var kit := Dictionary(Dictionary(profile.get("loadouts",{})).get(id,{})).duplicate(true)
	kit.style = style
	rig = MechaFactory.build(frame,paint,true,kit)
	holder.add_child(rig)
	rig.set_camera_mode("tps")
	rig.set_accessibility(_quiet)
	rig.set_motion(0.0,0.0,false,0.0)
	var seated := rig.get_node_or_null("CockpitCanopy/Headset") as MeshInstance3D
	if seated: seated.hide()
	var box := AABB()
	var inverse := holder.global_transform.affine_inverse()
	for item: Node in rig.find_children("*","MeshInstance3D",true,false):
		var part := item as MeshInstance3D
		if not part.is_visible_in_tree(): continue
		var b: AABB = (inverse*part.global_transform)*part.get_aabb()
		box = box.merge(b) if box.has_volume() else b
	_span = maxf(box.size.y,Vector2(box.size.x,box.size.z).length()*0.76)
	_centre = maxf(box.size.y*0.49,0.55)
	rig.position = Vector3(-box.get_center().x,-box.position.y,-box.get_center().z)
	holder.rotation.y = PI
	_stage()
	_quality()
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_DRAG
	camera.current = true
	select(0)

func _quality() -> void:
	var level:=int(get_viewport().get_meta(&"weather_quality",1))
	var pixels:=get_window().size.x
	if level==_tier and pixels==_width: return
	_tier=level
	_width=pixels
	var low:=level==0 or pixels<1024 or (level<2 and pixels<1280)
	stretch_shrink=2 if low else 1
	# Compatibility (WebGL) cannot use the screen-space AA pass.
	# Reserve multisampling for the highest detail level.
	var high:=level==2 and not low
	view.msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	_key_light.shadow_enabled=not low and _settings.get("dynamic_shadows",true)
	if _quiet: view.render_target_update_mode=SubViewport.UPDATE_ONCE

func _stage() -> void:
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.sky = Studio.studio()
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.background_color = Color("101a20")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4d2da")
	env.ambient_light_energy = 0.41
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.8
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color("45566a")
	env.fog_light_energy = 0.61
	sky.environment = env
	world.add_child(sky)
	for i in 3:
		var lamp := DirectionalLight3D.new()
		lamp.light_color = [Color("fff2e1"),Color("ffd19a"),Color("c6deea")][i]
		lamp.rotation_degrees = [Vector3(-27,-41,0),Vector3(-19,121,0),Vector3(-51,-125,0)][i]
		lamp.light_energy = [1.52,2.16,0.85][i]
		if i==0:
			_key_light=lamp
			lamp.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
			lamp.directional_shadow_max_distance=17.0
			lamp.shadow_opacity=0.72
		world.add_child(lamp)
	var wall:=MeshInstance3D.new()
	var curtain:=QuadMesh.new()
	curtain.size=Vector2(70,36)
	wall.mesh=curtain
	wall.position=Vector3(0,8,-8.4)
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_back.shader=preload("res://scripts/ui/stand_backdrop.gdshader")
	_back.set_shader_parameter("plate",Studio.PLATE)
	wall.material_override=_back
	world.add_child(wall)
	var floor_mesh:=MeshInstance3D.new()
	var deck:=PlaneMesh.new()
	deck.size=Vector2(70,52)
	floor_mesh.mesh=deck
	floor_mesh.position=Vector3(0,-0.032,0)
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floor.shader=preload("res://scripts/ui/stand_ground.gdshader")
	_floor.set_shader_parameter("plate",Studio.PLATE)
	_floor.set_shader_parameter("grain",preload("res://assets/textures/openai/dock_plating.png"))
	floor_mesh.material_override=_floor
	world.add_child(floor_mesh)
	var shell := Batch.new()
	var emitter := Batch.new()
	for ring in 3:
		var r: float = [0.71,3.8,5.25][ring]
		for i in 96:
			var a := i*TAU/96
			var axis := Vector3(sin(a),0,cos(a))
			emitter.box(axis*r-Vector3.UP*0.012,Vector3(r*0.061,0.008,0.014 if ring==0 else 0.04),Color("ffc46e") if i%24<4 else Color("41423d"),Vector3(0,a,0))
			if i%4==0:
				shell.box(axis*(r+0.095)-Vector3.UP*0.019,Vector3(0.025,0.01,0.096),Color("918777"),Vector3(0,a,0))
	shell.mount(world,"Travées",Batch.coating())
	emitter.mount(world,"Balisage",Batch.coating(true))

func select(slot: int) -> void:
	stop_test()
	current = clampi(slot,0,2)
	if _close != (current==1):
		_close = current==1
		if not pilot.xeno: Face.inspection(pilot.head.get_node("Headset") as MeshInstance3D, _close)
	refresh_readout()
	_back.set_shader_parameter("defocus",3.7 if current==1 else 1.4)
	_floor.set_shader_parameter("span",maxf(0.75,_span*0.52) if current==2 else 0.51)
	pilot.visible = current!=2
	holder.visible = current==2
	rig.set_process(holder.visible and not _quiet)
	yaw = -0.38 if current==1 else -0.54
	if pilot.xeno and current!=2:
		yaw = -0.21 if current==1 else (0.50 if pilot.xeno.species in [13,17] else -0.34)
		_floor.set_shader_parameter("span",clampf(pilot.xeno.bounds().size.x*0.49,0.42,0.88))
	zoom = 1.0
	_pitch = 0.0
	_angle = 0.0
	_pose()

func turn(amount: float) -> void:
	yaw = wrapf(yaw+amount,-PI,PI)
	_pose()

func _pose() -> void:
	if _quiet: view.render_target_update_mode=SubViewport.UPDATE_ONCE
	pivot.rotation.y = yaw+_angle
	var aim: float = [0.955,1.756,_centre][current]
	var distance: float = [3.48,1.035,2.18*_span][current]
	aim = lerpf(aim,1.41,_stroke)
	distance = lerpf(distance,1.72,_stroke)*zoom
	camera.fov = [43.0,31.0,41.0][current]
	var offset_y: float = [0.17,0.025,0.235*distance][current]
	var target := Vector3.ZERO
	var tangent := tan(deg_to_rad(camera.fov*0.5))
	if pilot.xeno and current!=2:
		var form := pilot.xeno
		var b := form.bounds()
		# Frame the animal at its actual centre of mass or its sensory organ.
		# Following the point in model space keeps it in shot while turning.
		var centre := b.get_center()
		var close := form.focus
		var blend := 1.0 if current==1 else _stroke*0.24
		target = (pivot.transform*pilot.transform)*centre.lerp(close,blend)
		var extent := maxf(b.size.y*1.41,maxf(b.size.x,b.size.z)*1.13)
		var height := lerpf(extent,form.close_size,blend)
		distance = maxf(0.9,height/(2.0*tangent))*zoom
		if current==0: distance += 0.18*minf(1.0,b.size.z)
		aim = target.y
		offset_y = (0.073 if current==1 else 0.168)*distance
	var side := target.x-0.53*distance*tangent
	camera.position = Vector3(side,aim+offset_y+_pitch*distance,target.z+distance)
	camera.look_at(Vector3(side,aim,target.z))
	if view.size.y>0:
		_back.set_shader_parameter("seam",clampf(camera.unproject_position(Vector3(0,0,-8.4)).y/view.size.y,0.14,1.0))

func _grip() -> float:
	var ids:=_fingers.keys()
	return maxf(1.0,_fingers[ids[0]].distance_to(_fingers[ids[1]]))

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	var drag := event as InputEventMouseMotion
	var pinch:=event as InputEventMagnifyGesture
	var touch:=event as InputEventScreenTouch
	var slide:=event as InputEventScreenDrag
	if touch:
		if touch.pressed and not touch.canceled:
			_fingers[touch.index]=touch.position
		else:
			_fingers.erase(touch.index)
		_dragging=not _fingers.is_empty()
	elif slide and _fingers.has(slide.index):
		if _fingers.size()==1:
			_fingers[slide.index]=slide.position
			_pitch=clampf(_pitch+slide.relative.y*0.001,-0.13,0.26)
			turn(slide.relative.x*0.007)
		else:
			var before:=_grip()
			_fingers[slide.index]=slide.position
			zoom=clampf(zoom*before/_grip(),0.72,1.27)
			_pose()
	elif not _fingers.is_empty(): return
	elif pinch:
		zoom=clampf(zoom/maxf(pinch.factor,0.1),0.72,1.27)
		_pose()
	elif click:
		if click.button_index==MOUSE_BUTTON_LEFT: _dragging=click.pressed
		if click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom+(0.075 if click.button_index==MOUSE_BUTTON_WHEEL_DOWN else -0.075),0.72,1.27)
			_pose()
	elif drag and _dragging:
		_pitch=clampf(_pitch+drag.relative.y*0.001,-0.13,0.26)
		turn(drag.relative.x*0.007)
	else: return
	accept_event()

func _input(event: InputEvent) -> void:
	var motion:=event as InputEventJoypadMotion
	if not motion or motion.axis not in [JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]: return
	if _pad!=motion.device:
		_stick=Vector2.ZERO
		_pad=motion.device
	var value:=signf(motion.axis_value)*maxf(0.0,absf(motion.axis_value)-0.17)/0.83
	if motion.axis==JOY_AXIS_RIGHT_X: _stick.x=value
	else: _stick.y=value

func _process(delta: float) -> void:
	_quality()
	if not _stick.is_zero_approx():
		if _pad not in Input.get_connected_joypads():
			_stick=Vector2.ZERO
		else:
			zoom=clampf(zoom+delta*_stick.y*0.48,0.72,1.27)
			turn(_stick.x*delta*2.15)
	var keys := float(Input.is_key_pressed(KEY_L))-float(Input.is_key_pressed(KEY_J))
	if keys!=0.0: turn(delta*keys*1.95)
	if _quiet and _elapsed<0.0: return
	if not _quiet: _time+=minf(delta,0.067)
	if current!=2: pilot.pose(Vector2.ZERO,0,_time)
	if _elapsed>=0.0: _advance_test(delta)
	if _quiet: return
	if not _dragging:
		_angle = sin(_time*0.31)*0.073
		_pose()

func refresh_readout() -> void:
	var hints := ["Flexion et prise en main","Liaison avec le stand","Charge et refroidissement"]
	if pilot.xeno and current==0:
		var traits: Array = Traits.IDENTITY[pilot.xeno.species]
		readout.emit(traits[1],traits[2],0.0)
	else:
		readout.emit(ACTION[current],hints[current],0.0)

func run_test() -> void:
	if _elapsed>=0.0:
		stop_test()
		return
	_elapsed = 0.0
	if current==1: _voice.start(_call_sign,_settings)
	if current==2:
		_motor = AudioDirector.new()
		_motor.configure(_settings)
		_motor.engine_voice = _sound
		_motor.music_gain = 0.0
		if _motor.muted or _motor.master_gain*_motor.engine_gain==0.0:
			_motor.free()
			_motor = null
		else:
			add_child(_motor)
	_advance_test(0.0)
	if _quiet: _pose()

func stop_test() -> void:
	if _elapsed<0.0: return
	_elapsed = -1.0
	_voice.stop()
	if is_instance_valid(_motor):
		_motor.free()
		_motor = null
	_stroke = 0.0
	if not pilot.xeno:
		pilot._face.set_shader_parameter("speech",0.0)
		pilot._face.set_shader_parameter("rounding",0.0)
	pilot.pose(Vector2.ZERO,0,_time)
	if current==2: _drive(0.0,0.0)
	refresh_readout()
	_pose()

func _exit_tree() -> void:
	_voice.stop()

func _drive(load_ratio: float, thermal: float) -> void:
	rig.set_module_inputs(load_ratio,thermal,false)
	rig.set_drive_condition(Vector2.ZERO,Vector2(thermal,thermal))
	# Free-rev on the cradle. The drive stays disengaged.
	rig.set_motion(0.0,0.0,false,0.0,1.0)
	if is_instance_valid(_motor):
		_motor.set_motion(load_ratio,false,0.0,_tone)

func _advance_test(delta: float) -> void:
	_elapsed += delta
	var t := _elapsed
	var detail := ""
	var level := 0.0
	var duration := 5.6 if current==0 else 6.4
	if (_voice.elapsed(t) if current==1 else t>=duration):
		stop_test()
		return
	match current:
		0:
			level = smoothstep(0.0,0.8,t)*(1.0-smoothstep(4.65,duration,t))
			if _quiet: level = 1.0
			_stroke = level if not _quiet else 0.0
			pilot.inspect_hands(level,t)
			detail = "Flexion des doigts" if t<2.6 else "Rotation des poignets"
			if pilot.xeno:
				detail = String(Traits.SEQUENCE[pilot.xeno.species-6][0 if t<2.6 else 1])
				if _quiet: detail = String(Traits.IDENTITY[pilot.xeno.species][0])
			elif _quiet: detail = "Contrôle des gants"
			level = t/duration
		1:
			var shape := _voice.shape(t)
			if pilot.xeno and not _quiet:
				pilot.xeno.pose(t,0.0,0.0,shape.x)
			elif not _quiet:
				pilot._face.set_shader_parameter("speech",shape.x)
				pilot._face.set_shader_parameter("rounding",shape.y)
			detail = _voice.line
			level = minf(t/Radio.DURATION,1.0)
		2:
			var power := smoothstep(0.05,3.55,t)*(1.0-smoothstep(3.8,5.25,t))
			var thermal := 0.87*smoothstep(0.55,4.1,t)*(1.0-smoothstep(4.3,duration,t))
			_drive(power,thermal)
			level = thermal
			detail = "Charge  %d %%     /     Chaleur  %d %%" % [roundi(power*100),roundi(thermal*100)]
	readout.emit("COUPER L’ESSAI",detail,level)

func measurable() -> bool:
	# A still viewport in reduced motion cannot measure the 3D cost.
	return not _quiet
