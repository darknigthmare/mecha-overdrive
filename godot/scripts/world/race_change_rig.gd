extends Node3D
## Visuals are reconstructed from the race clock. No per-frame spawning, timers
## or tweens, so reversing a recording also reverses the collapse and wrecks.
const Parts := preload("res://scripts/visual/garage_fabrication.gd")
const DECK := Color("273952")
const BRASS := Color("ffbf43")
const MINT := Color("60ffbb")
const WARNING := Color("ff572e")
const STEEL := Color("a1b5c6")
const SIGNS := {
	"foundry":"ÉLÉVATEUR","dunes":"SIROCCO","glacier":"VIADUC","orbital":"GRAVITÉ",
	"canopy":"PASSERELLE","tempest":"ARC","abyss":"PURGE","caldera":"LAVE",
}
const CUTS := 10
var lift := 0.0
var _scale_m := 0.0
var _world := ""
var _side := 0.0
var _span := 0.0
var _sign := Label3D.new()
var _trim := StandardMaterial3D.new()
var _solid := Parts.coating()
var _hot := Parts.coating(true)
var _quiet := false
var _poses: Array[Transform3D] = []
var _plates: Array[MeshInstance3D] = []
var _scraps: Array[Dictionary] = []
var _flares := MultiMeshInstance3D.new()
var _inlet := Transform3D.IDENTITY


func build(track: Node3D, world: String, start: float, span: float, side: float, reduced: bool) -> void:
	name = "Installation"
	_world = world
	_side = side
	_span = span
	_quiet = reduced
	_scale_m = float(track.get_meta("width"))*TrackSafety.LANE_SCALE
	_trim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_inlet = TrackFactory.sample_pose(track,start)
	add_child(_sign)
	_sign.transform = _inlet
	_sign.position += _inlet.basis.x*side*_scale_m*0.57+Vector3.UP*7.9
	_sign.font_size = 66
	_sign.outline_size = 16
	_sign.pixel_size = 0.012
	_sign.double_sided = false
	var arrows := Parts.new()
	var machine := Parts.new()
	# One die per repeated piece. Only transforms change during the race.
	var segment := _segment()
	for j in CUTS:
		var frame := TrackFactory.sample_pose(track,start+span*(j+0.5)/CUTS)
		_poses.append(frame)
		var tile := MeshInstance3D.new()
		tile.mesh = segment
		tile.material_override = _hot if world in ["caldera","tempest","abyss","orbital"] else _solid
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tile)
		_plates.append(tile)
		var x := _side*_scale_m
		for fraction: float in [0.14,0.89]:
			arrows.box(frame*Vector3(fraction*x,0.17,0),Vector3(0.30,0.10,2.4),Color.WHITE,frame.basis.get_euler())
		var base := frame*Vector3(1.10*x,0.0,0.0)
		var angle := frame.basis.get_euler()
		machine.box(base+Vector3.UP*0.32,Vector3(1.3,0.75,3.8),DECK,angle)
		if j%3!=0: continue
		var m := 8.6 if j==0 else 4.7
		machine.piston(base+Vector3.UP*m*0.5,0.48,m,STEEL)
		machine.piston(base+Vector3.UP*(m-0.8),0.66,1.35,DECK)
		arrows.piston(base+Vector3.UP*(m-0.5),0.71,0.5,Color.WHITE)
		if j==0:
			machine.box(base+Vector3.UP*m-frame.basis.x*x*0.42,Vector3(absf(x)*0.84,0.31,0.39),DECK,angle)
		match _world:
			"orbital","tempest":
				for h in 4:
					machine.piston(base+Vector3.UP*(1.1+h*0.51),1.0,0.22,BRASS)
				arrows.dome(base+Vector3.UP*(m+0.04),Vector3.ONE*0.49,Color.WHITE)
			"glacier","canopy":
				machine.box(base+Vector3.UP*2.7-frame.basis.x*x*0.15,Vector3(absf(x)*0.3,0.36,0.6),STEEL,angle)
			"caldera","abyss":
				machine.piston(base+Vector3.UP*1.14,0.82,2.8,DECK,Vector3(0,0,PI*0.50))
			_:
				machine.box(base+Vector3.UP*1.9,Vector3(1.55,3.1,1.6),BRASS,angle)
	machine.mount(self,"Armature",_solid)
	arrows.mount(self,"Balises",_trim)
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.mesh = BoxMesh.new()
	cloud.instance_count = 30
	_flares.multimesh = cloud
	_flares.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flares.material_override = _trim
	add_child(_flares)


func _segment() -> Mesh:
	var parts := Parts.new()
	var w := _scale_m*0.82
	var dz := _span/CUTS
	match _world:
		"foundry","canopy","glacier":
			var paint := Color("a8ddff") if _world=="glacier" else Color("4a8069") if _world=="canopy" else STEEL
			parts.box(Vector3(0,-0.23,0),Vector3(w,0.64,dz+0.32),DECK)
			parts.box(Vector3.ZERO,Vector3(w*0.95,0.25,dz-0.07),paint)
			for k: int in [-1,1]:
				parts.box(Vector3(w*k*0.44,0.15,0),Vector3(0.40,0.1,dz-0.25),BRASS)
				parts.box(Vector3(w*k*0.36,-1.62,0),Vector3(0.72,3.0,1.9),DECK)
				parts.box(Vector3(w*k*0.17,0.17,0),Vector3(0.39,0.13,2.1),Color.WHITE,Vector3(0,k*0.76,0))
		"dunes":
			for i in 3:
				parts.dome(Vector3((i-1)*3.1,-0.21,0.0),Vector3(3.43,1.25+i*0.5,3.1),Color("e2a04b").lightened(i*0.1))
		"orbital":
			for k: int in [-1,1]:
				parts.box(Vector3(w*k*0.47,0,0),Vector3(0.22,0.23,dz*0.91),Color("c196ff"))
				parts.box(Vector3(w*k*0.32,0,0),Vector3(0.18,0.20,dz*0.47),Color("f7eaff"))
		"caldera":
			parts.box(Vector3.ZERO,Vector3(_scale_m,0.24,dz+0.5),Color("ed3e0a"))
			for i in 6:
				parts.box(Vector3(_scale_m*(i-2.5)*0.154,0.14,sin(i*1.4)),Vector3(1.5,0.1,0.54),Color("ffbd28"),Vector3(0,sin(i)*0.5,0))
		"tempest","abyss":
			for k in 5:
				parts.box(Vector3((k-2)*1.95,0.15,sin(k*1.3)),Vector3(1.6,0.1,0.25),Color("94e6ff"),Vector3(0,cos(k)*0.72,0))
	var node := parts.mount(self,"Matrice",_solid)
	var mesh := node.mesh
	node.free()
	return mesh


