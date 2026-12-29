extends RefCounted
## Palm coordinates in the same frame as the glove mesh. The paired hand
## is mirrored by the sleeve, not by the wrist, on the articulated pilot.
const GRIP := Vector3(-0.027,-0.348,0.0)
const FOREARM := 0.33
const WEAVE := preload("res://assets/textures/openai/garage_crew.png")


static func socket(side: float, pitch := 0.0, bend := 0.56) -> Vector3:
	var elbow := Vector3.DOWN.rotated(Vector3.RIGHT,pitch)*FOREARM
	var palm := Vector3(side*GRIP.x,GRIP.y,GRIP.z)
	return elbow+palm.rotated(Vector3.RIGHT,pitch+bend)


static func close_hand(mat: ShaderMaterial, force: float, trigger := 0.0) -> void:
	# The little finger starts first. A negative trigger frees the index
	# while the remaining three fingers stay locked around the handle.
	var pressure := clampf(force,0.0,1.0)
	var fingers := Vector4(clampf(pressure+trigger,0.0,1.0),pressure,
			minf(1.0,pressure*1.092),minf(1.0,pressure*1.21))
	mat.set_shader_parameter("finger_curl",fingers)
	mat.set_shader_parameter("opposition",smoothstep(0.0,0.83,pressure))


static func cloth() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/paddock_fabric.gdshader")
	mat.set_shader_parameter("weave",WEAVE)
	return mat


static func sleeve(item: MeshInstance3D, side: float, pitch: float, bend: float, pressure: float) -> ShaderMaterial:
	var mat := cloth()
	var elbow := Vector3.DOWN.rotated(Vector3.RIGHT,pitch)*FOREARM
	mat.set_shader_parameter("elbow_frame",Vector4(elbow.y,elbow.z,pitch+bend,side))
	close_hand(mat,pressure)
	item.material_override = mat
	return mat
