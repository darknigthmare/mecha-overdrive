extends RefCounted

## A fixed set of eight cameras per layout. Distance selects the shot, so
## cuts survive a seek, a pause, a pilot change and a lap boundary.
const Race := preload("res://scripts/race/town_race.gd")
const COUNT := 8
var positions := PackedVector3Array()
var station := -1

func install(route: Race) -> void:
	var pitch := route.length/COUNT
	var clockwise := signf(route.bend(route._turns[0]))
	positions.clear()
	for i in COUNT:
		var centre := float(i)*pitch
		var point := route.point(centre,clockwise*4.68)
		var skyline := point.y
		# Stay above the highest bank in this sector even on the way downhill.
		for j in range(-8,9):
			skyline = maxf(skyline,route.point(centre+j*pitch/16.0).y)
		point.y = skyline+float([4.75,6.1,5.25,7.3][i%4])
		positions.append(point)

func frame(camera: Camera3D, route: Race, distance: float, lane: float) -> void:
	if positions.is_empty(): install(route)
	var cut := floori(fposmod(distance,route.length)/route.length*COUNT+0.5)%COUNT
	if station!=cut: station = cut
	camera.position = positions[cut]
	var target := route.point(distance,lane)+Vector3.UP*1.56
	var gap := camera.position.distance_to(target)
	# Pull out if the rider hugs the wall below the lens.
	camera.fov = clampf(rad_to_deg(2.0*atan2(4.7,gap)),34.0,87.0)
	camera.look_at(target+route.forward(distance)*minf(0.52,gap*0.058))
