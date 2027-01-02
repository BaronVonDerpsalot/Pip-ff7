class_name ReachHelping
extends HelpingQuest
## In trouble in Croaksworth's Reach (THE-495): Tibbs, a footman who was told to hold something, and Desmond, who broke one of the golden frogs on the Causeway and has
## been standing in for it. Their words: lines/helping/reach.txt.

const KEPT: Array[String] = ["lifted", "head", "mended"]
const TIBBS := {"creature": "frog_slim_gent_bright", "height": 1.15}
const DESMOND := {"creature": "frog_gent_bright", "height": 1.0, "rich": 1.0}
const TIBBS_AT := Vector2(306, 122.5)
const STATUE := Vector2(226, 136.05)      ## the one he leaned on: reach.gd leaves its place empty,
const DESMOND_AT := Vector2(228.7, 135.2) ## and has the water come out of him instead
const HEAD_AT := Vector2(203, 146)        ## on Flooded Lane, which is under water but for low tide
const NECK := 1.68                        ## metres up the statue where it broke
const PAYS := {"tibbs": 10, "desmond": 25}
const SILVER := Color("dfe5ea")
const GOLD := Color("e9b63c")

var lifted := false                       ## Tibbs has nothing to hold
var head := false                         ## Pip has the statue's head,
var mended := false                       ## and has put it back, backwards
var _tray: Node3D
var _lid: Node3D
var _gherkin: Node3D
var _stump: Node3D
var _head: Node3D


func cast() -> Dictionary:
	return {"tibbs": [TIBBS, TIBBS_AT, TIBBS_AT + Vector2(-1.5, 5)], "desmond": [DESMOND, DESMOND_AT, DESMOND_AT + Vector2(0, -5)]}


func people() -> Dictionary:
	return {"tibbs": "Tibbs", "desmond": "Desmond"}


func set_up() -> void:
	hold("tibbs", Vector3(0.2, 0.62, 0.34), Vector3(-0.2, 0.62, 0.34))
	_lay_tray()
	_break_statue()
	_paint_gold(body("desmond"))
	folk.trouble.add("tibbs", "rh_tibbs_shouts", heard.bind("rh_tibbs"), func() -> bool: return lifted, "", false)
	folk.trouble.add("desmond", "rh_desmond_shouts", heard.bind("rh_desmond"), func() -> bool: return mended, "reach_head", false)


func show_all() -> void:
	_lid.visible = not lifted
	_gherkin.visible = false
	_set_tray()
	_set_head()


## On his hands; or on the grass beside him.
func _set_tray() -> void:
	var b := body("tibbs")
	_tray.transform = Transform3D(Basis.IDENTITY, Vector3(0.85, 0.04, 0.1)) if lifted else Transform3D(Basis.IDENTITY, Vector3(0, 0.66, 0.42) * b.height)


func _set_head() -> void:
	var foot := _stump.position
	_head.visible = not head or mended
	_head.position = foot if mended else on(HEAD_AT) + Vector3(0, -NECK + 0.12, 0)
	_head.rotation = Vector3(0, PI * 2.0 if mended else 0.9, 0 if mended else 0.22)


func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("rh_desmond") and not mended:
		if head:
			out.append({"at": folk.who("desmond")["pos"], "id": "desmond", "quest": "reach_head", "kind": "talk"})
		else:
			out.append({"at": on(HEAD_AT), "id": "head", "quest": "reach_head", "kind": "item", "lift": 1.5})
	return out


func things() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("rh_desmond") and not head:
		out.append({"id": "head", "at": on(HEAD_AT), "say": "pick up the head", "far": 1.8})
	return out


func use(id: String) -> void:
	if id != "head" or head:
		return
	begin_scene()
	folk._turn_pip(on(HEAD_AT))
	if not folk.quick:
		folk.look_between(pip().position, on(HEAD_AT), 1.0)
	await folk.play("rh_head_found")
	head = true
	_set_head()
	sound("pop", on(HEAD_AT))
	end_scene()
	town.call("say", "A golden head.")


