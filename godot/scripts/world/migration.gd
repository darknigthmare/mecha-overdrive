extends MultiMeshInstance3D
## The nearest adult patrols one clear glade. Two smaller migrants cross
## the interior above structures. Replay, photo and race use the same poses.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const Survey := preload("res://scripts/data/migration.gd")
const Model := preload("res://scripts/visual/aerial_fauna.gd")
var _time:=0.0
var _silhouette:=PackedVector3Array()
var adult: Transform3D
var chart: Course
var pole: Vector3
var species: int
var pigment: ShaderMaterial
var _road: ShaderMaterial


func populate(course: Course, ground: ShaderMaterial) -> void:
	name="Migration"
	chart=course
	species=course.climate_index
	_road=ground
	pole=course.location(Survey.goal(course.zone))+Vector3.UP*(57.0 if species!=1 else 67.0)
	var flock:=MultiMesh.new()
	flock.transform_format=MultiMesh.TRANSFORM_3D
	flock.use_custom_data=true
	flock.mesh=Model.new().build(species)
	flock.instance_count=3
	flock.custom_aabb=AABB(Vector3(-1120,-42,-1120),Vector3(2240,412,2240))
	for i in 3:
		flock.set_instance_custom_data(i,Color(i*1.77,0,0))
	multimesh=flock
	pigment=ShaderMaterial.new()
	pigment.shader=preload("res://scripts/visual/migration.gdshader")
	pigment.set_shader_parameter("hide_atlas",preload("res://assets/textures/openai/plumage.png"))
	pigment.set_shader_parameter("species",species)
	material_override=pigment
	# The road projects a softened umbra in every quality mode.
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	present(0.0)


func present(t: float, intensity:=0.0) -> void:
	if _time!=t:
		_time=t
		_silhouette.clear()
	pigment.set_shader_parameter("time",t)
	pigment.set_shader_parameter("storm",intensity)
	for i in 3:
		var tick:=t+11.7*i+species*3.35
		var point:=flight(tick,i)
		var prev:=flight(tick-0.18,i)
		var next:=flight(tick+0.18,i)
		var tangent:=prev.direction_to(next)
		var roll:=clampf((point-prev).normalized().cross((next-point).normalized()).y*4.2,-0.36,0.36)
		var basis:=Basis.looking_at(tangent)*Basis(Vector3.FORWARD,roll+0.06*sin(tick*0.71))
		if i>0: basis=basis.scaled(Vector3.ONE*(0.78 if i==1 else 0.62))
		var pose:=Transform3D(basis,point)
		multimesh.set_instance_transform(i,pose)
		if i==0:
			adult=pose
			_road.set_shader_parameter("migration",Vector4(point.x,point.z,tangent.x,tangent.z))


func flight(s:float,number:int) -> Vector3:
	if number==0:
		var theta:=s*float([0.245,0.095,0.34,0.224,0.183,0.224][species])
		return pole+Vector3(cos(theta)*37,4.0*sin(2*theta)+2.5*cos(s*0.48),sin(theta)*29)
	var t:=s*(0.056 if species in [0,2,5] else 0.036)
	return Vector3(473*cos(t)+137*sin(t*1.73),197+number*23.0+12*sin(t+0.9*number),491*sin(t))


func nearby(p:Vector3) -> bool:
	return Vector2(p.x-pole.x,p.z-pole.z).length()<=Survey.DISTANCE


func focus() -> Vector3:
	var center:=Vector3(0,-7.0 if species==1 else 0,10.7 if species in [1,3,5] else 1.22)
	if species==3: center=_pose(center,Vector2(7,0))
	return adult*center


