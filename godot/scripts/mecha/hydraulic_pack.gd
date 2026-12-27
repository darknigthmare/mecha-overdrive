extends RefCounted

## Each return accumulator is pinned to the tail. The direction is local +Z.
## Chassis-specific bases keep the packs clear of the existing jets and visors.
const PackShader := preload("res://scripts/mecha/hydraulic_pack.gdshader")
const Breakaway := preload("res://scripts/mecha/breakaway_panel.gd")
const Impact := preload("res://scripts/mecha/impact_rig.gd")
const FAILURE := 0.84
const MOUNTS := {
	"biped": Vector3(1.46, 2.86, 1.37),
	"quadruped": Vector3(1.48, 2.31, 1.42),
	"tripod": Vector3(1.05, 2.27, 1.38),
	"hexapod": Vector3(1.13, 2.41, 1.73),
	"octopod": Vector3(1.20, 2.47, 1.92),
	"hover": Vector3(2.07, 1.79, 1.67),
	"centurion": Vector3(1.79, 1.57, 1.94),
	"tracked": Vector3(1.03, 2.14, 1.23),
	"monowheel": Vector3(0.66, 2.36, 1.10),
	"orb": Vector3(1.35, 2.29, 1.07),
}

static var _meshes := {}
var part: MeshInstance3D
var coating: ShaderMaterial
var debris: Breakaway
var index: int
var flank: float
var stroke := 0.0
var _speed := 0.0
var _failed := false
var _hero := false
var _previous := Vector3.ZERO


func install(root: Node3D, id: String, side: int, hero: bool, color: Color) -> void:
	index = side
	flank = float(2 * side - 1)
	_hero = hero
	part = MeshInstance3D.new()
	part.name = "RecuperatorLeft" if side == 0 else "RecuperatorRight"
	part.add_to_group("mecha_fps_occluder")
	part.add_to_group("mecha_bodywork")
	part.position = MOUNTS.get(id, MOUNTS.biped) * Vector3(flank, 1, 1)
	part.rotation = Vector3(0.19 if id == "orb" else 0.07, flank * (-0.31 if id == "orb" else 0.12), -flank * 0.20)
	if id in ["monowheel", "tracked"]:
		part.scale = Vector3.ONE * 0.84
	part.mesh = _geometry(hero)
	part.extra_cull_margin = 0.2
	coating = ShaderMaterial.new()
	coating.shader = PackShader
	coating.set_shader_parameter("servo", MaterialLibrary.texture(MaterialLibrary.SERVO))
	coating.set_shader_parameter("paint", color)
	part.material_override = coating
	root.add_child(part)


func sync_camera(hidden: bool, reduced: bool) -> void:
	if debris != null:
		if reduced:
			debris.stow(hidden)
		else:
			debris.sync_camera(hidden)


func advance(root: RacerVisual, dt: float, load: float, wear: float, heat: float, service: float) -> void:
	# Bounded second-order motion with a closed-form damped spring. Snap at
	# rest to avoid changing two shader parameters every frame in the garage.
	var reduced: bool = root.reduced_motion
	var hidden: bool = root.first_person
	var goal := clampf(load + wear * 0.72, -0.75, 1.0)
	if reduced:
		stroke = 0.0
		_speed = 0.0
	else:
		var decay := exp(-14.0 * dt)
		var residual := stroke - goal
		var lag := (_speed + 14.0 * residual) * dt
		stroke = goal + (residual + lag) * decay
		_speed = (_speed - 14.0 * lag) * decay
	var state := Vector3(stroke, heat, wear).snapped(Vector3.ONE * (0.008 if _hero else 0.05))
	if state != _previous:
		coating.set_shader_parameter("pressure", state)
		_previous = state
	if not root.is_inside_tree():
		return
	var broken := wear >= FAILURE and service <= 0.0
	if broken and not _failed and not reduced:
		var compact := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or int(root.get_tree().root.get_meta(&"weather_quality", 1)) == 0
		if debris == null:
			debris = Breakaway.new()
		if not debris.detached:
			var quiet := hidden or compact or not _hero
			debris.release(root, part, coating, flank, root._road, root._distance, root._speed_mps, quiet, "Hydraulic")
			if not quiet:
				# A shorter arc separates the heavy canister from the fairing.
				debris.velocity.y -= 1.65
				debris.spin *= 0.65
				if root.exhaust != null:
					root.exhaust.strike(0.94, flank, part.position)
	_failed = broken
	if debris != null:
		var weld := 1.0 - service / Impact.SERVICE_SECONDS if service > 0 else -1.0
		debris.advance(dt, wear, weld, hidden, reduced)


