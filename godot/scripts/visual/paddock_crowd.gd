extends MultiMeshInstance3D
## One draw per bank of seats. No spectator nodes, animation players or timers.
const Kit := preload("res://scripts/visual/paddock_kit.gd")
var fabric := ShaderMaterial.new()


func _init(count: int) -> void:
	name = "Supporters"
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = Kit.geometry("Citizen")
	multimesh.instance_count = count
	fabric.shader = Kit.FABRIC
	fabric.set_shader_parameter("spectator",true)
	fabric.set_shader_parameter("leader",Vector3(0,0,-200))
	material_override = fabric
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 0.9


func seat(index: int, feet: Vector3, tint: Color, yaw := 0.0) -> void:
	# Irrational intervals give adjacent seats different heights and gestures
	# without perturbing the race RNG or changing when a city is revisited.
	var phase := fposmod((index+1)*0.618034,1.0)
	var tempo := fposmod((index+1)*0.414214,1.0)
	var height := 0.77 + tempo * 0.155
	var basis := Basis(Vector3.UP,yaw+(phase-0.5)*0.57).scaled(Vector3.ONE*height)
	multimesh.set_instance_transform(index,Transform3D(basis,feet))
	multimesh.set_instance_color(index,tint.srgb_to_linear())
	multimesh.set_instance_custom_data(index,Color(phase,tempo,fposmod(index*0.83,1.0),fposmod(index*0.37,1.0)))


func cheer(elapsed: float, driver: Vector3) -> void:
	fabric.set_shader_parameter("clock",elapsed)
	fabric.set_shader_parameter("leader",driver)
