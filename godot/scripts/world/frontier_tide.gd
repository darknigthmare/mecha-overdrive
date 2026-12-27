extends RefCounted
## Nacre's two fords are shared by all itineraries, including free flight.
## X and Y in the baked field are wet areas. Z is the always dry shoal.
## No GPU clock, accumulated animation state or random sequence is involved.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const VERSION := 1
const PERIOD := 28.0
const SITES := [["na_isles",1,-94.0,6.0,"Passe des jardins"],["na_surge",2,-76.0,-2.0,"Gué des voiles"]]
const LENGTH := 132.0
const HALF := 47.0
const BANK := 19.0
const HOT := Color("ff835d")
const LOW := Color("7cffba")

var course: String
var gate: int
var start: Vector2
var end: Vector2
var center: Vector2
var axis: Vector2
var right: Vector2
var reach: float
var width: float
var phase: float
var label: String
var bounds: Rect2


func _init(index: int) -> void:
	var spec: Array = SITES[index]
	course = spec[0]
	gate = spec[1]
	width = spec[2]
	phase = spec[3]
	label = spec[4]
	var path := Atlas.points_for(course)
	start = path[gate-1]
	end = path[gate]
	axis = start.direction_to(end)
	right = Vector2(-axis.y,axis.x)
	center = (start+end)*0.5
	reach = start.distance_to(center)
	bounds = Rect2(start,end-start).abs().grow(absf(width)+BANK+11)


func _curve(m: float) -> float:
	# Smooth the apex of a bow that intersects the existing capacitor.
	var t := clampf(absf(m)/reach,0,1)
	return width*(1.0-t*smoothstep(0.0,0.44,t))


func shoal(m: float) -> Vector2:
	return center+axis*m+right*_curve(m)


func field(p: Vector2) -> Vector2:
	if not bounds.has_point(p):
		return Vector2.ZERO
	var d := p-center
	var at := d.dot(axis)
	var side := d.dot(right)
	var cutoff := 1.0-smoothstep(reach,reach+23.0,absf(at))
	var dry := cutoff*(1.0-smoothstep(BANK-5.0,BANK+5.0,absf(side-_curve(at))))
	var basin := (1.0-smoothstep(0.78,1.08,absf(at)/LENGTH))*(1.0-smoothstep(HALF-12,HALF+6,absf(side)))
	return Vector2(basin*(1.0-dry),dry)


func water(seconds: float) -> float:
	return smoothstep(-0.74,0.74,-cos(TAU*(seconds+phase)/PERIOD))


func until_change(seconds: float) -> int:
	return maxi(1,ceili(PERIOD*0.5-fposmod(seconds+phase-PERIOD*0.25,PERIOD*0.5)))


func forecast(seconds: float) -> String:
	return ("HAUTE" if water(seconds)>=0.5 else "BASSE")+"   %d s"%until_change(seconds)


func advice(p: Vector2, seconds: float, speed: float) -> String:
	var approach := clampf((p.distance_to(center)-24.0)/maxf(36,speed),0.0,7.0)
	var high := water(seconds+approach)>=0.5
	return "DIGUE OR" if high else "GUÉ DIRECT"
