extends Node3D
## Cosmetic work order. The parked craft owns this entire rig. Only its
## controller advances the service, including the runoff after the last jet.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Film := preload("res://scripts/mecha/armor_residue.gd")
const Tech := preload("res://scripts/world/service_tech.gd")
const TAIL := 2.4
const STEEL := Color("58748b")
const DARK := Color("12233a")
const PAINT := Color("ffc253")
const AQUA := Color("92fcf9")

var clean := false
var finished := false
var progress := 0.0
var _film: Film
var _quiet := false
var _rail: Node3D
var _nozzles: Array[Node3D] = []
var _jets: MeshInstance3D
var _spray: ShaderMaterial
var _basin: MeshInstance3D
var _runoff: ShaderMaterial
var _drops: MultiMeshInstance3D
var _operator: Tech
var _bounds := AABB()
var _elapsed := 0.0
var _drain := 0.0
var _span := 0.0

func setup(craft: RacerVisual, quiet: bool, quay: bool) -> void:
	name = "Lavage"
	_film = craft.impact_rig.residue
	_quiet = quiet or _film.snapshot().is_empty()
	if _quiet: return
	# All dimensions in metres. Only painted surfaces count, never the tools
	# or staff of an existing repair attached to the same chassis.
	scale = Vector3.ONE / craft.scale
	position.y = ((.343 if quay else .28)-craft.position.y) / craft.scale.y
	var inverse := global_transform.affine_inverse()
	for node in craft.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		if not part.visible or not part.is_in_group("mecha_bodywork"): continue
		var box := (inverse * part.global_transform) * part.get_aabb()
		_bounds = _bounds.merge(box) if _bounds.has_volume() else box
	if not _bounds.has_volume(): _bounds = AABB(Vector3(-1,0,-1),Vector3(2,2,2))
	_span = clampf(_bounds.size.x*.34,.68,1.88)
	_gantry()
	_floor()
	if quay:
		_operator = Tech.new()
		add_child(_operator)
		_operator.fit(1,2,PAINT,false)
		_operator.position = Vector3(2.45,0,-2.95)
		_operator.look_at(global_position)
		_operator.equip(craft,false)
	progress = _film.exposure.w
	_elapsed = progress * Film.RINSE_SECONDS
	_update()


func advance(dt: float) -> void:
	if finished or dt <= 0.0 or not is_finite(dt): return
	_elapsed += dt
	if not clean:
		clean = _film.rinse(dt,_quiet)
		progress = 1.0 if clean else _film.exposure.w
		if not _rail:
			finished = clean
			return
	else:
		_drain += dt
	_update()
	if _drain >= TAIL:
		finished = true
		# Keep the grate and the operator. Release animated meshes and resources.
		_rail.queue_free()
		_jets.queue_free()
		_basin.queue_free()
		if _drops: _drops.queue_free()
		_spray = null
		_runoff = null


func _gantry() -> void:
	# Two ducted lift fans carry a travelling manifold. Each end pivots
	# independently so that a narrow shell and broad treads share one rig.
	_rail = Node3D.new()
	add_child(_rail)
	var frame := Batch.new()
	var lit := Batch.new()
	var cross := Vector3(0,0,PI*.5)
	frame.piston(Vector3.ZERO,.088,_span*2.0,STEEL,cross)
	frame.box(Vector3.ZERO,Vector3(.68,.27,.54),PAINT)
	frame.box(Vector3(0,.15,0),Vector3(.47,.092,.34),DARK)
	frame.piston(Vector3(0,-.17,0),.052,.13,STEEL,Vector3.ZERO,1.7)
	for side: int in [-1,1]:
		# Offset supply and return pipes with compression fittings.
		frame.piston(Vector3(0,.067,side*.116),.028,_span*2.0,PAINT,cross)
		frame.piston(Vector3(side*_span*.73,0,0),.108,.099,DARK,cross)
		frame.piston(Vector3(side*_span*.73,0,0),.112,.037,PAINT,cross)
		var duct := Vector3(side*(_span+.26),0,0)
		frame.piston(duct,.355,.21,DARK)
		frame.piston(duct,.36,.078,PAINT)
		frame.piston(duct,.27,.23,STEEL)
		frame.piston(duct,.19,.24,DARK)
		for j in 5:
			var blade := TAU*j/5.0
			var center := duct + Vector3(.144*cos(blade),.118,-.144*sin(blade))
			frame.box(center,Vector3(.229,.019,.058),STEEL,Vector3(.21,blade+.36,0))
		lit.piston(duct,.085,.272,AQUA)
		lit.box(Vector3(0,0,side*.277),Vector3(.46,.065,.022),AQUA)
		var hinge := Node3D.new()
		_rail.add_child(hinge)
		hinge.position.x = side*_span
		_nozzles.append(hinge)
		var nozzle := Batch.new()
		nozzle.dome(Vector3.ZERO,Vector3.ONE*.138,DARK)
		nozzle.piston(Vector3.ZERO,.073,.293,PAINT,Vector3(PI*.5,0,0))
		nozzle.piston(Vector3.ZERO,.037,.307,STEEL,Vector3(PI*.5,0,0))
		nozzle.piston(Vector3(0,-.16,0),.083,.18,PAINT)
		nozzle.piston(Vector3(0,-.265,0),.046,.092,STEEL,Vector3.ZERO,1.6)
		nozzle.mount(hinge,"Buse",Batch.coating())
	frame.mount(_rail,"Collecteur",Batch.coating())
	lit.mount(_rail,"Balises",Batch.coating(true))

	# Three spray cones in one draw. Top and bottom rings are displaced by
	# the same tilt as the nozzle joints in the vertex shader.
	var spray := Batch.new()
	for i in 3:
		var s := float(i-1)
		var cone := CylinderMesh.new()
		cone.cap_bottom = false
		cone.cap_top = false
		cone.rings = 0
		cone.radial_segments = 12
		cone.height = 1
		cone.top_radius = .023
		cone.bottom_radius = _span*.94
		spray.part(cone,Vector3(s*_span,-.5,0),Color(.5+s*.5,0,0),Vector3.ZERO,Vector3(1,1,.22))
	_jets = spray.mount(self,"Jets",Batch.coating())
	_spray = ShaderMaterial.new()
	_spray.shader = preload("res://scripts/world/service_jets.gdshader")
	_jets.material_override = _spray
	_jets.extra_cull_margin = 6.0


