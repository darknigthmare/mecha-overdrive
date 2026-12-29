extends Node3D
## Stage builder and race-clock animation. The planet never moves when the
## route changes, only the race beacons and optional charges do.
const Course := preload("res://scripts/world/frontier_course.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Sites := preload("res://scripts/visual/frontier_sites.gd")
const Spans := preload("res://scripts/world/frontier_crossings.gd")
var _spans: Spans
var _decks: Array[ShaderMaterial] = []
var _tidal: ShaderMaterial
var _floats: Array[Node3D] = []
const Gates := preload("res://scripts/data/frontier_gates.gd")
var _portals: Array[Node3D] = []
const Models := preload("res://scripts/visual/frontier_models.gd")
const Fabrication := preload("res://scripts/visual/scenery_fabrication.gd")
const Living := preload("res://scripts/visual/living_world.gd")
var _crowd: ShaderMaterial
var _birds: MultiMeshInstance3D
var _feathers: ShaderMaterial
const Fleet := preload("res://scripts/visual/living_models.gd")
const SKY := preload("res://scripts/visual/frontier_sky.gdshader")
const SUBSTRATE := preload("res://scripts/visual/frontier_surface.gdshader")
const BEACON := preload("res://scripts/visual/frontier_beacon.gdshader")
const CYAN := Color("40f4ff")
const GOLD := Color("ffc34a")
const VIOLET := Color("e357ff")
var _spring: Node3D
var _inductors: Array[Node3D] = []
const MINT := Color("51ff96")

const Migration:=preload("res://scripts/world/migration.gd")
var flight:Migration
const Phenomena := preload("res://scripts/world/frontier_phenomena.gd")
var columns: Phenomena
const GroundCover := preload("res://scripts/visual/frontier_foliage.gd")
const Stream := preload("res://scripts/visual/sector_stream.gd")
const Coast := preload("res://scripts/visual/coast_reflection.gd")
var stream: Stream
var coast: Coast
var plants: GroundCover
var chart: Course
var free_mode: bool
var reduced: bool
var scenery: ShaderMaterial
var metal: ShaderMaterial
var rng := RandomNumberGenerator.new()
var _marshal: Node3D
const FLARE := preload("res://scripts/visual/frontier_flare.gdshader")
var _lamps: Array[StandardMaterial3D] = []
var _loads: Array[Node3D] = []
var _core: Node3D
var _sweep: Node3D
var _mirrors: Node3D
var _rotors: Array[Node3D] = []
var _shuttles: Array[Node3D] = []
var _rings: Array[ShaderMaterial] = []
var _gate: Node3D
var _gold: Node3D
var _forecast: Node3D
var _preview: Node3D
var _signals: Array[Node3D] = []
const Rush := preload("res://scripts/race/frontier_rush.gd")
var _pad: Node3D
var _relays: Array[Node3D] = []
const Dispatch := preload("res://scripts/race/frontier_mail.gd")
var _cargo: MeshInstance3D
var _parcel := false
var _guide: Node3D
var _markers: Array[Node3D] = []
var _destination := Course.VOID
var _convoy_hint := false
var _gps := -1
var _collected := -1
var _region := 0
var _panorama: Texture2D
var _west: Texture2D
var _bearing := 0.62


func setup(course: Course, spec: Dictionary) -> void:
	name = "Territory"
	chart = course
	free_mode = bool(spec.get("roam",false))
	reduced = bool(spec.get("reduced_motion",false))
	rng.seed = chart.world.seed
	_region = chart.climate_index
	_panorama = MaterialLibrary.texture("res://assets/textures/openai/%s.png" % chart.zone)
	_west = MaterialLibrary.texture("res://assets/textures/openai/%s_west.png" % chart.id.left(2))
	scenery = Fabrication.coating_for(spec)
	# Reuse the cliff sampler of the older stadium material. Exactly one
	# wall is resident, shared by formations, archways and shore debris.
	scenery.set_shader_parameter("strata",MaterialLibrary.texture("res://assets/textures/openai/%s_wall.png" % chart.id.left(2)))
	scenery.set_shader_parameter("outlands",true)
	if _region>=4:
		scenery.set_shader_parameter("rock",_region)
		scenery.set_shader_parameter("city",false)
		if _region==4:
			scenery.set_shader_parameter("facade",MaterialLibrary.texture("res://assets/textures/openai/or_crowns.png"))
	metal = Fabrication.coating_for(spec,true)
	metal.set_shader_parameter("alloy",true)


func sky() -> Sky:
	var result := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = SKY
	mat.set_shader_parameter("panorama",_panorama)
	mat.set_shader_parameter("sector",chart.world.horizon)
	mat.set_shader_parameter("bearing",_bearing)
	mat.set_shader_parameter("west_plate",_west)
	mat.set_shader_parameter("zenith",Color(chart.world.sky))
	mat.set_shader_parameter("nadir",Color(chart.world.fog))
	mat.set_shader_parameter("polar",_region == 2)
	result.sky_material = mat
	result.radiance_size = Sky.RADIANCE_SIZE_64
	return result


func build_stage(root: Node3D, step: int) -> void:
	match step:
		1: _land(root)
		2: _cliffs()
		3: _structures()
		4: _signs()
		5: _wildlife()


func _land(root: Node3D) -> void:
	# The terrain mesh and vehicle suspension share the same height field.
	# Compute gradients from neighbours in the sampled grid, without GPU
	# readback or a second colliding physics surface.
	const WIDTH := 2160.0
	const DIV := 360
	const ROW := DIV+1
	const STEP := WIDTH/DIV
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var normals := PackedVector3Array()
	var channels := PackedVector2Array()
	if not chart.fords.is_empty():
		channels.resize(ROW*ROW)
	var indices := PackedInt32Array()
	points.resize(ROW*ROW)
	colors.resize(ROW*ROW)
	normals.resize(ROW*ROW)
	for i in ROW*ROW:
		var p := Vector2(i%ROW,floori(i/float(ROW))) * STEP - Vector2.ONE*WIDTH*0.5
		var h := chart.bed(p)
		points[i] = Vector3(p.x,chart.surface_height(h),p.y)
		colors[i] = Color(chart.loose(p,h),0,chart.shelter(p))
		if not channels.is_empty():
			var left := chart.fords[0].field(p)
			var right := chart.fords[1].field(p)
			channels[i] = Vector2(left.x,right.x)
			colors[i].a = maxf(left.y,right.y)
	# Bake contact shade at the feet of the cliffs once, even on mobile.
	for rock in chart.obstacles:
		var col := roundi((rock.x+WIDTH*0.5)/STEP)
		var row := roundi((rock.y+WIDTH*0.5)/STEP)
		var span := ceili((rock.z*(2.45 if _region==4 else 1.0)+31)/STEP)
		for y in range(maxi(0,row-span),mini(ROW,row+span+1)):
			for x in range(maxi(0,col-span),mini(ROW,col+span+1)):
				var i := y*ROW+x
				var shade := 1.0-smoothstep(rock.z*0.65,rock.z+22,Vector2(points[i].x-rock.x,points[i].z-rock.y).length())
				if _region==4:
					var local := Vector2(points[i].x-rock.x,points[i].z-rock.y)-Vector2(0.47,0.23)*rock.z
					shade = maxf(shade,0.91*(1.0-smoothstep(0.71,2.1,local.length()/rock.z)))
				colors[i].g = maxf(colors[i].g,shade)
	# Reuse a single index pattern for all terrain patches. Cached gradients
	# use neighbours outside each patch, keeping normals continuous at seams.
	const PATCH := 60
	const N := PATCH+1
	var cursor := 0
	indices.resize(PATCH*PATCH*6)
	for z in PATCH:
		for x in PATCH:
			var i := x+z*N
			indices[cursor] = i
			indices[cursor+1] = i+1
			indices[cursor+2] = i+N
			indices[cursor+3] = i+N
			indices[cursor+4] = i+1
			indices[cursor+5] = i+N+1
			cursor += 6
	for z in ROW:
		for x in ROW:
			var i := x+z*ROW
			var dx := points[i-1].y-points[i+1].y if x>0 and x<DIV else 0.0
			var dz := points[i-ROW].y-points[i+ROW].y if z>0 and z<DIV else 0.0
			normals[i] = Vector3(dx,2*STEP,dz).normalized()
	plants=GroundCover.new()
	plants.name="Prairie"
	add_child(plants)
	plants.setup(_region,chart.world.seed,points,normals,colors,ROW,channels)
	plants.coat.set_shader_parameter("still",reduced)
	var mat := ShaderMaterial.new()
	mat.shader = SUBSTRATE
	mat.set_shader_parameter("geology",preload("res://assets/textures/openai/geology.png"))
	_freight_surface=mat
	stream = Stream.new()
	add_child(stream)
	stream.setup(chart)
	if chart.zone=="nacre":
		coast = Coast.new()
		add_child(coast)
		coast.install(chart,mat)
	if not channels.is_empty():
		_tidal=mat
		mat.set_shader_parameter("tides",true)
	mat.set_shader_parameter("region",_region)
	mat.set_shader_parameter("beach",MaterialLibrary.texture("res://assets/textures/openai/%s_strand.png" % chart.id.left(2)))
	mat.set_shader_parameter("horizon",_panorama)
	mat.set_shader_parameter("row",chart.world.horizon)
	mat.set_shader_parameter("bearing",_bearing)
	mat.set_shader_parameter("west_plate",_west)
	for z in range(0,DIV,PATCH):
		for x in range(0,DIV,PATCH):
			var verts := PackedVector3Array()
			var gradients := PackedVector3Array()
			var albedo := PackedColorArray()
			var zones := PackedVector2Array()
			for i in N:
				var at := (z+i)*ROW+x
				verts.append_array(points.slice(at,at+N))
				gradients.append_array(normals.slice(at,at+N))
				albedo.append_array(colors.slice(at,at+N))
				if not channels.is_empty(): zones.append_array(channels.slice(at,at+N))
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = verts
			if not channels.is_empty(): arrays[Mesh.ARRAY_TEX_UV] = zones
			arrays[Mesh.ARRAY_COLOR] = albedo
			arrays[Mesh.ARRAY_NORMAL] = gradients
			arrays[Mesh.ARRAY_INDEX] = indices
			var ground := ArrayMesh.new()
			ground.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var floor_mesh := _unit("Road" if x==0 and z==0 else "Patch",ground,mat,root)
			floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _cliffs() -> void:
	var landmarks := Node3D.new()
	landmarks.name = "Landmarks"
	add_child(landmarks)
	var keys: Array = Sites.RIDGES[chart.zone]
	for kind in 7:
		var instances: Array[Transform3D] = []
		for i in range(kind,chart.obstacles.size(),7):
			var rock := chart.obstacles[i]
			var center := Vector2(rock.x,rock.y)
			var h := rock.z * rng.randf_range(0.82,2.1 if _region==0 else 2.85)
			if _region==4:
				h = maxf(36.0,h*0.88)
			var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(rock.z,h,rock.z))
			var site := keys.find(i)
			if site>=0:
				# Exactly the same basal footprint. Truncate the summit under
				# the structure and point its front at the journal waypoint.
				var target: Vector2 = chart.world.sites[site][0]
				var heading := target.direction_to(center)
				var factor := clampf(rock.z*0.065,1.08,1.86)
				var deck := clampf(h*0.72,22.0,41.0)
				var mark := _unit("Station%d"%site,Sites.new().site(_region,site,deck,rock.z,factor),metal,landmarks)
				mark.transform = Transform3D(Basis.looking_at(Vector3(heading.x,0,heading.y)).scaled(Vector3.ONE*factor),chart.location(center)+Vector3.UP*deck)
				basis = basis.scaled(Vector3(1.0,deck*(0.38 if _region==4 else 0.66)/h,1.0))
			instances.append(Transform3D(basis,chart.location(center)-Vector3.UP*0.44))
		_clusters("Outcrops",Models.new().monolith(_region,kind,false),scenery,instances,0.0,true,425.0)
	# Recess the rim and vary the gaps. A foreground ring of uniform
	# monoliths would hide the valleys and their distant skyline.
	for kind in 7:
		var far: Array[Transform3D] = []
		for side in 4:
			for step in range(kind,22,7):
				if (step+side*2)%7 in [1,2]:
					continue
				var point := Vector2(-1100.0+step*102+rng.randf_range(-35,35),rng.randf_range(1130,1360)).rotated(side*PI/2)
				var size := rng.randf_range(49,120)
				var high := rng.randf_range(47,183)*(0.58 if step%5==1 else 1.0)
				var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size,high,size))
				far.append(Transform3D(basis,Vector3(point.x,-15,point.y)))
		_batch("OuterRidge",Models.new().monolith(_region,kind,true),scenery,far,false)


