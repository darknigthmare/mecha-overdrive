extends RefCounted
## Compact route cards. Only a planet prefix and letters A-Y are public.
## No user-supplied coordinates, terrain seeds, gains or track resources.
const Course := preload("res://scripts/world/frontier_course.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const MIN_POINTS := 4
const MAX_POINTS := 15
const MAX_TIMES := 96
const SLOTS := 3
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXY"
const DEFAULTS := {
	"kharis": ["BGAFLM","KLFAGMHSJ","KLFAGMHSJOTWP"],
	"nacre": ["VRMHIO","JHMNSQWXT","IHLQUVRNSYTJC"],
	"vesper": ["BGMRQP","TXSHQPFAB","FHJNRMLKUVSXY"],
	"silex": ["ABGKPV","DJHMNRLFC","CHEONLGBAFKQR"],
	"oree": ["IMQWVU","IDCBFHMQW","VWQLGNYTMIHFB"],
	"ione": ["FLMOJE","RNSJEDILM","LKPUWQNSJEDIG"],
}
static var _links: Dictionary = {}


static func base(zone: String) -> String:
	return Atlas.routes_for(zone)[0]


static func graph(zone: String) -> Array:
	if _links.has(zone):
		return _links[zone]
	var chart:=Course.new(base(zone))
	var nodes: Array=chart.world.nodes
	var edges: Array=[]
	for i in nodes.size():
		edges.append(PackedInt32Array())
	for i in nodes.size():
		var a: Vector2=nodes[i]
		for j in range(i+1,nodes.size()):
			var b: Vector2=nodes[j]
			if a.distance_to(b)>870.0:
				continue
			var open:=true
			for rock in chart.obstacles:
				var center:=Vector2(rock.x,rock.y)
				var near:=Geometry2D.get_closest_point_to_segment(center,a,b)
				if center.distance_to(near)<rock.z+40.2:
					open=false
					break
			if open:
				var east: PackedInt32Array=edges[i]
				var west: PackedInt32Array=edges[j]
				east.append(j)
				west.append(i)
	_links[zone]=edges
	return edges


static func possible(zone: String, path: String, index: int) -> bool:
	if index<0 or index>=LETTERS.length() or path.length()>=MAX_POINTS or path.contains(LETTERS[index]):
		return false
	if path.is_empty():
		return true
	var last:=LETTERS.find(path[-1])
	if index not in graph(zone)[last]:
		return false
	if path.length()>=2:
		# Do not route a pack back through a newly cleared gate.
		var nodes: Array=Atlas.WORLDS[zone].nodes
		var prev: Vector2=nodes[LETTERS.find(path[-2])]
		var at: Vector2=nodes[last]
		if prev.direction_to(at).dot(at.direction_to(nodes[index]))< -0.84:
			return false
	return true


static func approved(zone: String, value: Variant) -> bool:
	if not zone in DEFAULTS or not value is String:
		return false
	var path: String=value
	if path.length()<MIN_POINTS or path.length()>MAX_POINTS:
		return false
	for i in path.length():
		if not possible(zone,path.left(i),LETTERS.find(path[i])):
			return false
	return true


static func code(zone: String, path: String) -> String:
	return zone.left(2).to_upper()+"-"+path


static func valid_request(request: Dictionary) -> bool:
	var id: Variant = request.get("track_id")
	if not id is String or not Atlas.ROUTES.has(id):
		return false
	var zone: String = Atlas.ROUTES[id][0]
	if id!=base(zone) or not approved(zone,request.get("special")):
		return false
	if request.get("mode","quick") not in ["quick","time_trial"] or request.get("roam",false):
		return false
	if request.get("mode")=="time_trial" and request.get("grid_policy","division")!="division":
		return false
	for field: String in ["weekend","convoy_id","convoy","k17_id","raid","outing","escort","mail","visit","chapter","arrival","crossing","new_championship"]:
		if request.has(field):
			return false
	return request.get("variant",0)==0


static func title(id: String, path: String) -> String:
	return "Spéciale "+code(Atlas.ROUTES[id][0],path)


static func parse(zone: String, value: String) -> String:
	var raw:=value.strip_edges().to_upper().trim_prefix(code(zone,""))
	return raw if approved(zone,raw) else ""


static func metres(zone: String, path: String) -> float:
	var total:=0.0
	var nodes: Array=Atlas.WORLDS[zone].nodes
	for i in range(1,path.length()):
		var a: Vector2=nodes[LETTERS.find(path[i-1])]
		total+=a.distance_to(nodes[LETTERS.find(path[i])])
	return total


static func layout(zone: String, path: String) -> Course:
	var course:=Course.new(base(zone))
	course.use_card(path)
	return course


static func slot(profile: Dictionary, zone: String, index: int) -> String:
	var book: Dictionary=profile.get("roadbook",{})
	return book.get(zone+str(index),DEFAULTS[zone][index])


static func clean_book(raw: Variant) -> Dictionary:
	var book:={}
	if raw is Dictionary:
		for zone: String in DEFAULTS:
			for index in SLOTS:
				var id:=zone+str(index)
				var item: Variant=(raw as Dictionary).get(id)
				if approved(zone,item):
					book[id]=item
	return book


static func key(config: Dictionary, reduced: bool) -> String:
	var zone: String=Atlas.ROUTES[config.track_id][0]
	var solo: bool=config.mode=="time_trial"
	var policy: String="chrono" if solo else config.grid_policy+"-"+config.difficulty
	return "/".join([zone,config.special,config.category_chassis_id,config.performance_class_id,policy,"calme" if reduced else "normal"])


static func best(profile: Dictionary, id: String) -> float:
	return float(Dictionary(profile.get("special_times",{})).get(id,0.0))


static func clean_times(raw: Variant) -> Dictionary:
	var clean:={}
	if not raw is Dictionary:
		return clean
	var times: Dictionary=raw
	for id: Variant in times:
		if not id is String or String(id).length()>94:
			continue
		var fields:=String(id).split("/")
		if fields.size()!=6 or not approved(fields[0],fields[1]) or not GameDatabase.has_chassis(fields[2]):
			continue
		if GameDatabase.get_performance_class(fields[3]).is_empty() or fields[5] not in ["normal","calme"]:
			continue
		if fields[4]!="chrono":
			var grid:=fields[4].split("-",true,1)
			if grid.size()!=2 or grid[0] not in ["division","mixed"] or not GameDatabase.has_difficulty(grid[1]):
				continue
		var value: Variant=times[id]
		if typeof(value) in [TYPE_INT,TYPE_FLOAT] and value>=1.0 and value<=1800.0:
			clean[id]=float(value)
		if clean.size()>=MAX_TIMES:
			break
	return clean
