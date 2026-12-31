class_name CompostShows
extends RefCounted
## Compost cloud never plays the same scene twice running (THE-390): five odd ones that take turns, every one of them seen before any
## comes round again, in this fight or the next. A new one is a function here and its name in ALL, and its props, if it has any, in PROPS.
## They are made of FartShows' own pieces (docs/recipes/road-fights.md, "Farts as a show").

const ALL: Array[String] = ["box", "brolly", "photo", "ballet", "book"]
const PROPS: Array[String] = ["box", "brolly", "tripod", "tutu"]
const HOME := TurnFight.PIP_AT

static var bag: Array[String] = []   ## the scenes still to come, the next one last
static var _last := ""

var _s: FartShows
var _f: TurnFight
var _stage: BattleStage
var _pose: PipFightPose
var _with: Tween             ## what keeps a prop on him


func _init(shows: FartShows, fight: TurnFight, stage: BattleStage, pose: PipFightPose) -> void:
	_s = shows
	_f = fight
	_stage = stage
	_pose = pose


## The next scene's name.
static func draw() -> String:
	if bag.is_empty():
		bag = ALL.duplicate()
		bag.shuffle()
		if bag[-1] == _last:
			bag.reverse()
	_last = bag.pop_back()
	return _last


func play(all: Array[BattleFoe], power: bool) -> String:
	_f._end_announce()
	var grade := ""
	var scene := draw()
	_f._talk.say(["compost " + scene], null, 1.0, true)
	match scene:
		"box":
			grade = await _box(all, power)
		"brolly":
			grade = await _brolly(all, power)
		"photo":
			grade = await _photo(all, power)
		"ballet":
			grade = await _ballet(all, power)
		_:
			grade = await _book(all, power)
	return grade


## Everything put away, however it ended.
func tidy() -> void:
	if _with != null:
		_with.kill()
	_stage.book.visible = false
	for id in PROPS:
		(_stage.props[id] as Node3D).visible = false


func _spot(mid: Vector2, ahead: float, out: float) -> Vector2:
	return _stage.px_of(_stage.by(mid, HOME, ahead, out, 0.0))


## Keeps `prop` `up` metres above his feet, turned the way he is.
func _keep(prop: Node3D, up: float) -> void:
	prop.visible = true
	if _with != null:
		_with.kill()
	_with = _f.create_tween()
	_with.tween_method(func(_k: float) -> void:
		prop.position = _s._pip_mid(up)
		var way := _f._pip_heading
		prop.rotation.y = lerp_angle(prop.rotation.y, atan2(way.x, way.y), 0.35), 0.0, 1.0, 60.0)


func _blast(mid: Vector2, grade: String, power: bool, up := 0.2, pitch := 0.5, nearer := 0.7) -> void:
	_s._let_go("compost", grade, power, _stage.on_ground(mid) + Vector3.UP * 0.5, 1.1, 1.3, up, pitch, nearer)


# --- The scenes ----------------------------------------------------------------------------------------------------------

## He sits down with a good book. The camera doesn't move. Nor, much, does he.
func _book(all: Array[BattleFoe], power: bool) -> String:
	var mid := _s._middle(all)
	var spot := _spot(mid, 2.1, 0.45)
	var fwd := (_stage.by(spot, HOME, 0.55, 0.85, 0.0) - _stage.on_ground(spot)).normalized()
	var from := _stage.on_ground(spot) + fwd * 2.9 + Vector3.UP * 0.55
	_stage.shot(from, _stage.on_ground(spot) + Vector3.UP * 0.45 - fwd * 0.4, 40.0)
	await _s._go(spot, 1.0, "walk")
	# Three-quarters on, so there is no missing that he has sat down.
	fwd = fwd.rotated(Vector3.UP, 0.75)
	_f._pip_heading = Vector2(fwd.x, fwd.z)
	_f._pip_live.rest = PipLive3D.Rest.SIT
	await _s._wait(0.8)
	_pose.hold = &"read"
	var book := _stage.book
	book.position = _stage.on_ground(spot) + fwd * 0.33 + Vector3.UP * 0.42
	book.rotation = Vector3(0.0, atan2(-fwd.x, -fwd.z), 0.0)
	book.rotate_object_local(Vector3.RIGHT, -0.3)
	book.visible = true
	_s._face(&"neutral", 2.0)
	await _s._wait(0.8)
	_pose.play(&"page")
	await _s._wait(0.6)
	_pose.hold = &"read_cocked"
	_s._face(&"cheeky", 1.4)
	var grade := await _s._tap(0.35)
	_blast(mid, grade, power)
	_s._face(&"neutral", 2.0)
	await _s._wait(0.5)
	_pose.hold = &"read"
	await _s._wait(0.35)
	_pose.play(&"page")   # not a flicker
	await _s._wait(0.55)
	_s.reaction_all(all)
	tidy()
	_pose.hold = &""
	_f._pip_live.rest = PipLive3D.Rest.STAND
	_s._off_home(0.9, "walk")
	_s._flat(grade, -0.3)
	return grade


