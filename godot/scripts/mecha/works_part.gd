extends "res://scripts/visual/garage_fabrication.gd"

## One reversible fitting on each mounting clamp. The right-hand component
## is mirrored by the pivot. Nine cached surfaces serve every frame and LOD.
const Coating := preload("res://scripts/mecha/works_part.gdshader")
const CASE := Color(0.041,0.062,0.089)
const STEEL := Color(0.48,0.57,0.63)
const BRASS := Color(0.83,0.29,0.055)
const LENS := Color(0.013,0.76,1.0)
const PAINT := Color.WHITE
const ALONG := Vector3(PI/2.0,0,0)
static var _parts := {}


func fit(node: MeshInstance3D, slot: String, cut: int, paint: Color, panel: Texture2D) -> void:
	var key := slot + str(cut)
	if not _parts.has(key):
		box(Vector3.ZERO, Vector3(0.33,0.30,0.69), CASE)
		box(Vector3(0,0.12,-0.17), Vector3(0.35,0.12,0.43), STEEL)
		match slot:
			"core": _reactor(cut)
			"mobility": _outrigger(cut)
			"utility": _instrument(cut)
		var surface := _tool.commit()
		surface.resource_name = key
		_parts[key] = surface
	node.mesh = _parts[key]
	node.scale = Vector3(signf(node.position.x),1,1)
	var mat := ShaderMaterial.new()
	mat.shader = Coating
	mat.set_shader_parameter("panel",panel)
	mat.set_shader_parameter("paint",paint)
	node.material_override = mat
	node.extra_cull_margin = 0.25
	node.set_meta("cut",cut)
	node.add_to_group("mecha_works_part")


func _reactor(cut: int) -> void:
	match cut:
		1: # Stacked ceramic isolators and exposed copper windings.
			piston(Vector3(0,0.41,0.13),0.18,0.84,CASE)
			for i in 4:
				piston(Vector3(0,0.25+i*0.13,0.13),0.257,0.078,BRASS,Vector3.ZERO,0.93)
			piston(Vector3(0,0.81,0.13),0.24,0.15,PAINT,Vector3.ZERO,0.73)
			piston(Vector3(0,0.90,0.13),0.15,0.044,LENS)
			box(Vector3(0.23,0.44,0.13),Vector3(0.081,0.74,0.11),STEEL)
		2: # Segmented magnetic loop and its radial collector.
			box(Vector3(0,0.29,0.0),Vector3(0.16,0.51,0.12),BRASS)
			var hub := Vector3(0.03,0.47,0.06)
			piston(hub,0.14,0.38,STEEL,ALONG,0.78)
			piston(hub+Vector3.BACK*0.20,0.09,0.036,LENS,ALONG)
			for i in 10:
				var a := i*TAU/10
				var p := hub+Vector3(cos(a),sin(a),0)*0.38
				box(p,Vector3(0.14,0.253,0.30),PAINT if i%2==0 else CASE,Vector3(0,0,a))
				box(p+Vector3.BACK*0.16,Vector3(0.063,0.19,0.034),LENS,Vector3(0,0,a))
		3: # Staggered radiator plates and a return line.
			box(Vector3(0,0.24,0.13),Vector3(0.38,0.36,0.96),PAINT)
			for i in 6:
				box(Vector3(0.08,0.42,0.07+i*0.14),Vector3(0.58,0.61-i*0.045,0.063),STEEL,Vector3(0.55,0,-0.17))
			piston(Vector3(0.23,0.29,0.22),0.075,1.13,BRASS,ALONG)
			box(Vector3(0,0.32,0.63),Vector3(0.33,0.084,0.067),LENS)


func _outrigger(cut: int) -> void:
	match cut:
		1: # Winglets with staggered incidence and illuminated tips.
			for i in 3:
				var p := Vector3(0.48-i*0.08,0.12+i*0.19,0.32+i*0.28)
				var a := Vector3(-0.24,-0.51,0.24+i*0.10)
				box(p,Vector3(1.23,0.092,0.45),PAINT if i!=1 else STEEL,a)
				box(p+Basis.from_euler(a).x*0.61,Vector3(0.092,0.13,0.48),LENS,a)
			box(Vector3(0.14,0.19,0.48),Vector3(0.21,0.35,0.96),CASE,Vector3(-0.20,0,0))
		2: # Auxiliary turbine with indexed guide vanes and hot centre.
			var p := Vector3(0.49,0.12,0.46)
			piston(p,0.43,1.52,PAINT,ALONG,0.83)
			piston(p+Vector3.BACK*0.69,0.38,0.24,STEEL,ALONG)
			piston(p+Vector3.BACK*0.82,0.32,0.07,CASE,ALONG)
			piston(p+Vector3.BACK*0.87,0.14,0.16,LENS,ALONG,0.38)
			for i in 8:
				var a := i*TAU/8
				box(p+Vector3(cos(a)*0.22,sin(a)*0.22,0.87),Vector3(0.20,0.057,0.08),BRASS,Vector3(0,0,a+0.38))
		3: # Split sprung skates with swept-up runners.
			for z: float in [-0.16,0.41]:
				piston(Vector3(0.16,-0.17,z),0.115,0.68,STEEL,Vector3(0,0,0.67))
			for i in 2:
				var p := Vector3(0.28+0.21*i,-0.41+0.12*i,0.27)
				box(p,Vector3(0.24,0.20,2.52),PAINT)
				box(p+Vector3(0,0.105,-1.47),Vector3(0.24,0.17,0.54),STEEL,Vector3(0.46,0,0))
				box(p+Vector3(0.12,0,0),Vector3(0.045,0.066,2.4),LENS)


func _instrument(cut: int) -> void:
	match cut:
		1: # Layered optical beacon.
			piston(Vector3(0,0.27,0.12),0.15,0.39,STEEL)
			piston(Vector3(0,0.48,0.12),0.30,0.22,PAINT,Vector3.ZERO,0.84)
			piston(Vector3(0,0.72,0.12),0.20,0.29,LENS)
			piston(Vector3(0,0.90,0.12),0.26,0.12,CASE,Vector3.ZERO,0.70)
			for x: float in [-0.22,0.22]:
				box(Vector3(x,0.72,0.12),Vector3(0.048,0.38,0.071),BRASS)
		2: # Dual swept telemetry aerials.
			for i in 2:
				var h := 1.65-i*0.60
				var a := Vector3(0.32,0,-0.27-0.34*i)
				var pin := Vector3(0,0.08,-0.16+i*0.31)
				var axis := Basis.from_euler(a).y
				piston(pin+axis*0.21,0.092,0.48,PAINT,a,0.66)
				piston(pin+axis*h*0.5,0.046,h,STEEL,a,0.45)
				piston(pin+axis*h,0.049,0.18,LENS,a)
		3: # Overlapping ablative shields with exposed hinge bolts.
			for i in 3:
				var p := Vector3(0.10+i*0.14,0.23+i*0.052,i*0.29)
				box(p,Vector3(0.26,0.82,0.54),PAINT if i!=1 else CASE,Vector3(-0.36,0.17,-0.38))
				piston(p+Vector3(0.17,0.063,0.09),0.097,0.12,STEEL,Vector3(0,0,PI/2.0))
				box(p+Vector3(0.14,0.36,-0.12),Vector3(0.21,0.065,0.39),LENS,Vector3(-0.36,0.17,-0.38))
