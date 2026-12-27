extends SceneTree
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
var failed := 0
var capture := "--capture" in OS.get_cmdline_user_args()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)


func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	print(label," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps=",Engine.get_frames_per_second())
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


const Course := preload("res://scripts/world/frontier_course.gd")


func _run() -> void:
	var input := MechaOverdriveApp.new()
	input._register_input_defaults()
	input.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save._save_path = "user://qa_vaults.json"
	save._backup_path = "user://qa_vaults.bak"
	save._temp_path = "user://qa_vaults.tmp"
	save.profile.settings.dynamic_shadows = true
	save.profile.settings.reduced_motion = false
	var session := root.get_node("GameSession") as GameSessionService
	_echo()
	for zone: String in Atlas.WORLDS:
		var id := Atlas.routes_for(zone)[0]
		var race := RaceController.new()
		root.add_child(race)
		var craft: String = {"kharis":"tracked","nacre":"quadruped","vesper":"hover","silex":"monowheel","oree":"hexapod","ione":"centurion"}[zone]
		var request := session.configure({"category_chassis_id":craft, "mode":"quick", "track_id":id, "roam":true})
		race.start(request)
		race.set_process(false)
		var car := race._player as RacerState
		var chart := race._chart
		_check(chart.galleries.size()==2,"Two galleries "+zone)
		_check(race._territory.scenery.get_shader_parameter("outlands"),"Wall albedo")
		var wall := race._territory.scenery.get_shader_parameter("strata") as Texture2D
		_check(wall!=null and wall.resource_path.ends_with(id.left(2)+"_wall.png"),"Local rocks "+zone)
		var settings := race._weather
		settings.phase="day"
		for lane in chart.lanes:
			for i in 121:
				for side: int in [-14,0,14]:
					var p := lane.start+lane.forward*lane.length*(i/120.0)+lane.right*side
					_check(chart.shelter(p)==0.0,"No canopy above an elevated lane")
		for i in 2:
			var roof := chart.galleries[i]
			var g := race._territory.get_node("Vault%d"%i) as MeshInstance3D
			var cable := g.get_child(0) as MeshInstance3D
			_check(chart.shelter(roof.center)==1.0 and roof.name==chart.shelter_name(roof.center),"Centre")
			var lowest := INF
			var faces := 0
			var emissive := 0
			for part: MeshInstance3D in [g,cable]:
				var vertices: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				faces+=vertices.size()
				var colors: PackedColorArray = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				for tint in colors:
					if tint.a<0.24 and maxf(tint.r,maxf(tint.g,tint.b))>0.45:
						emissive+=1
				for v in vertices:
					var p := Vector2(v.x,v.z)
					if p.distance_to(Vector2(roof.start.x,roof.start.y))<=roof.start.z or p.distance_to(Vector2(roof.end.x,roof.end.y))<=roof.end.z:
						continue
					lowest=minf(lowest,v.y-chart.height(p))
			# Probe the whole underside, including both open mouths, with
			# terrain-relative points. Check no invisible wall appeared on
			# the centreline even with the widest legal hull passing.
			var min_room := INF
			for step in 241:
				var p := roof.point(0,(step/120.0-1.0)*roof.width)
				for rock in chart.obstacles:
					min_room=minf(min_room,p.distance_to(Vector2(rock.x,rock.y))-rock.z)
			_check(min_room>=12.0,"Central corridor "+str(min_room))
			for column in 33:
				var u := column*2.0/32.0-1.0
				var slice := roof.section(u)
				var exit := roof.point(roof.half*u,slice.x+slice.y+3)
				_check(roof.cover(exit)==0.0,"Dry zone stops at portal")
				for row in 21:
					var underside := roof._bottom(chart.height,u,row*0.1-1.0)
					_check(underside.y-chart.height(Vector2(underside.x,underside.z))>25.0,"Overhead")
			var passes := 0
			for route in Atlas.routes_for(zone):
				if Atlas.rush(route):
					continue
				var nodes := Atlas.points_for(route)
				var full := false
				for n in range(1,nodes.size()):
					for step in 90:
						if roof.cover(nodes[n-1].lerp(nodes[n],step/90.0))==1.0:
							full=true
				passes+=int(full)
			print("VAULT,",zone,",",i,",",faces,",",snappedf(lowest,0.01),",",passes)
			_check(passes>0 and lowest>=16.0 and emissive>0,"Clearance and routes "+roof.name)
			if i==0:
				for m in 7:
					var marker := get_node_rock(race,chart,m)
					_check(marker<1.012,"Footprint "+zone+" "+str(m)+" "+str(marker))
			race._elapsed=8.5
			var probe := roof.point(0,-roof.width-40)
			_check(chart.shelter(probe)==0,"Reentry")
			car.frontier.p=probe
			car.frontier.yaw=roof.z_axis.angle()
			race._update_feedback()
			_check(settings.strength>0.95 and settings.grip<1.0 and race._atmosphere.visible,"Outside")
			var strength := settings.strength
			car.frontier.p=roof.center
			race._update_racer_visuals(0.1)
			race._update_camera(2)
			race._update_feedback()
			_check(race._audio.canopy==1.0 and race._audio.weather_level<0.2,"Rain damped "+zone)
			_check(not race._atmosphere.visible and race._atmosphere.multimesh.visible_instance_count==0,"Particles blocked")
			_check(settings.strength==strength and String(race._hud.radar.car.weather).contains("COUVERT"),"Uninterrupted front")
			if capture:
				var camera := race._camera
				race._elapsed=17.0
				car.frontier.p=roof.point(0,-roof.width-94)
				race._update_racer_visuals(0.12)
				race._update_camera(2)
				race._update_feedback()
				race._hud.hide()
				camera.position += Vector3.UP*5.6 + camera.basis.z*5.0
				camera.look_at(chart.location(roof.center)+Vector3.UP*12)
				await _snap(zone+"-vault-"+str(i))
				car.frontier.p=roof.point(0,-roof.width*0.68)
				race._update_racer_visuals(0.12)
				race._update_camera(2)
				race._update_feedback()
				camera.position += Vector3.UP*2.2 + camera.basis.z*4.2
				camera.look_at(chart.location(roof.center)+Vector3.UP*6)
				await _snap(zone+"-cave-"+str(i))
				race._hud.show()
				if i==0:
					race._elapsed=8.5
					race._update_camera(2)
					race._update_feedback()
					await _snap(zone+"-shelter")
		race._audio._player.stop()
		race.queue_free()
		await process_frame
	await create_timer(0.35).timeout
	print("COVER | 12 vaulted passages, local weather, echo, collision bounds | ",failed," failures")
	quit(1 if failed>0 else 0)


func get_node_rock(race: RaceController, chart: Course, index: int) -> float:
	var mesh := race._territory.Models.new().monolith(chart.climate_index,index,false)
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var maximum := 0.0
	for pos in vertices:
		if pos.y<0.18:
			maximum=maxf(maximum,Vector2(pos.x,pos.z).length())
	return maximum


func _echo() -> void:
	var audio := AudioDirector.new()
	audio.set_world("kharis","tracks")
	audio.canopy=1.0
	for i in 5000:
		audio._reflection(Vector2.ZERO)
	var taps := []
	for i in 3100:
		var sample := audio._reflection(Vector2.ONE if i==0 else Vector2.ZERO)
		if sample.length()>0.05:
			taps.append(i)
	_check(1829 in taps and 2801 in taps and taps[0]==1829,"Delay times")
	audio.canopy=0.0
	for i in 7100:
		audio._reflection(Vector2.ZERO)
	_check(audio._warmth==0.0 and audio._wall==Vector2.ZERO,"Decay")
	audio.free()
