extends Node3D
## Same planet through the glass and in the orbital flight camera.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Fleet := preload("res://scripts/data/ship_fleet.gd")
var hull := Node3D.new()
var planet := MeshInstance3D.new()
var satellites := Node3D.new()
var stars := Node3D.new()
var _surface := ShaderMaterial.new()
var _jets := Node3D.new()
var _time := 0.0
var _quiet := false

func install(ship: Dictionary, id: String, quiet: bool) -> void:
	_quiet = quiet
	_surface.shader = Shader.new()
	_surface.shader.code = """
shader_type spatial;
render_mode unshaded;
uniform vec3 land : source_color;
uniform float phase;
varying vec3 surface;
void vertex(){ surface = NORMAL; }
void fragment(){
	vec3 p = surface;
	float lat = 20.*p.y + sin(11.*p.x + phase) + sin(p.z*7.);
	float noise = sin(6.*p.x + sin(4.*p.y+phase)) + cos(7.*p.z - lat*.31);
	float rivers = sin(lat+noise) * cos(13.*p.x-p.z*10.);
	vec3 ground = mix(land*.12,land*.77,smoothstep(-.4,.1,noise+rivers*.5));
	ground = mix(ground,vec3(.69,.85,.96),smoothstep(.59,.9,rivers)*.52);
	ground = mix(ground,vec3(.68,.92,1.),smoothstep(.76,.97,abs(p.y)));
	float sun = smoothstep(-.44,.52,dot(NORMAL,normalize(vec3(-.74,.5,.18))));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO = ground*(.08+sun) + (vec3(.26,.64,1.)+land)*rim*.74;
}
"""
	var ball := SphereMesh.new()
	ball.radius = 19
	ball.height = 38
	planet.mesh = ball
	planet.material_override = _surface
	planet.position = Vector3(7,3,-74)
	add_child(planet)
	add_child(satellites)
	satellites.position = planet.position
	satellites.rotation.z = 0.23
	var orbit := Batch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 318222
	for i in 168:
		var theta := TAU*i/168.0
		orbit.box(Vector3(sin(theta)*25.0,0,cos(theta)*25.0),Vector3(0.94,0.12,2.4),Color("93accf"),Vector3(0,theta,0))
	orbit.dome(Vector3(-32,8,2),Vector3.ONE*3.4,Color("69677e"))
	orbit.mount(satellites,"Anneaux",Batch.coating())
	var sky := Batch.new()
	for i in 560:
		var size := rng.randf_range(0.045,0.23)
		var pos := Vector3(rng.randf_range(-120,120),rng.randf_range(-70,70),-120)
		sky.box(pos,Vector3(size,size,0.042),Color("80bcff").lerp(Color("fff3db"),rng.randf()))
	sky.mount(self,"Étoiles",Batch.coating(true))
	add_child(stars)
	var rays := Batch.new()
	for i in 90:
		var t:=rng.randf_range(0,TAU)
		var r:=rng.randf_range(8,21)
		rays.box(Vector3(cos(t)*r,sin(t)*r,rng.randf_range(-50,0)),Vector3(.034,.031,rng.randf_range(3,10)),Color("85dfff"))
	rays.mount(stars,"Trainées",Batch.coating(true))
	add_child(hull)
	_frame(ship)
	destination(id)
	advance(0.0,false,-1.0)

func destination(id: String) -> void:
	var port := Ports.get_port(id)
	_surface.set_shader_parameter("land",port.color)
	_surface.set_shader_parameter("phase",float(port.index))
	satellites.visible = id in ["orbital","foundry","tempest","abyss"]
	satellites.rotation.z = 0.32 if id in ["orbital","foundry"] else -0.37

func _frame(ship: Dictionary) -> void:
	var base := Batch.new()
	var lit := Batch.new()
	var trail := Batch.new()
	var paint: Color = Fleet.PAINTS[ship.paint].color
	var metal := Color("bdc8d8")
	var dark := Color("263447")
	var broad: bool = ship.model=="freight"
	var manta: bool = ship.model=="skate"
	var length := 1.28 if broad else 1.0
	base.dome(Vector3.ZERO,Vector3(1.7,.86,4.35*length),metal)
	base.dome(Vector3(0,.63,-1.84*length),Vector3(1.04,.69,1.81),dark)
	lit.dome(Vector3(0,.79,-2.1*length),Vector3(.96,.54,1.56),paint.darkened(.41))
	for side: int in [-1,1]:
		var arm := float(side)
		var span := 6.0 if manta else (4.8 if broad else 3.9)
		base.box(Vector3(arm*span*.49,0,0),Vector3(span,.30,2.8 if manta else 1.8),paint,Vector3(0,-arm*(.50 if manta else .19),.08*arm))
		base.box(Vector3(arm*1.4,.05,1.27),Vector3(.74,1.08,4.7*length),dark)
		base.box(Vector3(arm*1.42,.66,.9),Vector3(.4,.26,4.8*length),paint)
		for n in (2 if broad else 1):
			var x := arm * (2.1 if n==1 else span-.75)
			var pos := Vector3(x,.24,1.1 + (1.3 if manta else 0.0))
			var axis := Vector3(PI*.5,0,0)
			base.piston(pos,.55,3.8,metal,axis,.86)
			base.piston(pos+Vector3(0,0,1.86),.47,.69,dark,axis,1.14)
			base.box(pos+Vector3(0,.9,.82),Vector3(.17,1.55,1.17),paint,Vector3(.39,0,-.25*arm))
			lit.piston(pos+Vector3(0,0,2.22),.43,.07,paint,axis)
			trail.piston(pos+Vector3(0,0,3.64),.44,2.76,Color("8ffffb"),axis,.07)
		if "gallery" in ship.kits:
			base.box(Vector3(arm*1.02,-.56,.31),Vector3(.86,.67,4.2),Color("dd9048"))
	for i in 6:
		base.box(Vector3(0,.86,i*.48),Vector3(1.5,.15,.22),dark)
	base.mount(hull,"Carlingue",Batch.coating())
	lit.mount(hull,"Réacteurs",Batch.coating(true))
	hull.add_child(_jets)
	trail.mount(_jets,"Éjection",Batch.coating(true))

func advance(dt: float, exterior: bool, travel: float) -> void:
	if not _quiet: _time+=dt
	var in_flight := travel>=0.0 and not _quiet
	var strength := sin(PI*travel) if in_flight else 0.0
	planet.rotation.y = _time*.035
	planet.scale = Vector3.ONE*(1.0-.98*strength)
	satellites.scale = planet.scale
	stars.visible = in_flight
	if in_flight: stars.position.z = -26.0 + fposmod(_time*41.0,26.0)
	hull.visible = exterior
	_jets.visible = in_flight
	hull.position = Vector3(-3.4,0.23*sin(_time*.9),-40-7*strength)
	hull.rotation = Vector3(.045*sin(_time*.36),-.52+.1*cos(_time*.34)+strength*.39,.13*strength+.07*sin(_time*.5))
