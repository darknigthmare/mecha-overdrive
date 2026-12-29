extends RefCounted

## One draw replaces the old solid air vents. Both actuator banks share a
## mould, but every chassis has its own drive temperatures and paintwork.
const FINISH := preload("res://scripts/mecha/cooling_vanes.gdshader")
const AeroMesh := preload("res://scripts/visual/aero_mesh.gd")
# Rear edge height and depth, beam and common Y/Z scale. The table keeps
# the central stop lamps below the bottom lip and clears the jet outlets.
const FIT := {
	"biped": Vector4(2.89, 2.67, 1.00, 1.00),
	"quadruped": Vector4(2.24, 2.69, 0.96, 1.00),
	"tripod": Vector4(2.64, 2.66, 1.04, 0.90),
	"hexapod": Vector4(2.66, 2.80, 1.10, 0.97),
	"octopod": Vector4(2.69, 2.95, 1.15, 1.00),
	"hover": Vector4(1.43, 2.90, 1.32, 0.90),
	"tracked": Vector4(1.96, 2.50, 0.66, 0.78),
	"monowheel": Vector4(2.63, 2.54, 0.61, 0.77),
	"orb": Vector4(2.63, 2.36, 0.83, 0.90),
	"centurion": Vector4(1.49, 3.04, 1.25, 0.81)
}
const INK := Color("17242f")
const STEEL := Color("b0c5d0")
const BRASS := Color("f89947")
const AXLE := Vector3(0,0,PI*0.5)
const SHAFT := Vector3(PI*0.5,0,0)
enum Part { FRAME, VANE, LINK, SLEEVE, ROD, CORE }
static var _moulds := {}
var material := ShaderMaterial.new()
var state := Vector4.ZERO
var _travel := Vector2.ZERO
var _fine := false

func install(bank: MeshInstance3D, id: String, paint: Color, hero: bool) -> void:
	var fit: Vector4 = FIT.get(id,FIT.biped)
	_fine = hero
	bank.position = Vector3(0,fit.x,fit.y)
	bank.scale = Vector3(fit.z,fit.w,fit.w)
	bank.mesh = _mould(hero)
	bank.extra_cull_margin = 0.16
	material.shader = FINISH
	material.set_shader_parameter("servo",MaterialLibrary.texture(MaterialLibrary.SERVO))
	material.set_shader_parameter("paint",paint)
	bank.material_override = material

func present(dt: float, throttle: float, brake: float, boost: float, heat: float, thermal: Vector2, frozen: bool) -> void:
	var next := Vector4.ZERO
	if frozen:
		_travel = Vector2.ZERO
	else:
		var air := 0.18*throttle + 0.56*boost + 0.38*brake
		var step := 0.01 if _fine else 0.05
		for i in 2:
			var temp := maxf(heat, thermal[i])
			var demand := minf(1,air+0.78*smoothstep(0.25,0.98,temp))
			# Pressure opens the stack faster than the return spring can close it.
			var rate := 8.0 if demand>_travel[i] else 2.25
			_travel[i] = demand if dt==0.0 else move_toward(_travel[i],demand,dt*rate)
			next[i] = snappedf(_travel[i],step)
			next[i+2] = snappedf(temp,step)
	if state != next:
		state = next
		material.set_shader_parameter("pressure",state)

# UV2 stores the link type and bearing height. A single indexed mesh keeps
# each pin concentric with its corresponding shutter through the full sweep.
class Press:
	var tool := SurfaceTool.new()
	var offset := 0
	var box := BoxMesh.new().get_mesh_arrays()
	var edge := AeroMesh.build("plate",false).surface_get_arrays(0)
	var tube: Array

	func _init() -> void:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pin := CylinderMesh.new()
		pin.height = 1.0
		pin.top_radius = 1.0
		pin.bottom_radius = 1.0
		pin.radial_segments = 6
		pin.rings = 0
		tube = pin.get_mesh_arrays()

	func piece(data: Array, at: Vector3, span: Vector3, tint: Color, role := 0, pivot := 0.0, angle := Vector3.ZERO) -> void:
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var axis := Basis.from_euler(angle)
		tool.set_color(tint)
		tool.set_uv2(Vector2(role,pivot))
		for i in points.size():
			tool.set_uv(uv[i])
			tool.set_normal((axis*(normals[i]/span)).normalized())
			tool.add_vertex(at+axis*(points[i]*span))
		for index in ids: tool.add_index(offset+index)
		offset += points.size()

static func _mould(hero: bool) -> ArrayMesh:
	if _moulds.has(hero): return _moulds[hero]
	var p := Press.new()
	# A long recessed saddle keys into the deck independently of the kit
	# carried above. The rear face and the signal lenses stay unobstructed.
	p.piece(p.edge,Vector3(0,0.020,-0.43),Vector3(1.65,0.075,0.96),INK)
	p.piece(p.edge,Vector3(0,0.455,-0.16),Vector3(1.55,0.071,0.40),Color("648197"))
	p.piece(p.box,Vector3(0,0.236,-0.052),Vector3(0.077,0.38,0.15),STEEL)
	for s: float in [-1,1]:
		var x := 0.381*s
		p.piece(p.box,Vector3(x,0.236,-0.197),Vector3(0.705,0.379,0.28),Color("09111b"))
		p.piece(p.box,Vector3(x,0.236,-0.055),Vector3(0.59,0.34,0.01),Color.WHITE,Part.CORE)
		p.piece(p.edge,Vector3(0.714*s,0.236,-0.104),Vector3(0.082,0.404,0.269),Color("506676"))
		for i in 3:
			var y := 0.429-i*0.126
			p.piece(p.edge if hero else p.box,Vector3(x,y-0.052,0),Vector3(0.622,0.108,0.031),STEEL,Part.VANE,y)
			if not hero: continue
			p.piece(p.box,Vector3(x,y-0.093,0.017),Vector3(0.548,0.015,0.006),INK,Part.VANE,y)
			p.piece(p.tube,Vector3(x,y,0),Vector3(0.019,0.713,0.019),INK,Part.FRAME,0,AXLE)
			p.piece(p.tube,Vector3(0.748*s,y-0.084,0),Vector3(0.023,0.158,0.023),STEEL,Part.LINK,0,AXLE)
		if not hero: continue
		# The top clevis drives a single copper connecting rod per flank.
		p.piece(p.box,Vector3(0.797*s,0.219,0),Vector3(0.032,0.282,0.042),BRASS,Part.LINK)
		p.piece(p.tube,Vector3(0.797*s,0.436,-0.293),Vector3(0.053,0.137,0.053),INK,Part.FRAME,0,AXLE)
		p.piece(p.tube,Vector3(0.797*s,0,0.108),Vector3(0.038,0.216,0.038),Color("667c90"),Part.SLEEVE,0,SHAFT)
		p.piece(p.tube,Vector3(0.797*s,0,0.210),Vector3(0.044,0.026,0.044),BRASS,Part.SLEEVE,0,SHAFT)
		p.piece(p.tube,Vector3(0.797*s,0,-0.094),Vector3(0.019,0.188,0.019),STEEL,Part.ROD,0,SHAFT)
	var mesh := p.tool.commit()
	mesh.resource_name = "HeatVent" if hero else "HeatVentLOD"
	_moulds[hero] = mesh
	return mesh
