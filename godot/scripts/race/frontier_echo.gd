extends "res://scripts/race/time_trial_echo.gd"
## Ten samples a second in world space. A path can cross itself, so neither
## a distance along the racing line nor a lateral offset can reproduce it.
const Book := preload("res://scripts/world/frontier_roadbook.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const FRAME := 9
var card := ""


static func valid_run(entry: Variant, id: String) -> bool:
	if not entry is Dictionary:
		return false
	var fields:=id.split("/")
	if fields.size()!=6 or fields[4]!="chrono" or not Book.approved(fields[0],fields[1]):
		return false
	var data: Dictionary=entry
	if data.get("format")!=FORMAT or data.get("key")!=id or not data.get("samples") is String:
		return false
	if typeof(data.get("ticks")) not in [TYPE_INT,TYPE_FLOAT] or data.ticks< HZ or data.ticks>MAX_SECONDS*HZ or data.ticks!=int(data.ticks):
		return false
	var ticks:=int(data.ticks)
	var path:=fields[1]
	if not data.get("splits") is Array or Array(data.splits).size()!=path.length()-1:
		return false
	var last:=0
	for tick: Variant in data.splits:
		if typeof(tick) not in [TYPE_INT,TYPE_FLOAT] or tick<=last or tick>ticks or int(tick)!=tick:
			return false
		last=int(tick)
	var count:=1+ceili(float(ticks)/STRIDE)
	var encoded:=String(data.samples)
	if last!=ticks or encoded.length()!=count*12 or RegEx.create_from_string("[^A-Za-z0-9+/]").search(encoded)!=null:
		return false
	var bytes:=Marshalls.base64_to_raw(encoded)
	if bytes.size()!=FRAME*count:
		return false
	var nodes: Array=Book.Atlas.WORLDS[fields[0]].nodes
	var a: Vector2=nodes[Book.LETTERS.find(path[0])]
	var b: Vector2=nodes[Book.LETTERS.find(path[1])]
	if _point(bytes,0).distance_to(a-a.direction_to(b)*34.0)>0.1:
		return false
	var gate:=0
	for i in count:
		var offset:=FRAME*i
		var point:=_point(bytes,offset)
		if absf(point.x)>Course.EDGE or absf(point.y)>Course.EDGE or absi(bytes.decode_s16(offset+4))>31416 or bytes[offset+6]>112 or bytes[offset+7]>4:
			return false
		# The nearest stored pose must be close to the cleared gate even at boost speed.
		if gate<path.length()-1 and i*STRIDE>=int(data.splits[gate]):
			var target: Vector2=nodes[Book.LETTERS.find(path[gate+1])]
			if point.distance_to(target)>Course.GATE+18.0:
				return false
			gate+=1
	return gate==path.length()-1


static func _point(bytes: PackedByteArray, offset: int) -> Vector2:
	return Vector2(bytes.decode_s16(offset),bytes.decode_s16(offset+2))/32.0


static func clean_runs(raw: Variant, times: Dictionary) -> Dictionary:
	var clean:={}
	if not raw is Dictionary:
		return clean
	var total:=0
	for id: Variant in raw:
		if not id is String or not times.has(id) or not valid_run(raw[id],id):
			continue
		var ghost: Dictionary=raw[id]
		if absf(float(ghost.ticks)/HZ-float(times[id]))>0.0001:
			continue
		var cost:=String(ghost.samples).length()
		if clean.size()>=MAX_ECHOES or total+cost>MAX_CHARS:
			break
		clean[id]=ghost
		total+=cost
	return clean


func begin(config: Dictionary, profile: Dictionary, track_length: float, state: Dictionary) -> void:
	key=Book.key(config,bool(Dictionary(profile.get("settings",{})).get("reduced_motion",false)))
	length=track_length
	card=config.special
	_sample(state)
	var archive: Dictionary=profile.get("special_ghosts",{})
	var ghost: Variant=archive.get(key)
	if not valid_run(ghost,key):
		return
	target_ticks=int(ghost.ticks)
	targets=ghost.splits
	display_reference=bool(config.get("show_ghost",true))
	if display_reference:
		reference=Marshalls.base64_to_raw(ghost.samples)


func _sample(state: Dictionary) -> void:
	var at:=recording.size()
	recording.resize(at+FRAME)
	recording.encode_s16(at,roundi(state.xz.x*32.0))
	recording.encode_s16(at+2,roundi(state.xz.y*32.0))
	recording.encode_s16(at+4,roundi(wrapf(state.heading,-PI,PI)*10000.0))
	recording[at+6]=clampi(roundi(state.lift*16),0,112)
	recording[at+7]=int(state.deck)+1
	var steer:=clampi(roundi(float(state.get("steer",0.0))*63.0),-63,63)
	recording[at+8]=63+steer+(128 if state.get("boosting",false) else 0)


func advance(state: Dictionary) -> void:
	elapsed_ticks+=1
	if int(state.gate)>splits.size()+1:
		splits.append(elapsed_ticks)
	if elapsed_ticks%STRIDE==0 or state.finished:
		_sample(state)


func finish() -> Dictionary:
	if splits.size()!=card.length()-1 or elapsed_ticks>HZ*MAX_SECONDS:
		return {}
	return {"key":key,"format":FORMAT,"ticks":elapsed_ticks,"splits":splits.duplicate(),"samples":Marshalls.raw_to_base64(recording)}


static func gate_summary(data: Dictionary) -> String:
	var marks: Array=data.splits
	var path:=String(data.key).split("/")[1]
	var last:=maxi(0,marks.size()-3)
	var readings:=PackedStringArray()
	for i in range(last,marks.size()):
		var prev:=0 if i==0 else int(marks[i-1])
		readings.append("%s›%s %.3f" % [path[i],path[i+1],(int(marks[i])-prev)/float(HZ)])
	return "    ".join(readings)


func sector_label() -> String:
	if splits.is_empty():
		return "%s › %s   DÉPART"%[card[0],card[1]]
	var i:=splits.size()-1
	if display_reference:
		return "%s   %+.3f"%[card[i+1],delta_at(i)]
	var before:=0 if i==0 else splits[i-1]
	return "%s › %s   %.3f"%[card[i],card[i+1],(splits[i]-before)/float(HZ)]


func _frame(chart: Course, point: Vector2, at: int) -> Transform3D:
	var angle:=reference.decode_s16(at+4)*0.0001
	var pose:=chart.raised(point,angle,reference[at+7]-1)
	var lift:=float(reference[at+6])/16.0
	if lift>0.0:
		pose.origin.y+=lift
		var level:=Basis.looking_at(Vector3(cos(angle),0,sin(angle)))
		pose.basis=pose.basis.slerp(level,smoothstep(0,1.25,lift)).orthonormalized()
	return pose


func draw_ghost(track: Node3D, player_pose: Vector3) -> void:
	if visual==null:
		return
	visual.visible=false
	if elapsed_ticks>=target_ticks:
		return
	var base_tick:=elapsed_ticks-elapsed_ticks%STRIDE
	var left:=roundi(float(base_tick)/STRIDE)*FRAME
	var right:=left+FRAME
	var a:=_point(reference,left)
	var b:=_point(reference,right)
	var span:=a.distance_to(b)
	if span>26.0 or a.distance_squared_to(Vector2(player_pose.x,player_pose.z))>183.0*183.0:
		return
	var chart:=track.get_meta("frontier") as Course
	var alpha:=float(elapsed_ticks-base_tick)/mini(STRIDE,target_ticks-base_tick)
	visual.transform=_frame(chart,a,left).interpolate_with(_frame(chart,b,right),alpha)
	var gap:=visual.position.distance_to(player_pose)
	if gap<=2.5 or gap>=170.0:
		return
	visual.visible=true
	_hologram.set_shader_parameter("strength",smoothstep(2.5,6.0,gap)*(1.0-smoothstep(145.0,170.0,gap)))
	var controls:=reference[left+8]
	visual.set_motion(clampf(span/5.6,0.0,1.23),float((controls&127)-63)/63.0,(controls&128)!=0,0.0)