# Evaluate the same wing beats, tendrils and body undulation as
# migration.gdshader, for the single frozen adult in the photo studio.
func _pose(p:Vector3, motion:Vector2) -> Vector3:
	var t:=_time
	var width:=absf(p.x)
	var part:=roundi(motion.x)
	if part==1 or part==2:
		var span:=clampf((width-1.6)/21.0,0.0,1.0)
		var beat:=(1.48 if species==0 else 3.64 if species==4 else 1.81)*t
		var strength:=0.39 if species==0 else 0.59 if species==4 else 0.46
		var arc:=strength*sin(beat-span*0.89-p.z*0.042-motion.y*0.47)+0.085
		var hinge:=signf(p.x)*1.5
		var xy:=Vector2(p.x-hinge,p.y).rotated(signf(p.x)*arc)
		p.x=xy.x+hinge
		p.y=xy.y+0.68*span*span*sin(beat-1.85)
	elif part==3:
		p.y+=smoothstep(3.0,12.0,width)*2.1*sin(t*1.86-p.x*0.26+sin(p.z*0.42))
	elif part==4 or part==6:
		var reach:=clampf((-p.y-2.0)/16.0 if part==6 else (p.z-6.0)/29.0,0.0,1.0)
		var phase:=motion.y+1.82*t-6.8*reach
		var bend:=0.65 if species==2 else 6.9 if species==0 else 3.74
		if part==6: p.z+=sin(t*0.94+motion.y+p.y*0.23)*3.1*reach
		p.x+=sin(phase)*reach*bend
		p.y+=cos(phase*0.79+motion.y)*reach*bend*0.79
	elif part==5:
		var pulse:=sin(t*1.85+p.y*0.111)
		p*=Vector3(1.0+0.12*pulse,1.0-0.16*pulse,1.0+0.12*pulse)
	elif part==7:
		var wave:=(p.z+16.0)*0.103-1.4*t
		var amplitude:=1.6+0.127*(p.z+19.0)
		p.x+=sin(wave)*amplitude
		p.y+=cos(wave*0.86)*amplitude*0.62
	return p


func anchors() -> PackedVector3Array:
	if not _silhouette.is_empty(): return _silhouette
	# Segment the whole skin into tight boxes. Every triangle stays
	# inside the camera frustum if all corners of these boxes do.
	var arrays:=multimesh.mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var flex:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var sections:Dictionary[Vector2i,AABB]={}
	for i in xyz.size():
		var p:=_pose(xyz[i],flex[i])
		var key:=Vector2i(floori(p.x/6),floori(p.z/6))
		if not sections.has(key): sections[key]=AABB(p,Vector3.ZERO)
		else: sections[key]=sections[key].expand(p)
	for box:AABB in sections.values():
		for k in 8: _silhouette.append(adult*box.get_endpoint(k))
	return _silhouette


# Project camera-space coordinates into the actual stored 16:9 crop.
# Avoid a stamp when the camera is inside a ridge or looking away.
func composition(cam: Camera3D) -> Vector2:
	var frame:=Rect2(Survey.frame(cam.get_viewport().get_visible_rect().size))
	var target:=focus()
	var eye:=cam.global_position
	if cam.is_position_behind(target) or eye.distance_to(target)<13: return Vector2.ZERO
	var tip:=cam.unproject_position(target)
	var margin:=frame.grow(-frame.size.y*0.03)
	if not margin.has_point(tip): return Vector2.ZERO
	var low:=tip
	var high:=tip
	for p in anchors():
		if cam.is_position_behind(p): return Vector2.ZERO
		var hit:=cam.unproject_position(p)
		if not margin.has_point(hit): return Vector2.ZERO
		low=low.min(hit)
		high=high.max(hit)
	var width:=(high-low)/frame.size
	var filled:=maxf(width.x,width.y)
	if filled<0.24: return Vector2.ZERO
	for i in range(1,16):
		var spot:=eye.lerp(target,i/16.0)
		var pos:=Vector2(spot.x,spot.z)
		if spot.y<chart.height(pos)+0.35: return Vector2.ZERO
		for rock in chart.nearby(pos):
			if pos.distance_squared_to(Vector2(rock.x,rock.y))<rock.z*rock.z:
				return Vector2.ZERO
	return Vector2(filled,(((low+high)*0.5-frame.get_center())/frame.size).length())


func stars(cam:Camera3D,phase:String,weather:String) -> int:
	var crop:=composition(cam)
	if crop.x<=0: return 0
	var portrait:=crop.x>=0.44 and crop.y<=0.19
	return 1+int(portrait)+int(portrait and Survey.rating(chart.zone,phase,weather))
