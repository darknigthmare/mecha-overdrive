extends SceneTree
## Mechanical and silhouette checks for the six land-based operators.
const Operator := preload("res://scripts/visual/xeno_terrestrial.gd")
const FEET := [8,4,0,6,4,3]
var _failures := 0

func _check(ok: bool, tag: String) -> void:
	if not ok:
		_failures += 1
		push_error(tag)

func _initialize() -> void:
	for id in range(6,12):
		for cheap: bool in [true,false]:
			var rig := Operator.new()
			rig.setup(id,id%4,Color("f9a65a"),cheap)
			var tag := str(id)+(" compact" if cheap else " articulated")
			var box := rig.bounds()
			_check(absf(box.position.y)<0.03 and box.size.y>1.05 and box.size.y<1.91,tag+" height")
			_check(box.size.x<1.95 and box.end.z<=1.0 and box.position.z>=-1.0,tag+" footprint")
			_check(box.has_point(rig.focus),tag+" focus")
			var parts := rig.find_children("*","MeshInstance3D",true,false)
			var indices := 0
			for node in parts:
				var skin := (node as MeshInstance3D).mesh as ArrayMesh
				_check(skin.get_surface_count()==1,tag+" surface")
				indices += skin.surface_get_array_index_len(0)
			_check(parts.size()<= (1 if cheap else 22),tag+" parts")
			_check(indices>0 and indices<=3*(1950 if cheap else 55000),tag+" geometry")
			if not cheap:
				_motion(rig,tag)
			rig.free()
	if _failures==0:
		print("XENO GROUND PASS | 6 rigs, 6 silhouettes, 3 gaits, ground contacts and radio")
	quit(0 if _failures==0 else 1)

func _pose_signature(rig: Operator) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	for n in rig.find_children("*","Node3D",true,false):
		transforms.append((n as Node3D).transform)
	return transforms

func _motion(rig: Operator, tag: String) -> void:
	_check(rig._struts.size()==FEET[rig.species-6],tag+" limb count")
	rig.animate(3.2,0.0,0.0,0.0)
	var idle := _pose_signature(rig)
	rig.animate(3.2,0.0,1.0,0.0)
	_check(_pose_signature(rig)!=idle,tag+" controls")
	rig.animate(3.2,0.0,0.0,1.0)
	_check(_pose_signature(rig)!=idle,tag+" voice")
	rig.animate(3.2,0.0,0.0,0.0)
	_check(_pose_signature(rig)==idle,tag+" relaxation")
	var peak_error := 0.0
	for pace: float in [0.3,0.65,1.0]:
		for sample in 180:
			var t := sample/30.0
			rig.animate(t,pace,1.0,1.0)
			for leg in rig._struts:
				var pad := leg.lower.transform*leg.last
				var knee := leg.upper.transform*leg.first
				peak_error = maxf(peak_error,knee.distance_to(leg.lower.position))
				peak_error = maxf(peak_error,absf(pad.x-leg.pad.x))
				if cos(rig._stride+leg.shift)>=0.0:
					peak_error = maxf(peak_error,absf(pad.y-leg.pad.y))
				else:
					peak_error = maxf(peak_error,leg.pad.y-pad.y)
	_check(peak_error<0.0001,tag+" contact error "+str(peak_error))
