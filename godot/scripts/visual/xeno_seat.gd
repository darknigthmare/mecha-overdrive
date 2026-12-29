extends MeshInstance3D
## Crewed vehicles only. The compact whole pilot fits within the canopy in a
## conforming cradle. "Headset" is the existing hide/show hook for empty seats.
const Form := preload("res://scripts/visual/xeno_form.gd")
const Deck := preload("res://scripts/visual/flightdeck.gd")
const ORIGIN := Vector3(0,0.055,-0.191)
const ENVELOPE := Vector3(0.66,0.55,0.64)
const HIDE := ["27606a","704933","16624b","bd7023","e2b279","793f71",
	"1e456c","73375f","3cafbb","b25025","9ba9ad","4d7350"]
const SIGNAL := 0.02
var _center: Vector3
var _scale: float


func fit(species: int, suit: int, paint: Color) -> void:
	var form := Form.new()
	form.build(species,suit,paint,true)
	var compact := form.get_child(0) as MeshInstance3D
	mesh = compact.mesh
	material_override = compact.material_override
	form.free()
	var volume := mesh.get_aabb()
	var ratios := ENVELOPE / volume.size
	_scale = ratios[ratios.min_axis_index()]
	_center = volume.get_center()
	name = "Headset"
	set_meta("species",species)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lean(0.0,0.0,0.0)


# Rotate around the centre of the animal, independent of feet, fins or mantle.
func lean(turn: float, boost: float, brake: float) -> void:
	var angles := Vector3(0.073*boost-0.085*brake, -0.15*turn, -0.105*turn)
	var frame := Basis.from_euler(angles).scaled(Vector3.ONE*_scale)
	transform = Transform3D(frame, ORIGIN-frame*_center)


# One indexed surface per side. A live pressure receiver replaces the human
# stick. The same turn and thrust signals drive both its throw and its light.
static func control(species: int, side: float, accent: Color) -> ArrayMesh:
	var arm := Deck.new()
	var coat := Color(HIDE[species-6])
	arm.sweep([Vector4(0,-0.17,-0.046,0.042),Vector4(0,-0.081,-0.044,0.029),
		Vector4(0,-0.033,-0.034,0.046),Vector4(0,0.006,-0.031,0.051)],Vector3.RIGHT,Deck.RUBBER,Deck.GRIP,8)
	arm.sweep([Vector4(0,0.018,-0.09,0.046),Vector4(0,0.018,-0.060,0.09),
		Vector4(0,0.018,-0.026,0.091),Vector4(0,0.018,-0.019,0.084)],Vector3.RIGHT,Deck.METAL,Deck.SOLID,14)
	arm.sweep([Vector4(0,0.018,-0.020,0.079),Vector4(0,0.018,-0.011,0.079)],Vector3.RIGHT,accent,SIGNAL,14)
	arm.sweep([Vector4(0,0.018,-0.012,0.065),Vector4(0,0.018,0.002,0.059)],Vector3.RIGHT,Deck.RUBBER,Deck.GRIP,14)
	match species:
		6,9:
			_claw(arm,side,coat,species==9)
		7,11,12,15:
			_pad(arm,side,coat,species)
		16:
			_shoal(arm,side,coat)
		_:
			_feelers(arm,side,coat,species)
	return arm._mesh.commit()


static func _claw(arm: Deck, side: float, coat: Color, mantis: bool) -> void:
	var girth := 0.049 if mantis else 0.079
	arm.sweep([Vector4(side*0.21,-0.24,0.31,girth),Vector4(side*0.115,-0.095,0.164,girth*0.68),
		Vector4(side*0.084,-0.044,0.104,girth),Vector4(side*0.051,-0.025,0.084,girth*0.73)],Vector3.RIGHT,coat,Deck.SOLID,10)
	for jaw: float in [-1,1]:
		var radius := girth*(0.62 if jaw>0 else 0.43)
		arm.sweep([Vector4(side*0.065,-0.026,0.086,radius),Vector4(side*0.022,jaw*0.035,0.074,radius),
			Vector4(-side*0.03,jaw*0.052,0.05,radius*0.8),Vector4(-side*0.061,jaw*0.028+0.009,0.034,radius*0.47),
			Vector4(-side*0.054,jaw*0.008+0.009,0.015,0.003)],Vector3.BACK,Color("d8c797") if not mantis else Color("362626"),Deck.SOLID,8)
		for j in 3:
			var x := 0.021-j*0.021
			arm.sweep([Vector4(side*x,jaw*0.036,0.053,0.011),Vector4(side*(x-0.005),jaw*0.011,0.028,0.002)],
				Vector3.RIGHT,coat.lightened(0.19),Deck.SOLID,5)


