extends SceneTree
## Close inspection is opt-in. The deck, grid and cockpit must keep their
## original budgets and the actor's current radio channel across transitions.
const Face := preload("res://scripts/visual/pilot_portrait.gd")
var errors := 0


func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		push_error(message)


func _test() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var counts: Array[int] = []
	for species in 6:
		var head := Face.install(holder,species,false,Color.CORAL,0.27)
		var deck := Face.install(holder,species,false,Color.STEEL_BLUE,1.9,true)
		var cockpit := Face.install(holder,species,true,Color.YELLOW,1.5)
		var initial := head.mesh
		var compact := deck.mesh
		var shader := head.material_override as ShaderMaterial
		var neighbour := deck.material_override as ShaderMaterial
		_check(compact == cockpit.mesh and initial != compact,"Original cockpit and deck mesh")
		_check(shader.get_shader_parameter("speech")==0.0 and shader.get_shader_parameter("rounding")==0.0,"Quiet radio")
		shader.set_shader_parameter("speech",0.76)
		shader.set_shader_parameter("rounding",0.34)
		Face.inspection(head)
		Face.inspection(deck)
		Face.inspection(cockpit)
		_check(head.mesh != initial and head.mesh == deck.mesh and cockpit.mesh == compact,"Shared close-up, cockpit untouched")
		_check(head.material_override == shader and shader.get_shader_parameter("inspection"),"Material retained")
		_check(neighbour.get_shader_parameter("speech")==0.0,"Independent radio")
		_check(head.mesh.get_surface_count()==1,"Single batch")
		var data := head.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var count := indices.size()/3
		counts.append(count)
		_check(count > 20000 and count < 60000,"Inspection geometry %d"%count)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var mask: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var lids := 0
		var lips := 0
		var alloy := 0
		for i in points.size():
			_check(points[i].is_finite() and uv[i].is_finite() and normals[i].is_normalized(),"Valid close-up normals")
			var region := mask[i].a
			if region>0.5 and region<0.66 and absf(uv[i].y)>1.0: lids+=1
			if region>0.28 and region<0.34 and absf(uv[i].y)<0.1: lips+=1
			if region>0.2 and region<0.25: alloy+=1
		_check(lids>400 and lips>=80 and alloy>100,"Rolled lids, paired lip seams and machined earpieces")
		Face.inspection(head,false)
		Face.inspection(deck,false)
		_check(head.mesh==initial and deck.mesh==compact and not shader.get_shader_parameter("inspection"),"LOD restored")
		_check(is_equal_approx(shader.get_shader_parameter("speech"),0.76) and is_equal_approx(shader.get_shader_parameter("rounding"),0.34),"Radio preserved")
		holder.remove_child(head)
		head.free()
		deck.free()
		cockpit.free()
	holder.free()
	if not errors: print("FACIAL PERFORMANCE PASS • six inspection heads, reversible LOD, independent radio, triangles ",counts)
	quit(1 if errors else 0)
