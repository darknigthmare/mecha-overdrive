extends RefCounted

## Monochrome masks in an 8 Ã— 4 atlas. Each digit/emblem occupies a cell.
## A sponsor's lettering and symbol occupy four adjacent cells.
const Style := preload("res://scripts/data/workshop_style.gd")
const Ink := preload("res://assets/textures/livery_ink.svg")
const FINISHES := [
	Vector2.ZERO, Vector2(0.78, 0.32), Vector2(0.87, 0.41),
	Vector2(0.96, 0.12), Vector2(0.21, 0.63), Vector2(0.72, 0.22),
]
# Local width along Z, height along Y, fore/aft and vertical offsets.
# Keep the stencil clear of air intakes, upper trim and tapered ends.
const MOUNTS := {
	"Gauntlet": Vector4(0.56, 0.66, 0.0, -0.02),
	"SponsorPlate": Vector4(0.64, 0.76, 0.0, 0.0),
	"Chine": Vector4(0.32, 0.64, -0.19, 0.01),
	"SensorNeck": Vector4(0.59, 0.59, -0.03, -0.022),
	"Nacelle": Vector4(0.39, 0.54, -0.108, 0.018),
}

var active := false
var has_marks := false
var _chassis := ""
var symbols := Vector4(-1, -1, -1, -1)
var finish := 0
var accent := 0
var _offset := 0.0
var _scale := 1.0


func configure(racer: RacerVisual) -> void:
	var decal := racer.style_index("decal", 8)
	var sponsor := racer.style_index("sponsor")
	var number := racer.style_index("number", 101) - 1
	symbols = Vector4(decal + 9 if decal else -1, 16 + 4 * sponsor if sponsor else -1,
		floori(number * 0.1), number % 10)
	finish = racer.style_index("finish", FINISHES.size())
	accent = racer.style_index("accent", Style.ACCENTS.size())
	_offset = [0.0, -1.0, 1.0][racer.style_index("placement", 3)]
	_scale = [1.0, 0.76, 1.13][racer.style_index("size", 3)]
	has_marks = decal > 0 or sponsor > 0 or number >= 0
	active = has_marks or finish > 0 or accent > 0
	_chassis = str(racer.get_meta("chassis_id"))


func mount(part: MeshInstance3D) -> Vector4:
	if not has_marks:
		return Vector4.ZERO
	var label := String(part.name).get_slice("_", 0)
	if label == "Chine" and _chassis in ["centurion", "hover"]:
		return Vector4.ZERO
	var area: Vector4 = MOUNTS.get(label, Vector4.ZERO)
	var travel := 0.085
	if part.mesh is SphereMesh:
		area = Vector4(1.03, 0.49, -0.10, 0.95)
		travel = 0.31
	elif area == Vector4.ZERO:
		return area
	elif label == "Nacelle":
		travel = 0.065
	return Vector4(area.x * _scale, area.y * _scale, area.z + travel * _offset, area.w)


func apply(material: ShaderMaterial, area: Vector4) -> void:
	if finish > 0:
		material.set_shader_parameter("finish", finish)
		material.set_shader_parameter("metal", FINISHES[finish].x)
		material.set_shader_parameter("polish", FINISHES[finish].y)
	material.set_shader_parameter("accent", Style.ACCENTS[accent])
	material.set_shader_parameter("pinstripe", accent > 0)
	if area != Vector4.ZERO:
		material.set_shader_parameter("ink_atlas", Ink)
		material.set_shader_parameter("symbols", symbols)
		material.set_shader_parameter("mount", area)
