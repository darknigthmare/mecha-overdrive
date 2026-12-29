extends SceneTree
## Covers the player, replay identity, spectator and AI paths without a GPU.
const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
const Podium := preload("res://scripts/ui/podium_stage.gd")
const Style := preload("res://scripts/data/workshop_style.gd")
const Seat := preload("res://scripts/visual/xeno_seat.gd")
const PAINT := Color("58f5e1")
var _errors := 0
var _peak := 0
var _patterns := {}


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		_errors += 1
		push_error(label)


func _run() -> void:
	var cabins: Array[Dictionary] = []
	var remote := 0
	for c: Dictionary in GameDatabase.CHASSIS:
		if c.first_person.operator_presence == "remote":
			remote += 1
			var drone := MechaFactory.build(c,PAINT,true,{"style":{"pilot":16}})
			_check(not drone.has_node("CockpitCanopy") and not drone.has_meta("pilot_controls"),"Unoccupied remote hull")
			drone.free()
		else:
			cabins.append(c)
	_check(cabins.size()==7 and remote==3,"Cockpit types")
	for species in range(6,18):
		var c := cabins[(species-6)%cabins.size()]
		_inspect(c,species)
		_display(species)
	_check(_patterns.size()==12,"Each anatomy has its own contact surface")
	_awards()
	_garage(cabins[0])
	await process_frame
	if _errors==0:
		print("XENO COCKPIT PASS | 12 control pairs, 7 cabins, 3 remote, crew, podium, max interior %d triangles" % _peak)
	quit(0 if _errors==0 else 1)


func _inspect(c: Dictionary, species: int) -> void:
	var tag := "%s / pilot %d" % [c.id,species]
	var modules: Dictionary = (c.default_loadout as Dictionary).duplicate()
	modules.style = {"pilot":species,"suit":species%4}
	var model := MechaFactory.build(c,PAINT,true,modules)
	root.add_child(model)
	model.set_camera_mode("tps")
	var shell := model.get_node("CockpitCanopy/Headset") as Seat
	_check(shell!=null and shell.get_meta("species")==species and shell.is_visible_in_tree(),"Whole pilot "+tag)
	_check(not model.onboard_face and not model.has_node("FPSInteriorRoot/PilotGloveR"),"No human fallback "+tag)
	_check(shell.mesh.get_surface_count()==1 and shell.mesh.get_faces().size()<=1950*3,"Compact seat "+tag)
	var bounds := shell.transform * shell.mesh.get_aabb()
	_check(bounds.get_center().is_equal_approx(Seat.ORIGIN) and bounds.size.is_equal_approx(bounds.size.min(Seat.ENVELOPE)),"Cradle fit "+tag)
	_check(_clearance(shell),"Clear glass and frame under braking, boost and steering "+tag)
	shell.lean(0.0,0.0,0.0)
	_check(model.get_meta("web_mesh_budget_ok") and model.get_meta("visual_triangle_budget_ok"),"Chassis budget "+tag)
	_peak = maxi(_peak,model.get_meta("cockpit_interior_triangle_count"))
	_check(model.get_meta("cockpit_interior_budget_ok"),"Panel budget "+tag)
	var neutral := shell.transform
	model.set_motion(0.82,0.9,true,0.0)
	model._process(0.045)
	_check(not shell.transform.is_equal_approx(neutral),"Turns with machine "+tag)
	model.set_camera_mode("fps")
	var left := model.get_node("FPSInteriorRoot/ContactPortL") as MeshInstance3D
	var right := model.get_node("FPSInteriorRoot/ContactPortR") as MeshInstance3D
	_patterns[hash(right.mesh.get_faces())] = true
	_check(not shell.is_visible_in_tree() and left.is_visible_in_tree() and right.is_visible_in_tree(),"Cabin visibility "+tag)
	CockpitVisuals.drive_instruments(model,{"left":0.22,"right":0.85,"hit_left":0.14})
	var red: Vector3 = (left.material_override as ShaderMaterial).get_shader_parameter("readings")
	var green: Vector3 = (right.material_override as ShaderMaterial).get_shader_parameter("readings")
	_check(red.x==0.0 and red.z>0.0 and green.x>0.0 and green.z==0.0 and red.y<green.y,"Independent pressure and impact "+tag)
	var turned := right.transform
	model.set_accessibility(true)
	CockpitVisuals.drive_instruments(model,{})
	_check(neutral.is_equal_approx(shell.transform) and not turned.is_equal_approx(right.transform),"Reduced motion "+tag)
	model.free()
	var other := MechaFactory.build(c,PAINT,false,modules)
	_check(other.onboard_form!=null and not other.has_meta("pilot_controls"),"AI seat only "+tag)
	_check(other.get_meta("web_mesh_budget_ok") and other.get_meta("visual_triangle_budget_ok"),"AI budget "+tag)
	other.free()


# Check actual triangle vertices against the glass ellipsoid, pitched seat
# back and front brace. Empty corners of the AABB may cross the glass.
func _clearance(shell: Seat) -> bool:
	var points := shell.mesh.get_faces()
	var frame := Rect2(-0.295,-0.59,0.59,0.20)
	for turn: float in [-1,0,1]:
		for push: float in [-1,0,1]:
			shell.lean(turn,maxf(0,push),maxf(0,-push))
			for vertex in points:
				var p := shell.transform * vertex
				var glass := (p+Vector3.UP*0.05)/Vector3(0.546,0.556,0.754)
				if glass.length_squared()>1.0 or p.z>0.155+(p.y+0.175)*0.13: return false
				if p.y< -0.26 and frame.has_point(Vector2(p.x,p.z)): return false
	return true


func _display(species: int) -> void:
	var actor := Wardrobe.pilot({"pilot":species,"suit":species%4},PAINT)
	Wardrobe.animate(actor,false)
	root.add_child(actor)
	_check(not actor.is_processing() and not actor.has_node("Helmet") and actor.has_node("Morphologie"),"Display rest %d"%species)
	Wardrobe.animate(actor,true)
	_check(actor.is_processing(),"Animation reactivated")
	actor.free()


func _awards() -> void:
	var stage := Podium.new()
	root.add_child(stage)
	for record: Dictionary in [{"pilot":14},{"pilot":7,"roster":{"identity":{"pilot":7}}},{"pilot":11,"appearance":{"style":{"pilot":11}}}]:
		var base := Node3D.new()
		stage._platforms.add_child(base)
		var entry := {"racer_id":"nyx","chassis_id":"biped","appearance":record.get("appearance",{})}
		stage._add_machine(base,entry,record.get("roster",{}))
		var form := base.get_node_or_null("Pilot/Morphologie") as Wardrobe.Exhibit.Form
		_check(form!=null and form.species==record.pilot,"Current, recorded or fallback appearance")
		base.free()
	stage.free()


func _garage(c: Dictionary) -> void:
	var scene := load("res://scenes/components/garage_preview.tscn") as PackedScene
	var preview := scene.instantiate() as GaragePreview
	root.add_child(preview)
	var mods: Dictionary = (c.default_loadout as Dictionary).duplicate()
	mods.style = Style.sanitize({"pilot":16})
	preview.configure(c,"#58f5e1",mods)
	preview.show_team(true)
	var seat := preview.current_visual().onboard_form
	_check(not seat.visible and preview._pilot.has_node("Morphologie"),"Garage disembark")
	preview.show_team(false)
	_check(seat.visible and not preview._pilot.visible,"Garage embark")
	preview.free()
