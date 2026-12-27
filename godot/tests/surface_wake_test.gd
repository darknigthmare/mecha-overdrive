extends SceneTree
## The long mode renders the procedural mix, without opening any real
## device or changing user volume. Raw floats are only written on request.
const Mix := preload("res://scripts/audio/audio_director.gd")
const Wake := preload("res://scripts/audio/surface_wake.gd")
var failures := 0


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _wind() -> void:
	var patterns := {}
	for zone: String in Wake.Wind.WELLS:
		var p := Wake.Wind.point(zone,0)
		var total := PackedVector2Array()
		for place: Vector2 in [Vector2(0,40),Vector2(0,-40),Vector2.ZERO,Vector2(0,180)]:
			var wake := Wake.new(zone,false)
			wake.wind(p+place,0,45,7.2,0.8,0)
			var energy := Vector2.ZERO
			for i in 4096:
				var f := wake.frame()
				if i>=500: energy+=f*f
			total.append(energy)
		_expect(total[0].x>total[0].y*4.0 and total[1].y>total[1].x*4.0 and is_equal_approx(total[0].x,total[1].y),zone+" wind orientation")
		_expect(total[2].x>0.1 and total[2].x==total[2].y and total[3]==Vector2.ZERO,zone+" core and distance")
		var wake := Wake.new(zone,false)
		wake.motion(0,0,0,0,true)
		wake.wind(p,0,45,7.2,0.8,0)
		var attenuated := 0.0
		for i in 4096:
			var f := wake.frame()
			if i>=500: attenuated+=f.x*f.x
		_expect(is_equal_approx(attenuated/total[2].x,0.53*0.53),zone+" wind cockpit filter")
		patterns[hash(total)] = true
	_expect(patterns.size()==6,"Distinct local winds")


func _initialize() -> void:
	_wind()
	var seen := {}
	var level := 0.0
	for zone: String in Wake.PROFILES:
		var mix := Mix.new()
		mix.configure({"master_volume":1.0,"effects_volume":1.0,"engine_volume":0.0,"music_volume":0.0})
		mix.set_world(zone,"tracks")
		var wake := mix.surface
		for i in 64:
			_expect(mix._sample_frame()==Vector2.ZERO,"No roll at rest")
		wake.motion(0.82,0.96,0.7,-0.6,false)
		var frames := PackedVector2Array()
		var energy := 0.0
		for i in 8400:
			var sample := mix._sample_frame()
			energy += sample.length_squared()
			if i>2000 and i<2100:
				frames.append(sample)
		_expect(energy>0.22 and energy<230.0,zone+" audible below maximum")
		_expect(not seen.has(hash(frames)),"Distinct material "+zone)
		seen[hash(frames)] = true
		_expect(frames[9].x!=frames[9].y,"Stereo width")
		wake.motion(0.82,0.0,0.7,0.0,true)
		var inside := 0.0
		for i in 8400:
			inside += mix._sample_frame().length_squared()
		_expect(inside<energy,"Cockpit and firm ground")
		wake.motion(0.90,1,1,0,false)
		mix.suspend(true)
		var t := mix._sample_clock
		_expect(mix._sample_frame()==Vector2.ZERO and mix._sample_clock==t,"Pause is silent and phase locked")
		mix.suspend(false)
		mix.play_event("gate")
		mix.play_event("gate")
		_expect(mix._events[0].frequency!=mix._events[1].frequency,"Gate pitch variants")
		mix.set_motion(1,true,0)
		mix.play_event("capacitor")
		mix.play_event("signal")
		if zone in Wake.Wind.WELLS: wake.wind(Wake.Wind.point(zone,0),0,59,3.8,1,0)
		mix.weather_level = 1.0
		mix.thunder = 0.7
		for i in 9200:
			level = maxf(level,mix._sample_frame().length())
		_expect(mix._events.is_empty(),"No event leak")
		mix.sfx_gain = 0.0
		_expect(mix._sample_frame()==Vector2.ZERO,"Surface, engine and weather respect effects")
		mix.free()
	_expect(level>0.1 and level<=1.302,"Output limiter")
	if "--render" in OS.get_cmdline_user_args():
		_render()
	print("WAKE | ",seen.size()," distinct beds. ",failures," failures")
	quit(1 if failures>0 else 0)


func _render() -> void:
	var path := ProjectSettings.globalize_path("res://../.tmp/frontier218.f32")
	var out := FileAccess.open(path,FileAccess.WRITE)
	var mix := Mix.new()
	mix.configure({"master_volume":0.85,"effects_volume":0.85,"music_volume":0.65})
	var step := PackedFloat32Array()
	step.resize(441*2)
	for id: String in ["kharis","nacre","vesper","silex","oree","ione"]:
		mix.set_world(id,"tracks")
		mix.engine_voice = ["kharis","nacre","vesper","silex","oree","ione"].find(id)%4
		for frame in 1500:
			var t := frame/50.0
			var speed := smoothstep(3,6,t)*(1.0-smoothstep(27,30,t))
			var slide := smoothstep(0.6,0.99,sin(t*1.6))
			var drink := smoothstep(-0.2,0.6,sin(t*0.9))
			mix.rain = id in ["nacre","ione"]
			mix.weather_level = smoothstep(6,15,t)*(1.0-smoothstep(21,27,t))
			mix.thunder = smoothstep(18,18.3,t)*(1.0-smoothstep(18.7,22,t))
			mix.set_motion(speed*(0.99-0.34*slide),speed>0.65 and drink<0.24,0,1.05)
			mix.surface.motion(mix.speed_ratio,drink,slide,sin(t*0.8),t>16)
			mix.surface.wind(Wake.Wind.point(id,0)+Vector2(48*(t-12),-13),0,48,t,mix.weather_level,0)
			match frame:
				0,50,100: mix.play_event("count")
				150: mix.play_event("go")
				320,710,1090: mix.play_event("gate")
				490,1180: mix.play_event("capacitor")
				800,814: mix.play_event("impact")
				965: mix.play_event("signal")
				1340: mix.play_event("finish")
			for i in 441:
				var p := mix._sample_frame()
				step[i*2] = p.x
				step[i*2+1] = p.y
			out.store_buffer(step.to_byte_array())
	mix.free()
	out.close()
