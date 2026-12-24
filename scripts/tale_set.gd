class_name TaleSet
extends MomentSet
## The inside of Pip's head while Nanny Thrupp tells the story of King Mothrag (`room on tale`, mothrag_tale in
## lines/cutscenes.txt): a toy theatre with the Spool on it, the moth asleep in the middle of town, and a night sky of paper
## stars. What the player answers changes what is on the stage, so nothing here is what "really" happened: it is what Pip
## makes of what he's told. Freed with the scene like every MomentSet.
##
## room curtain 2            the curtain goes back over 2 s
## room king                 the King turns up at his throne
## room wake                 somebody drops a spoon, and the moth opens its wings
## room fly 9                round and up the city it goes, and every light it passes goes out
## room settle hero|villain  he sings it down; or it was his spoon, and one small light he missed brings it down
## room morning              the sun comes up on an empty city
## room folk asleep|us       where they went: the city glows from inside, or a line of little lights sets off over the hills
## room moth due|hill        where it is now: turning over in its sleep, or lain down round everybody and grown over

const DIR_MODELS := "res://assets/new_models/"
const CITY := Vector3(0, 0, -9.0)
const NEST := Vector3(0, 0, -2.6)
const THRONE := Vector3(-4.6, 0, -3.2)
const TABLE := Vector3(4.4, 0, -1.6)
const SPOON := Vector3(1.9, 0.12, -0.6)
const MOON := Vector3(-9.5, 11.5, -17.0)
const HOUSES := [[-5.6, -8.4, 2.6, 25.0], [5.6, -8.0, 2.8, -25.0], [-8.6, -5.6, 2.4, 45.0], [8.7, -5.2, 2.4, -45.0], [-9.4, -10.6, 3.0, 30.0],
		[9.6, -10.4, 3.1, -30.0], [-4.4, -13.0, 3.2, 10.0], [4.6, -13.0, 3.0, -10.0]]
const FOLK := [["squirrel", "nutley", 0.95, 3.0, -2.0, 60.0], ["frog", "spawnbury", 0.9, 5.7, -2.3, -70.0], ["squirrel", "pellicott", 1.0, 4.4, -3.1, 0.0],
		["frog", "croaksworth", 0.85, -2.3, -4.2, 30.0], ["squirrel", "twitch", 0.9, 2.1, -5.0, -20.0], ["frog", "", 0.8, -6.3, -4.4, 60.0]]
const WARM := Color(1.0, 0.8, 0.42)
const NIGHT := Color("1d2350")
const DAWN := Color("d98f6c")
const FLAP := "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float fold = 0.0;     // radians each wing is shut, forward
uniform float body = 0.1;     // half as wide as the body, in the model's units
uniform float lit = 1.0;
varying vec3 n;
void vertex() {
	float side = sign(VERTEX.x);
	float out_ = max(abs(VERTEX.x) - body, 0.0);
	float a = fold * smoothstep(0.0, body, out_);
	if (out_ > 0.0) {
		float z = VERTEX.z;
		VERTEX.x = side * (body + out_ * cos(a) - z * sin(a));
		VERTEX.z = z * cos(a) + out_ * sin(a);
		NORMAL = normalize(vec3(NORMAL.x * cos(a) - side * NORMAL.z * sin(a), NORMAL.y, NORMAL.z * cos(a) + side * NORMAL.x * sin(a)));
	}
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float l = dot(normalize(FRONT_FACING ? n : -n), normalize(vec3(-0.35, 0.7, 0.6)));
	float band = l > 0.25 ? 1.0 : (l > -0.2 ? 0.84 : 0.68);
	ALBEDO = texture(paint, UV).rgb * band * mix(vec3(0.34, 0.38, 0.72), vec3(1.0), lit);
}
"

static var _dot: GradientTexture2D

var _moth: Node3D
var _moth_mat: ShaderMaterial
var _fold := 1.25
var _flap := 0.0             # how hard it is beating
var _lights: Array[Dictionary] = []   # {"node", "at", "big", "out"}
var _folk: Array[KitCreature] = []
var _king: Node3D
var _king_wings: ShaderMaterial
var _drapes: Array[Node3D] = []
var _air: Environment
var _key_light: DirectionalLight3D
var _day := 0.0              # 0 night with the lamps lit, 1 morning
var _dark := 0.0             # 1 once every light is out
var _spoon: Node3D
var _moving: Array[Tween] = []   # whatever has hold of the moth
var _walkers: Array[Node3D] = []
var _hill: Node3D