static func _pad(arm: Deck, side: float, coat: Color, species: int) -> void:
	# Bony forefoot, mineral prow, wing edge, or flattened radial arm.
	var width := 1.15
	var facets := 10
	var tip := Color("ceb48d")
	match species:
		11:
			facets = 5
			tip = Color("de95e1")
		12:
			width = 2.25
			tip = Color("cea34b")
		15:
			width = 1.62
			tip = Color("ffa84c")
	var radius := 0.066/width
	arm.sweep([Vector4(side*0.18,-0.214,0.31,radius*1.35),Vector4(side*0.096,-0.12,0.18,radius),
		Vector4(side*0.052,-0.061,0.094,radius*1.22),Vector4(0,0.004,0.048,radius*0.86),
		Vector4(-side*0.026,0.026,0.018,radius*0.36)],Vector3.RIGHT,coat,Deck.GRIP,facets,width)
	for i in 3:
		var x := side*(i-1)*0.032
		var length := 0.06 if i==1 else 0.038
		if species==12 or species==15:
			arm.sweep([Vector4(x+side*0.103,-0.113,0.23,0.006),Vector4(x+side*0.051,-0.035,0.124,0.007),
				Vector4(x,0.025,0.061,0.003)],Vector3.RIGHT,tip,Deck.SOLID,6)
		else:
			arm.sweep([Vector4(x+side*0.025,-0.046,0.093,0.017),Vector4(x,0.004,0.09,0.021),
				Vector4(x-side*0.019,length,0.026,0.004)],Vector3.RIGHT,tip,Deck.SOLID,facets)


static func _feelers(arm: Deck, side: float, coat: Color, species: int) -> void:
	var count := 2
	var radius := 0.022
	match species:
		10:
			count = 5
			radius = 0.011
		13:
			count = 3
			radius = 0.023
		14:
			count = 5
			radius = 0.008
		17:
			count = 3
			radius = 0.013
	for i in count:
		var lane := float(i)/(count-1)-0.5
		var x := side*lane*0.145
		var y := 0.04-0.065*absf(lane)
		arm.sweep([Vector4(x+side*0.15,-0.215,0.315,radius*1.9),Vector4(x+side*0.067,-0.092,0.203,radius*1.43),
			Vector4(x+side*0.043,-0.052+lane*0.05,0.123,radius*1.16),Vector4(x,y,0.081,radius),
			Vector4(x*0.88,y+0.013,0.036,radius*0.74),Vector4(x*0.63,y-0.012,0.009,0.006)],
			Vector3.RIGHT,coat.lightened(0.13+lane*0.22),Deck.GRIP,7,1.58 if species==17 else 1.0)
		if species!=8:
			arm.sweep([Vector4(x,y,0.078,radius*0.86),Vector4(x*0.98,y+0.007,0.097,radius*0.55)],
				Vector3.RIGHT,Color("ff9762") if species==14 else coat.lightened(0.52),Deck.SOLID,6)


static func _shoal(arm: Deck, side: float, coat: Color) -> void:
	# The distributed pilot focuses around an induction receiver, without contact.
	for i in 6:
		var a := i*TAU/6.0
		var x := side*0.065*cos(a)
		var y := 0.018+0.066*sin(a)
		arm.sweep([Vector4(x,y,0.031,0.003),Vector4(x,y,0.064,0.018),
			Vector4(x+side*0.014,y-0.007,0.109,0.011),Vector4(x+side*0.015,y-0.016,0.145,0.004)],Vector3.RIGHT,coat,Deck.SOLID,7,0.61)
		arm.sweep([Vector4(x+side*0.015,y-0.016,0.139,0.005),Vector4(x+side*0.018,y-0.021,0.164,0.019)],
			Vector3.RIGHT,Color("ca8d32"),Deck.SOLID,5,0.19)
