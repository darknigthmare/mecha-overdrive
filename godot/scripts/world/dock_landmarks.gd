extends RefCounted

## Shared aisles keep the routes to crews, cabin doors and shops accessible.
## The two exhibits around each ramp are solid and part of the walking grid.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Deck := preload("res://scripts/world/dock_deck.gd")
const STEEL := Color("637790")
const DARK := Color("172331")

static func install(deck: Deck) -> void:
	deck.add_district()
	var port := deck.port
	var color: Color = port.color
	var shells := Batch.new()
	var lights := Batch.new()
	for child: Node in deck.get_children():
		if child is WorldEnvironment:
			var env := (child as WorldEnvironment).environment
			env.ambient_light_color = env.ambient_light_color.lerp(color,0.36)
			env.background_color = Color(GameDatabase.get_track(port.id).palette.sky)
		elif child is DirectionalLight3D:
			var sun := child as DirectionalLight3D
			sun.light_color = sun.light_color.lerp(color,0.27)
	for x: float in Deck.SHIPS:
		for side: int in [-1,1]:
			var p := Vector3(x+6.6*side,0,-1.7)
			deck.obstacles.append(Rect2(p.x-1.08,p.z-1.08,2.16,2.16))
			shells.piston(p+Vector3.UP*0.18,1.08,0.34,DARK)
			lights.piston(p+Vector3.UP*0.37,1.03,0.065,color)
			_exhibit(shells, lights, p+Vector3.UP*0.4, port.id, color)
			for i in 6:
				lights.box(p+Vector3(0,0.026,3.8+i*1.12),Vector3(0.1,0.015,0.69),color)
	for x: float in Deck.COUNTERS:
		deck._letter(deck,String(port.site).to_upper(),Vector3(x,0.046,20.68),color,0.009,true)
		for s: float in [-1,1]:
			var p := Vector3(x+s*4.86,3.51,13.07)
			_exhibit(shells,lights,p,port.id,color)
			lights.box(p+Vector3(0,-2.14,3.99),Vector3(1.97,0.075,0.075),color)
	deck._letter(deck,String(port.name).to_upper(),Vector3(0,0.04,3.26),color,0.024,true)
	shells.mount(deck,"Industrie",Batch.coating())
	lights.mount(deck,"Escale",Batch.coating(true))

static func _exhibit(shells: Batch, lights: Batch, p: Vector3, id: String, tint: Color) -> void:
	match id:
		"foundry":
			shells.piston(p+Vector3.UP*1.26,0.65,2.52,STEEL,Vector3.ZERO,0.76)
			for i in 4:
				lights.piston(p+Vector3.UP*(0.6+i*0.45),0.73-i*0.035,0.14,tint)
			shells.piston(p+Vector3.UP*2.52,0.74,0.29,DARK)
			lights.piston(p+Vector3.UP*2.69,0.54,0.07,tint)
		"dunes":
			shells.piston(p+Vector3.UP*0.94,0.16,1.88,STEEL)
			var tilt := Vector3(-0.56,0.3,0)
			shells.box(p+Vector3.UP*1.94,Vector3(2.15,1.65,0.13),DARK,tilt)
			for u in 4:
				for v in 3:
					var d := Vector3(u*0.51-0.765,v*0.51-0.51,0.09)
					lights.box(p+Vector3.UP*1.94+Basis.from_euler(tilt)*d,Vector3(0.46,0.46,0.045),tint.lerp(Color("ffec94"),v*0.31),tilt)
		"glacier","caldera":
			for i in 7:
				var a := i*TAU/6.0
				var h := 3.1 if i==6 else 1.65+0.65*sin(i*3.7)
				var d := Vector3(cos(a),0,sin(a)) if i<6 else Vector3.ZERO
				var base := p+d*0.63
				if id=="glacier":
					shells.box(base+Vector3.UP*h*0.5,Vector3(0.51,h,0.5),tint.lightened(0.22),Vector3(d.z*0.22,a,-d.x*0.22))
					lights.box(base+Vector3.UP*h+d*0.17,Vector3(0.43,0.12,0.44),Color("ccffff"),Vector3(0,a,0))
				else:
					shells.piston(base+Vector3.UP*h*0.5,0.33,h,DARK)
					lights.piston(base+Vector3.UP*(h-0.29),0.347,0.13,tint)
					lights.piston(base+Vector3.UP*h,0.27,0.023,Color("ffba41"))
		"orbital":
			shells.piston(p+Vector3.UP*0.73,0.13,1.46,STEEL)
			var c := p+Vector3.UP*1.6
			shells.dome(c,Vector3.ONE*0.52,tint)
			for i in 24:
				var a := i*TAU/24
				lights.box(c+Vector3(sin(a),cos(a),sin(a)*0.4),Vector3(0.24,0.087,0.12),tint,Vector3(0,-0.36,-a))
		"canopy":
			shells.piston(p+Vector3.UP*0.9,0.28,1.8,Color("805437"),Vector3.ZERO,0.48)
			for i in 12:
				var a := i*2.4
				var d := Vector3(sin(a),0,cos(a))
				var c := p+d*0.4+Vector3.UP*(1.16+i*0.112)
				shells.box(c,Vector3(0.4,0.13,1.22),tint.darkened(0.52-i*0.03),Vector3(-0.62,a,0))
				lights.dome(c+d*0.41+Vector3.UP*0.31,Vector3.ONE*0.089,tint)
		"tempest":
			for i in 4:
				var c := p+Vector3(0.93*(i%2)-0.47,0,0.87*floorf(i/2.0)-0.44)
				var h := 1.3+0.61*i
				shells.box(c+Vector3.UP*h/2,Vector3(0.75,h,0.72),DARK)
				for k in range(1,5+i):
					lights.box(c+Vector3.UP*k*0.29,Vector3(0.77,0.08,0.74),tint if i%2 else Deck.CYAN)
		"abyss":
			for i in 3:
				var c := p+Vector3((i-1)*0.62,0,0.4*sin(i*3.8))
				var h := 1.8+0.68*sin(i+0.25)
				shells.piston(c+Vector3.UP*h/2,0.24,h,STEEL)
				lights.dome(c+Vector3.UP*h,Vector3(0.39,0.57,0.39),tint)
				for j in 3:
					shells.piston(c+Vector3.UP*(h-0.37*j),0.33,0.077,DARK)