func _structures() -> void:
	_spans = Spans.new()
	add_child(_spans)
	_spans.build(chart,scenery,metal)
	for roof in chart.galleries:
		roof.mount(chart.height,self,scenery,metal)
	_skyways()
	_animate_landmarks()
	if _tidal: _moorings()
	if _region == 0:
		var mirror := _unit("Heliostat",Models.new().collector(),metal)
		mirror.position = Vector3(-377,178,-231)
		mirror.rotation = Vector3(0.31,-0.28,0.27)
	var towers: Array[Transform3D] = []
	var wheel := Models.new().current_wheel() if _region == 1 else null
	var cable := Models.new()
	var last := Vector3.ZERO
	var sorted: Array[Vector3] = []
	for i in chart.obstacles.size():
		var rock := chart.obstacles[i]
		var point := Vector2(rock.x,rock.y)
		if i in Sites.RIDGES[chart.zone] or rock.z < 21 or absf(point.y) > 780 or absf(point.x) > 880:
			continue
		var top := chart.location(point)
		var orientation := Basis(Vector3.UP, sin(i*4.76)*0.82)
		var size := 0.68 if _region == 0 else 1.0 if _region == 1 else rng.randf_range(0.89,1.42)
		towers.append(Transform3D(orientation.scaled(Vector3.ONE*size),top))
		sorted.append(top+Vector3.UP*(80*size))
		if _region == 1:
			var rotor := _unit("TidalRotor",wheel,metal)
			rotor.transform = Transform3D(orientation,top+orientation*Vector3(0,126,-16))
			_rotors.append(rotor)
		if towers.size() >= [7,10,12,12,5,7][_region]:
			break
	sorted.sort_custom(func(a: Vector3,b: Vector3) -> bool: return a.x<b.x)
	for top in sorted:
		if last != Vector3.ZERO and last.distance_to(top)<770 and minf(last.y,top.y)>45:
			for side: int in [-1,1]:
				var vertex := top + Vector3.RIGHT*2.4*side
				for i in range(1,13):
					var t := i/12.0
					var end := top.lerp(last,t) + Vector3.RIGHT*2.4*side - Vector3.UP*12.0*sin(PI*t)
					cable._shoot(vertex,end,0.43,0.43,cable._metal(Color("344a59")),5)
					if i%4==0:
						cable.box(end,Vector3.ONE*1.5,cable._light(GOLD))
					vertex = end
		last = top
	if cable._count > 0:
		_unit("FreightLines",cable._tool.commit(),metal)
	_clusters("ThermalPumps",Models.new().pump(_region),metal,towers,0.0,true,430.0)
	var pylons: Array[Transform3D] = []
	for side in 4:
		for i in 24:
			var p := Vector2(-960+i*80,-962).rotated(side*PI/2)
			pylons.append(Transform3D(Basis(Vector3.UP,side*PI/2),chart.location(p)))
	_batch("Perimeter",Models.new().mast(Color("ff682e")),metal,pylons,false)


