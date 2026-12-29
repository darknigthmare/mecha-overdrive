extends SceneTree

const Town := preload("res://scripts/world/town_square.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Front := preload("res://scripts/visual/shopfront.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(condition: bool, why: String) -> void:
	if not condition:
		failures += 1
		push_error(why)

func _exercise() -> void:
	var towns := 0
	var addresses := 0
	var roles := {}
	for entry: Dictionary in Front.Signs.get_shader_uniform_list():
		roles[String(entry.name)] = true
	_check(roles.has("local_time") and roles.has("night") and roles.has("site"),"Shader des enseignes")
	for id: String in Ports.PORTS:
		var city := Town.new()
		root.add_child(city)
		var quiet := towns%3==2
		var night := towns%2==1
		root.set_meta(&"weather_quality",2)
		city.build(Ports.get_port(id),quiet,night)
		towns += 1
		_check(city.shops.materials.size()==8 and city.houses.size()==8,"Huit commerces "+id)
		for index in 8:
			var room := city.houses[index]
			var site := int(city.local[7][index])
			var target := city.positions[site]
			var center := Vector2(room.position.x,room.position.z)
			_check(center+Vector2(0,2.1)==target,"Adresse centrale "+room.name)
			_check(city.obstacles.has(Rect2(center+Vector2(-6,-4),Vector2(12,4.6))),"Emprise extérieure")
			for obstacle: Rect2 in city.obstacles:
				_check(not obstacle.has_point(target),"Entrée non obstruée")
			var shell := room.get_node("Mobilier") as MeshInstance3D
			var signs := room.get_node("Enseigne") as MeshInstance3D
			_check(shell.mesh.get_surface_count()==1 and signs.mesh.get_surface_count()==1,"Deux lots par commerce")
			_check(room.find_children("*","MeshInstance3D",false,false).size()==2,"Aucune pièce détachée")
			_check(shell.mesh.get_aabb().end.z<=0.60,"Dégagement du trottoir")
			_check(signs.material_override==city.shops.materials[index],"Masque partagé")
			var mat := signs.material_override as ShaderMaterial
			_check(mat.get_shader_parameter("site")==site and mat.get_shader_parameter("night")==night,"Enseigne locale")
			if towns==1:
				var data := signs.mesh.surface_get_arrays(0)
				var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
				var mechanism := false
				var panel := false
				for tint in colors:
					if absf(tint.a-Front.MECHANISM)<0.02: mechanism = true
					if absf(tint.a-Front.PANEL)<0.02: panel = true
				_check(mechanism==(site in [1,2,5,6]),"Mécanisme du lieu %d"%site)
				_check(panel==(site in [0,3]),"Afficheur du lieu %d"%site)
			city.advance(0.0,center-Vector2(0,5),false)
			_check(not signs.is_visible_in_tree() and not shell.is_visible_in_tree(),"Caméra derrière le commerce")
			city.advance(0.0,target,false)
			_check(signs.is_visible_in_tree() and shell.is_visible_in_tree(),"Client devant le comptoir")
			addresses+=1
		city.lighting(not night)
		_check(city._shutter.visible==night,"Accès au marché de nuit")
		for t: float in [1.0,3.8,1.0]:
			city._weather_frame(t,Vector3.ZERO,[])
			for mat in city.shops.materials:
				_check(mat.get_shader_parameter("night")!=night,"Changement d’heure")
				_check(is_equal_approx(mat.get_shader_parameter("local_time"),0.0 if quiet else t),"Horloge du film")
		root.set_meta(&"weather_quality",0)
		city.radiance.update_quality()
		city.advance(0.1,city.ENTRANCE,false)
		_check(city.shops.materials[0].get_shader_parameter("local_time")==0.0,"Éco sans animation")
		city.free()
	print("VITRINES | %d adresses, jour, nuit, lecture et mouvements réduits | %d erreurs"%[addresses,failures])
	quit(1 if failures else 0)
