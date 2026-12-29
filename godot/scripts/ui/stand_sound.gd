extends AudioStreamPlayer
## A short latch and a double relay for accepting a selection. Built once,
## activated by user input only. No generator running when the menu is idle.
var _ticks: Array[AudioStreamWAV] = []
var _active := false
var _last := -1000
var _gain := 0.0

func configure(settings: Dictionary) -> void:
	_gain = 0.0 if settings.get("muted",false) else clampf(float(settings.get("master_volume",0.72))*float(settings.get("effects_volume",0.8)),0.0,1.0)
	if _gain==0.0: stop()
	set_process_input(not _active)

func _input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo():
		_active = true
		set_process_input(false)

func tick(engage := false) -> void:
	if not _active or _gain<=0.0 or DisplayServer.get_name()=="headless": return
	var t := Time.get_ticks_msec()
	if not engage and t-_last<73: return
	_last = t
	if _ticks.is_empty():
		for i in 2:
			var sound := AudioStreamWAV.new()
			sound.format = AudioStreamWAV.FORMAT_16_BITS
			sound.mix_rate = 22050
			var data := PackedByteArray()
			data.resize(4200 if i==1 else 1850)
			for frame in data.size()>>1:
				var age := float(frame)/sound.mix_rate
				var pulse := exp(-age*109.0)
				var wave := sin(7038.0*age+2.6*sin(17276.0*age))*pulse
				if i==1:
					wave+=0.76*sin(1145.0*age)*exp(-age*43.0)
					if age>0.033:
						wave+=0.55*sin(8351.0*(age-0.033))*exp(-(age-0.033)*128.0)
				data.encode_s16(frame*2,roundi(wave*7300))
			sound.data = data
			_ticks.append(sound)
	volume_db = linear_to_db(_gain)
	stream = _ticks[int(engage)]
	play()