## Each tube follows a polyline of centre/radius stations. The spring and
## braided hoses use the same generator as the lathed sleeve and end caps.
class Lathe:
	var surface := SurfaceTool.new()
	var offset := 0

	func _init() -> void:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	func revolve(centre: Vector2, profile: Array, steps: int, finish: float, slide := 0.0) -> void:
		var rings: Array[Vector4] = []
		for p: Vector2 in profile:
			rings.append(Vector4(centre.x, centre.y, p.x, p.y))
		tube(rings, steps, finish, slide)

	func tube(rings: Array[Vector4], steps: int, finish: float, slide: float) -> void:
		var start := offset
		for i in rings.size():
			var ring := rings[i]
			var a := rings[maxi(i-1, 0)]
			var b := rings[mini(i+1, rings.size()-1)]
			var axis := Vector3(b.x-a.x, b.y-a.y, b.z-a.z)
			var tangent := axis.normalized()
			var normal := Vector3.UP.cross(tangent).normalized()
			if slide < 0 and finish == 3:
				# A radial frame follows each turn without flipping near +Y.
				normal = Vector3(tangent.y, -tangent.x, 0.0).normalized()
			var across := tangent.cross(normal)
			var t := float(i) / float(rings.size()-1)
			for j in steps + 1:
				var u := float(j) / steps
				var radial := normal * cos(TAU*u) + across * sin(TAU*u)
				var slope := (b.w-a.w) / maxf(0.001, axis.length())
				surface.set_normal((radial - tangent*slope).normalized())
				surface.set_uv(Vector2(u,t))
				surface.set_uv2(Vector2(t if slide < 0 else slide, finish))
				surface.add_vertex(Vector3(ring.x,ring.y,ring.z) + radial*ring.w)
				if i > 0 and j < steps:
					var v := start + (i-1)*(steps+1) + j
					var w := v + steps + 1
					for idx: int in [v,w,w+1, v,w+1,v+1]:
						surface.add_index(idx)
				offset += 1


static func _geometry(hero: bool) -> ArrayMesh:
	if _meshes.has(hero):
		return _meshes[hero]
	var lathe := Lathe.new()
	var sides := 16 if hero else 8
	var mid := Vector2.ZERO
	# Shoulder, pressure vessel, seals and chromed telescopic rod.
	lathe.revolve(mid, [Vector2(-0.74,0.01),Vector2(-0.71,0.17),Vector2(-0.60,0.23),
			Vector2(-0.48,0.23),Vector2(-0.43,0.16),Vector2(-0.095,0.16),Vector2(-0.07,0.19),Vector2(-0.02,0.19),Vector2(0,0.09)], sides, 0)
	lathe.revolve(mid, [Vector2(-0.45,0.16),Vector2(-0.39,0.21),Vector2(-0.19,0.21),Vector2(-0.14,0.16)], sides, 1)
	lathe.revolve(mid, [Vector2(-0.16,0.092),Vector2(0.56,0.092)], sides, 2, 1.0)
	lathe.revolve(mid, [Vector2(0.50,0.10),Vector2(0.52,0.19),Vector2(0.57,0.19),
			Vector2(0.61,0.15),Vector2(0.72,0.15),Vector2(0.735,0.09),Vector2(0.73,0.01)], sides, 0, 1.0)
	lathe.revolve(mid, [Vector2(0.63,0.149),Vector2(0.65,0.16),Vector2(0.70,0.16),Vector2(0.71,0.149)], sides, 4, 1.0)
	lathe.revolve(mid, [Vector2(0.73,0.085),Vector2(0.745,0.078),Vector2(0.745,0.045),Vector2(0.732,0.045)], 8, 2, 1.0)
	# Copper compression coil and two flexible return lines.
	var wire: Array[Vector4] = []
	var turns := 5 if hero else 3
	var segments := turns * (12 if hero else 7)
	for i in segments + 1:
		var t := float(i) / segments
		var arc := Vector2.from_angle(t * TAU * turns) * 0.138
		wire.append(Vector4(arc.x,arc.y,lerpf(-0.01,0.53,t),0.027))
	lathe.tube(wire, 6 if hero else 4, 3, -1.0)
	for side: float in [-1,1]:
		var hose: Array[Vector4] = []
		var steps := 14 if hero else 7
		for i in steps + 1:
			var t := float(i)/steps
			var bow := sin(t*PI)
			hose.append(Vector4(side*(0.105+0.12*bow),0.095+0.14*bow,lerpf(-0.56,0.55,t),0.035))
		lathe.tube(hose, 7 if hero else 4, 5, -1.0)
		if hero:
			for z: float in [-0.55,0.52]:
				lathe.revolve(Vector2(side*0.115,0.11), [Vector2(z-0.045,0.04),Vector2(z-0.035,0.059),Vector2(z+0.035,0.059),Vector2(z+0.045,0.04)], 8, 2, float(z>0))
	var mesh := lathe.surface.commit()
	mesh.resource_name = "HydraulicPack" if hero else "HydraulicPackLOD"
	_meshes[hero] = mesh
	return mesh
