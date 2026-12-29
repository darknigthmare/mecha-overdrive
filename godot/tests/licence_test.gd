extends SceneTree
const Menu := preload("res://scenes/main_menu.tscn")
const Photo := preload("res://scripts/ui/pilot_licence.gd")
const Gear := preload("res://scripts/data/workshop_style.gd")

class LicenceSave extends SaveSystemService:
	var fails := false
	var writes := 0
	func _write_profile() -> String:
		writes += 1
		return "disque simulé" if fails else ""
	func _report_save_failure(message: String) -> void:
		save_failed.emit(message)

var errors := 0
func _initialize() -> void:
	call_deferred("_exercise")

func check(ok: bool, label: String) -> void:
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
	check(menu._page=="licences" and not menu._viewer,"Gallery without a live stage")
	var licence := menu._surface.get_node("Licence") as Photo
	var bounds := Rect2(Vector2.ZERO,Photo.PORTRAITS.get_size())
	for i in 6:
		(menu._surface.get_node("Pilot%d"%i) as Button).grab_focus()
		check(licence.current==i and bounds.encloses(Photo.region(i)),"Identity")
		for j in i: check(not Photo.region(i).intersects(Photo.region(j)),"Portrait cropping")
	menu._back()
	check(menu._page=="home" and service.profile==before,"Cancel from home")
	menu._show("showroom")
	(menu._surface.get_node("Licences") as Button).pressed.emit()
	(menu._surface.get_node("Pilot5") as Button).pressed.emit()
	check(menu._viewer.current==1 and menu._viewer._call_sign=="Yû","Preview the live head")
	check(service.profile==before and not service.assign_pilot(Gear.choice_count("pilot")) and not service.assign_pilot(-1),"Invalid ID and preview")
	check(service.writes==0,"No write during preview")
	service.fails = true
	(menu._surface.get_node("Assign") as Button).pressed.emit()
	check(service.profile==before and menu._trial==5,"Retry after write failure")
	service.fails = false
	(menu._surface.get_node("Assign") as Button).pressed.emit()
	check(service.writes==2 and menu._trial==-1 and not menu._surface.has_node("Assign"),"Applied once")
	before.styles[id].pilot=5
	check(service.profile==before,"Only the pilot changed")
	menu._back()
	menu.free()
	service.free()
	await process_frame
	print("LICENCES | gallery, preview, assignment, rollback | %d errors"%errors)
	quit(1 if errors else 0)
