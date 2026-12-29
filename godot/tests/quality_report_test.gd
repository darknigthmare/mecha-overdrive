extends SceneTree
const FrameStrip := preload("res://scripts/ui/frame_strip.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)

func _run() -> void:
	var app := MechaOverdriveApp.new()
	root.add_child(app)
	app.set_process(false)
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile.settings.large_text = true
	save.profile.settings.high_contrast = true
	save.profile.settings.reduced_motion = true
	app._show_main_menu()
	var menu := app._active_screen as MainMenuScreen
	var quality := app._render_quality
	quality.configure({"settings":{"render_quality":"balanced"}})
	menu._show("options")
	(menu._surface.get_node("FrameReport") as Button).pressed.emit()
	check(menu._page=="fluidity" and not menu._surface.has_node("ResetFrames"),"Empty report")
	menu._back()
	check(menu._page=="options" and menu._initial=="FrameReport","Back focus")
	for activity: String in quality.CONTEXTS:
		for i in 302: quality.sample(0.01,activity)
		for i in 24: quality.sample(0.05,activity)
		quality.sample(NAN,activity)
		quality.sample(0.9,activity)
		quality.sample(0.99,"")
		var info := quality.report(activity)
		var trace: PackedFloat32Array = info.trace
		check(info.frames==240 and info.median_ms==10.0 and info.p95_ms==50.0,"Quantiles")
		check(info.over_33==24,"Count slow frames after rollover")
		check(trace[0]==10 and trace[215]==10 and trace[216]==50 and trace[-1]==50,"Chronology")
		check(is_equal_approx(info.fps,1000.0/14.0) and info.low==1 and info.high==1,"Actual rate")
	quality.configure({"settings":{"render_quality":"auto"}})
	check(quality.report("walk").is_empty(),"Reset on mode switch")
	for activity: String in quality.CONTEXTS:
		for i in 102: quality.sample(0.05,activity)
	quality.sample(0.1,"")
	var info := quality.report("walk")
	check(info.high>=1 and info.low==0,"Mixed levels")
	var previous := quality._levels.duplicate()
	menu._show("fluidity")
	var strips := 0
	for child: Node in menu._surface.get_children():
		if child is FrameStrip: strips+=1
		if child is Label:
			var line := child as Label
			var width := line.get_theme_font("font").get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x
			check(width<=line.size.x+1,"Text clipped "+line.text)
	check(strips==6 and "inspection" in quality.CONTEXTS,"Six independent series")
	(menu._surface.get_node("ResetFrames") as Button).pressed.emit()
	check(quality._levels==previous and quality.report("walk").is_empty() and not menu._surface.has_node("ResetFrames"),"Reset leaves tier preferences")
	app.free()
	print("FLUIDITY | activity, 240 frames, order, P95, accessible display, reset | %d errors"%errors)
	quit(1 if errors else 0)
