extends Node3D
## Pre-draw one program per frame behind the full-screen grid cover. Use the
## real camera, fog and lights to avoid linking a second version on the grid.
## The menu stays interactive. Only programs used on this route are requested.
const Presentation := preload("res://scripts/visual/circuit_presentation.gd")
const Exhaust := preload("res://scripts/mecha/exhaust_stream.gd")
const PROGRAMS := {
	"Châssis":preload("res://scripts/mecha/impact_skin.gdshader"),
	"Carrosserie":preload("res://scripts/mecha/works_part.gdshader"),
	"Vérins":preload("res://scripts/mecha/hydraulic_pack.gdshader"),
	"Pilotes":preload("res://scripts/visual/pilot_portrait.gdshader"),
	"Dangers":preload("res://scripts/visual/circuit_hazard.gdshader"),
	"Ciel":preload("res://scripts/visual/cloud_volume.gdshader"),
	"Précipitations":preload("res://scripts/visual/race_atmosphere.gdshader"),
	"Embruns":preload("res://scripts/visual/track_wake.gdshader"),
	"Empreintes":preload("res://scripts/visual/surface_trails.gdshader"),
	"Prairies":preload("res://scripts/visual/frontier_foliage.gdshader"),
	"Courants":preload("res://scripts/visual/wind_column.gdshader"),
	"Particules":preload("res://scripts/visual/wind_fragments.gdshader"),
}
const INSTANCED := ["Précipitations","Embruns","Empreintes","Prairies","Particules"]
static var _primed := {}
var _tile: MeshInstance3D
var _batch: MultiMeshInstance3D


static func plan(territory: bool, wake: bool, reduced: bool) -> Array:
	var items := ["Métal","Éclairage","Réacteurs","Vérins","Châssis","Carrosserie","Pilotes","Ciel","Propulsion"]
	if territory:
		items.append_array(["Prairies","Courants","Particules"])
	else:
		items.append_array(["Bitume","Induction","Dangers"])
	if not reduced:
		items.append("Précipitations")
		if wake: items.append("Embruns")
		if territory: items.append("Empreintes")
	return items.filter(func(label: String) -> bool: return not _primed.has(label))


func _ready() -> void:
	position.z = -3.0
	_tile = MeshInstance3D.new()
	_tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tile.mesh = BoxMesh.new()
	add_child(_tile)
	_batch = MultiMeshInstance3D.new()
	_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 1
	mm.set_instance_transform(0,Transform3D.IDENTITY)
	mm.set_instance_custom_data(0,Color.WHITE)
	_batch.multimesh = mm
	add_child(_batch)


func _material(label: String) -> Material:
	match label:
		"Éclairage": return MaterialLibrary.enamel(Color.WHITE)
		"Métal": return MaterialLibrary.environment(Color.WHITE)
		"Réacteurs": return MaterialLibrary.light_array(Color.WHITE)
		"Bitume": return Presentation.road_for({"id":"foundry"},40.0,1200.0,Color.WHITE,Color.WHITE)
		"Induction": return Presentation.pad(Color.WHITE,false)
		_:
			var mat := ShaderMaterial.new()
			mat.shader = Exhaust.program() if label=="Propulsion" else PROGRAMS[label]
			return mat


func prime(label: String) -> void:
	var mat := _material(label)
	_primed[label] = mat
	_batch.visible = label in INSTANCED
	_tile.visible = not _batch.visible
	if _batch.visible:
		_batch.material_override = mat
	else:
		_tile.material_override = mat
