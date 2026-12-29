extends SceneTree

const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
const Tape := preload("res://scripts/race/finish_tape.gd")
const DT := 1.0 / 120.0
const GAS := {"throttle":1.0, "boost":true}
const FILE := "user://ground-response.mor"
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)


func _make(chassis: String, drive := "") -> RacerState:
	var unit := RacerState.new().configure({"racer_id":"player","is_player":true,"chassis_id":chassis,
		"locomotion_id":drive,"distance":50.0,"lane":0.0,"track_width":46.0})
	unit.speed = unit.top_speed * 0.73
	return unit


func _families() -> void:
	var count := 0
	var bend := {"curvature":0.54,"hazard":"mud","hazard_intensity":0.85,"relief":Vector3(0.13,0.12,0.11)}
	var controls := {"throttle":0.7,"brake":0.24,"steer":0.55}
	for id: String in LocomotionCatalog.get_family_ids():
		for setup in LocomotionCatalog.get_configurations_for_family(id):
			var unit := _make(id, setup.id)
			for i in 12:
				unit.step(DT, controls, bend)
			var s := unit.support
			_check(s.pose.is_finite() and is_finite(unit.speed) and unit.speed > 0.0 and absf(unit.lane) <= unit.lane_limit and unit.locomotion_id==setup.id,setup.id)
			_check(s.slide > 0.0 and s.response > 0.0 and s.traction > 0.0 and s.slope_force<0.0, "bounded response "+id)
			if setup.drive_id == "treads":
				_check(s.debris<=0.24 and s.soft_drag<=0.66,"track conversion "+id)
			count += 1
	_check(count==500,"all mounts")
	var tri := _make("tripod")
	for tick in 56:
		tri.step(DT, {}, {})
	_check(tri.support.anchor>0.95 and tri.support.slide<0.70, "set the third foot")
	for tick in 30:
		tri.step(DT, {"steer":1.0,"drift":true}, {})
	_check(tri.support.anchor==0.0, "lift the anchor into drift")
	var quad := _make("quadruped")
	quad.step(DT,controls,bend)
	_check(quad.support.traction>1.10 and quad.support.corner_loss<0.90,"brake into camber")
	var six := _make("hexapod")
	six.step(DT,controls,bend)
	_check(six.support.traction>1.1 and six.support.response>1.1, "alternating supports")
	var eight := _make("octopod")
	eight.step(DT,controls,bend)
	_check(eight.support.slide<0.8 and eight.support.debris<0.4,"distributed load")
	var hover := _make("hover")
	hover.step(DT,{"drift":true,"steer":1.0}, {})
	var glide := hover.support.slide
	hover.step(DT,{"drift":true,"steer":1.0,"brake":1.0}, {})
	_check(glide>1.2 and hover.support.slide==1.0,"brake aligns hover")
	var pod := _make("tracked")
	pod.step(DT,GAS,{})
	var braced := pod.support.response
	pod.step(DT,{}, {})
	_check(pod.support.response>braced and pod.drive_id=="twin_antigrav","pod turn-in on lift")
	var mono := _make("monowheel")
	for step in 30:
		mono.step(DT,{"steer":1.0},bend)
	_check(mono.support.pose.x< -0.15 and mono.support.corner_loss<0.85,"cycle lean")
	mono.step(DT,{"steer":-1.0},bend)
	_check(mono.support.response<1.0,"cycle takes time to change lean")
	var orb := _make("orb")
	orb.step(DT,{"steer":1.0}, {})
	_check(orb.support.slide>1.1 and orb.support.response<0.9,"sphere carries momentum")
	var low := _make("centurion")
	low.step(DT,{}, {})
	var sealed := low.support.traction
	low.step(DT,{}, {"relief":Vector3(0.0,0.0,-0.2)})
	_check(low.support.traction<sealed-0.1,"ground effect loss over a crest")
	var up := _make("biped")
	var down := _make("biped")
	for tick in 60:
		up.step(DT, {}, {"relief":Vector3(0.2,0.1,0)})
		down.step(DT, {}, {"relief":Vector3(-0.2,-0.1,0)})
	_check(down.speed > up.speed+1.6 and up.lane<0 and down.lane>0,"grade and bank")
	var inside := _make("quadruped")
	var outside := _make("quadruped")
	inside.lane = -0.42
	outside.lane = 0.42
	for tick in 14:
		inside.step(DT,{},{"curvature":0.48})
		outside.step(DT,{},{"curvature":0.48})
	_check(inside.distance > outside.distance + 0.4 and inside.lane_velocity > outside.lane_velocity,"shorter arc, higher lateral force")
	var left_track := _make("biped", "biped__treads__balanced")
	left_track.step(DT,GAS,{"hazard":"debris","road_hit":Vector2(4,0),"loose_debris":true})
	_check(left_track.support.pose.w==0.0 and left_track.armor<left_track.armor_max and left_track.armor>left_track.armor_max-1.0,"track conversion attenuates loose debris")