func setup(cam: Camera3D, sun: Node3D, ground: float) -> void:
	backdrop = NIGHT
	ambient = Color(0.72, 0.72, 0.95)
	ambient_strength = 0.75
	super(cam, sun, ground)
	_air = cam.environment


func _ready() -> void:
	_set = Node3D.new()
	_stage()
	_sky()
	_town()
	var still := MeshInstance3D.new()
	still.mesh = KitForms.baked(_set)
	add_child(still)
	_set = null
	_key(Color(1.0, 0.95, 0.88), 0.75, Vector3(-46, -24, 0))
	_key_light = get_child(get_child_count() - 1) as DirectionalLight3D
	_moth = winged("story_moth", 3.0, 0.11)
	_moth_mat = _moth.get_meta("mat")
	_moth.position = NEST + Vector3(0, 0.35, 0)
	add_child(_moth)
	_curtain()


## A model whose wings can fold: `tall` high, foot on the origin, `body` the half width of what isn't wing.
static func winged(id: String, tall: float, body: float) -> Node3D:
	var hold := KitForms.model(DIR_MODELS + id + ".glb", tall)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = FLAP
	mat.set_shader_parameter("body", body)
	for mesh: MeshInstance3D in hold.find_children("*", "MeshInstance3D", true, false):
		var was := mesh.get_active_material(0) as BaseMaterial3D
		if was != null:
			mat.set_shader_parameter("paint", was.albedo_texture)
		mesh.set_surface_override_material(0, mat)
		mesh.extra_cull_margin = 4.0
	hold.set_meta("mat", mat)
	return hold


# --- Building ---------------------------------------------------------------------------------------------------

func _stage() -> void:
	var felt := KitForms.paint(Color("5c7f6a"), 0.0)
	KitForms.tube(_set, 34.0, 34.0, 0.2, felt, Vector3(0, -0.2, -6.0), Vector3.ZERO, 48)
	KitForms.tube(_set, 6.4, 6.4, 0.03, KitForms.paint(Color("d9b98a"), 0.0), Vector3(0, 0, -5.0), Vector3.ZERO, 40)
	# hills cut out of card, one row behind another
	for row in 3:
		var tone := Color("3f5f7d").lerp(Color("2a3768"), row / 2.0)
		for i in 7:
			var r := 5.5 + 2.0 * float((i * 5 + row * 3) % 4)
			var x := (i - 3) * 8.0 + row * 3.0
			KitForms.tube(_set, r, r, 0.12, KitForms.paint(tone, 0.03), Vector3(x, -1.5 + row * 1.1, -20.0 - row * 2.5), Vector3(PI / 2.0, 0, 0), 28)
	# where the moth sleeps: a coil of thread as big as a bed
	var wool: Array[Color] = [Color("e2a63c"), Color("d2932f")]
	for i in 17:
		var wide := 1.75 - 0.02 * i if i < 5 else 1.62 - (i - 5) * 0.13
		KitForms.ring(_set, maxf(wide - 0.16, 0.01), wide, KitForms.paint(wool[i % 2], 0.012), NEST + Vector3(0.03 * sin(i * 2.0), 0.08 + minf(i, 4) * 0.11, 0.03 * cos(i * 1.7)))


func _sky() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var string_ := KitForms.paint(Color("8f95c9"), 0.0)
	for i in 26:
		var at := Vector3(rng.randf_range(-21, 21), rng.randf_range(6.5, 14.0), rng.randf_range(-17.5, -14.0))
		if absf(at.x) < 4.0 and at.y < 11.5:
			continue
		_light_at(at, 0.95, Color(1.0, 0.93, 0.62))
		for k in 2:   # a paper star is two squares
			box(Vector3(0.34, 0.34, 0.05), KitForms.paint(Color("f6dd7c"), 0.0, 0.35), at - Vector3(0, 0.17, 0.05 * k)).rotation.z = k * PI / 4.0
		KitForms.tube(_set, 0.012, 0.012, 16.0 - at.y, string_, at, Vector3.ZERO, 4)
	KitForms.tube(_set, 1.7, 1.7, 0.1, KitForms.paint(Color("fbf0c4"), 0.04, 0.45), MOON, Vector3(PI / 2.0, 0, 0), 32)
	KitForms.tube(_set, 0.015, 0.015, 6.0, string_, Vector3(-9.5, 13.0, -17.0), Vector3.ZERO, 4)