func _floor() -> void:
	var drain := Batch.new()
	for s: int in [-1,1]:
		var strip := Vector3(3.13*s,.009,0)
		drain.box(strip,Vector3(.38,.016,4.36),DARK)
		for j in 28:
			drain.box(strip+Vector3(0,.014,-2.025+j*.15),Vector3(.32,.021,.054),STEEL,Vector3(0,s*.22,0))
		for edge: int in [-1,1]:
			drain.box(strip+Vector3(.176*edge,.012,0),Vector3(.024,.022,4.36),PAINT)
	drain.mount(self,"Caniveaux",Batch.coating())
	_basin = MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(8,8)
	_basin.mesh = floor_mesh
	_basin.position.y = .007
	_basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_basin)
	_runoff = ShaderMaterial.new()
	_runoff.shader = preload("res://scripts/world/service_runoff.gdshader")
	_runoff.set_shader_parameter("sediment",Vector3(_film.film.y,_film.film.z+_film.film.w,_film.exposure.z))
	_runoff.set_shader_parameter("span",_span)
	_basin.material_override = _runoff
	_basin.name = "Ruissellement"


func _update() -> void:
	# Same front-to-back transition as impact_skin. First/last 0.2 margins
	# allow the rail to lower and the nozzles to depressurise off the hull.
	var sweep := clampf(progress*1.4-.2,0.0,1.0)
	var pressure := smoothstep(.015,.14,minf(progress,1.0-progress))
	var height := maxf(_bounds.end.y+.97,2.95)
	var z := lerpf(_bounds.position.z,_bounds.end.z,sweep)
	var angle := .075+.12*sin(sweep*TAU)
	_rail.position = Vector3(0,height+2.35*(1.0-pressure)+_drain*5.0,z)
	for j in 2:
		_nozzles[j].rotation.z = (-1 if j == 0 else 1)*angle
	_rail.visible = _drain < .98
	_jets.visible = pressure > .01
	_jets.position = _rail.position - Vector3.UP*.28
	_spray.set_shader_parameter("flow",Vector4(_elapsed,_jets.position.y,angle,pressure))
	_runoff.set_shader_parameter("flow",Vector4(_elapsed,z,1.0-smoothstep(0,TAIL,_drain),pressure))
	_runoff.set_shader_parameter("head_height",_rail.position.y)
	var tier := clampi(int(get_viewport().get_meta(&"weather_quality",1)),0,2)
	_droplets(tier,pressure)
	if _operator: _operator.monitor(_elapsed,progress,global_position if clean else _rail.global_position)


func _droplets(tier: int, pressure: float) -> void:
	if tier == 0 or pressure < .01:
		if _drops: _drops.hide()
		return
	if not _drops:
		_drops = MultiMeshInstance3D.new()
		_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_drops)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		var bead := BoxMesh.new()
		bead.size = Vector3(.018,.056,.018)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("c2efff")
		bead.material = mat
		batch.mesh = bead
		batch.instance_count = 64
		_drops.multimesh = batch
	_drops.show()
	var drops := _drops.multimesh
	drops.visible_instance_count = 24 if tier == 1 else 64
	for j in drops.visible_instance_count:
		var side := -1.0 if j%2==0 else 1.0
		var u := fposmod(_elapsed*(1.31+.075*(j%7))+j*.618,1.0)
		var x := _span*(.75+.64*absf(sin(j*2.4)))+.72*u
		var y := (1.0-u)*(.28+1.12*absf(sin(j*1.48))+1.68*u)
		var p := Vector3(side*x,y,_jets.position.z+.44*sin(j*4.28)-.72*u)
		drops.set_instance_transform(j,Transform3D(Basis(Vector3.BACK,side*(.21+u*.36)).scaled(Vector3.ONE*pressure),p))
