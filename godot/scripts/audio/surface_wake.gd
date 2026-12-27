extends RefCounted
## A non-tonal stereo wake. Coefficients describe the two turbulence
## filters, high frequency scatter, resonant pressure and the grain bed.
## The last six profiles belong to the open territories, where the bed
## continuously follows the same local substrate as tyre adhesion.
const PROFILES := {
	"foundry": Vector4(0.047,0.006,0.013,0.27),
	"dunes": Vector4(0.088,0.012,0.025,0.22),
	"glacier": Vector4(0.13,0.023,0.016,0.14),
	"orbital": Vector4(0.019,0.008,0.005,0.25),
	"canopy": Vector4(0.112,0.022,0.021,0.17),
	"tempest": Vector4(0.159,0.018,0.031,0.19),
	"abyss": Vector4(0.029,0.014,0.009,0.34),
	"caldera": Vector4(0.059,0.016,0.012,0.32),
	"kharis": Vector4(0.108,0.009,0.033,0.13),
	"nacre": Vector4(0.264,0.026,0.018,0.17),
	"vesper": Vector4(0.347,0.013,0.021,0.09),
	"silex": Vector4(0.064,0.031,0.016,0.32),
	"oree": Vector4(0.183,0.008,0.049,0.16),
	"ione": Vector4(0.317,0.019,0.023,0.12)
}
var zone: String
var _profile: Vector4
var _seed := 5536213
var _shear := 0.0
var _depth := 0.0
var _grains := 0.0
var _swell := 0.0
var _speed := 0.0
var _loose := 0.0
var _pan := 0.0
var _grain_rate := 0
var _grit := 0.0
var _crush := 0.0
var _hiss := 0.0
var _turbulence := 0.0
var _transient := 0.0
var _attack := 0.0
var _skating := false
var _spray := false
var _floating := false
var _inside := false
var _vane := 0.0
var _freight := 0.0
var _carrier := 0.0
var _rpm := 0.0
var _hum := 0.0
var _bearing := 0.0


func freight(ships: PackedVector2Array, pace: float, pilot: Vector2, heading: float, speed: float, linked: bool) -> void:
	var gain:=0.0
	var pan:=0.0
	var axis:=Vector2.from_angle(heading)
	for pos in ships:
		var d:=pos-pilot
		var dist:=maxf(d.length(),12.0)
		var local:=(1.0-smoothstep(13.0,178.0,dist))*40.0/(dist+25.0)
		gain+=local
		pan+=axis.cross(d)*local/dist
	_bearing=clampf(pan,-0.73,0.73)
	_freight=clampf(gain,0,1.3)*(0.042 if linked else 0.036)
	_rpm=0.024+pace*0.00038+speed*0.00013


func _init(id: String, hovering: bool) -> void:
	zone = id
	_profile = PROFILES.get(id,PROFILES.foundry)
	_skating = id in ["glacier","vesper"]
	_spray = id in ["nacre","canopy","tempest","abyss","ione"]
	_floating = hovering
	_seed += PROFILES.keys().find(id)*1741


func motion(speed: float, loose: float, slide: float, steer: float, inside: bool) -> void:
	var pace := clampf(speed,0,1.25)
	var softness := clampf(loose,0,1)
	if _spray and _loose<0.24 and softness>=0.24 and pace>0.15:
		_transient = maxf(_transient,0.86*pace)
	_loose = softness
	_inside = inside
	_speed = pace*(0.6 if _floating else 1.0)*(0.76 if inside else 1.0)
	var contact := (0.25+softness*0.75)
	var coast := 0.58+slide*0.82
	_pan = clampf(steer,-1,1)*0.39
	_grain_rate = roundi((0.002+0.013*softness)*pace*65536)
	_grit = contact*coast*(0.046 if _skating else 0.118 if _spray else 0.17)
	_crush = _profile.w*(0.5+0.66*softness+0.45*slide)
	_hiss = _profile.z*(0.28+contact*coast*1.12)
	_turbulence = (0.056+0.12*contact)*coast


func impulse(amount: float) -> void:
	_transient = maxf(_transient,amount)


func frame() -> Vector2:
	# Two independent channels from the same advancing seed. No gameplay
	# RNG, audio allocations or distance queries in the sample loop.
	_seed = (1664525*_seed+1013904223)&0xffffffff
	var n := float(_seed>>16)/32768.0-1.0
	var side := float(_seed&65535)/32768.0-1.0
	_shear += (n-_shear)*_profile.x
	_depth += (_shear-_depth)*_profile.y
	_vane += (side-_vane)*0.087
	_swell += (_speed-_swell)*0.003
	if (_seed&65535)<_grain_rate:
		_grains = n
	else:
		_grains *= 0.924
	var material := _depth*_crush + (_shear-_depth)*_turbulence + n*_hiss + _grains*_grit
	if _skating:
		# A speed-dependent resonance at the edge of the contact patch.
		_attack += (_shear-_attack)*(0.2+0.52*_speed)
		material += (_shear-_attack)*_loose*0.24
	elif _spray:
		material *= 0.85+1.6*absf(_vane)
	var impulse_gain := _transient*(0.62 if _inside else 1.0)
	_transient *= 0.99956
	var mono := material*_swell + (_depth*0.85+_shear*0.28+n*0.034)*impulse_gain
	var width := _vane*(0.044*_swell+0.08*impulse_gain)+_pan*mono
	if _freight>0.0 or _carrier>0.00001:
		_carrier+=(_freight-_carrier)*0.004
		_hum=fmod(_hum+_rpm,TAU)
		var thrum:=(sin(_hum)+0.26*sin(_hum*3)+_depth*3.4+_vane*0.19)*_carrier*(0.66 if _inside else 1.0)
		mono+=thrum
		width-=thrum*_bearing
	return Vector2(mono+width,mono-width)