func _town() -> void:
	_stand("spool_city", 8.4, CITY, 12.0)
	for i in HOUSES.size():
		var h: Array = HOUSES[i]
		_stand("spool_house", h[2], Vector3(h[0], 0, h[1]), h[3])
		_light_at(Vector3(h[0], float(h[2]) * 0.52, float(h[1]) + 0.75), 1.1, WARM)
	for i in 34:   # its windows, wound round it
		var a := i * 0.62
		var y := 0.9 + i * 0.2
		var at := CITY + Vector3(sin(a) * 2.35, y, cos(a) * 2.35)
		if cos(a) > -0.25:
			_light_at(at, 0.62, WARM)
	_stand("story_throne", 3.3, THRONE, 28.0)
	_stand("story_dinner", 1.0, TABLE, 0.0)
	_light_at(TABLE + Vector3(0, 1.05, 0), 1.2, WARM)
	for f: Array in FOLK:
		_folk.append(creature(f[0], f[1], f[2], Vector3(f[3], 0, f[4]), f[5], "idle_2"))


func _stand(id: String, tall: float, at: Vector3, yaw: float) -> void:
	var one := KitForms.model(DIR_MODELS + id + ".glb", tall, 0.02)
	one.position = at
	one.rotation.y = deg_to_rad(yaw)
	add_child(one)


## A red curtain in folds, each half as wide as the stage; `room curtain` draws it back.
func _curtain() -> void:
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		for i in 12:
			KitForms.tube(half, 0.62, 0.5, 15.0, KitForms.paint(Color("a8323c") if i % 2 == 0 else Color("8f2733"), 0.0), Vector3(side * (0.5 + i), 0, 0.12 * (i % 2)), Vector3.ZERO, 12)
		for i in 12:
			KitForms.ball(half, 0.62, KitForms.paint(Color("e0b04a"), 0.02), Vector3(side * (0.5 + i), 0.3, 0.1), Vector3(1, 0.45, 1))
		var one := MeshInstance3D.new()
		one.mesh = KitForms.baked(half)
		one.position = Vector3(0, 0, 4.5)
		add_child(one)
		_drapes.append(one)


## A soft warm light: a glow on a card that faces the camera. They are put out one at a time.
## One light with a soft edge, `big` metres across, that always faces the camera.
static func glow(big: float, colour: Color) -> MeshInstance3D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.9, 0.9, 0.9))   # added to the picture, so black is nothing
		g.set_color(1, Color(0, 0, 0))
		g.add_point(0.2, Color(0.75, 0.75, 0.75))
		g.add_point(0.34, Color(0.22, 0.22, 0.22))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _dot
	mat.albedo_color = colour
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	var card := QuadMesh.new()
	card.size = Vector2.ONE * big
	var node := MeshInstance3D.new()
	node.mesh = card
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _light_at(at: Vector3, big: float, colour: Color) -> void:
	var node := glow(big, colour)
	node.position = at
	add_child(node)
	_lights.append({"node": node, "at": at, "colour": colour, "out": false})


# --- What the story does ----------------------------------------------------------------------------------------

func effect(args: PackedStringArray, cast: Dictionary) -> void:
	var what := args[1] if args.size() > 1 else ""
	match args[0]:
		"curtain":
			var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			for i in 2:
				tw.tween_property(_drapes[i], "position:x", -11.5 if i == 0 else 11.5, maxf(float(what), 0.01))
			await tw.finished
		"king":
			_bring_king()
		"wake":
			await _wake()
		"fly":
			await _fly(maxf(float(what), 1.0))
		"settle":
			await _settle(what == "villain")
		"morning":
			await _morning()
		"folk":
			await _folk_went(what)
		"moth":
			await _moth_now(what)
		_:
			await super(args, cast)


## The throne's seat, and which way it faces.
func _seat(up: float, ahead: float) -> Vector3:
	return THRONE + Basis(Vector3.UP, deg_to_rad(28.0)) * Vector3(0, up, ahead)


func _bring_king() -> void:
	var kc := creature("king_frog", "", 1.7, _seat(0, 1.5), 28.0, "idle")
	var wings := winged("moth_wings", 1.5, 0.12)
	_king_wings = wings.get_meta("mat")
	wings.position = Vector3(0, 0.45, -0.32)
	kc.add_child(wings)
	_king = kc
	burst(kc.position + Vector3(0, 0.8, 0), Color("f6dd7c"), 30, 3.0, 0.05)


## A tween for the moth. It lets go of whatever had it before: a quick reader can be a step ahead of it.
func _move_moth() -> Tween:
	_let_go()
	_moving.append(create_tween())
	return _moving[-1]