func _illuminate(tone: Color, phase: float, beam: bool, sparks: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FLARE
	mat.set_shader_parameter("tint",tone)
	mat.set_shader_parameter("veil",preload("res://assets/textures/openai/si_strand.png"))
	mat.set_shader_parameter("beam",beam)
	mat.set_shader_parameter("cinders",sparks)
	mat.set_shader_parameter("phase",phase)
	_rings.append(mat)
	return mat


func _plume(parent: Node3D, at: Vector3, n: int, beam := false) -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.radial_segments = 24
	cone.rings = 1 if beam else 9
	cone.height = 126 if beam else 19+5*n
	cone.bottom_radius = 1.65 if beam else 6.4-0.8*n
	cone.top_radius = 16.8 if beam else 0.9+0.64*n
	cone.cap_top = false
	cone.cap_bottom = false
	var tone := Color("ffe6bb") if beam else Color("ffa13f") if n else Color("ff4604")
	var column := _unit("Beam" if beam else "Gas",cone,_illuminate(tone,n*0.82,beam,false),parent)
	(column.material_override as ShaderMaterial).set_shader_parameter("extent",cone.height)
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	column.position = at+Vector3.UP*cone.height*0.5
	column.extra_cull_margin = 8.0
	return column


func _sparks(parent: Node3D) -> void:
	var plume := MultiMeshInstance3D.new()
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_custom_data = true
	var ember := BoxMesh.new()
	ember.size = Vector3(0.22,0.64,0.22)
	instances.mesh = ember
	instances.instance_count = 132
	var seeds := RandomNumberGenerator.new()
	seeds.seed = 721
	for i in instances.instance_count:
		var b := Basis(Vector3.UP,TAU*i/instances.instance_count)
		var p := Vector3.UP*10.0+b.z*seeds.randf_range(3.0,6.8)
		b = b.scaled(Vector3.ONE*seeds.randf_range(0.59,1.43))
		instances.set_instance_transform(i,Transform3D(b,p))
		instances.set_instance_custom_data(i,Color(seeds.randf(),0.0,seeds.randf(),seeds.randf()))
	plume.name = "Cinders"
	plume.multimesh = instances
	plume.material_override = _illuminate(Color("ffdd96"),0.0,false,true)
	plume.custom_aabb = AABB(Vector3(-12,8,-12),Vector3(24,40,24))
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume.visibility_range_end = 690.0
	parent.add_child(plume)


# Short, non-colliding tide indicators identify the entrance from either
# bank. The luminous caps physically rise from the same clock as traction.
func _moorings() -> void:
	var shape := Models.new()
	var ceramic := shape._metal(Color("d4d7b4"))
	var yellow := shape._light(Color("ffd35a"))
	var dark := shape._metal(Color("2f5260"))
	shape._drum(Vector3.UP*2.7,0.27,5.4,dark)
	for i in 4:
		shape._drum(Vector3.UP*(0.74+1.18*i),0.42,0.46,ceramic)
	shape._drum(Vector3.UP*5.25,0.79,0.51,yellow)
	var pole := shape._tool.commit()
	var frames: Array[Transform3D] = []
	var buoy := Models.new()
	buoy._drum(Vector3.ZERO,1.52,0.93,ceramic,Vector3.ZERO,0.8)
	buoy._drum(Vector3.UP*0.56,1.3,0.39,buoy._light(Color("7bfbd7")))
	var rim := buoy._tool.commit()
	for ford in chart.fords:
		for edge: int in [-1,1]:
			for j in range(-4,5):
				var p := ford.shoal(ford.reach*j*0.193)+ford.right*edge*Course.Tide.BANK
				frames.append(Transform3D(Basis.IDENTITY,chart.location(p)))
			for side: int in [-1,1]:
				var p := ford.center+ford.axis*side*101.0+ford.right*edge*40.0
				var at := chart.location(p)
				frames.append(Transform3D(Basis.IDENTITY,at))
				var marker := _unit("TideGauge",rim,metal)
				marker.position=at
				marker.set_meta("bed",at.y)
				_floats.append(marker)
	_batch("BankLights",pole,metal,frames,false)


func _tide_levels(seconds: float) -> void:
	var heights := Vector2(chart.fords[0].water(seconds),chart.fords[1].water(seconds))
	_tidal.set_shader_parameter("waterline",heights)
	for i in _floats.size():
		var marker := _floats[i]
		marker.position.y = float(marker.get_meta("bed"))+0.58+3.82*heights[floori(i/4.0)]


func _animate_landmarks() -> void:
	var sites := get_node("Landmarks")
	match _region:
		0:
			_mirrors = _unit("Mirror",Sites.new().segments(),metal,sites.get_node("Station1") as Node3D)
			_mirrors.position.y = 20.0
		1:
			var impeller := Sites.new().impeller()
			for i in 3:
				var blades := _unit("Impeller",impeller,metal,sites.get_node("Station1") as Node3D)
				blades.position = Sites.axis(i)+Vector3.BACK*0.65
				_rotors.append(blades)
			var lock := sites.get_node("Station2") as Node3D
			_spans.waterfall(lock,Vector3(0,17.33,6.79),Vector2(21.33,17),false)
			for i: int in [-1,1]:
				_spans.waterfall(lock,Vector3(i*19.89,17.7,5.6),Vector2(6.7,30.5),false)
		2:
			_sweep = Node3D.new()
			_sweep.name = "Optics"
			sites.get_node("Station2").add_child(_sweep)
			_sweep.position = Vector3.UP*39.0
			for i: int in [-1,1]:
				var lamp := _plume(_sweep,Vector3.ZERO,0,true)
				lamp.rotation.x = i*1.59
				lamp.position = lamp.basis.y*66.0
		3:
			for i in 2:
				var crane := sites.get_node("Station"+str(i+1)) as Node3D
				var hook := _unit("Cable",Sites.new().cargo(i==1),metal,crane)
				hook.position = Vector3(14,15,0)
				_loads.append(hook)
			var vent := sites.get_node("Station4") as Node3D
			for j in 3:
				_plume(vent,Vector3.UP*10.1,j)
			_sparks(vent)
		4,5:
			var mesh := Sites.new().seed() if _region==4 else Sites.new().resonator()
			_core = _unit("Seed" if _region==4 else "Resonator",mesh,metal,sites.get_node("Station0") as Node3D)


func _skyways() -> void:
	# Two hover stations per mouth project the central ribbon. Keep
	# the columns clear at wheel height when traversing the underside.
	var nozzles: Array[Transform3D]=[]
	var loops: Array[Transform3D]=[]
	var brackets: Array[Transform3D]=[]
	for i in chart.lanes.size():
		var rail := chart.lanes[i]
		var mat := ShaderMaterial.new()
		mat.shader = Course.Skyway.LANE
		mat.set_shader_parameter("tint",Course.Skyway.INK)
		mat.set_shader_parameter("span",rail.length)
		mat.set_shader_parameter("skin",MaterialLibrary.texture("res://assets/textures/openai/%s_strand.png" % chart.id.left(2)))
		_decks.append(mat)
		var deck := _unit("Skyway%d"%i,rail.mesh(chart.height),mat)
		deck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		deck.extra_cull_margin=6.0
		var forward := Vector3(rail.forward.x,0,rail.forward.y)
		for edge: int in [-1,1]:
			var anchor := rail.start if edge<0 else rail.end
			var heading := rail.forward * float(-edge)
			var frame := Basis.looking_at(Vector3(heading.x,0,heading.y))
			var at := chart.location(anchor)
			for side: int in [-1,1]:
				var pos := at + frame.x * side * 16.0
				pos.y = chart.height(Vector2(pos.x,pos.z))+10.5
				nozzles.append(Transform3D(frame*Basis(Vector3.FORWARD,side*0.15),pos))
			for j in 3:
				var p := anchor+heading*(12.0+j*9.5)
				var marker := chart.location(p)
				marker.y+=rail.rise(12+j*9.5)+3.6
				brackets.append(Transform3D(frame,marker))
		var top := chart.location(rail.start+rail.forward*rail.length*0.5)
		top.y+=Course.Skyway.RISE
		loops.append(Transform3D(Basis.looking_at(forward),top))
	_clusters("Projectors",Models.new().sky_projector(_region),metal,nozzles,0.0,true,480.0)
	_batch("InductionHoops",Models.new().sky_crown(_region),metal,loops,false)
	_batch("HighLine",Models.new().sky_arrow(),metal,brackets,false)


func _ports() -> void:
	var landers: Array[Transform3D] = []
	var platforms: Array[Transform3D] = []
	var viewers: Array[Transform3D] = []
	var crews := Living.new()
	crews.name = "Crowds"
	add_child(crews)
	for id: String in chart.starts:
		var itinerary := Atlas.points_for(id)
		var heading := itinerary[0].direction_to(itinerary[1])
		var facing := Basis.looking_at(Vector3(heading.x,0,heading.y))
		var from := chart.location(itinerary[0])
		# Platforms hover above all vehicle envelopes. Clearance stays valid
		# from either side when another route crosses the start district.
		for side: int in [-1,1]:
			var pad := from + facing*Vector3(45.0*side,0,-12.0)
			pad.y = maxf(from.y+34.0,chart.height(Vector2(pad.x,pad.z))+32.0)
			var orientation := facing*Basis(Vector3.UP,-side*PI*0.5)
			var pose := Transform3D(orientation,pad)
			platforms.append(pose)
			if id == chart.id and not free_mode:
				for i in 44:
					var v := Vector3((i%22-10.5)*1.51, 6.05+floori(i/22.0)*1.58,3.8-floori(i/22.0)*3.34)
					viewers.append(pose*Transform3D(Basis(Vector3.UP,PI+rng.randf_range(-0.2,0.2)),v))
		var deck := from + facing*Vector3(0,0,-164.0)
		# Keep the entire depot above steep dunes, including its outboard
		# engines. A ring and a depot may share the same horizontal area.
		deck.y += 39.0
		for i in range(-132,133,12):
			for j: int in [-18,0,18]:
				var wing := deck+facing*Vector3(i,0,j)
				deck.y = maxf(deck.y,chart.height(Vector2(wing.x,wing.z))+49.0)
		landers.append(Transform3D(facing,deck))
	if not free_mode:
		_countdown_drones()
	_clusters("Tenders",Models.new().district(_region),metal,landers,0.0,true,460.0)
	_clusters("CommentaryDecks",Models.new().rostrum(_region),metal,platforms,0.0,true,460.0)
	if not viewers.is_empty():
		var fans := crews._batch("Fans",Fleet.new().spectator(),viewers.size(),0)
		for index in viewers.size():
			fans.multimesh.set_instance_transform(index,viewers[index])
			var tint := Color(Living.JERSEYS[index%Living.JERSEYS.size()])
			fans.multimesh.set_instance_custom_data(index,Color(tint,rng.randf()))
		_crowd = fans.material_override as ShaderMaterial
	# Two small packs follow the river, never the active route.
	var species: Array = ["Phénix","ff8242",1.3] if _region==3 else ["Voiles","aa9bff",1.2] if _region==5 else ["Syrphes","ffb338",1.3] if _region==4 else Living.FAUNA[chart.world.climate]
	_birds = crews._batch(species[0],Fleet.new().glider(_region==1,_region!=0),18,2)
	_feathers = _birds.material_override as ShaderMaterial
	for i in 18:
		_birds.multimesh.set_instance_custom_data(i,Color(Color(species[1]).lightened(0.055 * (i%5)),rng.randf()))
	_birds.custom_aabb = AABB(Vector3(-945,-45,-945),Vector3(1890,290,1890))


func _countdown_drones() -> void:
	_marshal = Node3D.new()
	_marshal.name = "RaceControl"
	add_child(_marshal)
	var start := chart.route[0]
	var forward := start.direction_to(chart.route[1])
	var center := start+forward*43.0
	var height := chart.height(start)
	for i in range(-4,5):
		height = maxf(height,chart.height(center+forward.orthogonal()*i*8.0))
	_marshal.transform = Transform3D(Basis.looking_at(Vector3(forward.x,0,forward.y)),Vector3(center.x,height+12.0,center.y))
	var body := Models.new().start_drone()
	var lens := CylinderMesh.new()
	lens.height = 0.26
	lens.top_radius = 1.12
	lens.bottom_radius = 1.2
	lens.radial_segments = 24
	lens.rings = 0
	for i in 3:
		var lamp := StandardMaterial3D.new()
		lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_lamps.append(lamp)
	for side: int in [-1,1]:
		var drone := _unit("Drone",body,metal,_marshal)
		drone.position.x = side*22.0
		drone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 3:
			var bulb := _unit("Lamp%d"%i,lens,_lamps[i],drone)
			bulb.position = Vector3((i-1)*3.2,0,1.67)
			bulb.rotation.x = PI*0.5
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights(4)


func lights(seconds: int) -> void:
	for i in _lamps.size():
		_lamps[i].albedo_color = MINT if seconds==0 else Color("ff3222") if i<4-seconds else Color("361f2b")


func _fly(time: float) -> void:
	if _crowd:
		_crowd.set_shader_parameter("seconds",time)
	if not _birds:
		return
	_feathers.set_shader_parameter("seconds",time)
	for i in 18:
		var t := time * (0.082 if i < 9 else -0.061) + 1.74*(i/9.0) + 0.13*sin(3.7*i)
		var pos := Vector3(cos(t)*594 + 24*sin(2.2*i), 58 + i*1.35 + sin(t*5.8+i)*7, sin(t)*444+30*cos(i))
		var aim := Vector3(-sin(t)*594, -8*sin(t), cos(t)*444)
		var frame := Basis.looking_at(aim * (1 if i < 9 else -1))
		_birds.multimesh.set_instance_transform(i,Transform3D(frame.scaled(Vector3.ONE*1.85),pos))


func _relay_pad(position_xz: Vector2, core: ArrayMesh) -> void:
	# Flying high over a relay leaves a full 360 degree approach.
	var anchor := Node3D.new()
	_markers.append(anchor)
	add_child(anchor)
	anchor.position = chart.location(position_xz)
	var post := _unit("Signal",core,metal,anchor)
	post.add_to_group(&"aerial")
	post.position.y = 25.0
	post.rotation.z = PI
	post.scale = Vector3.ONE*0.52
	_field(anchor,Atlas.RELAY_RANGE,5.5,GOLD,false)
	var pulse := _field(anchor,1.3,36,GOLD,true)
	_seat(anchor,anchor.transform)
	_relays.append(pulse)


func _start_pad(position_xz: Vector2, id: String, mesh: ArrayMesh) -> void:
	var gate := Node3D.new()
	_markers.append(gate)
	add_child(gate)
	var path := Atlas.points_for(id)
	gate.transform = chart.pose(position_xz,position_xz.angle_to_point(path[1]))
	for side: int in [-1,1]:
		var post := _unit("Start",mesh,metal,gate)
		post.position.x = side*37.0
		post.scale = Vector3.ONE*0.73
	_field(gate,37,5.8,MINT,false)
	_seat(gate, gate.transform)


func _jump_ring(crown: ArrayMesh) -> Node3D:
	var base := Node3D.new()
	base.name = "JumpRing"
	if free_mode:
		_markers.append(base)
	add_child(base)
	_field(base,Course.PAD,8.0,VIOLET,false)
	_rings[-1].set_shader_parameter("spring",true)
	var disc := _unit("Magnet",crown,metal,base)
	disc.position.y = 25.5
	disc.add_to_group(&"aerial")
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_inductors.append(disc)
	return base


func _transit_gates() -> void:
	var lens:=Models.new().transit(Gates.TINT,true)
	for slot in 3:
		var port:=Node3D.new()
		port.name="Transit%d"%slot
		add_child(port)
		var xz:=Gates.point(chart.zone,slot)
		var pose:=chart.pose(xz,Gates.PORTS[chart.zone][slot].z)
		var other:=Gates.destination(chart.zone,slot)
		var tint:=Color(Atlas.WORLDS[other].accent)
		var hull:=_unit("Idler",Models.new().transit(tint,false),metal,port)
		var rotor:=_unit("Focus",lens,metal,port)
		var relief:=0.0
		for i in 24:
			var dir:=Vector2.from_angle(i*TAU/24.0)
			relief=maxf(relief,chart.height(xz+dir*37.0)-pose.origin.y)
		for part: MeshInstance3D in [hull,rotor]:
			part.add_to_group(&"aerial")
			part.position.y=44.5+relief
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.visibility_range_end=895.0
		_portals.append(rotor)
		var rim:=_field(port,Gates.RANGE,6.8,Gates.TINT,false)
		var line:=_field(port,2.65,26.0,Gates.TINT,true)
		_markers.append(rim)
		_markers.append(line)
		_seat(port,pose)


func _signs() -> void:
	if free_mode:
		_guide = Node3D.new()
		_guide.name = "Destination"
		add_child(_guide)
		_field(_guide,3.8,137.0,GOLD,true)
		var heading := Models.new().crest(GOLD)
		for i in 3:
			var marker := _unit("Vector",heading,metal,_guide)
			marker.position.y = 42.0+i*10.0
			marker.rotation.y = TAU*i/3
			marker.scale = Vector3.ONE*0.52
			marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_guide.hide()
		_transit_gates()
		var relay := Models.new().relay()
		for item: Array in chart.world.sites:
			_relay_pad(item[0],relay)
		var crown := Models.new().levitator(VIOLET)
		for spring: Array in Atlas.FLIGHTS[chart.zone]:
			_seat(_jump_ring(crown),chart.pose(spring[0],0.0))
		var start := Models.new().crest(MINT)
		for id: String in chart.starts:
			_start_pad(chart.starts[id],id,start)
		return
	if chart.rush:
		var flag := Models.new().crest(CYAN)
		for index in range(1,6):
			var signal_hub := Node3D.new()
			signal_hub.name = "Signal%d"%index
			add_child(signal_hub)
			_field(signal_hub,Course.GATE,6,CYAN,false)
			_field(signal_hub,2.1,74,CYAN,true)
			for side: int in [-1,1]:
				var sign := _unit("RushFlag",flag,metal,signal_hub)
				sign.position.x = side*Course.GATE
				sign.scale = Vector3.ONE*0.78
			_seat(signal_hub,chart.gate_pose(index))
			_signals.append(signal_hub)
		_show_rush(0,1,false)
		return
	_gate = Node3D.new()
	_gate.name = "NextBeacon"
	add_child(_gate)
	_field(_gate,Course.GATE,6.0,CYAN,false)
	_field(_gate,2.9,82.0,CYAN,true)
	_preview = Node3D.new()
	_preview.name = "FollowingBeacon"
	add_child(_preview)
	var banner := Models.new().crest(CYAN)
	for pair: Node3D in [_gate,_preview]:
		for side: int in [-1,1]:
			var flag := _unit("Pylon",banner,metal,pair)
			flag.position.x = side*Course.GATE
			flag.scale *= 1.0 if pair==_gate else 0.57
	if not chart.forks.is_empty():
		_gold = Node3D.new()
		_gold.name = "ChargeGate"
		add_child(_gold)
		_field(_gold,Course.GATE,6.0,GOLD,false)
		_field(_gold,3.8,94.0,GOLD,true)
		_forecast = Node3D.new()
		_forecast.name = "ChargePreview"
		add_child(_forecast)
		var gold_banner := Models.new().crest(GOLD)
		for parent: Node3D in [_gold,_forecast]:
			for side: int in [-1,1]:
				var sign := _unit("GoldPylon",gold_banner,metal,parent)
				sign.position.x = side*Course.GATE
				sign.scale *= 1.0 if parent==_gold else 0.57
		# A twin crown, readable without having to distinguish colours.
		for height: float in [27.0,39.0]:
			var crown := _unit("TwinCrown",gold_banner,metal,_gold)
			crown.position.y=height
			crown.scale=Vector3.ONE*0.56
	_pad = Node3D.new()
	_pad.name = "Capacitor"
	add_child(_pad)
	_field(_pad,Course.PAD,6.6,GOLD,false)
	var marker := Models.new().mast(GOLD)
	for side: int in [-1,1]:
		var post := _unit("Inductor",marker,metal,_pad)
		post.scale *= 0.72
		post.position.x = side*Course.PAD
	_spring = _jump_ring(Models.new().levitator(VIOLET))
	_show_leg(1,0)


func _wildlife() -> void:
	flight=Migration.new()
	add_child(flight)
	flight.populate(chart,_freight_surface)
	columns = Phenomena.new()
	add_child(columns)
	columns.setup(chart,_freight_surface,free_mode)
	_ports()
	var ferry := Fleet.new().shuttle()
	for i in 7:
		var craft := _unit("Convoy",ferry,metal)
		_shuttles.append(craft)
	var debris: Array[Transform3D] = []
	for rock in chart.obstacles:
		var center := Vector2(rock.x,rock.y)
		for i in 14:
			var p := center + Vector2.from_angle(rng.randf()*TAU) * rng.randf_range(rock.z*0.95,rock.z+19)
			var wide := rng.randf_range(0.62,3.8)
			var shape := Vector3(wide,minf(1.45,0.52*wide),wide)
			debris.append(Transform3D(Basis(Vector3.UP,rng.randf()*PI).scaled(shape),chart.location(p)))
	var scrub: Array[Transform3D] = []
	for i in 740:
		var p := Vector2(rng.randf_range(-955,955),rng.randf_range(-955,955))
		var h := chart.bed(p)
		if _region in [1,5] and h < 0:
			continue
		var point := chart.location(p)
		for j in 2:
			var size := rng.randf_range(0.44,1.28)
			var pos := point+Vector3(rng.randf_range(-3,3),0,rng.randf_range(-3,3))
			pos.y = chart.height(Vector2(pos.x,pos.z))
			scrub.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),pos))
	_clusters("Understory",Models.new().undergrowth(_region),scenery,scrub,377)
	_clusters("Shore",Models.new().monolith(_region,9,true),scenery,debris,458)
	if _region == 1:
		var plants: Array[Transform3D] = []
		for rock in chart.obstacles:
			for j in 3:
				var p := Vector2(rock.x,rock.y)+Vector2.from_angle(j*2.09+rock.y)*rock.z
				plants.append(Transform3D(Basis(Vector3.UP,j*1.9).scaled(Vector3.ONE*rng.randf_range(0.5,1.4)),chart.location(p)-Vector3.UP*1.4))
		_clusters("Mangroves",Fabrication.new().terrain("jungle",7,"background"),scenery,plants,680,true)
	present(0.0,{})


