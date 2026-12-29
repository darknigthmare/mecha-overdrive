extends SceneTree

const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Frontier := preload("res://scripts/world/frontier_course.gd")
const Race := preload("res://scripts/race/town_race.gd")
const Rails := preload("res://scripts/world/street_furniture.gd")
const STEP := 1.0/60.0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)


func _rig(family: String, drive := "mecha_legs") -> RacerVisual:
	var rig := MechaFactory.build(GameDatabase.get_chassis(family),Color.WHITE,true,
			{"locomotion_id":family+"__"+drive+"__balanced"})
	root.add_child(rig)
	rig.set_process(false)
	rig.set_accessibility(true)
	return rig


func _ramp(d: float,x: float) -> Vector3:
	return Vector3(x,0.06*x-0.045*d,-d)


func _legs() -> void:
	for id: String in ["biped","tripod","quadruped","hexapod","octopod","centurion"]:
		var rig := _rig(id,"multi_support" if id=="centurion" else "mecha_legs")
		rig.footing.street(_ramp,0,0)
		rig._process(STEP)
		var total := rig._contacts.size()
		_check(total==LocomotionVisuals.SUPPORT_COUNT_BY_FAMILY[id],"nombre d’appuis "+id)
		if not total:
			rig.free()
			continue
		var shade := rig.footing.shadows.multimesh
		_check(shade.instance_count==total,"un lot d’ombres "+id)
		for i in total:
			var pad := rig._contacts[i]
			var up := pad.basis.y.normalized()
			var sole := pad.position-up*rig.footing._extents[i].y
			var h := _ramp(-sole.z,sole.x).y
			_check(absf(sole.y-h-0.012)<0.002,"contact "+id)
			_check(up.dot(Vector3(-0.06,1,-0.045).normalized())>0.99999,"roulis et tangage "+id)
			_check(rig._offsets[4*i+1].length()<=0.321,"limite de flexion "+id)
		var planted := rig._contacts[0].global_position
		rig.position.z -= 0.08
		rig.footing.street(_ramp,0.08,0)
		rig._process(STEP)
		_check(absf(rig._contacts[0].global_position.z-planted.z)<0.001,"appui fixe "+id)
		rig.set_accessibility(false)
		rig.set_support(Vector4(0.10,0.08,0,0),0)
		rig.set_motion(1,0,false,0)
		var lightest := 1.0
		for k in 45:
			rig._process(STEP)
			var pad := rig._contacts[0].position
			var gap := pad.y-rig.footing.plane_at(pad.x,pad.z).y-rig.footing._extents[0].y
			lightest = minf(lightest,rig.footing.opacity(gap))
		_check(lightest<0.6,"ombre affaiblie "+id)
		var load := 0.0
		for i in total: load += rig._offsets[i*4].y
		_check(load/total < -0.02,"compression "+id)
		rig.set_support(Vector4(0,0,0,0.7),0)
		rig._process(STEP)
		_check(not rig.footing.shadows.visible and rig._offsets[3].y>0.29,"saut "+id)
		rig.set_support(Vector4.ZERO,1.1)
		rig._process(STEP)
		_check(not rig.footing.shadows.visible,"saut en terrain libre "+id)
		rig.set_support(Vector4.ZERO,0)
		rig._process(STEP)
		_check(rig.footing.shadows.visible,"reprise "+id)
		rig.free()
	var hover := _rig("hover","hover_skids")
	hover.set_accessibility(false)
	hover.footing.street(_ramp,0,0)
	hover._process(STEP)
	_check(hover.pod_dynamics.skid_ground.x<0 and hover.pod_dynamics.skid_ground.y>0,"patins indépendants")
	hover.set_support(Vector4.ZERO,0.4)
	hover._process(STEP)
	_check(hover.pod_dynamics.skid_ground==Vector2.ZERO and not hover.footing.shadows.visible,"souffle coupé")
	hover.free()