func _let_go() -> void:
	for tw in _moving:
		tw.kill()
	_moving.clear()


## Asleep on its coil of thread, however far it had got.
func _asleep() -> void:
	_let_go()
	_moth.position = NEST + Vector3(0, 0.35, 0)
	_moth.rotation = Vector3.ZERO
	_fold = 1.25
	_flap = 0.0


func _wake() -> void:
	_spoon = Node3D.new()
	var steel := KitForms.paint(Color("d8dde6"), 0.02)
	KitForms.pill(_spoon, 0.06, 1.0, steel)
	KitForms.ball(_spoon, 0.2, steel, Vector3(0, -0.6, 0), Vector3(1, 1.35, 0.4))
	add_child(_spoon)
	var from := Vector3(1.9, 5.5, -0.4)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_spoon.position = from.lerp(SPOON, k * k)
		_spoon.rotation = Vector3(PI / 2.0 * k, 0, 9.0 * k), 0.0, 1.0, 0.8)
	await tw.finished
	play("knock.ogg", 0.0, 2.2)
	burst(SPOON, Color("f6dd7c"), 20, 3.0, 0.04)
	await get_tree().create_timer(0.9).timeout
	var up := _move_moth().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(self, "_fold", 0.0, 1.3)
	up.tween_property(_moth, "position:y", 1.0, 1.3)
	play("whoomph.ogg", -4.0, 0.7)
	for kc in _folk:
		kc.play_clip("alert")
		kc.rotation.y = atan2(NEST.x - kc.position.x, NEST.z - kc.position.z)
	await up.finished


func _fly(secs: float) -> void:
	_flap = 1.0
	_fold = 0.0
	var from := _moth.position
	var tw := _move_moth()
	tw.tween_method(func(k: float) -> void:
		var a := k * TAU * 2.25
		var wide := lerpf(3.0, 5.2, sin(k * PI))
		var ring := CITY + Vector3(sin(a) * wide, 1.0 + 9.5 * k, cos(a) * wide)
		_moth.position = from.lerp(ring, smoothstep(0.0, 0.12, k))
		_moth.rotation = Vector3(-0.5, sin(a) * 0.7, -cos(a) * 0.3)
		_dark = k
		for l in _lights:
			if not l["out"] and ((l["at"] as Vector3).distance_to(_moth.position) < 2.4 or (l["at"] as Vector3).y < 10.5 * k - 0.6 or k >= 0.97):
				_put_out(l), 0.0, 1.0, secs)
	var gone := create_tween()
	gone.tween_interval(secs * 0.4)
	gone.tween_callback(_send_home)
	_moving.append(gone)
	await get_tree().create_timer(secs).timeout   # not the tween's own end, which never comes if it is cut short


