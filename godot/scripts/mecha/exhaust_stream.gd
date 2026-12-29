extends MeshInstance3D

## Both engines, wakes, smoke and the short spray of hot metal share one
## surface per racer. Only the local driver can light the ground or distort air.
const TINTS := [Color("57a8ca"), Color("ff7a19"), Color("6660ff"), Color("21feb9"), Color("ff31bc"), Color("dcefff")]
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 left_port;
uniform vec4 right_port;
uniform vec4 left_axis;  // exhaust direction in local space and delivered thrust
uniform vec4 right_axis;
uniform vec4 drive; // road speed, overdrive, lateral deflection, local clock
uniform vec4 faults; // wear L/R, temperature L/R
uniform float plume_phase;
uniform vec3 hit; // age, strength, side
uniform vec4 fracture; // optional local origin for a torn-off panel
uniform vec3 tint : source_color;
uniform int jet_type;
varying vec3 light;
varying float shape;
varying float density;

void vertex() {
	float side = UV2.y;
	float kind = UV2.x;
	float k = UV.x;
	float v = UV.y;
	vec4 port = side < 0.0 ? left_port : right_port;
	vec4 jet = side < 0.0 ? left_axis : right_axis;
	float wear = side < 0.0 ? faults.x : faults.y;
	float heat = smoothstep(0.72, 0.99, side < 0.0 ? faults.z : faults.w);
	float power = jet.w;
	float burn = drive.y * clamp(power * 1.16, 0.0, 1.0);
	float phase = drive.w * 13.0 + side * 0.7;
	float length_z = (0.25 + power * 0.25 + burn * 1.85) * (0.55 + port.w * 0.61);
	float flare = 1.0 + 0.035 * sin(phase);
	vec3 axis = jet.xyz * (k * length_z * flare) + vec3(-drive.z, 0.1, 0.0) * (k * k * 0.62);
	vec3 blue = mix(vec3(0.055, 0.35, 1.0), tint, 0.23);
	vec3 hot = vec3(0.81, 1.0, 1.0);
	float girth = 1.;
	if (jet_type > 0) {
		blue = tint;
		hot = mix(vec3(1.),tint,0.38);
		vec2 twist = vec2(cos(phase*0.52-k*12.),sin(phase*0.52-k*12.));
		if (jet_type == 1) {
			// A broad, short flame with travelling compression nodes.
			girth = 1.46 + 0.39*sin(phase*0.67-k*18.);
			axis *= 0.82;
		} else if (jet_type == 2) {
			girth = 0.72;
			axis *= 1.46;
			axis.xy += twist*port.w*k*0.21;
		} else if (jet_type == 3) {
			girth = 1. + 0.54*sin(k*17.-phase*0.63);
			axis.y += port.w*k*k*0.46;
		} else if (jet_type == 4) {
			girth = kind < 0.5 ? 2.1 : 0.4;
			axis.x += side*k*port.w*0.51;
		} else {
			float tick = floor(phase*0.8);
			axis.xy += vec2(sin(tick+k*48.),cos(tick*0.7-k*33.))*port.w*k*0.49;
			girth = 0.56 + 0.30*sin(k*23.-phase);
		}
	}
	shape = kind;
	density = 0.0;
	if (kind < 1.5) {
		// Crossed ribbons form a white-hot taper and a broader ion sheath.
		float radius = port.w * (0.44 + 0.10 * burn) * (1.0 - 0.87 * k);
		radius *= 1.0 + 0.12 * sin(27.0 * k - phase * 1.7);
		vec3 lateral = kind < 0.5 ? vec3(1.,0.,0.) : vec3(0.,1.,0.);
		VERTEX = port.xyz + axis + lateral * v * radius * girth;
		light = mix(hot, blue, smoothstep(0.02,0.48,k)) * power * (1.0-k) * 1.10;
	} else if (kind < 2.5) {
		// Short wake filaments lag the chassis on turns and fade downrange.
		float narrow = (0.026 + 0.067 * port.w) * (1.0 - k * 0.55);
		vec3 strand = vec3(0.42 * side + 0.08 * sin(k*11.0-phase), 0.18 * cos(k * 8.0 - phase), 0.0);
		VERTEX = port.xyz + axis * 1.42 + strand * port.w + vec3(narrow * v, 0., 0.);
		light = mix(blue, hot, 0.14) * burn * power * (1.0 - k) * 0.68;
	} else if (kind < 3.5 || kind >= 30.0) {
		vec3 right = INV_VIEW_MATRIX[0].xyz;
		vec3 up = INV_VIEW_MATRIX[1].xyz;
		vec2 offset = vec2(k * 2.0 - 1.0, v);
		vec3 billboard = transpose(mat3(MODEL_MATRIX)) * (right * offset.x + up * offset.y);
		vec3 ember = vec3(1.,0.19,0.015);
		if (kind < 3.5) {
			VERTEX = port.xyz + jet.xyz * (port.w * (0.12 + 0.21 * heat)) + port.w * billboard * (0.84 + 0.54 * burn + 0.48 * heat);
			light = mix(blue, hot, 0.18) * power * flare * 0.74 + ember * heat * 1.65;
		} else {
			// A string of puffs in 3D space. Rise at rest, trail aft at speed.
			float amount = min(1.,smoothstep(0.15,0.85,wear) + heat * 0.4);
			float seed = kind - 30.0;
			float life = fract(plume_phase + seed * 0.618 + side * 0.17);
			float wobble = sin(seed * 3.92 + life * 4.3);
			float radius = (0.17 + life * (0.53 + 0.14 * wobble)) * smoothstep(0.,0.34,amount);
			vec3 drift = vec3(side * (0.09 + life * (0.34 + 0.23 * wobble)),
				0.15 + life * (1.65 - drive.x * 0.82), life * (0.52 + drive.x * 3.25));
			VERTEX = port.xyz + drift + billboard * radius;
			density = amount * smoothstep(0.,0.12,life) * (1. - smoothstep(0.28,1.,life));
			light = mix(vec3(0.055,0.05,0.08), vec3(0.51,0.57,0.67),life * 0.8);
			light += ember * (1. - smoothstep(0.,0.39,life)) * heat;
		}
	} else {
		// Ballistic sparks on the struck side only. VERTEX stores a static
		// launch vector, not a random number generated every frame.
		float age = hit.x;
		float t = max(0.0, age - (1.0 - k) * (0.045 + 0.030 * fracture.w));
		vec3 direction = VERTEX * (0.72 + hit.y * 0.66);
		direction.x *= side;
		vec3 start = vec3(side * 0.10, 0.16, 0.0);
		vec3 origin = mix(port.xyz + start, fracture.xyz, fracture.w);
		VERTEX = origin + direction * t + vec3(0.0, -6.0*t*t, 0.0);
		VERTEX.xy += normalize(vec2(-direction.y, direction.x)) * v * (0.024 + fracture.w * 0.014) * (0.18 + k);
		light = mix(vec3(1.,0.055,0.01), vec3(1.0,0.54,0.12), k*k);
		light *= k * step(0.0,side * hit.z) * hit.y * 2.5 * (1.0-smoothstep(0.13,0.49,age));
	}
}

