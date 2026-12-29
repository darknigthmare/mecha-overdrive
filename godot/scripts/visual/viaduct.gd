extends RefCounted

## Shared profiles at each station. The 6 moving banks are separate meshes,
## with coincident boundaries at lock. The route and its collision stay intact.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Race := preload("res://scripts/race/town_race.gd")
const SLAB := Color(0.191,0.245,0.317,0.5)
const STEEL := Color("587088")
const COAL := Color("111d2a")
const EDGE := Color("91a7bc")
const THICK := Vector3.DOWN*0.34
const CUTS := 28

static func rail_section(road: Batch, led: Batch, route: Race, section: int, accent: Color) -> void:
	var width := Race.HALF_WIDTH+0.19
	var step := route.length/(CUTS*6)
	var seam := step*3.0
	for i in CUTS:
		var j := section*CUTS+i
		var m := j*step
		var n := (j+1)*step if j+1<CUTS*6 else 0.0
		var p := route.point(m)
		var q := route.point(n)
		var a := route.right(m)
		var b := route.right(n)
		var up_a := a.cross(route.forward(m)).normalized()
		var up_b := b.cross(route.forward(n)).normalized()
		# UV.x counts panel lengths, UV.y is signed lateral distance.
		road.ribbon(p-a*width,q-b*width,q+b*width,p+a*width,SLAB,Rect2(m/seam,-width,step/seam,2*width),up_a,up_b)
		road.ribbon(p+a*width+THICK,q+b*width+THICK,q-b*width+THICK,p-a*width+THICK,COAL,Rect2(0,0,1,1),-up_a,-up_b)
		for s: float in [-1,1]:
			var u := p+a*width*s
			var v := q+b*width*s
			# The edge is closed on the outside, including the rising turns.
			var drop := THICK if s>0 else -THICK
			if s<0:
				u+=THICK
				v+=THICK
			road.ribbon(u,v,v+drop,u+drop,STEEL,Rect2(0,0,1,1),a*s,b*s)
			# Choose the same cross section for barrier foot, shoulder and cap.
			var low := p+a*(width-0.03)*s
			var high := q+b*(width-0.03)*s
			var inner_p := low-a*0.32*s
			var inner_q := high-b*0.32*s
			var top_p := up_a*0.875
			var top_q := up_b*0.875
			var l := inner_p if s>0 else low
			var r := low if s>0 else inner_p
			var l2 := inner_q if s>0 else high
			var r2 := high if s>0 else inner_q
			road.ribbon(l,l2,l2+top_q,l+top_p,COAL,Rect2(0,0,1,1),-a,-b)
			road.ribbon(r+top_p,r2+top_q,r2,r,COAL,Rect2(0,0,1,1),a,b)
			var danger := absf(route.bend(m))>0.5
			var light := (Color("ffcb51") if j%4<2 else Color("ebe5cc")) if danger else accent
			led.ribbon(l+top_p,l2+top_q,r2+top_q,r+top_p,light,Rect2(0,0,1,1),up_a,up_b)
			# A narrow lit face stays legible at grazing angles.
			var lip := -0.024*s
			var inset := inner_p+a*lip
			var inset_q := inner_q+b*lip
			var y0 := 0.77 if s>0 else 0.875
			var y1 := 0.875 if s>0 else 0.77
			led.ribbon(inset+up_a*y0,inset_q+up_b*y0,inset_q+up_b*y1,inset+up_a*y1,light,Rect2(0,0,1,1),-s*a,-s*b)
			if route.exposed(m,s)>0.42 and i%2==0:
				var pos := route.point(m, s*(width-1.11))+up_a*0.11
				var f := route.forward(m)
				led.box(pos,Vector3(0.26,0.045,1.42),Color("ff6a50"),Vector3(0,atan2(-f.z,f.x),asin(f.y)))
		if i%7==0 and p.y>3.0:
			_column(road,led,p,a,accent)
	# Caps are visible while adjacent banks are at different heights.
	for k in 2:
		var d := route.length*float(section+k)/6.0
		var p := route.point(d)
		var axis := route.right(d)*width*(1 if k==0 else -1)
		var face := route.forward(d)*(-1 if k==0 else 1)
		road.ribbon(p-axis,p+axis,p+axis+THICK,p-axis+THICK,STEEL,Rect2(0,0,1,1),face,face)

static func _column(road: Batch, led: Batch, p: Vector3, side: Vector3, accent: Color) -> void:
	var yaw := atan2(side.x,side.z)
	road.box(p-Vector3.UP*0.55,Vector3(0.8,0.43,10.96),STEEL,Vector3(0,yaw,0))
	for sign_z: float in [-1,1]:
		var crown := p+side*(4.0*sign_z)-Vector3.UP*0.56
		road.piston(crown-Vector3.UP*crown.y*0.5,0.38,crown.y,STEEL)
		road.piston(crown-Vector3.UP*0.84,0.69,1.21,COAL,Vector3.ZERO,1.18)
		road.piston(crown-Vector3.UP*1.41,0.71,0.17,EDGE)
		led.piston(crown-Vector3.UP*0.81,0.77,0.17,accent)
		road.box(crown-side*sign_z*1.08-Vector3.UP*1.16,Vector3(0.38,2.95,0.38),EDGE,Vector3(-sign_z*0.78,yaw,0))