## A cardboard box, minding its own business. It is nearer than it was.
func _box(all: Array[BattleFoe], power: bool) -> String:
	var mid := _s._middle(all)
	var box: Node3D = _stage.props["box"]
	var start := _spot(mid, 3.6, 0.35)
	var spot := _spot(mid, 1.9, 0.35)
	_f._pip_sprite.position = start   # the cut hides him getting in
	_f._pip_heading = _s._way(start, mid)
	_pose.hold = &"strain"
	_keep(box, 0.02)
	_stage.shot(_stage.by(spot, HOME, 1.0, 3.3, 0.35), _stage.by(spot, HOME, 0.6, 0.0, 0.5), 50.0)
	await _s._wait(0.7)
	for step in 3:   # up on its feet, along a bit, and down again
		_keep(box, 0.16)
		await _s._go(start.lerp(spot, (step + 1) / 3.0), 0.3, "run")
		_keep(box, 0.02)
		if step == 1:   # did anybody see that?
			for g in all:
				_f._float(_stage.seen(_s._chest(g) + Vector3.UP * _f._tall(g) * 0.8), "?", Color.WHITE, 80, true)
			await _s._wait(0.75)
		else:
			await _s._wait(0.22)
	_stage.shot(_stage.by(spot, HOME, 2.3, 1.5, 0.35), _stage.on_ground(spot) + Vector3.UP * 0.45, 44.0)
	_stage.shot(_stage.by(spot, HOME, 1.9, 1.25, 0.35), _stage.on_ground(spot) + Vector3.UP * 0.45, 42.0, 1.4)
	var grade := await _s._tap(0.4)
	_with.kill()
	_stage.shot(_stage.by(spot, HOME, 0.9, 3.7, 0.8), _stage.by(spot, mid, 0.6, 0.0, 0.65), 48.0)
	_blast(mid, grade, power, 0.3, 0.6)
	var high := 0.5 if grade == "miss" else 3.2
	var up := _f.create_tween().set_parallel()
	up.tween_property(box, "position:y", box.position.y + high, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(box, "rotation", Vector3(2.6, 1.0, 1.4), 0.8)
	_f._pip_heading = _s._way(mid, HOME)
	_pose.hold = &"stroll"   # what box?
	_s._face(&"blow", 1.6)
	await _s._wait(1.1)
	tidy()
	_s.reaction_all(all)
	_s._off_home(0.9, "walk")
	_s._flat(grade, -0.3)
	return grade


## Straight up, and gone. Nothing happens for a while. Then he comes down again under an umbrella.
func _brolly(all: Array[BattleFoe], power: bool) -> String:
	var mid := _s._middle(all)
	var brolly: Node3D = _stage.props["brolly"]
	var spot := _spot(mid, 1.7, 0.3)
	var ground := _stage.on_ground(spot)
	_stage.shot(_stage.by(HOME, mid, 1.4, 1.7, 0.2), _stage.by(HOME, mid, 0.9, 0.0, 0.5), 50.0)
	await _s._go(spot, 0.45, "run")
	_f._pip_heading = _s._way(mid, HOME)
	_pose.hold = &"strain"
	_s._face(&"angry", 3.0)
	_stage.shot(_stage.by(spot, HOME, 1.5, 1.5, 0.2), ground + Vector3.UP * 0.7, 50.0)
	_stage.shot(_stage.by(spot, HOME, 1.2, 1.2, 0.2), ground + Vector3.UP * 0.75, 48.0, 1.8)
	await _s._wait(0.35)
	var grade := await _s._tap()
	var wide := _stage.by(mid, HOME, 1.0, 4.4, 0.6)
	_stage.shot(wide, _stage.by(mid, HOME, 0.7, 0.0, 1.0), 52.0)
	_blast(mid, grade, power, 0.3, 0.45)
	var top := 0.7 if grade == "miss" else 5.0
	_pose.hold = &"handstand"
	var up := _f.create_tween()
	up.tween_method(func(k: float) -> void: _stage.lift(top * k, _f._pip_sprite), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await up.finished
	if grade == "miss":   # it wasn't enough for the umbrella
		var down := _f.create_tween()
		down.tween_method(func(k: float) -> void: _stage.lift(top * k, _f._pip_sprite), 1.0, 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await down.finished
		_pose.hold = &""
		_pose.play(&"reel")
		await _s._wait(0.6)
		_s.reaction_all(all)
		_s._off_home(0.7)
		_s._flat(grade, -0.3)
		return grade
	await _s._wait(0.5)
	for g in all:   # where did he go?
		_f._float(_stage.seen(_s._chest(g) + Vector3.UP * _f._tall(g) * 0.8), "?", Color.WHITE, 80, true)
	await _s._wait(0.6)
	_pose.hold = &"brolly"
	_s._face(&"happy", 3.0)
	_keep(brolly, 0.55)
	_stage.sway = 3.0
	var land := _spot(mid, 2.4, 0.35)
	var from := _spot(mid, 1.2, 0.35)
	var down := _f.create_tween()
	down.tween_method(func(k: float) -> void:
		_stage.lift(2.7 * (1.0 - k), _f._pip_sprite)
		_f._pip_sprite.position = from.lerp(land, k + 0.12 * sin(k * TAU * 1.5)), 0.0, 1.0, 1.7)
	await _s._wait(0.95)
	_f._fart_sound("miss", 1.0)   # and one for the landing
	await down.finished
	_stage.lift(0.0, _f._pip_sprite)
	await _s._wait(0.15)
	tidy()
	_pose.hold = &""
	_s.reaction_all(all)
	_s._off_home(0.9, "walk")
	_s._flat(grade, -0.3)
	return grade


## A nice photograph of everybody together, on the timer.
func _photo(all: Array[BattleFoe], power: bool) -> String:
	var mid := _s._middle(all)
	var tripod: Node3D = _stage.props["tripod"]
	var tall := 0.0
	for g in all:
		tall = maxf(tall, _f._tall(g))
	var beside := _spot(mid, 0.95 + tall * 0.3, 0.75)
	var lens := _stage.by(mid, HOME, 1.5, 3.3, 0.0)
	var behind := _stage.px_of(lens + (lens - _stage.on_ground(beside)).normalized() * -0.55)
	tripod.position = lens
	var to := _stage.on_ground(mid) - lens
	tripod.rotation = Vector3(0.0, atan2(to.x, to.z), 0.0)
	tripod.visible = true
	_f._pip_sprite.position = behind
	_f._pip_heading = _s._way(mid, behind)
	_pose.hold = &"read"   # his hands up at the buttons
	_stage.shot(_stage.by(mid, HOME, 3.6, 2.9, 0.8), lens + Vector3.UP * 0.6, 46.0)
	await _s._wait(0.85)
	_pose.hold = &""
	await _s._go(beside, 0.6, "run")
	# What the camera sees.
	tripod.visible = false
	var look := _stage.by(mid, HOME, 0.45, 0.0, 0.42)
	_stage.shot(lens + Vector3.UP * 0.75, look, 44.0)
	_stage.shot(lens.lerp(look, 0.16) + Vector3.UP * 0.65, look, 40.0, 1.8)
	var out := lens - _stage.on_ground(beside)
	_f._pip_heading = Vector2(out.x, out.z).normalized()
	_s._face(&"happy", 4.0)
	_pose.hold = &"cheese"
	await _s._wait(0.3)
	var grade := await _s._tap()
	_f._white()
	MenuSound.play(MenuSound.Kind.PICK)
	var frame := _print_of("Me and the lads" if all.size() > 1 else "Me and a friend")
	_blast(mid, grade, power, 0.35, 0.5, 0.2)
	_s._face(&"happy" if grade != "miss" else &"worried", 3.0)
	_s._flat(grade, -0.3)
	await _s._wait(1.5)
	frame.queue_free()
	_pose.hold = &""
	_s.reaction_all(all)
	_s._off_home(0.8)
	return grade


## The white edge of a photograph, with something written at the bottom.
func _print_of(words: String) -> Control:
	var frame := Control.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for edge: Rect2 in [Rect2(-300, -300, 2520, 430), Rect2(-300, 840, 2520, 600), Rect2(-300, 0, 540, 1080), Rect2(1680, 0, 540, 1080)]:
		var strip := ColorRect.new()
		strip.color = Color(0.97, 0.95, 0.9)
		strip.position = edge.position
		strip.size = edge.size
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(strip)
	var note := Label.new()
	note.text = words
	note.add_theme_font_override("font", UIStyle.sign_font("place"))
	note.add_theme_font_size_override("font_size", 84)
	note.add_theme_color_override("font_color", Color(0.16, 0.14, 0.3))
	note.position = Vector2(240, 870)
	note.size = Vector2(1440, 110)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(note)
	_f._ui.add_child(frame)
	return frame


## The dying swan, in a tutu. It isn't the swan that dies.
func _ballet(all: Array[BattleFoe], power: bool) -> String:
	var mid := _s._middle(all)
	var tutu: Node3D = _stage.props["tutu"]
	var start := _spot(mid, 3.5, 0.5)
	var spot := _spot(mid, 1.9, 0.3)
	_f._pip_sprite.position = start
	_keep(tutu, 0.36)
	_stage.shot(_stage.by(spot, HOME, 1.3, 3.4, 0.45), _stage.by(spot, HOME, 0.6, 0.0, 0.6), 50.0)
	_stage.shot(_stage.by(spot, HOME, 0.7, 2.9, 0.4), _stage.on_ground(spot) + Vector3.UP * 0.6, 46.0, 2.0)
	_s._face(&"happy", 4.0)
	_pose.hold = &"swan"
	await _s._go(start.lerp(spot, 0.45), 0.55, "creep")
	var live := _f._pip_live
	var speed := live.turn_speed
	live.turn_speed = 60.0
	_pose.hold = &"leap"   # over he goes
	_f._pip_heading = _s._way(start, mid)
	var leap := _f.create_tween()
	leap.tween_method(func(k: float) -> void:
		_f._pip_sprite.position = start.lerp(spot, 0.45 + 0.55 * k)
		_stage.lift(sin(k * PI) * 0.75, _f._pip_sprite), 0.0, 1.0, 0.7)
	await leap.finished
	_stage.lift(0.0, _f._pip_sprite)
	_pose.hold = &"swan"
	var from := _f._pip_heading.angle()
	var home_way := _s._way(mid, HOME).angle()
	var spin := _f.create_tween()
	spin.tween_method(func(a: float) -> void: _f._pip_heading = Vector2.from_angle(a), from, home_way + TAU * 3.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await spin.finished
	_pose.hold = &"curtsy"
	_stage.shot(_stage.by(spot, HOME, 2.0, 1.1, 0.35), _stage.on_ground(spot) + Vector3.UP * 0.55, 44.0)
	_stage.shot(_stage.by(spot, HOME, 1.6, 0.9, 0.35), _stage.on_ground(spot) + Vector3.UP * 0.55, 40.0, 1.5)
	var grade := await _s._tap()
	live.turn_speed = speed
	_blast(mid, grade, power, 0.42, 0.5, -0.5)
	await _s._wait(1.0)
	_s.reaction_all(all)
	_s._flat(grade, -0.3)
	_pose.hold = &"swan"
	_s._off_home(0.9, "creep")
	return grade


# --- The props -----------------------------------------------------------------------------------------------------------

## Made with the stage, and shown once while the murk is up (BattleStage.warm), so nothing is new in the middle of a fight.
static func make(id: String) -> Node3D:
	var it := Node3D.new()
	match id:
		"box":
			var card := Color(0.56, 0.4, 0.25)
			_block(it, _cube(Vector3(0.78, 0.82, 0.78)), card, Vector3(0.0, 0.41, 0.0))
			_block(it, _cube(Vector3(0.14, 0.012, 0.8)), Color(0.86, 0.74, 0.5), Vector3(0.0, 0.825, 0.0))
			for side in 2:
				_block(it, _cube(Vector3(0.79, 0.09, 0.012)), Color(0.12, 0.08, 0.06), Vector3(0.0, 0.52, 0.392 * (1 - side * 2)))
				var label := Label3D.new()   # it isn't
				label.text = "THIS WAY UP"
				label.font = UIStyle.sign_font("place")
				label.font_size = 64
				label.pixel_size = 0.0014
				label.modulate = Color(0.3, 0.12, 0.08)
				label.outline_size = 0
				label.position = Vector3(0.0, 0.26, 0.4 * (1 - side * 2))
				label.rotation = Vector3(0.0, PI * side, PI)
				it.add_child(label)
		"brolly":
			var top := CylinderMesh.new()
			top.top_radius = 0.02
			top.bottom_radius = 0.62
			top.height = 0.3
			top.radial_segments = 8
			top.rings = 1
			_block(it, top, Color(0.85, 0.2, 0.25), Vector3(0.0, 0.95, 0.0))
			_block(it, _rod(0.014, 0.95), Color(0.3, 0.2, 0.12), Vector3(0.0, 0.55, 0.0))
			_block(it, _rod(0.02, 0.1), Color(0.95, 0.8, 0.3), Vector3(0.0, 1.13, 0.0))
		"tripod":
			for i in 3:
				var leg := _block(it, _rod(0.016, 0.72), Color(0.35, 0.24, 0.15), Vector3.ZERO)
				leg.rotation = Vector3(0.3, TAU * i / 3.0, 0.0)
				leg.position = Vector3(sin(TAU * i / 3.0), 0.0, cos(TAU * i / 3.0)) * -0.11 + Vector3.UP * 0.34
			_block(it, _cube(Vector3(0.3, 0.22, 0.18)), Color(0.14, 0.12, 0.14), Vector3(0.0, 0.79, 0.0))
			var eye := _block(it, _rod(0.075, 0.12), Color(0.8, 0.65, 0.3), Vector3(0.0, 0.79, 0.14))
			eye.rotation.x = PI * 0.5
			_block(it, _cube(Vector3(0.1, 0.07, 0.08)), Color(0.95, 0.95, 0.9), Vector3(0.08, 0.93, 0.02))
		"tutu":
			for layer: Array in [[0.38, 0.0, Color(0.9, 0.28, 0.52)], [0.32, 0.04, Color(0.92, 0.42, 0.62)], [0.26, 0.075, Color(0.95, 0.56, 0.72)]]:
				var frill := CylinderMesh.new()
				frill.top_radius = 0.16
				frill.bottom_radius = layer[0]
				frill.height = 0.1
				frill.radial_segments = 14
				frill.rings = 1
				_block(it, frill, layer[2], Vector3(0.0, layer[1], 0.0))
	return it


static func _cube(size: Vector3) -> BoxMesh:
	var box := BoxMesh.new()
	box.size = size
	return box


static func _rod(wide: float, tall: float) -> CylinderMesh:
	var rod := CylinderMesh.new()
	rod.top_radius = wide
	rod.bottom_radius = wide
	rod.height = tall
	rod.radial_segments = 8
	rod.rings = 1
	return rod


static func _block(it: Node3D, mesh: PrimitiveMesh, colour: Color, at: Vector3) -> MeshInstance3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.9
	mesh.material = paint
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	it.add_child(mi)
	return mi