func talk(id: String) -> void:
	match id:
		"tibbs":
			if lifted:
				await folk.play(folk.next_talk("rh_tibbs_ok"))
				return
			_by_tibbs()
			if not heard("rh_tibbs"):
				await folk.play("rh_tibbs")
			await _lift()
		"desmond":
			if mended:
				await folk.play(folk.next_talk("rh_desmond_ok"))
			elif head:
				await _mend()
			else:
				_by_desmond()
				await folk.play("rh_desmond" if not heard("rh_desmond") else "rh_desmond_again")
				QuestLog.start("reach_head")


func _by_tibbs() -> void:
	frame(TIBBS_AT + Vector2(-1.15, 1.25), on(TIBBS_AT), Vector3(2.1, 1.75, 4.0), Vector3(-0.35, 0.72, 0.5))


func _by_desmond() -> void:
	frame(DESMOND_AT + Vector2(1.5, -1.5), on(DESMOND_AT), Vector3(-0.6, 1.9, -6.0), Vector3(-0.9, 0.75, 0))
	folk.firefly_at = on(DESMOND_AT) + Vector3(2.4, 1.5, -1.0)


func _lift() -> void:
	busy = true
	await folk.play("rh_tibbs_lid", func(_i: int, text: String) -> void:
		if text.begins_with("(Pip lifts"):
			_gherkin.visible = true
			sound("ting", on(TIBBS_AT))
			var go := create_tween()
			go.tween_property(_lid, "position", _lid.position + Vector3(-0.5, 0.42, 0.1), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif text.begins_with("(Now there's no"):
			_gherkin.visible = false
			sound("pop", on(TIBBS_AT), 0.0, 0.7)
		elif text.begins_with("(He puts the tray"):
			_lid.visible = false
			lifted = true
			_set_tray()
			sound("slam", on(TIBBS_AT), -10.0, 1.6))
	lifted = true
	show_all()
	give("silver_lid")
	await folk.play("rh_tibbs_hat")
	busy = false
	folk.paid(PAYS["tibbs"])
	keep()


func _mend() -> void:
	busy = true
	_by_desmond()
	await folk.play("rh_desmond_head", func(_i: int, text: String) -> void:
		if text.begins_with("(Pip puts"):
			mended = true
			_set_head()
			sound("slam", _stump.position, -6.0, 1.3)
		elif text.begins_with("Here. It came"):
			give("gold_bow"))
	mended = true
	_set_head()
	give("gold_bow")
	busy = false
	folk.paid(PAYS["desmond"])
	keep()


func acts() -> Array[String]:
	return ["tibbs", "desmond", "head"]


# --- Things made by script ---------------------------------------------------------------------------------------------------------------

func _lay_tray() -> void:
	_tray = Node3D.new()
	body("tibbs").add_child(_tray)
	folk._pole(0.36, 0.40, 0.03, SILVER, Vector3.ZERO, Vector3.ZERO, _tray)
	_lid = Node3D.new()
	_lid.position = Vector3(0, 0.02, 0)
	_tray.add_child(_lid)
	var dome := SphereMesh.new()
	dome.radius = 0.29
	dome.height = 0.29
	dome.is_hemisphere = true
	dome.radial_segments = 18
	dome.rings = 6
	folk._thing(dome, SILVER, Vector3.ZERO, Vector3.ZERO, _lid)
	folk._pole(0.05, 0.06, 0.07, GOLD, Vector3(0, 0.31, 0), Vector3.ZERO, _lid)
	_gherkin = Node3D.new()
	_gherkin.position = Vector3(0, 0.07, 0)
	_tray.add_child(_gherkin)
	var green := CapsuleMesh.new()
	green.radius = 0.06
	green.height = 0.32
	green.radial_segments = 10
	folk._thing(green, Color("6f9a3c"), Vector3.ZERO, Vector3(0, 0.5, PI * 0.5), _gherkin)


## His own paint, all gold: only how light or dark it was is left.
static func _paint_gold(b: KitCreature) -> void:
	for mat: ShaderMaterial in b._body_mats:
		var tex := mat.get_shader_parameter("base_tex") as Texture2D
		var im: Image = tex.get_image() if tex != null else null
		if im == null:
			continue
		if im.is_compressed():
			im.decompress()
		im.clear_mipmaps()
		im.resize(256, 256, Image.INTERPOLATE_BILINEAR)
		im.convert(Image.FORMAT_RGB8)
		for y in 256:
			for x in 256:
				im.set_pixel(x, y, Color("5a3708").lerp(Color("ffd957"), clampf(im.get_pixel(x, y).get_luminance() * 1.5 + 0.12, 0.0, 1.0)))
		mat.set_shader_parameter("base_tex", ImageTexture.create_from_image(im))


## One of the Causeway's own golden frogs in two pieces, cut through the neck.
func _break_statue() -> void:
	var kit: PlankHouses = town.get("_houses")
	var y := ground.stand(Vector2(STATUE.x, STATUE.y - 1.2))
	var whole := kit.stand("spitter", "swan", Vector3(STATUE.x, y - 0.1, STATUE.y), PI, 1.15)
	_stump = Node3D.new()
	_head = Node3D.new()
	for part: Node3D in [_stump, _head]:
		part.position = whole.position
		part.rotation = whole.rotation
		add_child(part)
	for c in whole.get_children():
		var was := c as MeshInstance3D
		if was == null or was.mesh == null or was.mesh.get_surface_count() == 0 or not was.visible:
			continue
		for up in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = _half(was.mesh, NECK / 1.15, up == 1)
			mi.material_override = was.material_override
			mi.scale = Vector3.ONE * 1.15
			mi.cast_shadow = was.cast_shadow
			(_head if up == 1 else _stump).add_child(mi)
	whole.free()
	folk._pole(0.2, 0.2, 0.04, Color("f4e6b4"), Vector3(0, NECK - 0.05, 0.05), Vector3.ZERO, _stump)


## What of a mesh is over `y`, or what is under it.
static func _half(mesh: Mesh, y: float, over: bool) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var was: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var idx := PackedInt32Array()
		for i in range(0, was.size(), 3):
			if ((v[was[i]].y + v[was[i + 1]].y + v[was[i + 2]].y) / 3.0 > y) == over:
				idx.append_array([was[i], was[i + 1], was[i + 2]])
		if idx.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	return out


# --- Checking it --------------------------------------------------------------------------------------------------------------------------

func check_all(ok: Callable) -> void:
	var who := await by(TIBBS_AT + Vector2(-1.15, 1.25))
	ok.call(who == "tibbs", "he can talk to Tibbs: %s" % who)
	var had := GameState.pebbles
	await folk.talk(folk.who("tibbs"))
	ok.call(lifted and PipWear.on("head") == "silver_lid" and GameState.pebbles - had == PAYS["tibbs"], "Tibbs has nothing to hold")
	await small_talk("tibbs")
	who = await by(DESMOND_AT + Vector2(-0.4, -1.9))
	ok.call(who == "desmond", "he can talk to Desmond: %s" % who)
	await folk.talk(folk.who("desmond"))
	await folk.talk(folk.who("desmond"))
	ok.call(QuestLog.is_active("reach_head") and targets()[0]["id"] == "head", "who needs a head")
	town.call("set_tide", "low", true)
	await get_tree().physics_frame
	town.call("put_pip", HEAD_AT + Vector2(0.6, 1.0))
	ok.call(ground.can_walk(HEAD_AT + Vector2(0.6, 1.0)) and near(pip().position) == "head", "it is there to be picked up at low tide")
	await use("head")
	ok.call(head and targets()[0]["id"] == "desmond", "and he has it")
	await folk.talk(folk.who("desmond"))
	ok.call(mended and PipWear.on("neck") == "gold_bow", "it's on backwards")
	await small_talk("desmond")
