extends MultiMeshInstance3D
## One rolling strip shared by the whole grid. Samples stay in world space.
## Lifetime follows race time, including pause, slow motion and replay jumps.
const Course := preload("res://scripts/world/frontier_course.gd")
const Tape := preload("res://scripts/race/finish_tape.gd")
const CAPACITY := 1536
const SEGMENT := 3.6
const LIFE := 6.0
const STAMPS := {"mecha_legs": 1, "multi_support": 1, "treads": 2, "wheels": 3,
	"sphere_drive": 4, "mono_gyro": 4, "hover_skids": 5, "twin_antigrav": 5,
	"articulated_rail": 2, "ducted_fans": 5}

var _chart: Course
var _material := ShaderMaterial.new()
var _anchors := {}
var _serial := 0
var _time := -1.0
var _playing_back := false
var _last_sample := -1


func build(course: Course) -> void:
	name = "SurfaceTrails"
	_chart = course
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-985,-70,-985),Vector3(1970,140,1970))
	_material.shader = preload("res://scripts/visual/surface_trails.gdshader")
	_material.set_shader_parameter("region", course.climate_index)
	_material.set_shader_parameter("lifetime", LIFE)
	material_override = _material
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.subdivide_width = 1
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = plane
	batch.use_custom_data = true
	batch.instance_count = CAPACITY
	batch.visible_instance_count = 0
	multimesh = batch


func _cut() -> void:
	_serial = 0
	_last_sample = -1
	_anchors.clear()
	multimesh.visible_instance_count = 0


func present(seconds: float, cars: Array[RefCounted], quality: int, tape: Tape = null) -> void:
	if quality==0:
		if visible or not _anchors.is_empty():
			_cut()
		visible = false
		return
	var playback := tape!=null
	if seconds<_time or playback!=_playing_back or seconds-_time>0.35:
		_cut()
	_playing_back = playback
	if playback:
		# Use the fixed 12 Hz samples even at 0.25x or after a seek.
		var first := maxi(_last_sample+1,tape.clock.bsearch(seconds-LIFE))
		var stop := tape.clock.bsearch(seconds,false)
		for index in range(first,stop):
			var frame := tape._unpack(index)
			for car: RacerState in cars:
				if not frame.has(car.racer_id):
					_anchors.erase(car.racer_id)
					continue
				var sample: Dictionary = frame[car.racer_id]
				_add(car,sample.xz,tape.clock[index],sample.speed,sample.deck>=0 or sample.lift>0.12,sample.drifting,sample.brake)
			_last_sample = index
	else:
		for car: RacerState in cars:
			var drive := car.frontier
			_add(car,drive.p,seconds,maxf(drive.ground_speed,car.speed),drive.deck>=0 or drive.lift>0.12 or car.eliminated,car.drift_active,car.brake_input)
	_time = seconds
	_material.set_shader_parameter("seconds",seconds)
	multimesh.visible_instance_count = mini(_serial,CAPACITY)
	visible = _serial>0


func _add(car: RacerState, p: Vector2, seconds: float, speed: float, separated: bool, sliding: bool, brake: float) -> void:
	var key := car.racer_id
	if separated or speed<2.0:
		_anchors.erase(key)
		return
	if not _anchors.has(key):
		_anchors[key] = {"p":p,"meters":0.0,"time":seconds}
		return
	var anchor: Dictionary = _anchors[key]
	var a: Vector2 = anchor.p
	var gap := a.distance_to(p)
	if gap<SEGMENT:
		return
	var dt := seconds-float(anchor.time)
	# A checkpoint reset or a cut in a recording is never a skid.
	if gap>24.0 or gap>maxf(speed*1.65,32.0)*dt+2.25 or dt<=0.0:
		_anchors.erase(key)
		return
	var direction := a.direction_to(p)
	var segments := floori(gap/SEGMENT)
	var force := 0.35+0.31*smoothstep(5.0,65.0,speed)+0.13*brake+(0.17 if sliding else 0.0)
	var stamp := int(STAMPS.get(car.drive_id,3))
	var width := clampf(car.vehicle_width,2.4,7.2)
	for j in segments:
		var b := a+direction*SEGMENT
		var born := seconds-dt*(1.0-(j+1)*SEGMENT/gap)
		_stamp(a,b,direction,width,stamp,born,anchor.meters,minf(force,1))
		anchor.meters = fmod(float(anchor.meters)+SEGMENT,921.6)
		anchor.time = born
		a = b
	anchor.p = a


func _stamp(a: Vector2, b: Vector2, forward: Vector2, width: float, style: int, born: float, meters: float, force: float) -> void:
	var center := (a+b)*0.5
	var cross := Vector2(-forward.y,forward.x)
	var mid := _chart.location(center)
	mid.y += 0.105
	var across := _chart.location(center+cross*width*0.5)-_chart.location(center-cross*width*0.5)
	var along := _chart.location(a)-_chart.location(b)
	var pose := Transform3D(Basis(across*1.65,along.cross(across).normalized(),along),mid)
	var slot := _serial%CAPACITY
	# On Nacre distinguish the foam of shallow water from the dry coral banks.
	if _chart.climate_index==1:
		var moisture := _chart.inundation(center,born,_chart.loose(center,_chart.bed(center))).x if not _chart.fords.is_empty() else float(mid.y<0.92)
		if moisture>0.51:
			style += 8
	multimesh.set_instance_transform(slot,pose)
	multimesh.set_instance_custom_data(slot,Color(born,float(style),meters,force))
	_serial += 1