# All distances are horizontal in the simulation. Keep every marker on
# the same circle in XZ, sampling height separately along the circumference.
func _seat(parent: Node3D, pose: Transform3D) -> void:
	var direction := -pose.basis.z
	parent.transform = Transform3D(Basis.looking_at(Vector3(direction.x,0,direction.z)),pose.origin)
	for item: MeshInstance3D in parent.get_children():
		if item.has_meta("radius"):
			item.mesh = _ribbon(parent,float(item.get_meta("radius")),float(item.get_meta("height")))
		elif not item.is_in_group(&"aerial"):
			var point := parent.transform * item.position
			var xz := Vector2(point.x,point.z)
			item.position.y = chart.height(xz) - pose.origin.y


func _ribbon(anchor: Node3D, radius: float, height: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var texcoords := PackedVector2Array()
	var faces := PackedInt32Array()
	const N := 96
	for i in N+1:
		var ratio := i / float(N)
		var lower := Vector3(cos(ratio*TAU),0,sin(ratio*TAU)) * radius
		var point := anchor.transform * lower
		lower.y = chart.height(Vector2(point.x,point.z)) - anchor.position.y - 0.48
		points.append(lower)
		points.append(lower+Vector3.UP*height)
		texcoords.append(Vector2(ratio,0))
		texcoords.append(Vector2(ratio,1))
		if i<N:
			var j := i*2
			faces.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))
	var layout := []
	layout.resize(Mesh.ARRAY_MAX)
	layout[Mesh.ARRAY_VERTEX] = points
	layout[Mesh.ARRAY_TEX_UV] = texcoords
	layout[Mesh.ARRAY_INDEX] = faces
	var strip := ArrayMesh.new()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,layout)
	return strip


