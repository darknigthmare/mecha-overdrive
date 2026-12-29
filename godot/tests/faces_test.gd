extends SceneTree

const Face := preload("res://scripts/visual/pilot_portrait.gd")
var errors := 0


func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, message: String) -> void:
	if not ok:
		errors+=1
		push_error(message)


func _test() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var sizes: Array[int] = []
	for species in 6:
		for onboard: bool in [false,true]:
			var face := Face.install(holder,species,onboard,Color.CORAL,0.17)
			var shader := face.material_override as ShaderMaterial
			_check(shader.get_shader_parameter("onboard")==onboard,"Mode de pilotage")
			_check(shader.get_shader_parameter("skin")==Color(Face.SKIN[species]),"Carnation des paupières")
			var copy := Face.install(holder,species,onboard,Color.BLUE,2.38)
			_check(face.mesh==copy.mesh and copy.material_override!=face.material_override,"Géométrie partagée, regard indépendant")
			copy.free()
			_check(face.mesh.get_surface_count()==1,"Un seul lot par visage")
			var arrays := face.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var mask: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var count := indices.size()/3
			sizes.append(count)
			_check(count<=(3000 if onboard else 10500),"Budget du visage %d, %d triangles"%[species,count])
			if onboard: _check(count*2<sizes[-2],"Détail du cockpit")
			var eyes := Vector3i.ZERO
			var hair := 0
			for i in points.size():
				var p := points[i]
				_check(p.is_finite() and uv[i].is_finite() and normals[i].is_normalized(),"Sommet et normale finis")
				if mask[i].a>0.50 and mask[i].a<0.66:
					_check(p.z< -0.07 and absf(uv[i].x)<=1.01,"Direction des yeux")
					if p.y>0.032: eyes.z+=1
					elif p.x<0: eyes.x+=1
					else: eyes.y+=1
				if mask[i].a>0.79 and mask[i].a<0.89: hair+=1
			_check(eyes.x>0 and eyes.x==eyes.y and (eyes.z>0)==(species==4),"Deux yeux et œil médian orris")
			_check((hair>0)==(species<2),"Coiffures")
			var box := face.mesh.get_aabb()
			if not onboard and species<2:
				_check(box.size.y>0.24 and box.size.y<0.31 and box.size.x<0.24,"Proportions humaines")
			face.free()
	holder.free()
	if not errors: print("FACES PASS • Sol, Lou, Taal, Rhun, Ina et Yû, proximité puis cockpit, triangles ",sizes)
	quit(1 if errors else 0)
