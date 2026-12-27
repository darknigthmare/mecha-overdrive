extends SceneTree

const Graphics := preload("res://scripts/mecha/livery_graphics.gd")
const Style := preload("res://scripts/data/workshop_style.gd")

var failures := 0
var inspected := 0


func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _test() -> void:
	var probe := RacerVisual.new()
	probe.set_meta("chassis_id", "biped")
	for i in 101:
		probe.style = {"number":i}
		probe.impact_rig.graphics.configure(probe)
		var pair := probe.impact_rig.graphics.symbols
		if i == 0:
			_check(not probe.impact_rig.graphics.active and pair.z == -1 and pair.w == -1, "blank plate")
		else:
			_check("%d%d" % [pair.z, pair.w] == "%02d" % (i - 1), "number %d" % i)
	probe.free()
	_check(Graphics.Ink.get_size() == Vector2(1024, 512), "8 x 4 ink atlas")
	var i := 0
	for chassis: Dictionary in GameDatabase.CHASSIS:
		for hero: bool in [true, false]:
			var style := {"hull":3, "core":1, "mobility":2, "utility":2, "livery":i % 8,
				"number":i * 5 + 1, "accent":i % 8, "finish":i % 6, "decal":i % 7 + 1,
				"sponsor":i % 3 + 1, "placement":i % 3, "size":(i + 1) % 3}
			var frame := MechaFactory.build(chassis, Color("eeab14"), hero, {"style":style})
			_inspect(frame, style)
			frame.free()
			i += 1
	if failures == 0:
		print("GRAPHICS PASS ", i, " builds, ", inspected, " mounted panels, 00-99, impact and repair")
	quit(0 if failures == 0 else 1)


func _inspect(frame: RacerVisual, style: Dictionary) -> void:
	var count := inspected
	for panel: MeshInstance3D in frame.find_children("*", "MeshInstance3D", true, false):
		var mat := panel.material_override as ShaderMaterial
		if not mat or mat.shader != frame.impact_rig.SkinShader or mat.get_shader_parameter("ink_atlas") == null:
			continue
		var area: Vector4 = mat.get_shader_parameter("mount")
		var symbols: Vector4 = mat.get_shader_parameter("symbols")
		var label := String(frame.name) + "/" + String(panel.name)
		_check(area.x > 0 and area.y > 0, label + " positive size")
		_check(symbols.x == style.decal + 9 and symbols.y == 16 + style.sponsor * 4, label + " logo")
		_check(symbols.z * 10 + symbols.w == style.number - 1, label + " number")
		_check(mat.get_shader_parameter("accent") == Style.ACCENTS[style.accent], label + " accent")
		if style.finish > 0:
			_check(mat.get_shader_parameter("finish") == style.finish, label + " metallic coat")
		inspected += 1
	_check(inspected > count, String(frame.name) + " visible marking carrier")
	_check(int(frame.get_meta("render_mesh_count")) <= 140 and int(frame.get_meta("render_triangle_count")) <= 50000, String(frame.name) + " render budget")
	_check(frame.get_meta("web_mesh_budget_ok") and frame.get_meta("visual_triangle_budget_ok"), String(frame.name) + " model budget")
	frame.set_drive_condition(Vector2(0.7, 0), Vector2(0.8, 0))
	for tick in 10:
		frame._process(1.0 / 60.0)
	for plate in frame.impact_rig.sides[0].plates:
		if plate.original is ShaderMaterial:
			_check(plate.surface.get_shader_parameter("symbols") == (plate.original as ShaderMaterial).get_shader_parameter("symbols"), "ink survives folding")
	frame.set_drive_condition(Vector2.ZERO, Vector2.ZERO, true)
	for tick in 64:
		frame._process(1.0 / 60.0)
	for plate in frame.impact_rig.sides[0].plates:
		_check(plate.part.material_override == plate.original, "original print after repair")