func _jump() -> void:
	var pilot := _make("biped")
	var film := Tape.new()
	var entry := {"racer_id":"player","is_player":true,"name":"Raptor","pilot_id":"vex","paint":"#5EE7FF",
		"chassis_id":"biped","locomotion_id":pilot.locomotion_id,"loadout":{},"identity":{}}
	film.config = {"mode":"quick","track_id":"foundry","grid_policy":"division","performance_class_id":"stock",
		"tape_sun":"day","drive_damage":false,"category_chassis_id":"biped","laps":3,"racer_count":1,"roster":[entry]}
	film.record(0.0,[pilot.snapshot()])
	for i in 30:
		pilot.step(DT,GAS,{})
		film.record((i+1)*DT,[pilot.snapshot()])
	var high := pilot.support.pose
	_check(high.w > 0.70 and high.w < 0.75 and not pilot.apply_ground_mine(),"hop and mine clearance")
	_check(pilot.snapshot().ability.mine_immune and pilot.snapshot().ability.active,"airborne telemetry")
	pilot.step(DT,GAS,{"road_hit":Vector2(4,0),"loose_debris":true,"hazard":"debris"})
	_check(pilot.armor == pilot.armor_max,"clear fallen debris")
	pilot.step(DT,GAS,{"road_hit":Vector2(4,0),"hazard":"debris"})
	_check(pilot.armor < pilot.armor_max,"structural collisions remain active")
	for i in range(32,66):
		pilot.step(DT,GAS,{})
		film.record((i+1)*DT,[pilot.snapshot()])
	_check(pilot.support.pose.w==0.0 and pilot.support.pose.y>0.05 and pilot.apply_ground_mine(),"landing and suspension")
	for i in 100:
		pilot.step(DT,GAS,{})
	_check(pilot.support.pose.w==0.0,"no automatic retrigger")
	pilot.step(DT,{}, {})
	pilot.step(DT,GAS,{})
	_check(pilot.support.pose.w>0.0,"new impulse after release")
	pilot.lane = pilot.lane_limit
	_check(pilot.reset_to_checkpoint(40.0) and pilot.support.pose==Vector4.ZERO,"checkpoint clears pose")
	var low := _make("biped")
	low.boost_energy = 0.06
	low.step(DT,GAS,{})
	_check(low.support.pose.w==0.0,"reserve interlock")
	low.boost_energy = 0.0
	low.step(DT,GAS,{})
	low.apply_boost_pad()
	low.step(DT,GAS,{})
	_check(low.support.pose.w==0.0,"no retrigger after power loss")
	var rig := MechaFactory.build(GameDatabase.get_chassis("biped"),Color.WHITE,true)
	root.add_child(rig)
	rig.set_support(high,0)
	rig.set_motion(0.8,0.0,true,0.0)
	rig._process(0.02)
	_check(rig.animation_snapshot().tuck>0.95,"retract feet")
	rig.set_accessibility(true)
	_check(rig.animation_snapshot().tuck==0.0 and rig.animation_snapshot().support==Vector4.ZERO,"reduced motion")
	rig.free()
	for version: int in [1,2,3]:
		film.config.route_version = version
		_check(Archive.write(film,FILE),"save route v%d" % version)
		var loaded := Archive.read(FILE)
		_check(loaded!=null,"reload route v%d" % version)
		if loaded:
			var peak: Dictionary = loaded.at(0.25).player
			_check(absf(peak.support.w-high.w)<0.013 and peak.boosting,"packed clearance and boost")
			_check(loaded.at(0.0).player.support.w==0.0 and loaded.at(0.12).player.support.w>0.35,"seek and interpolate")
	for index in film.clock.size():
		var at := index * Tape.STRIDE + 15
		film.samples[at] = int(film.samples[at]) & 31
	_check(Archive.write(film,FILE) and Archive.read(FILE).at(0.25).player.support.w==0.0,"legacy flags")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func _surface() -> void:
	for zone: String in Atlas.WORLDS:
		var course := Course.new(Atlas.routes_for(zone)[0])
		var unit := RacerState.new().configure({"chassis_id":"quadruped","frontier":course,"roam":true})
		unit.speed = 35.0
		var drive := unit.frontier
		var grade := drive.relief()
		var frame := course.raised(drive.p,drive.yaw,drive.deck)
		_check(is_equal_approx(grade.x,-frame.basis.z.y) and is_equal_approx(grade.y,frame.basis.x.y),"terrain "+zone)
		var angle := drive.yaw
		for i in 30:
			unit.step(DT,{"throttle":1.0,"steer":0.35}, {})
		_check(drive.yaw!=angle and drive.ground_speed>0.0 and unit.support.pose.is_finite(),"forward travel "+zone)
		_check(unit.support.pose.w==0.0,"no indoor jump on open terrain")
		# Compare the same control and speed without moving the test point.
		var free := RacerState.new().configure({"chassis_id":"octopod","frontier":course,"roam":true})
		var driven := RacerState.new().configure({"chassis_id":"octopod","frontier":course,"roam":true})
		free.speed = 18.0
		driven.speed = 18.0
		free.frontier.advance(free,DT,1.0,1.0,1.0,0.0)
		driven.frontier.advance(driven,DT,1.0,1.0,1.0,1.0)
		_check(free.frontier.turn > driven.frontier.turn * 1.25,"full lock at hand-off "+zone)


func _run() -> void:
	_families()
	_jump()
	_surface()
	print("Appuis • 500 montages, 10 familles, six territoires et relectures v1 à v3 • ",errors," erreurs")
	quit(1 if errors else 0)
