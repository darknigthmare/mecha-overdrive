extends SceneTree
const Menu := preload("res://scenes/main_menu.tscn")
const Stage := preload("res://scripts/ui/stand_showroom.gd")
const Gear := preload("res://scripts/data/workshop_style.gd")
const Voice := preload("res://scripts/ui/stand_radio.gd")
var problems := 0

func _initialize() -> void:
	call_deferred("_exercise")

func check(ok: bool, label: String) -> void:
	if not ok:
		problems+=1
		push_error(label)

func _exercise() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var prev := save.profile
	save.profile = save._default_profile()
	save.profile.settings.muted = true
	save.profile.settings.reduced_motion = false
	var id := String(save.profile.selected_chassis)
	var menu := Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_X
	button.pressed = true
	var key := InputEventKey.new()
	key.keycode = KEY_T
	key.pressed = true
	for i in 6:
		save.profile.styles = {id:{"pilot":i}}
		var before := save.profile.duplicate(true)
		menu._show("showroom")
		var stage := menu._viewer
		var test := menu._surface.get_node("TestRig") as Button
		check(stage._back.get_shader_parameter("plate")!=null and stage.measurable(),"Plate and performance sample")
		check(test.text==Stage.ACTION[0],"Gant initial")
		var neutral := stage.pilot.elbows[1].rotation
		menu._input(key)
		stage._process(1.3)
		check(stage._stroke>0.95 and neutral.distance_to(stage.pilot.elbows[1].rotation)>0.26,"Geste des poignets")
		menu._input(key)
		check(stage._elapsed<0 and is_zero_approx(stage._stroke),"Couper les gants")
		(menu._surface.get_node("FaceView") as Button).grab_focus()
		check(test.text==Stage.ACTION[1] and stage._close,"Portrait")
		menu._input(button)
		check(stage._voice.line.contains(String(Gear.CHOICES.pilot[i]).get_slice(" · ",1)),"Indicatif du pilote")
		stage._process(0.113)
		check(float(stage.pilot._face.get_shader_parameter("speech"))>0.0,"Phonème")
		(menu._surface.get_node("ChassisView") as Button).grab_focus()
		check(not stage._close and stage._elapsed<0 and float(stage.pilot._face.get_shader_parameter("speech"))==0.0,"Radio relâchée")
		test.pressed.emit()
		stage._process(3.55)
		check(stage.rig._throttle>0.95 and stage.rig._heat>0.74 and stage._motor==null,"Banc moteur silencieux")
		stage._process(3.3)
		check(stage.rig._heat==0 and stage._elapsed<0 and stage.rig._throttle==0,"Retour au ralenti")
		check(save.profile==before,"Aucun changement dans le profil")
		menu._back()
		await process_frame
		check(not is_instance_valid(stage),"Libération de la cabine")
	save.profile.settings.reduced_motion = true
	save.profile.settings.muted = false
	save.profile.settings.tv_voice = true
	menu._show("showroom")
	var quiet := menu._viewer
	check(not quiet.measurable(),"Pas de mesure des vues fixes")
	quiet.select(1)
	quiet.run_test()
	quiet._process(1.3)
	check(quiet._voice._utterance<0 and float(quiet.pilot._face.get_shader_parameter("speech"))==0.0,"Sans voix et sans mouvement")
	quiet._process(4.0)
	check(quiet._elapsed<0,"Fin radio sans TTS")
	quiet.select(2)
	quiet.run_test()
	var sound := quiet._motor
	check(is_instance_valid(sound) and sound.music_gain==0.0,"Banc moteur")
	menu._back()
	await process_frame
	check(not is_instance_valid(sound),"Arrêt de la source à la sortie")
	menu.free()
	save.profile = prev
	print("PREFLIGHT | gloves, six call signs, lip motion, engine cycle, reduced motion, cleanup | %d errors"%problems)
	quit(1 if problems else 0)
