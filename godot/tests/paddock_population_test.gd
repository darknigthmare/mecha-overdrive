extends SceneTree
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Course := preload("res://scripts/world/town_course.gd")
const Square := Course.Square
var errors := 0


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)


func _rig() -> void:
	var pilot := Pilot.new()
	root.add_child(pilot)
	pilot.fit(1,2,Color.CORAL,false)
	var forearm := pilot.elbows[1]
	var grip := forearm.to_global(Vector3(0,-0.318,0))
	_check(grip.distance_to(pilot.arms[1].to_global(Vector3(0,-0.601,-0.17)))<0.003,"Ancrage de la paume")
	var toe := Pilot.Kit.geometry("Boot").get_aabb().position.y + pilot.boots[0].global_position.y
	_check(absf(toe)<0.01,"Semelle à hauteur du sol")
	pilot.pose(Vector2.ZERO,0,0.64,true)
	_check(pilot.elbows[0].rotation.x < forearm.rotation.x and pilot.arms[0].rotation.x > pilot.arms[1].rotation.x,"Appui et extension alternés")
	var tool := Node3D.new()
	pilot.arms[1].add_child(tool)
	pilot.pose(Vector2.ZERO,0,1.3,true)
	_check(is_equal_approx(forearm.rotation.x,0.56),"Articulation solidaire de l’outil")
	pilot.pose(Vector2.RIGHT,0.31,1.8)
	_check(pilot.arms[0].rotation.x * pilot.thighs[0].rotation.x < 0 and pilot.head.rotation.x == 0,"Marche croisée après le travail")
	for i in 64:
		pilot.pose(Vector2.RIGHT,0.03,1.8+i*0.01)
		var support := pilot.boots[1 if cos(pilot.phase)>0 else 0]
		_check(is_equal_approx(support.global_position.y,0.125) and support.global_basis.y.is_equal_approx(Vector3.UP),"Pied en charge au sol")
		_check(minf(pilot.boots[0].global_position.y,pilot.boots[1].global_position.y)>0.124,"Aucune semelle dans le plancher")
	var previous := 1.0
	for d in range(0,51):
		pilot.set_distance(d)
		pilot.pose(Vector2.RIGHT,0.01,d)
		_check(pilot.visible and (pilot.body.visible or pilot._distant.visible),"Silhouette continue à %d m"%d)
		_check(pilot._detail<=previous,"Transition monotone")
		previous = pilot._detail
		if d==23:
			_check(pilot._distant.visible and pilot.body.visible and previous>0.0 and previous<1.0,"Recouvrement")
			for material: ShaderMaterial in [pilot._simple,pilot._fabric,pilot._face]:
				_check(is_equal_approx(material.get_shader_parameter("detail"),previous),"Masques synchronisés")
	_check(not pilot.body.visible and pilot._distant.visible and pilot._distant.mesh.get_faces().size()<=1500,"Une silhouette légère au-delà de 30 m")
	var proxy := pilot._distant
	pilot.set_distance(3)
	_check(pilot.body.visible and not proxy.visible,"Retour du portrait")
	pilot.set_distance(37)
	_check(pilot._distant==proxy and proxy.visible,"Réemploi du modèle lointain")
	pilot.free()


func _town(quiet: bool) -> void:
	var port := Ports.get_port("foundry")
	var town := Square.new()
	root.add_child(town)
	town.build(port,quiet,false)
	var visitors := {}
	for traveller in town.walkers:
		if traveller.xeno:
			visitors[traveller.xeno.species] = true
			_check(traveller.arms.is_empty() and traveller.xeno.get_child_count()==1,"Passant compact en ville")
	_check(visitors.size()==4,"Quatre espèces distinctes en ville")
	var porter := town.walkers[0]
	_check(porter.visible and porter._distant.visible and (porter.get_node("Case") as MeshInstance3D).is_visible_in_tree(),"Livraison conservée à distance")
	var elbow := town.citizens[0]
	town.advance(0.1,Vector2(elbow.global_position.x,elbow.global_position.z),false)
	var arm := elbow.elbows[0].rotation.x
	elbow.pose(Vector2.ZERO,0,1.64,true)
	_check(is_equal_approx(arm,elbow.elbows[0].rotation.x)==quiet,"Repos des mécaniciens en mouvement réduit")
	var eye := porter.global_position+Vector3.UP*24
	root.set_meta(&"weather_quality",0)
	town.race_crowd(3.0,Vector3(10,0,-24),eye,1.0)
	_check(porter._detail==0.0 and porter.visible,"Silhouette économique à 24 m")
	root.set_meta(&"weather_quality",2)
	town.race_crowd(3.1,Vector3(10,0,-24),eye,0.1)
	var transition := porter._detail
	town.race_crowd(4.0,Vector3(10,0,-24),eye,0.9)
	_check(transition>0.0 and transition<0.05 and porter._detail>0.95,"Changement progressif de qualité")
	root.set_meta(&"weather_quality",1)
	_check(town.supporters.multimesh.instance_count==126 and town.supporters.get_child_count()==0,"Tribune nord instanciée")
	_check((town.supporters.fabric.get_shader_parameter("clock")==4.0)!=quiet,"Horloge des spectateurs")
	var course := Course.new()
	root.add_child(course)
	var marks := Node3D.new()
	town.add_child(marks)
	var save := root.get_node("SaveSystem") as SaveSystemService
	course.build(town,Course.Race.new(port.index),save._default_profile(),marks,quiet)
	var seats := course.supporters.multimesh
	_check(seats.instance_count==64 and seats.mesh==town.supporters.multimesh.mesh,"Tribunes partageant le même maillage")
	_check(seats.use_custom_data and seats.use_colors,"Gestes et livrées par instance")
	_check(course.supporters.get_parent()==course.audience,"Tribune mobile solidaire")
	course.reopen()
	town.free()


func _exercise() -> void:
	_check(not Pilot.Kit.FABRIC.get_shader_uniform_list().is_empty(),"Compilation du tissu")
	_check(not Pilot.Portrait.HEAD.get_shader_uniform_list().is_empty(),"Compilation du portrait")
	_rig()
	_town(false)
	_town(true)
	# Let the course audio server release its 280 ms stream buffer.
	await create_timer(0.35).timeout
	if errors==0: print("PADDOCK POPULATION PASS • rig, outillage, LOD, porteurs, 190 supporters, mouvement réduit")
	quit(1 if errors else 0)