func _field(parent: Node3D, radius: float, height: float, color: Color, beam: bool) -> Node3D:
	var mesh: CylinderMesh
	if beam:
		mesh = CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = height
		mesh.cap_bottom = false
		mesh.cap_top = false
		mesh.radial_segments = 24
	var mat := ShaderMaterial.new()
	mat.shader = BEACON
	mat.set_shader_parameter("tint",color)
	mat.set_shader_parameter("beam",1.0 if beam else 0.0)
	_rings.append(mat)
	var glow := _unit("Halo",mesh,mat,parent)
	if beam:
		glow.position.y = height*0.5
		glow.add_to_group(&"aerial")
	else:
		glow.set_meta("radius",radius)
		glow.set_meta("height",height)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glow


func _unit(label: String, mesh: Mesh, surface: Material, parent: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	instance.material_override = surface
	(parent if parent else self).add_child(instance)
	return instance


# Partition repeated details in world space. A single planet-wide batch
# submits all 2000 clumps even when the camera is inside a cockpit. Bounds
# of these groups can be culled by the frustum and their distance tier.
# Full silhouettes have no range cutoff. Partition those too, so a nearby
# shadow cascade never resubmits all 78 outcrops or every start district.
func _clusters(label: String, mesh: Mesh, surface: Material, frames: Array[Transform3D], range_end: float, shade := false, tile := 320.0) -> void:
	var groups := {}
	for frame in frames:
		var cell := Vector2i((Vector2(frame.origin.x,frame.origin.z)/tile).floor())
		if not groups.has(cell):
			var items: Array[Transform3D] = []
			groups[cell] = items
		var members: Array[Transform3D] = groups[cell]
		members.append(frame)
	for cell: Vector2i in groups:
		var members: Array[Transform3D] = groups[cell]
		if range_end<=0.0 and members.size()==1:
			var single := _unit(label,mesh,surface)
			single.transform = members[0]
			if not shade:
				single.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var inst := _batch(label,mesh,surface,members,shade)
		if range_end>0.0:
			inst.visibility_range_end = range_end
			inst.visibility_range_end_margin = 36


func _batch(label: String, mesh: Mesh, surface: Material, frames: Array[Transform3D], shadows := true) -> MultiMeshInstance3D:
	if frames.is_empty():
		return null
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = frames.size()
	for i in frames.size():
		instances.set_instance_transform(i,frames[i])
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	batch.multimesh = instances
	batch.material_override = surface
	if not shadows:
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	return batch


func _show_leg(next: int, collected: int) -> void:
	if _gps == next and collected == _collected:
		return
	_gps = next
	_collected = collected
	_gate.visible = next < chart.route.size()
	_preview.visible = next + 1 < chart.route.size()
	_pad.visible = _gate.visible and collected < next and chart.pads[next] != Course.VOID
	if _gate.visible:
		_seat(_gate,chart.gate_pose(next))
		var beam := MINT if next == chart.route.size()-1 else CYAN
		_rings[0].set_shader_parameter("tint",beam)
		_rings[1].set_shader_parameter("tint",beam)
	if _preview.visible:
		_seat(_preview,chart.gate_pose(next+1))
	if _gold:
		_gold.visible = chart.forks.has(next)
		_forecast.visible = chart.forks.has(next+1)
		for index: int in [next,next+1]:
			if not chart.forks.has(index): continue
			var other: Vector2 = chart.forks[index]
			_seat(_gold if index==next else _forecast,chart.pose(other,chart.route[index-1].angle_to_point(other)))
	_spring.visible = _pad.visible and chart.springs[next]>=0
	if _spring.visible:
		_pad.hide()
		_seat(_spring,chart.pose(chart.pads[next],0.0))
	elif _pad.visible:
		_seat(_pad,chart.pose(chart.pads[next],chart.route[next-1].direction_to(chart.route[next]).angle()))


func _show_rush(mask: int, chosen: int, done: bool) -> void:
	var code := mask+int(done)*16
	if _gps == chosen and _collected==code:
		return
	_gps = chosen
	_collected = code
	for i in _signals.size():
		var marker := _signals[i]
		var finish := i==4
		marker.visible = not done and ((mask==Rush.FULL) if finish else not Rush.claimed(mask,i+1))
		if marker.visible:
			var color := MINT if finish else GOLD if i+1==chosen else CYAN
			_rings[i*2].set_shader_parameter("tint",color)
			_rings[i*2+1].set_shader_parameter("tint",color)



const Escort := preload("res://scripts/race/frontier_escort.gd")
const Freighter := preload("res://scripts/visual/freighter.gd")
const HULL := preload("res://scripts/visual/freighter.gdshader")
const JET := preload("res://scripts/visual/cargo_jet.gdshader")
var _carrier_mat: ShaderMaterial
var _freight_surface: ShaderMaterial
var _carriers: Array[MeshInstance3D]=[]
var _jets: Array[ShaderMaterial]=[]
var _positions:=PackedVector4Array()
var _tow_index:=-1


func _build_ships() -> void:
	var body:=Freighter.new().hull_mesh(_region)
	var bed:=Freighter.new().engine_bed(_region)
	var rotor:=Freighter.new().impeller()
	_carrier_mat=ShaderMaterial.new()
	_carrier_mat.shader=HULL
	_carrier_mat.set_shader_parameter("plating",MaterialLibrary.texture("res://assets/textures/openai/cargo_skin.png"))
	_carrier_mat.set_shader_parameter("economical",OS.has_feature("mobile") or OS.has_feature("web"))
	_carrier_mat.set_shader_parameter("code",_region)
	var cone:=CylinderMesh.new()
	cone.height=7.6
	cone.top_radius=0.28
	cone.bottom_radius=1.38
	cone.cap_top=false
	cone.cap_bottom=false
	cone.radial_segments=16
	_positions.resize(3)
	for i in 3:
		var unit:=_unit("Freighter%d"%i,body,_carrier_mat)
		_carriers.append(unit)
		var flare:=ShaderMaterial.new()
		flare.shader=JET
		_jets.append(flare)
		for k in 2:
			var side:=2*k-1
			var mount:=_unit("Thrusters",bed,_carrier_mat,unit)
			mount.position=Vector3(side*5.96,-0.79,0)
			for end: int in [-1,1]:
				var fan:=_unit("Fan",rotor,_carrier_mat,mount)
				fan.position.z=end*8.81
				fan.visibility_range_end=171.0
				fan.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var nozzle:=_unit("Jet",cone,flare,mount)
			nozzle.position.z=12.99
			nozzle.rotation.x=PI*0.5
			nozzle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nozzle.visibility_range_end=395.0
	_freight_surface.set_shader_parameter("shipping",true)


func carriers(fleet: Escort, seconds: float) -> void:
	if _carriers.is_empty():
		_build_ships()
	var time:=0.0 if reduced else seconds
	_carrier_mat.set_shader_parameter("time",time)
	_tow_index=fleet.stage if fleet.active and fleet.stage<3 else -1
	for i in 3:
		var pos:=fleet.ships[i]
		var dir:=fleet.bearings[i]
		var s:=fleet.offset(i)
		var f:=fleet.sample(s+19)
		var r:=fleet.sample(s-19)
		var yaw:=r.direction_to(pos).angle_to(pos.direction_to(f))
		var bow:=chart.location(f)
		var tail:=chart.location(r)
		var up:=clampf(0.55*(bow.y-tail.y)/38.0,-0.21,0.21)
		var heading:=Vector3(dir.x,up,dir.y).normalized()
		var bank:=clampf(yaw*0.68,-0.20,0.20)
		var frame:=Basis.looking_at(heading)*Basis(Vector3.BACK,-bank)
		var origin:=chart.location(pos)
		origin.y+=Escort.FLIGHT+sin(time*2.15+i)*0.45
		var hull:=_carriers[i]
		hull.transform=Transform3D(frame,origin)
		_positions[i]=Vector4(pos.x,pos.y,dir.x,dir.y)
		_jets[i].set_shader_parameter("t",time)
		_jets[i].set_shader_parameter("linked",i==_tow_index and fleet.aligned)
		for k in 2:
			var side:=2*k-1
			var bed:=hull.get_child(k) as MeshInstance3D
			bed.rotation.x=0.072+0.29*side*bank-0.64*up+0.025*sin(3.21*time)
			for j in 2:
				var fan:=bed.get_child(j) as MeshInstance3D
				fan.rotation.z=side*17.0*time
	_freight_surface.set_shader_parameter("hulls",_positions)
	_freight_surface.set_shader_parameter("tow_ship",_tow_index)
	_freight_surface.set_shader_parameter("tow_time",time)
	_freight_surface.set_shader_parameter("tow_link",fleet.aligned)


func courier(mail: Dispatch, pose: Transform3D, seconds: float, inside: bool) -> void:
	if not _cargo and mail.active():
		_cargo=_unit("CourierDrone",Models.new().courier(),metal)
	if not _cargo:
		return
	_cargo.visible=mail.active() and (not mail.loaded or not inside)
	if not _cargo.visible:
		return
	# Keep the companion at the rear quarter, clear of the aiming line.
	var t:=0.0 if reduced else seconds
	var up:=0.104*sin(t*4.5)
	if mail.loaded:
		var arm:=Vector3(-3.74,2.1+up,1.15)
		_cargo.transform=pose*Transform3D(Basis.from_euler(Vector3(0.07,0,sin(t*2.7)*0.041)),arm)
	else:
		_cargo.transform=Transform3D(Basis(Vector3.UP,t*0.58),chart.location(mail.way[0])+Vector3.UP*(3.25+up))


## A row of paired vanes sits over the surveyed terrain. Near points fall
## behind the camera and far points fade into the sky to keep the horizon clear.
const STEPS:=14
var _chevrons:MultiMeshInstance3D
var _plot_anchor:=Course.VOID
var _last_leg:=Course.VOID
var _shown_steps:=0

func _build_path() -> void:
	var model:=Models.new()
	for side:int in [-1,1]:
		var rot:=Vector3(0,side*0.84,0)
		var center:=Vector3(1.62*side,0,1.3)
		model.box(center,Vector3(1.25,0.22,5.2),model._metal(Color("152736")),rot)
		model.box(center+Vector3.UP*0.19,Vector3(0.75,0.27,4.95),model._light(GOLD),rot)
	var frames:Array[Transform3D]=[]
	for i in STEPS: frames.append(Transform3D.IDENTITY)
	_chevrons=_batch("Route",model._tool.commit(),metal,frames,false)
	_chevrons.multimesh.visible_instance_count=0


func directions(p:Vector2, route:PackedVector2Array) -> void:
	if route.is_empty():
		_shown_steps=0
		_last_leg=Course.VOID
		if _chevrons: _chevrons.hide()
		return
	if _last_leg==route[0] and p.distance_squared_to(_plot_anchor)<2.25:
		return
	_plot_anchor=p
	_last_leg=route[0]
	if not _chevrons: _build_path()
	_shown_steps=0
	var a:=p
	var remain:=9.0+fposmod(p.distance_to(route[0])-9.0,16.5)
	var ahead:=0.0
	for b in route:
		var len:=a.distance_to(b)
		var axis:=a.direction_to(b)
		while remain<len and _shown_steps<STEPS:
			var gap:=b.distance_to(a+axis*remain)
			if not (b==route[-1] and gap<24.0):
				var frame:=chart.pose(a+axis*remain,axis.angle())
				frame.origin.y+=0.53
				var scale_factor:=lerpf(0.55,1.0,smoothstep(14,80,ahead+remain))
				scale_factor*=1.0-0.64*smoothstep(157,242,ahead+remain)
				frame.basis=frame.basis.scaled(Vector3.ONE*scale_factor)
				_chevrons.multimesh.set_instance_transform(_shown_steps,frame)
				_shown_steps+=1
			remain+=16.5
		if _shown_steps>=STEPS: break
		ahead+=len
		remain-=len
		a=b
	_chevrons.multimesh.visible_instance_count=_shown_steps
	_chevrons.visible=_shown_steps>0


func guide_to(goal: Vector2, parcel:=false, convoy:=false) -> void:
	if not _guide or (goal==_destination and _parcel==parcel and _convoy_hint==convoy):
		return
	_parcel = parcel
	_convoy_hint = convoy
	_destination = goal
	_guide.visible = goal != Course.VOID
	if _guide.visible:
		_guide.position = chart.location(goal)
		if not convoy and not parcel and Gates.nearby(chart.zone,goal)>=0:
			_rings[0].set_shader_parameter("tint",Gates.TINT)
			return
		if convoy:
			_rings[0].set_shader_parameter("tint",Escort.TINT)
			return
		if parcel:
			_rings[0].set_shader_parameter("tint",Dispatch.TINT)
			return
		for i in 4:
			if goal==Phenomena.Wind.point(chart.zone,i):
				_rings[0].set_shader_parameter("tint",Phenomena.Wind.TINT)
				return
		for lane in chart.lanes:
			if goal in [lane.end,lane.start,lane.start-lane.forward*20.0,lane.end+lane.forward*20.0]:
				_rings[0].set_shader_parameter("tint",Course.Skyway.INK)
				return
		_rings[0].set_shader_parameter("tint",VIOLET if Atlas.flight_key(chart.zone,goal)>=0 else MINT if goal in chart.starts.values() else GOLD)


func photo_mode(active: bool) -> void:
	if coast: coast.photo(active)
	if _chevrons: _chevrons.visible=not active and _shown_steps>0
	if _freight_surface:
		_freight_surface.set_shader_parameter("sampling",free_mode and not active)
		_freight_surface.set_shader_parameter("tow_ship",-1 if active else _tow_index)
	for beacon in _markers:
		beacon.visible=not active
	if _guide:
		_guide.visible=not active and _destination!=Course.VOID


func show_relays(found: Array) -> void:
	for i in _relays.size():
		_relays[i].visible = not found.has(i)
		var halo := _relays[i].get_parent().get_child(1) as MeshInstance3D
		(halo.material_override as ShaderMaterial).set_shader_parameter("tint",MINT if found.has(i) else GOLD)


func present(seconds: float, player: Dictionary, strength:=0.0) -> void:
	if not _signals.is_empty() and player.has("rush_mask"):
		_show_rush(player.rush_mask,player.rush_target,player.gate>5)
	if not free_mode and _gate and not player.is_empty():
		_show_leg(maxi(int(player.get("gate",1)),1),int(player.get("pad",0)))
	if _marshal:
		_marshal.visible = seconds<1.6 if reduced else seconds<4.2
		if _marshal.visible and not reduced:
			var lift := smoothstep(0.55,4.2,seconds)
			for i in 2:
				var drone := _marshal.get_child(i) as Node3D
				var side := 2*i-1
				drone.position = Vector3(side*(22.0+lift*65),lift*97,-lift*25.0)
				drone.rotation.z = side*lift*-0.4
	if _tidal: _tide_levels(seconds)
	if is_inside_tree() and stream:
		var quality := clampi(int(get_viewport().get_meta(&"weather_quality",1)),0,2)
		if player.has("xz"): stream.advance(player.xz,float(player.get("heading",0)),float(player.get("speed",0)),int(player.get("gate",1)),quality)
		if coast:
			if coast._studio: coast.disable() # the light or weather changed while paused
			else: coast.present(get_viewport().get_camera_3d(),quality,seconds)
	var time := 0.0 if reduced else seconds
	_fly(time)
	if flight: flight.present(time,strength)
	if columns: columns.present(time,strength)
	if plants:
		plants.coat.set_shader_parameter("time",time)
	if _region>=4:
		scenery.set_shader_parameter("cycle",time)
	for i in _portals.size():
		var engine:=_portals[i]
		var phase:=time*0.27+i*1.3
		engine.rotation.z=phase*1.66
		engine.rotation.y=sin(phase)*0.46
		engine.position.z=sin(phase*1.6)*2.5
	for disc in _inductors:
		disc.rotation.y = -0.55*time
		disc.position.y = 25.5+sin(2.1*time)*1.3
	if _guide:
		_guide.rotation.y = time*0.93
	if _spans:
		_spans.present(time)
	for i in _decks.size():
		_decks[i].set_shader_parameter("clock",time)
		_decks[i].set_shader_parameter("riding",player.get("deck",-1)==i)
	for mat in _rings:
		mat.set_shader_parameter("time",time)
	for i in _rotors.size():
		_rotors[i].rotation.z = i*1.35+time*(0.14+i*0.008)
	if _core:
		_core.position.y = (17.1 if _region==4 else 23.8)+sin(time*0.98)*1.17
		_core.rotation = Vector3(sin(time*0.72)*0.12,time*0.64,0.04*cos(time*0.37))
	if _sweep:
		_sweep.rotation.y = time*0.96+1.19
	if _mirrors:
		_mirrors.rotation = Vector3(sin(time*0.25)*0.17,sin(time*0.19)*0.38,0)
	for i in _loads.size():
		_loads[i].position.y = 15.0+sin(time*0.85+i*PI)*3.1
	for i in _shuttles.size():
		var unit := _shuttles[i]
		var loop := time * (0.046+0.009*i) + i*2.39
		var r := 315.0+79.0*i
		unit.position = Vector3(sin(loop)*r,83.0+i*16.0+14.0*sin(loop*2.1),cos(loop)*r)
		unit.rotation = Vector3(0,loop-PI*0.5,-0.22*sin(loop*2.1))
		unit.scale = Vector3.ONE*(1.9+i*0.14)
