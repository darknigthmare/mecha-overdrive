extends SceneTree
const Codex := preload("res://scenes/codex.tscn")
const Menu := preload("res://scenes/main_menu.tscn")
const Photo := preload("res://scripts/ui/pilot_licence.gd")
const Gear := preload("res://scripts/data/workshop_style.gd")

class LicenceSave extends SaveSystemService:
	var writes := 0
	func _write_profile() -> String:
		writes += 1
		return ""

var errors := 0
func _initialize() -> void:
	call_deferred("_exercise")

func check(ok:bool, label:String) -> void:
	if not ok:
		errors+=1
		push_error(label)

func _exercise() -> void:
	var service := LicenceSave.new()
	service.profile = service._default_profile()
	service.profile.settings.large_text = true
	var id := String(service.profile.selected_chassis)
	service.profile.styles[id] = Gear.sanitize({"suit":2,"finish":1})
	var menu := Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu._save = service
	menu._show("home")
	var before := service.profile.duplicate(true)
	(menu._surface.get_node("Licences") as Button).pressed.emit()
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_PAGEDOWN
	menu._input(key)
	check(menu._catalogue_index==6,"Next group via keyboard")
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	pad.button_index = JOY_BUTTON_RIGHT_SHOULDER
	menu._input(pad)
	check(menu._catalogue_index==12,"Next group via controller")
	menu._input(pad)
	check(menu._catalogue_index==0,"Wrap to first group")
	check(Gear.choice_count("pilot")==18 and Photo.Traits.IDENTITY.size()==18,"Stable IDs")
	var names := {}
	for i in 18:
		var texture := Photo.atlas(i)
		check(Rect2(Vector2.ZERO,texture.get_size()).encloses(Photo.region(i)),"Portrait %d"%i)
		for j in i:
			check(Photo.atlas(j)!=texture or not Photo.region(i).intersects(Photo.region(j)),"Distinct photos")
		names[Photo.identity(i)] = true
		check(Gear.sanitize({"pilot":i}).pilot==i,"Licence ID preserved")
		if i<6: continue
		(menu._surface.get_node("Group%d"%int(i/6)) as Button).pressed.emit()
		var button := menu._surface.get_node("Pilot%d"%i) as Button
		button.grab_focus()
		check((menu._surface.get_node("Licence") as Photo).current==i,"Active photo")
		button.pressed.emit()
		var viewer := menu._viewer
		var walker := viewer.pilot
		check(viewer.current==0 and walker.xeno.species==i and not walker.head,"Full morphology on entry")
		check(viewer._call_sign.to_upper()==Photo.identity(i),"Matched call sign")
		viewer.run_test()
		viewer._process(1.25)
		check(float(walker.xeno.rig.coating.get_shader_parameter("effort"))>0.9,"Actuation")
		viewer._process(1.6)
		viewer.stop_test()
		viewer.select(1)
		viewer.turn(PI)
		check(viewer.camera.transform.is_finite(),"Sensor framing")
		viewer.run_test()
		viewer._process(0.7)
		viewer.stop_test()
		walker.set_distance(26.0)
		walker.pose(Vector2.RIGHT,0.12,1.3,true)
		walker.set_distance(20.0)
		check(not walker.xeno.visible and walker._far_form.visible and not walker._far_form.rig,"Single distant surface")
		walker.set_distance(18.0)
		check(walker.xeno.visible and not walker._far_form.visible,"Restored articulated body")
		(menu._surface.get_node("Licences") as Button).pressed.emit()
		check((menu._surface.get_node("Licence") as Photo).current==i,"Page preserved")
		await process_frame
	check(names.size()==18 and service.profile==before and service.writes==0,"All trials are free")
	(menu._surface.get_node("Pilot17") as Button).pressed.emit()
	(menu._surface.get_node("Assign") as Button).pressed.emit()
	before.styles[id].pilot=17
	check(service.writes==1 and service.profile==before,"Only the selected pilot changed")
	for i in 18:
		before.styles[id].pilot = i
		var restored := service._sanitize_profile(JSON.parse_string(JSON.stringify(before)))
		check(Gear.for_chassis(restored,id).pilot==i,"Load licence %d"%i)
	for bad: Variant in [-1,18,99,null,2.4]:
		check(Gear.sanitize({"pilot":bad}).pilot==0,"Invalid ID fallback")
	menu.free()
	service.free()
	var archive := Codex.instantiate() as CodexScreen
	root.add_child(archive)
	await process_frame
	archive.lore_tab.pressed.emit()
	check(archive.entries_list.item_count==20,"Eight early archives plus twelve species")
	for j in 12:
		var file := 8+j
		archive._show_entry(file)
		var portrait := archive.get_node("%DetailArt") as TextureRect
		var tile := portrait.texture as AtlasTexture
		check(tile.atlas==Photo.atlas(j+6) and tile.region==Photo.region(j+6),"Species atlas")
		check(archive.detail_title.text==Photo.origin(j+6),"Species name")
		check(archive.detail_description.text.contains(String(Gear.CHOICES.pilot[j+6]).get_slice(" · ",1)),"Licence in dossier")
	archive.pilots_tab.pressed.emit()
	for j in archive._entries.size():
		var rival := String(archive._entries[j].id)
		if not Gear.SEATS.has(rival): continue
		var photo := archive.entries_list.get_item_icon(j) as AtlasTexture
		var species := int(Gear.rival(rival).pilot)
		check(photo.atlas==Photo.atlas(species) and photo.region==Photo.region(species),"Rival portrait "+rival)
	archive.free()
	await process_frame
	print("ROSTER | 18 photos, 12 trials, keyboard + pad, LOD, save | %d errors"%errors)
	quit(1 if errors else 0)