func _put_out(l: Dictionary) -> void:
	l["out"] = true
	var node: MeshInstance3D = l["node"]
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * 1.5, 0.08)
	tw.tween_property(node, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(node.hide)


func _all_out() -> void:
	for l in _lights:
		if not l["out"]:
			_put_out(l)


func _relight(l: Dictionary) -> void:
	l["out"] = false
	var node: MeshInstance3D = l["node"]
	node.show()
	node.create_tween().tween_property(node, "scale", Vector3.ONE, 0.5)


## Nobody saw them go, so nor does the camera.
func _send_home() -> void:
	for kc in _folk:
		kc.hide()
	if is_instance_valid(_king):
		_king.hide()


func _settle(villain: bool) -> void:
	var low := Vector3(0, 1.0, -2.6)
	_let_go()
	_send_home()
	_all_out()
	_dark = 1.0
	_fold = 0.0
	_moth.position = Vector3(0.6, 6.5, -2.8)
	if is_instance_valid(_king):
		_king.show()
		(_king as KitCreature).play_clip("scheme" if villain else "talk_big")
	if villain:   # the one light he missed, in the middle of the town
		_light_at(Vector3(1.4, 0.5, -0.4), 0.9, WARM)
	else:
		for i in 9:
			var note := Label3D.new()
			note.text = ["♪", "♫", "♩"][i % 3]
			note.font_size = 150
			note.pixel_size = 0.005
			note.modulate = Color(1.0, 0.9, 0.55, 0.0)
			note.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			note.position = THRONE + Vector3(0.8, 1.9, 0.9)
			add_child(note)
			var tw := note.create_tween()
			tw.tween_interval(i * 0.3)
			tw.tween_property(note, "modulate:a", 1.0, 0.2)
			tw.parallel().tween_property(note, "position", Vector3(sin(i * 2.1) * 0.9, 3.6 + (i % 3) * 0.5, -2.2), 2.2).set_trans(Tween.TRANS_SINE)
			tw.tween_property(note, "modulate:a", 0.0, 0.5)
	var down := _move_moth().set_parallel().set_trans(Tween.TRANS_SINE)
	down.tween_property(_moth, "position", low, 2.8)
	down.tween_property(_moth, "rotation", Vector3.ZERO, 2.8)
	down.tween_property(self, "_flap", 0.0, 2.8)
	down.chain().tween_property(self, "_fold", 1.25, 1.6)
	down.tween_property(_moth, "position:y", 0.35, 1.6)
	await get_tree().create_timer(4.4).timeout


func _morning() -> void:
	_asleep()
	_send_home()
	_all_out()
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_day", 1.0, 2.5)
	tw.tween_property(self, "_dark", 0.0, 2.5)
	await tw.finished


func _folk_went(where: String) -> void:
	create_tween().tween_property(self, "_day", 0.25, 1.5)
	if where == "asleep":   # the city glows from the inside, all the way up
		for l in _lights:
			var at: Vector3 = l["at"]
			if at.y < 9.0 and absf(at.x) < 3.0 and at.z < -6.0:
				var tw := create_tween()
				tw.tween_interval(at.y * 0.22)
				tw.tween_callback(_relight.bind(l))
		await get_tree().create_timer(2.2).timeout
		return
	for i in 11:
		var one := Node3D.new()
		add_child(one)
		_light_at(Vector3.ZERO, 0.6, WARM)
		var glow: Node3D = _lights[-1]["node"]
		glow.reparent(one, false)
		one.set_meta("i", i)
		one.set_meta("t", clock)
		_walkers.append(one)
	_walk_on()
	await get_tree().create_timer(1.0).timeout


func _moth_now(where: String) -> void:
	for one in _walkers:
		one.queue_free()
	_walkers.clear()
	_day = 0.0
	_asleep()
	if where == "hill":
		_day = 0.55
		_moth.hide()
		for l in _lights:   # lamps in every window again, tucked in round it
			if is_instance_valid(l["node"]) and l["out"]:
				_relight(l)
		_hill = KitForms.model(DIR_MODELS + "moth_hill.glb", 4.6)
		_hill.position = Vector3(0, -0.25, -2.4)
		add_child(_hill)
		await get_tree().create_timer(1.0).timeout
		return
	_dark = 1.0
	await get_tree().create_timer(1.4).timeout
	play("creak.ogg", 0.0, 0.6)   # it turns over
	var tw2 := create_tween().set_trans(Tween.TRANS_SINE)
	tw2.tween_property(self, "_fold", 0.75, 0.5)
	tw2.parallel().tween_property(_moth, "rotation:z", 0.16, 0.5)
	tw2.tween_interval(0.7)
	tw2.tween_property(self, "_fold", 1.25, 1.4)
	await tw2.finished


## Little lights in a line, off the front of the stage and over the edge of the story.
func _walk_on() -> void:
	for one in _walkers:
		var i: int = one.get_meta("i")
		var x := -5.0 + i * 0.95 + (clock - float(one.get_meta("t"))) * 0.7
		one.position = Vector3(x, 0.5 + 0.09 * absf(sin(clock * 5.0 + i * 1.3)), 0.8 + 0.25 * sin(i * 2.3))


# --- Every frame --------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	var beating := _flap * (0.35 + 0.55 * sin(clock * 9.0))
	var breath := 0.05 * sin(clock * 1.3) * (1.0 - _flap)
	_moth_mat.set_shader_parameter("fold", _fold + beating + breath)
	_moth_mat.set_shader_parameter("lit", lerpf(1.0, 0.45, _dark))
	if _king_wings != null:
		_king_wings.set_shader_parameter("fold", 0.35 + 0.3 * sin(clock * 5.0))
	if _air != null:
		var night := NIGHT.lerp(Color("090b1c"), _dark)
		_air.background_color = night.lerp(DAWN, _day)
		_air.ambient_light_energy = lerpf(lerpf(0.75, 0.28, _dark), 0.9, _day)
	if _key_light != null:
		_key_light.light_energy = lerpf(lerpf(0.75, 0.1, _dark), 1.0, _day)
	_walk_on()
	if _hill != null:
		_hill.scale = Vector3(1.0, 1.0 + 0.018 * sin(clock * 1.1), 1.0)
