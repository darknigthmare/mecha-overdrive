extends SceneTree

const Atlas := preload("res://scripts/visual/armor_atlas.gd")
const Residue := preload("res://scripts/mecha/armor_residue.gd")
const Walk := preload("res://scripts/ui/grid_walk.gd")
const Weather := preload("res://scripts/visual/weather_front.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _test() -> void:
	var paint := MaterialLibrary.enamel(Color.RED)
	_check(paint.normal_enabled and paint.normal_texture == Atlas.normal, "Dedicated normal map")
	_check(paint.ao_enabled and paint.ao_texture == Atlas.orm and paint.roughness_texture == Atlas.orm
		and paint.metallic_texture == Atlas.orm and paint.albedo_texture != Atlas.orm, "Packed ORM")
	_check(paint.roughness_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		and paint.metallic_texture_channel == BaseMaterial3D.TEXTURE_CHANNEL_BLUE, "Linear channels")
	_check(Atlas.orm.get_width() == 128 and Atlas.normal.get_height() == 128, "Shared 128² atlas")
	for tint: Color in [Color.BLACK, Color.WHITE, Color("ee351c"), Color("11b5eb")]:
		var enamel := MaterialLibrary.enamel(tint)
		_check(enamel.normal_texture == paint.normal_texture and enamel.ao_texture == paint.ao_texture
			and enamel.roughness == paint.roughness and enamel.metallic == paint.metallic, "Tint-independent relief")
	for chassis: Dictionary in GameDatabase.CHASSIS:
		for hero: bool in [true, false]:
			_machine(chassis, hero)
	_climate()
	_arrival()
	if failures == 0:
		print("ARMOR PASS • 10 chassis × 2 LOD, tangent frames, ORM, six finishes, deposits, replay, impact and wash")
	quit(1 if failures else 0)


func _machine(chassis: Dictionary, hero: bool) -> void:
	var finish := int(GameDatabase.CHASSIS.find(chassis)) % 6
	var model := MechaFactory.build(chassis, Color("ef7555"), hero, {"style":{"finish":finish,"number":54}})
	var rig := model.impact_rig
	var count := 0
	for part: Node in model.get_children():
		if not part.is_in_group("mecha_bodywork"):
			continue
		var shell := part as MeshInstance3D
		var skin := shell.material_override as ShaderMaterial
		if not skin or skin.shader != rig.SkinShader:
			continue
		count += 1
		var arrays := shell.mesh.surface_get_arrays(0)
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var complete := tangents.size() == normals.size() * 4
		for i in normals.size():
			if not complete: break
			var t := Vector3(tangents[4*i], tangents[4*i+1], tangents[4*i+2])
			complete = t.is_finite() and absf(t.length() - 1.0) < 0.02 and absf(t.dot(normals[i])) < 0.02
		_check(complete, String(chassis.id) + " tangent frame " + String(shell.name))
		_check(skin.get_shader_parameter("orm") == Atlas.orm and skin.get_shader_parameter("engraving") == Atlas.normal, "Mapped shell")
		_check(skin.get_shader_parameter("detailed") == hero, "Parallax tier")
		if finish > 0:
			_check(skin.get_shader_parameter("finish") == finish, "Selected finish")
	_check(count > 0, String(chassis.id) + " printed coat")
	var coat: ShaderMaterial = rig._prints.values()[0]
	var layers := rig.residue
	if chassis.id == "biped":
		var boot := false
		var shoulder := false
		for plate: ShaderMaterial in layers._coats:
			boot = boot or float(plate.get_shader_parameter("level")) < 0.1
			shoulder = shoulder or float(plate.get_shader_parameter("level")) > 0.7
		_check(boot and shoulder, "Ankle and shoulder levels are distinct")
	for i in 180:
		layers.advance(1.0/60, "dunes", 1, 0, 1, 0, 1, 0, 0, false, i/60.0)
	var end := layers.snapshot()
	layers.seek(0)
	var start: Vector4 = coat.get_shader_parameter("film")
	layers.seek(3.0)
	var last: Vector4 = coat.get_shader_parameter("film")
	_check(last.y > start.y + 0.3 and end == layers.snapshot(), "Replay is non-destructive")
	model.set_drive_condition(Vector2(0.65, 0), Vector2(0.8, 0))
	model._process(0.1)
	var impact: ShaderMaterial = rig.sides[0].plates[0].surface
	_check(impact.get_shader_parameter("film") == last, "Fold retains deposits")
	var damage: Vector3 = impact.get_shader_parameter("condition")
	_check(not layers.rinse(0.0, false) and layers.snapshot() == end, "Paused wash holds its progress")
	layers.rinse(0.0, true)
	_check(impact.get_shader_parameter("film") == Vector4.ZERO and damage == impact.get_shader_parameter("condition"), "Wash preserves damage")
	model.free()


func _climate() -> void:
	var flying := Residue.new()
	var snow := Residue.new()
	var brine := Residue.new()
	var dirt := Residue.new()
	var ash := Residue.new()
	for i in 150:
		flying.advance(0.05, "dunes", 0, 0, 1, 0, 1, 2)
		snow.advance(0.05, "glacier", 1, 0.35, 1, 0, 1)
		brine.advance(0.05, "tempest", 0, 0.65, 1, 0, 1, 0, 0, true)
		dirt.advance(0.05, "dunes", 0, 0, 1, 0, 1)
		ash.advance(0.05, "caldera", 1, 0, 1, 0, 1)
	_check(flying.film.y == 0.0 and dirt.film.y > 0.6 and dirt.exposure.x > flying.exposure.x, "Lift, spray and loose soil")
	_check(snow.film.z > 0.5 and brine.film.w > 0.5 and ash.exposure.z > 0.3, "Snow, salt, ash")
	var hot := Residue.new()
	var cold := Residue.new()
	hot.restore(brine.snapshot())
	cold.restore(brine.snapshot())
	for i in 100:
		dirt.advance(0.05, "canopy", 1, 1, 1, 0, 0, 0, 1)
		hot.advance(0.05, "orbital", 0, 0, 0, 1, 0)
		cold.advance(0.05, "orbital", 0, 0, 0, 0, 0)
	_check(dirt.film.y < 0.01 and dirt.film.x > 0.9, "Ford rinses dirt")
	_check(hot.film.x < cold.film.x and hot.film.w == cold.film.w, "Heat evaporates water, leaves salt")


func _arrival() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	var before := save.profile.duplicate(true)
	var id := String(save.profile.selected_chassis)
	var race := RaceController.new()
	root.add_child(race)
	race.set_process(false)
	race._config = {"track_id":"dunes", "mode":"quick", "category_chassis_id":id, "racer_count":1}
	race._build_track()
	race._build_racers()
	race._weather = Weather.new("dunes", "quick", false)
	race._weather.advance(8.0)
	for i in 90:
		race._soil_armor(race._player as RacerState, 0.05, {})
	var home := Walk.new()
	home.phase = Walk.Phase.INBOUND
	home.damage = {"craft":id, "track":"dunes", "hull":0.45, "left":0.4, "right":0.25}
	home.config = {"roster":[{"grid_slot":0}]}
	home.road_film = race.finish_residue()
	race.free()
	root.add_child(home)
	home.set_process(false)
	var residue := home.garage.vehicle.impact_rig.residue
	_check(residue.film.y > 0.25, "Arrival retains road film")
	home.act()
	for i in 160:
		home.advance(0.1, Vector2.ZERO)
		if home.phase == Walk.Phase.BOX: break
	_check(home.phase == Walk.Phase.BOX and home.garage.repair != null, "Wash begins at box")
	home.advance(0.4, Vector2.ZERO)
	_check(residue.exposure.w > 0 and residue.exposure.w < 1, "Progressive rinse")
	for i in 30:
		home.advance(0.1, Vector2.ZERO)
	_check(residue.film == Vector4.ZERO and home.road_film.is_empty(), "Clean finish")
	_check(before == save.profile, "Profile and credits unchanged")
	home.free()