func _courses() -> void:
	var rig := _rig("quadruped")
	var spec := GameDatabase.get_track("foundry").duplicate(true)
	spec.junction = true
	var road := TrackFactory.begin_track(spec)
	root.add_child(road)
	TrackFactory.build_stage(road,1)
	for lane: float in [-0.56,0.56]:
		for d: float in [272,288,308,343,0]:
			rig.transform = TrackFactory.sample_pose(road,d,lane)
			rig.footing.course(road,null,d,lane,-1)
			rig._process(STEP)
			_check(absf(rig.footing.plane_at(0,0).y)<0.001,"Fonderie voie "+str(lane))
			for pad in rig._contacts:
				_check(pad.transform.is_finite() and absf(pad.position.y)<0.38,"rampe de la Fonderie")
	road.free()
	for region: String in Atlas.WORLDS:
		var chart := Frontier.new(Atlas.routes_for(region)[0])
		for i in chart.lanes.size():
			var lane := chart.lanes[i]
			for deck: int in [-1,i]:
				var p := lane.start+lane.forward*lane.length*0.23
				rig.transform = chart.raised(p,lane.forward.angle(),deck)
				rig.footing.course(null,chart,0,0,deck)
				rig._process(STEP)
				for pad in rig._contacts:
					var contact := rig.transform*pad.position
					var at := Vector2(contact.x,contact.z)
					var h := chart.height(at)
					if deck>=0: h += lane.rise(lane.along(at))+0.095
					_check(contact.y-h>0.045 and contact.y-h<0.18,"tablier "+region)
	var race := Race.new(0)
	for d in range(0,ceili(race.length),2):
		rig.transform = Transform3D(Basis.looking_at(race.forward(d)).scaled(Vector3.ONE*0.72),race.point(d,1.0)+Vector3.UP*0.12)
		rig.footing.street(race.point,d,1.0)
		rig._process(STEP)
		_check(rig._contacts[0].transform.is_finite() and absf(rig._contacts[0].position.y)<0.51,"rue en pente "+str(d))
	rig.free()


func _furniture() -> void:
	var route := Race.new(0)
	var control := Race.new(0)
	var save := root.get_node("SaveSystem") as SaveSystemService
	var profile := save._default_profile()
	for r: Race in [route,control]:
		r.start(profile)
		r.elapsed = 0.0
		r.field[0].lane = 1.0
		r.field[0].speed = 16.0
	var marks := Node3D.new()
	root.add_child(marks)
	var panels := Rails.new()
	root.add_child(panels)
	panels.install(route,Color.CYAN,marks,false)
	var gas := {"steer":1.0,"throttle":1.0}
	route.advance(STEP,gas)
	control.advance(STEP,gas)
	_check(panels.hits.size()==1,"impact de glissière au pas fixe")
	if panels.hits.is_empty():
		marks.free()
		panels.free()
		return
	var initial := panels.hits[0]
	var idx := panels._plate(initial)
	_check(panels._broken[idx] and not panels._broken[idx^1],"bon côté de rue")
	_check(panels._marks.visible_instance_count==4,"trace au sol")
	panels.strike(initial.x,1,0.03,1)
	_check(panels.hits.size()==1,"aucune doublure de plaque")
	panels.strike(route._turns[0],1,0.04,2)
	_check(panels.hits.size()==2 and panels._marks.visible_instance_count==4,"aucune trace suspendue")
	panels.advance(0.22,0)
	var shard := Rails.trajectory(panels.hits[1],0.22-panels.hits[1].z,1)
	for j in Rails.PARTS:
		for tick in 37:
			var p := Rails.trajectory(initial,tick*STEP,j).origin
			_check(absf(p.z)<0.92 and p.y<1.1 and p.y>0.0,"débris en bord de voie")
	var tape := panels.hits.duplicate()
	panels.replay(tape,0.0)
	_check(panels._chips.visible_instance_count==0 and not panels._broken.has(1),"retour avant le choc")
	panels.replay(tape,0.22)
	_check(panels._chips.visible_instance_count==8 and shard==Rails.trajectory(panels.hits[1],0.22-panels.hits[1].z,1),"même trajectoire après recherche")
	for i in 18: panels.strike(i*3.0,-1,0.23,i)
	panels.advance(0.39,0)
	_check(panels._chips.visible_instance_count==Rails.FRAGMENTS,"réserve bornée")
	panels.advance(1.0,0.68)
	_check(panels._chips.visible_instance_count==0 and not panels._broken.has(1),"réparation et extinction")
	panels.free()
	_check(marks.get_child_count()==1 and (marks.get_child(0) as MultiMeshInstance3D).multimesh.visible_instance_count>0,"retour à pied")
	var quiet := Rails.new()
	root.add_child(quiet)
	quiet.install(route,Color.CYAN,marks,true)
	quiet.replay(tape,0.22)
	_check(quiet._chips==null and quiet._broken[idx],"confort sans projections")
	for step in 4800:
		var player := route.field[0]
		gas.steer = clampf((-0.41*route.bend(player.distance+4.0)-player.lane)*4.0,-1.0,1.0)
		route.advance(STEP,gas)
		control.advance(STEP,gas)
		if route.finish>=0: break
	_check(route.finish>0 and route.finish==control.finish and route.order==control.order and route.contacts==control.contacts,"chrono inchangé")
	quiet.free()
	marks.free()


func _run() -> void:
	_legs()
	_courses()
	_furniture()
	print("Appuis et glissières • ",failures," erreurs")
	quit(1 if failures>0 else 0)
