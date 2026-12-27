extends SceneTree
const Dock := preload("res://scripts/ui/dock_walk.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const OUT := "res://../.tmp/tour/"
var errors := 0
func _initialize() -> void:
	_run.call_deferred()

func _snap(tag: String) -> void:
	if DisplayServer.get_name()=="headless": return
	for frame in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var result:=img.save_jpg(OUT+tag+".jpg",0.91)
	if result!=OK: errors+=1
	print("TOUR ",tag," ",img.get_size()," ",result)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save:=root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	save.profile.selected_chassis="tracked"
	save.profile.settings.large_text="--large" in OS.get_cmdline_user_args()
	var menu := preload("res://scenes/main_menu.tscn").instantiate() as MainMenuScreen
	menu.has_recording=true
	root.add_child(menu)
	await _snap("home")
	menu._show("modes")
	await _snap("modes")
	menu._edit_controls()
	await _snap("controls")
	menu._device(true)
	await _snap("gamepad")
	menu._show("modes")
	menu.open_convoy()
	await _snap("convoy")
	menu.queue_free()
	await process_frame
	for id: String in Ports.PORTS:
		var big:=id=="foundry"
		if not big and "--all" not in OS.get_cmdline_user_args():continue
		save.profile.port_id = id
		var dock:=Dock.new()
		root.add_child(dock)
		await process_frame
		dock.set_process(false)
		dock._process(0.01)
		await _snap(id+"-port")
		if big:
			dock._map()
			await _snap("map")
			dock._close()
			dock._ports()
			await _snap("ports")
			dock._close()
		for place: int in [0,2,11,8,12,13]:
			if not big and place!=12:continue
			dock._go(dock.deck.locations[place].pos,place)
			for k in 720:
				dock._drive(Vector2.ZERO,0.08,false)
				dock.deck.advance(0.08,dock.at)
				if dock._path.is_empty():break
			dock._process(0.01)
			dock._refresh()
			if dock._near!=place: errors+=1
			await _snap(id+"-"+str(place))
			if not big:continue
			if place in [0,2,12]:
				dock._interact()
				if place==0:
					await _snap("cabin")
					dock._team()
					await _snap("team")
				if place==12:
					dock._layout_choice(2)
					await _snap("control")
					dock._recon()
					await _snap("recon")
				if place==2:
					dock._rivals()
					await _snap("rivals")
				dock._close()
		dock.queue_free()
		await process_frame
	print("VISIT complete ",errors)
	quit(1 if errors>0 else 0)