func add_scrap(record: Dictionary) -> void:
	var wreck := Parts.new()
	wreck.box(Vector3(0,0.44,0),Vector3(2.4,0.28,1.56),DECK,Vector3(0.24,0.2,0.13))
	wreck.box(Vector3(0,0.59,0),Vector3(1.57,0.22,1.16),BRASS,Vector3(0.19,0.2,0.13))
	wreck.piston(Vector3(0.96,0.31,1.3),0.37,1.3,STEEL,Vector3(0.28,0,1.19))
	for i in 5:
		wreck.box(Vector3(sin(i*3.4)*1.4,0.24,-1.95+i*0.62),Vector3(0.45,0.31,0.49),WARNING,Vector3(i*0.3,i*0.42,0.3))
	record.mesh = wreck.mount(self,"Débris%d"%_scraps.size(),_hot)
	(record.mesh as MeshInstance3D).hide()
	_scraps.append(record)


func animate(time: float, stage: float, height: float, edge: float, bonus: bool, signal_on: bool) -> void:
	lift = height
	var t := time if not _quiet else 0.0
	var tint := MINT if bonus else WARNING
	var label := "PASSAGE" if bonus else "DANGER"
	if signal_on:
		tint = BRASS
		label = "ALERTE"
	_trim.albedo_color = tint
	_sign.modulate = tint
	_sign.text = "%s  /  %s" % [SIGNS[_world],label]
	for j in CUTS:
		var pose := _poses[j]
		var u := (j+0.5)/CUTS
		var tile := _plates[j]
		var center := _side*_scale_m*0.54
		var h := 0.16
		match _world:
			"foundry","canopy","glacier":
				h = height*0.5*(1.0-cos(TAU*u))
				pose.basis = pose.basis.rotated(pose.basis.x.normalized(),atan(height*PI*sin(TAU*u)/_span))
				if not bonus and _world!="foundry":
					var rubble := smoothstep(0.2,0.82,stage)
					h += (0.25+0.10*stage)*rubble*(1.0+sin(j*3.8))
					pose.basis = pose.basis.rotated(pose.basis.z.normalized(),0.11*cos(j*2.4)*rubble)
			"dunes":
				h = -smoothstep(0.05,0.90,stage)*3.17
				tile.visible = not bonus
			"caldera":
				var width := 1.1-edge
				center = _side*_scale_m*(edge+width*0.5)
				pose.basis = pose.basis.scaled_local(Vector3(width,1,1))
				h += sin(t*4.3+j*1.2)*0.045
			"orbital":
				h += height*(0.5-0.5*cos(TAU*u))
		pose.origin += pose.basis.x.normalized()*center+Vector3.UP*h
		tile.transform = pose
	_flare(t,stage,bonus)
	for row in _scraps:
		var age := time-float(row.time)
		var debris: MeshInstance3D = row.mesh
		debris.visible = age>=0
		if age<0: continue
		var rest: Transform3D = row.pose
		var u := 1.0 if _quiet else clampf(age/0.85,0,1)
		rest.origin += Vector3.UP*(0.1+4.0*u*(1-u)*0.9)+rest.basis.z*(u-1.0)*2.1
		rest.basis = rest.basis.rotated(rest.basis.y.normalized(),1.7*(1-u))
		debris.transform = rest


func _flare(t: float, stage: float, bonus: bool) -> void:
	var batch := _flares.multimesh
	for i in batch.instance_count:
		var pose := _poses[i%CUTS]
		var progress := fposmod(t*0.92+i*0.277,1.0)
		var reach := 0.95
		var height := 0.4+progress*2.2
		var size := Vector3(0.17,0.17,0.33)
		match _world:
			"tempest":
				reach = 0.48+0.33*sin(i*1.5+t*4.3)
				height = 0.25+progress*(1.6+stage)
				size = Vector3(1.42,0.07,0.08)
			"abyss":
				reach = 1.12-progress*0.76
				height = 0.4+4.0*progress*(1.0-progress)*(1.9+stage)
				size = Vector3(0.22,0.54,0.18)
			"caldera":
				reach = 1.06-progress*(0.38+stage*0.25)
				height = 0.45+progress*0.72
			"dunes":
				if not bonus:
					reach = 1.1-progress*0.96
					height = 1.5+sin(i*0.81+t*1.34)
					size = Vector3(0.58,0.22,0.16)
			"orbital":
				height += lift*0.75
				reach = 0.54+0.36*cos(t*1.24+i*0.91)
		pose.origin += pose.basis.x*_side*reach*_scale_m+Vector3.UP*height
		pose.basis = pose.basis.scaled_local(size)
		batch.set_instance_transform(i,pose)
