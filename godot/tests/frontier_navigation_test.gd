extends SceneTree
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Gates := preload("res://scripts/data/frontier_gates.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const CRAFT := ["biped","tripod","quadruped","hexapod","octopod","hover","tracked","monowheel","orb","centurion"]
const Navigator := preload("res://scripts/race/frontier_navigation.gd")
var capture := "--capture" in OS.get_cmdline_user_args()
var failed:=0
var save: SaveSystemService
func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.24).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed+=1
		push_error(message)



var count:=0
var diverted:=0
var segments:=0
var minimum:=INF
var average:=0.0
var maximum:=0.0
var replays:=0
var target:Vector2
var start:Vector2
var destination:=0

func _run() -> void:
	save=root.get_node("SaveSystem") as SaveSystemService
	save._save_path="user://route224.json"
	save._temp_path="user://route224.tmp"
	save._backup_path="user://route224.bak"
	save.profile=save._default_profile()
	save.profile.settings.large_text=true
	save.profile.settings.dynamic_shadows=true
	var session:=root.get_node("GameSession") as GameSessionService
	for zone: String in Gates.CIRCUIT:
		var course:=Course.new(Atlas.routes_for(zone)[0])
		_measure(course)
		if zone in ["kharis","oree","nacre"]:
			await _start(course,session)
	await create_timer(0.35).timeout
	print("NAVIGATION %d pairs, %d detours, %d sectors, min %.2f m, mean %.3f, max %.3f, %d rechecks, %d failures"%[count,diverted,segments,minimum,average/count,maximum,replays,failed])
	quit(int(failed>0))


func _measure(course: Course) -> void:
	var nav:=Navigator.new(course)
	var zone:=course.zone
	var pts:=PackedVector2Array()
	for site: Array in course.world.sites: pts.append(site[0])
	for p: Vector2 in course.starts.values(): pts.append(p)
	for flight: Array in Atlas.FLIGHTS[zone]: pts.append(flight[0])
	for deck in course.lanes:
		pts.append(deck.start-deck.forward*20)
		pts.append(deck.end+deck.forward*20)
	for i in 3: pts.append(Gates.point(zone,i))
	for entry: Array in preload("res://scripts/data/wind_wells.gd").WELLS[zone]: pts.append(entry[0])
	var demo:=0.0
	var prior:=diverted
	var elapsed:=Time.get_ticks_usec()
	for i in pts.size():
		var a:=pts[i]
		for j in pts.size():
			var b:=pts[j]
			if i==j: continue
			count+=1
			var way:=nav.path(a,b)
			if way.is_empty() or way[-1]!=b:
				_check(false,"No path %s %d > %d"%[zone,i,j])
				continue
			diverted+=int(way.size()>1)
			var last:=a
			var metres:=Navigator.length_from(a,way)
			var ratio:=metres/a.distance_to(b)
			if i<6 and j<6 and way.size()>=3 and (metres>demo or demo==0.0):
				start=a
				target=b
				destination=j
				demo=metres
			average+=ratio
			maximum=maxf(maximum,ratio)
			for p in way:
				segments+=1
				_check(nav.clear(last,p,11.0),"Cutting through scenery")
				for rock in course.obstacles:
					var centre:=Vector2(rock.x,rock.y)
					var gap:=centre.distance_to(Geometry2D.get_closest_point_to_segment(centre,last,p))-rock.z
					minimum=minf(minimum,gap)
				last=p
			if i%6==0 and j%4==0:
				var pos:=a
				for k in 540:
					var via:=nav.follow(pos,b)
					if via.is_empty(): break
					pos=pos.move_toward(via[0],8.0)
					if pos.distance_to(b)<6.0: break
				_check(pos.distance_to(b)<6.0,"Stalled on a corner "+zone)
				replays+=1
	_check(minimum>11.0 and demo>0.0,"Clearance and live detour "+zone)
	print("SURVEY,%s,%d,%d,%.2f,%.2f"%[zone,pts.size(),diverted-prior,minimum,(Time.get_ticks_usec()-elapsed)*0.001])


func _start(course: Course,session: GameSessionService) -> void:
	var race:=RaceController.new()
	root.add_child(race)
	var config:=session.configure({"mode":"quick","track_id":course.id,"category_chassis_id":"hover","roam":true})
	race.start(config)
	race.set_process(false)
	var car:=race._player as RacerState
	var nav:=Navigator.new(course)
	var line:=nav.path(start,target)
	car.frontier.p=start
	car.frontier.yaw=start.angle_to_point(line[0])
	car.frontier.motion=car.frontier.yaw
	race._refresh_snapshots_from_racers()
	race._update_racer_visuals(0.0)
	race._update_camera(2.0)
	race._select_waypoint(destination)
	var hud:=race._hud
	var logbook:=hud.journal
	_check(race._guide.trail and race._guide.target==target and hud.radar.car.guidance==line,"Map, target and survey agree")
	_check(race._territory._shown_steps>0,"3D guidance on")
	await _snap(course.zone+"-trail")
	race._on_mobile_action_triggered(&"race_pause")
	hud.journal_button.pressed.emit()
	logbook._entries[destination].grab_focus()
	await _snap(course.zone+"-trail-map")
	var before:=car.frontier.p
	logbook._navigation.pressed.emit()
	_check(not race._guide.trail and not race._territory._chevrons.visible and not save.load_profile().settings.terrain_guide,"Direct bearing saved")
	_check(not hud.radar.car.has("guidance") and car.frontier.p==before,"No movement, no detour")
	logbook._navigation.pressed.emit()
	_check(race._guide.trail and save.load_profile().settings.terrain_guide,"Guide restored")
	logbook._set_target(destination)
	race._territory.photo_mode(true)
	_check(not race._territory._chevrons.visible,"No intrusions in photo")
	race._territory.photo_mode(false)
	_check(race._territory._chevrons.visible,"Chevrons return")
	var sound:=race._audio
	_check(sound._playback!=null,"Generator ready before the menu closes")
	race.close_feedback()
	race.close_feedback()
	var stamp:=sound._sample_clock
	_check(not sound.is_processing() and not sound.is_processing_input() and sound._playback==null and not sound._player.playing,"No mix on a retired grid")
	await create_timer(0.12).timeout
	_check(stamp==sound._sample_clock,"No writes after shutdown")
	race.queue_free()
	await process_frame