void fragment() {
	float width = abs(UV.y);
	float envelope = 1.0 - smoothstep(0.0, 1.0, width);
	if (shape > 2.5 && shape < 3.5) {
		vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y);
		float fade = max(0.0, 1.0 - dot(p,p));
		envelope = fade * fade * fade;
	}
	// Premultiplied blending allows additive jets and depth-tested smoke
	// in the same draw. Inactive clouds have zero area.
	if (shape >= 30.0) {
		vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y);
		p += 0.12 * sin(p.yx * 5.4 + shape);
		float opacity = density * 0.71 * (1. - smoothstep(0.025,0.93,dot(p,p)));
		ALBEDO = light * opacity;
		ALPHA = opacity;
	} else {
		ALBEDO = light * envelope;
		ALPHA = 0.0;
	}
}
"""

static var _compiled: Shader
static var _meshes: Dictionary = {}
var _material := ShaderMaterial.new()
var _left: Node3D
var _right: Node3D
var _vectored := false
var _hit := Vector3.ZERO
var _hero := false
var _clock := 0.0
var _plume_phase := 0.0
var _bend := 0.0
var _pool: OmniLight3D
var _heat: Array[MeshInstance3D] = []
var _nozzles := [Vector3.ZERO,Vector3.ZERO] as Array[Vector3]

func _afterburn(tier: int, boost: float, left: float, right: float) -> void:
	if tier==0 or boost<0.035:
		if _pool: _pool.hide()
		for patch in _heat: patch.hide()
		return
	if not _pool:
		_pool = OmniLight3D.new()
		_pool.name = "Lueur des tuyères"
		_pool.light_color = Color("57cfff")
		_pool.omni_range = 5.3
		_pool.omni_attenuation = 0.82
		add_child(_pool)
	_pool.position = (_nozzles[0]+_nozzles[1])*0.5
	_pool.light_energy = minf(1.85,boost*(left+right))
	_pool.show()
	if tier==2 and _heat.is_empty():
		for i in 2:
			var patch := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(1.5,1.15)
			patch.mesh = quad
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://scripts/mecha/jet_heat.gdshader")
			mat.render_priority = -12
			patch.material_override = mat
			add_child(patch)
			_heat.append(patch)
	for i in _heat.size():
		var jet := _heat[i]
		var power := clampf((left if i==0 else right)*boost,0.0,1.0)
		jet.visible = tier==2 and power>0.14
		if not jet.visible: continue
		jet.position = _nozzles[i]
		var mat := jet.material_override as ShaderMaterial
		mat.set_shader_parameter("thrust",Vector2(power,0))
		mat.set_shader_parameter("clock",_clock+i*0.67)


static func program() -> Shader:
	if _compiled == null:
		_compiled = Shader.new()
		_compiled.code = SHADER
	return _compiled


func install(holder: Node3D, hero: bool, paint: Color, jet_type := 0) -> void:
	_hero = hero
	name = "ExhaustStream"
	add_to_group("mecha_exhaust")
	_find_ports(holder)
	_vectored = _left != null and _right != null and _left.has_meta("pod_power") and _right.has_meta("pod_power")
	_material.shader = program()
	_material.set_shader_parameter("tint", paint if jet_type == 0 else TINTS[jet_type])
	_material.set_shader_parameter("jet_type", jet_type)
	material_override = _material
	mesh = _geometry(hero and not (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()))
	custom_aabb = AABB(Vector3(-7,-3,-1), Vector3(14,11,11))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(self)


func _find_ports(branch: Node) -> void:
	for child: Node in branch.get_children():
		if child.is_in_group("mecha_burner"):
			var burner := child as Node3D
			if _pose(burner).origin.x < 0.0:
				if _left == null or _port_score(burner) > _port_score(_left):
					_left = burner
			elif _right == null or _port_score(burner) > _port_score(_right):
				_right = burner
		elif child.get_child_count() > 0 and not child.is_in_group("mecha_native_locomotion"):
			_find_ports(child)


## Prefer rear-facing exhausts over the larger auxiliary cooling ports
## embedded in the middle of some roofs.
func _port_score(port: Node3D) -> float:
	if port.has_meta("pod_power"):
		return 100.0
	var pose := _pose(port)
	return absf(pose.origin.x) * 0.35 + pose.origin.z * 0.55 + pose.basis.x.length() * 1.35


func _pose(port: Node3D) -> Transform3D:
	var local := port.transform
	var parent := port.get_parent() as Node3D
	while parent != null and not parent.is_in_group("mecha_animated_racer"):
		local = parent.transform * local
		parent = parent.get_parent() as Node3D
	return local


func _send_port(node: Node3D, side: float, power: float) -> void:
	var pose := _pose(node) if node != null else Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.35), Vector3(side * 0.88, 1.88, 1.78))
	var p := pose.origin
	var axis := pose.basis.z.normalized()
	_nozzles[0 if side<0 else 1] = p+axis*(0.5+power*0.86)
	_material.set_shader_parameter("left_port" if side < 0 else "right_port", Vector4(p.x, p.y, p.z, pose.basis.x.length()))
	_material.set_shader_parameter("left_axis" if side < 0 else "right_axis", Vector4(axis.x, axis.y, axis.z, power))


func strike(strength: float, side: float, fracture: Vector3 = Vector3.ZERO) -> void:
	_material.set_shader_parameter("fracture", Vector4(fracture.x, fracture.y, fracture.z, float(fracture != Vector3.ZERO)))
	_hit = Vector3(0, clampf(strength, 0.35, 1.0), side)


func suspend() -> void:
	visible = false
	_hit = Vector3.ZERO
	_bend = 0.0


func advance(delta: float, speed: float, boost: float, steer: float, brake: float,
		pair: Vector2 = Vector2.ONE, faults: Vector4 = Vector4.ZERO) -> void:
	_clock = fmod(_clock + delta, 200.0)
	if _hit.y > 0:
		_hit.x += delta
		if _hit.x >= 0.5:
			_hit = Vector3.ZERO
	var drive := (1.0 - brake) * clampf(boost, 0.0, 1.0)
	var power := drive + (1.0 - brake) * clampf(speed, 0.0, 1.0) * (0.17 if _hero else 0.0)
	var left := power * pair.x
	var right := power * pair.y
	if _vectored:
		var intensity := (1.0 - brake) * lerpf(0.48 if _hero else 0.21, 1.24, boost)
		left = float(_left.get_meta("pod_power")) * intensity
		right = float(_right.get_meta("pod_power")) * intensity
	visible = maxf(left, right) > 0.055 or _hit.y > 0 or maxf(faults.x, faults.y) > 0.15 or maxf(faults.z, faults.w) > 0.72
	if not visible:
		return
	_bend = lerpf(_bend, steer * drive, 1.0 - exp(-delta * 9.0))
	# Integrate the emission rate so slowing down never rewinds the plume.
	_plume_phase = fmod(_plume_phase + delta * (0.62 + minf(1.0, speed) * 0.91), 1.0)
	_material.set_shader_parameter("plume_phase", _plume_phase)
	_material.set_shader_parameter("drive", Vector4(minf(1.0, speed), drive, _bend, _clock))
	_material.set_shader_parameter("faults", faults)
	_material.set_shader_parameter("hit", _hit)
	_send_port(_left, -1.0, left)
	_send_port(_right, 1.0, right)
	if _hero and is_inside_tree(): _afterburn(int(get_viewport().get_meta(&"weather_quality",1)),drive,left,right)


static func _geometry(hero: bool) -> ArrayMesh:
	if _meshes.has(hero):
		return _meshes[hero]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := 0
	for side: float in [-1, 1]:
		var sparks := 10 if hero else 4
		var clouds := 8 if hero else 3
		for item in range(4 + sparks + clouds):
			var kind := item if item < 4 + sparks else 30 + item - 4 - sparks
			if kind == 2 and not hero:
				continue
			var segments := (10 if hero else 5) if kind < 3 else 1
			var velocity := Vector3.ZERO
			if kind >= 4 and kind < 30:
				var phase := float(kind) * 2.39996
				velocity = Vector3(3.0 + 3.7 * cos(phase), 1.9 + 4.5 * sin(phase), 3.5 + 2.7 * sin(phase * 2.7))
			for i in range(segments + 1):
				for v: float in [-1, 1]:
					surface.set_uv(Vector2(float(i) / segments, v))
					surface.set_uv2(Vector2(float(kind), side))
					surface.add_vertex(velocity)
				if i < segments:
					for j: int in [0,1,2,2,1,3]:
						surface.add_index(first + i * 2 + j)
			first += (segments + 1) * 2
	var result := surface.commit()
	_meshes[hero] = result
	return result
