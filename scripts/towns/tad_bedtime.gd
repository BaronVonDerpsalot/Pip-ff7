class_name TadBedtime
extends CanvasLayer
## Pip gets his bed (THE-362; lines/tad.txt, dv_tad_bed): inside Tad's boat at night, one lamp, and everything done where it can be seen. The sheet
## comes off, Pip walks round it and pats the pillow, and lies down on the floor beside it. Tad puts the blanket over him, turns the lamp down and
## sits in his chair. A small world of its own (a SubViewport), as KartGarage is: add it, await `happens`, free it.
## Pip never sleeps: he rests his eyes, leaf up.

const NIGHT := Color(0.60, 0.60, 0.80)        ## over people, who are painted without light
const LAMP := Color(1.0, 0.70, 0.36)
const ROUND: Array[Vector3] = [Vector3(-2.35, 0, -3.05), Vector3(-2.75, 0, -3.2), Vector3(-2.75, 0, -4.1), Vector3(-2.8, 0, -5.15), Vector3(-3.45, 0, -5.35)]
const PILLOW := Vector3(-2.86, 0, -4.62)      ## where he stands to pat it
const HUSH := {"*": 0.05}

var home := TadHome.new()
var tad := Tad.new()
var pip := Node3D.new()
var firefly := Firefly3D.new()
var _anim: AnimationPlayer
var _face: PipFace
var _rest: PipRester
var _cam := Camera3D.new()
var _day: TadDay
var _was_off := false
var _hushed := false
var _mats: Array[ShaderMaterial] = []
var _by := Vector3(-0.7, 1.35, -0.5)             ## where Firefly keeps, from Pip
var _steps := {}                               ## who -> the walk they are on
var _over: Node3D                              ## the blanket, once it is on Pip
const SMALL_FIREFLY := 0.6


func _init() -> void:
	name = "TadBedtime"
	layer = 40


func _ready() -> void:
	_was_off = get_viewport().disable_3d
	get_viewport().disable_3d = true
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var sub := SubViewport.new()
	sub.own_world_3d = true
	sub.handle_input_locally = false
	sub.msaa_3d = get_viewport().msaa_3d
	sub.screen_space_aa = get_viewport().screen_space_aa
	holder.add_child(sub)
	sub.add_child(home)
	home.make_bed(TadHome.Bed.SHEET)
	home.night(true)
	_cam.fov = 44.0
	sub.add_child(_cam)
	_cam.make_current()
	sub.add_child(tad)
	tad.position = Vector3(-2.3, 0, -5.0)
	tad.rotation.y = 0.75
	sub.add_child(pip)
	pip.scale = Vector3.ONE * KartPip.SIZE
	pip.position = Vector3(-2.15, 0, -2.75)
	pip.rotation.y = -2.3
	var model := PipLive3D.MODEL.instantiate() as Node3D
	pip.add_child(model)
	model.position.y = -0.12
	var dresser := PipLive3D.new()
	dresser._dress(model)
	_mats.append_array(dresser._toon_mats)
	dresser.free()
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	_face = PipFace.wake(model)
	_face.fidgets = false
	_rest = PipRester.give(model)
	_anim.play("pip_idle")
	sub.add_child(firefly)
	firefly.scale = Vector3.ONE * SMALL_FIREFLY   # at her full size her wings fill a small room (the user, 2027-01-01)
	firefly.jump_to(pip.position + _by)
	firefly.stay = true   # herself, not a spark: a small room can't take her brightest
	firefly.settle()
	_mats.append_array(tad._body_mats)
	for m in _mats:
		m.set_shader_parameter("ambient_tint", NIGHT)
		m.set_shader_parameter("ambient_mix", 1.0)
	_on_both()


func _exit_tree() -> void:
	get_viewport().disable_3d = _was_off


func _process(delta: float) -> void:
	firefly.fly_to(pip.position + _by, delta, 3.0)
	var at := TadHome.LAMP_AT + Vector3(0.12, 0.35, 0)
	var glow := LAMP * (0.62 * home.lamp)
	for m in _mats:
		m.set_shader_parameter("point_count", 1)
		m.set_shader_parameter("point_pos", [Vector4(at.x, at.y, at.z, 6.0)])
		m.set_shader_parameter("point_col", [Vector4(glow.r, glow.g, glow.b, 1.0)])
	if _hushed and Music.current() != null:
		Music.current().shape("yours", HUSH, "now", 3.0)


func _shot(eye: Vector3, at: Vector3) -> void:
	_cam.look_at_from_position(eye, at + Vector3.DOWN * eye.distance_to(at) * 0.10)   # clear of the words


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _turn(who: Node3D, to: Vector3, secs := 0.4) -> void:
	var turn := atan2(to.x - who.position.x, to.z - who.position.z)
	who.create_tween().tween_property(who, "rotation:y", who.rotation.y + angle_difference(who.rotation.y, turn), secs).set_trans(Tween.TRANS_SINE)


## On foot through `along`, at `speed` metres a second.
func _walk(who: Node3D, along: Array[Vector3], speed: float) -> void:
	if who == pip:
		var gait := PipLoops.gait(speed / KartPip.SIZE, false)
		_anim.play(gait[0])
		_anim.speed_scale = gait[1]
	else:
		tad.play_clip("walk", speed / TownCrowd.WALK)
	for p in along:
		var far := who.position.distance_to(p)
		if far < 0.02:
			continue
		_turn(who, p, 0.25)
		var t := who.create_tween()
		_steps[who] = t
		t.tween_property(who, "position", p, far / speed)
		await t.finished
	if who == pip:
		_anim.play("pip_idle")
		_anim.speed_scale = 1.0
	else:
		tad.play_clip("idle")


## All of it, up to Tad in his chair.
func happens(day: TadDay) -> void:
	_day = day
	await _wait(0.6)
	await _day._say("dv_tad_bed", _act, func(box: DialogueBox) -> void:
		box.line_shown.connect(func(i: int) -> void:
			if box.speaker_at(i) == "Tad":
				tad.play_clip("talk")
			elif box.speaker_at(i) != "":
				tad.play_clip("idle"))
		box.beats[box.line_with("To keep.")] = _takes_a_moment
		box.beats[box.line_with("(Tad doesn't say")] = _looks_on
		box.beats[box.line_with("(He turns the lamp")] = _linger.bind(1.6))
	tad.look(Vector3.ZERO, 0.3)
	# the lamp is down, and nobody says anything
	_shot(Vector3(-0.6, 1.3, -3.98), Vector3(-3.15, 0.98, -2.55))
	var before := TadHome.CHAIR_AT + Basis(Vector3.UP, TadHome.CHAIR_TURN) * Vector3(0, 0, 0.62)
	await _walk(tad, [Vector3(before.x, 0, before.z)], 0.9)
	_turn(tad, tad.position + Basis(Vector3.UP, TadHome.CHAIR_TURN) * Vector3.BACK, 0.7)
	await _wait(0.8)
	await tad.sit_down(home.chair_seat(), Tad.Seat.CHAIR)
	tad.look_at_spot(pip.global_position + Vector3(0, 0.25, 0), 1.2)
	if not await _linger(2.4):
		return
	# and the last of it is his: he watches the leaf go up and down
	var face := tad.position + Vector3(0, 0.62, 0)
	var way := Vector3(sin(tad.rotation.y - 0.5), 0.02, cos(tad.rotation.y - 0.5))
	_by = Vector3(0.55, 0.5, -0.7)   # out of the picture
	firefly.jump_to(pip.position + _by)
	_shot(face + way * 2.0, face)
	if not await _linger(1.4, 0.05):
		return
	tad.sigh()
	_day._breath_out()
	if await _linger(3.2, 0.08):
		tad.look_at_spot(pip.global_position + Vector3(0, 0.25, 0), 1.0)
		await _linger(2.2, 0.04)


## Nobody speaks, and the camera comes in a little. False if Talk was pressed.
func _linger(secs: float, push := 0.06) -> bool:
	var from := _cam.position
	var to := from - _cam.basis.z * push * 2.0
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		t += get_process_delta_time()
		if t > TadDay.BEFORE_TALK and Input.is_action_just_pressed("talk"):
			return false
		_cam.position = from.lerp(to, smoothstep(0.0, 1.0, t / secs))
	return true


## "To KEEP?" It takes him a little while to answer.
func _takes_a_moment() -> void:
	tad.play_clip("idle")
	_on_tad(0.1, 1.6)
	tad.look_at_spot(pip.global_position + Vector3(0, 0.8, 0), 0.7)
	if await _linger(1.5):
		tad.gulp()
		await _linger(1.6)


## Pip is on the floor, beside a bed. Tad looks at the one, and then at the other.
func _looks_on() -> void:
	_down_now()
	tad.play_clip("idle")
	tad.rotation.y = atan2(TadHome.FLOOR_SPOT.x - tad.position.x, TadHome.FLOOR_SPOT.z - tad.position.z)
	_on_tad(0.35, 1.9)
	tad.look_at_spot(TadHome.BED_AT + Vector3(0, 0.3, 0), 0.9)
	if not await _linger(1.7):
		return
	tad.blink()
	tad.look_at_spot(pip.global_position + Vector3(0, 0.2, 0), 1.0)
	if not await _linger(1.5):
		return
	tad.sigh()
	_day._breath_out()
	await _linger(3.0)


func _on_pip(turn := 0.4, far := 1.7) -> void:
	var mid := pip.position + Vector3(0, 0.82, 0)
	_shot(mid + Vector3(sin(pip.rotation.y + turn), 0.06, cos(pip.rotation.y + turn)) * far, mid)


func _on_tad(turn := 0.35, far := 2.1) -> void:
	var mid := tad.position + Vector3(0, 1.45, 0)
	_shot(mid + Vector3(sin(tad.rotation.y + turn), -0.04, cos(tad.rotation.y + turn)) * far, mid)


func _on_both() -> void:
	_shot(Vector3(0.0, 1.7, -3.2), Vector3(-3.0, 0.8, -4.0))


## What happens on each line. Whoever was still walking stops: the words were read faster than they walk.
func _act(text: String) -> void:
	for who: Node3D in _steps:
		(_steps[who] as Tween).kill()
	_steps.clear()
	if text.begins_with("Here she is"):
		_on_tad()
	elif text.begins_with("(He pulls off"):
		_on_both()
		_sheet_off()
	elif text.begins_with("That's not a shelf"):
		_turn(pip, TadHome.BED_AT)
		_on_pip(0.5)
	elif text.begins_with("It got away"):
		_on_tad(0.3)
	elif text.begins_with("Whose is it"):
		_turn(pip, tad.position)
		_on_pip(0.6)
	elif text == "Yours.":
		_hushed = true
		_on_tad(0.2, 1.8)
	elif text.begins_with("To KEEP"):
		_on_pip(0.45, 1.4)
	elif text == "To keep.":
		_on_tad(0.1, 1.6)
	elif text.begins_with("(Pip walks all"):
		_goes_round()
	elif text.begins_with("(Then he lies"):
		_lies_down()
	elif text.begins_with("(Tad doesn't say"):
		_blanket_over()
	elif text.begins_with("(He turns the lamp"):
		_lamp_down()


## He takes hold of the near edge and goes backwards with it. It slides off, and he drops it.
func _sheet_off() -> void:
	home.make_bed(TadHome.Bed.MADE)
	var sheet := DustCloth.new()
	sheet.material_override = TadKit._paint
	home._bed.add_child(sheet)
	sheet.hold()
	tad.position = Vector3(-2.55, 0, -4.9)
	tad.rotation.y = atan2(TadHome.BED_AT.x - tad.position.x, TadHome.BED_AT.z - tad.position.z)
	tad.play_clip("pull")
	if _day != null:
		_day.quest._play("res://assets/audio/places/flutter.ogg", 0.8, -4.0)
	var t := tad.create_tween()
	t.tween_interval(0.3)
	t.tween_property(tad, "position", Vector3(-1.45, 0, -5.45), 1.3).set_trans(Tween.TRANS_SINE)
	_steps[tad] = t
	var hand := tad._skeleton.find_bone("RightHand")
	var secs := 0.0
	while secs < 1.75:
		sheet.hand = home._bed.global_transform.affine_inverse() * (tad._skeleton.global_transform * tad._skeleton.get_bone_global_pose(hand).origin)
		await get_tree().process_frame
		if not is_inside_tree():
			return
		secs += get_process_delta_time()
	sheet.let_go()
	if tad._clip_now == "pull":
		tad.play_clip("idle")
	await _wait(2.0)
	sheet.stop()


func _goes_round() -> void:
	_shot(Vector3(-0.9, 1.75, -2.6), Vector3(-3.2, 0.45, -4.35))
	_by = Vector3(-0.8, 1.35, -0.6)
	_walk(tad, [Vector3(-1.5, 0, -6.1)], 1.0)
	await _walk(pip, ROUND, 0.95)
	var back := ROUND.duplicate()
	back.reverse()
	await _walk(pip, [back[0], back[1], PILLOW] as Array[Vector3], 0.95)
	_turn(pip, TadHome.BED_AT + Vector3(0, 0, -0.55), 0.3)
	await _wait(0.35)
	_shot(Vector3(-3.05, 1.3, -3.0), Vector3(-3.1, 0.75, -4.72))
	_face.mood = &"happy"
	_anim.play("pip_idle")
	_pat()


## Two very gentle ones. His rig has no clip for it, so his arm is bent where the talk pose bends it.
func _pat() -> void:
	var t := pip.create_tween()
	for i in 2:
		t.tween_property(_rest.pose, "pocket", 0.55, 0.45).set_trans(Tween.TRANS_SINE)
		t.tween_property(_rest.pose, "pocket", 0.15, 0.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(_rest.pose, "pocket", 0.0, 0.3)


func _lies_down() -> void:
	_shot(Vector3(-0.55, 1.35, -2.55), Vector3(-2.75, 0.35, -4.15))
	pip.position = TadHome.FLOOR_SPOT
	pip.rotation.y = 0.0
	tad.position = Vector3(-2.35, 0, -5.6)
	_turn(tad, TadHome.FLOOR_SPOT, 0.3)
	_face.mood = &"neutral"
	_by = Vector3(-0.85, 0.9, -0.45)
	var p := _rest.pose
	var t := create_tween().set_parallel()
	t.tween_property(p, "sit", 1.0, 0.7)
	t.tween_property(p, "lie", 1.0, 0.8).set_delay(0.6)
	t.tween_property(p, "doze", 1.0, 0.8).set_delay(1.5)
	await t.finished
	_rest.leaf.on = true


## He fetches the quilt off the bed, and it settles over Pip as cloth does, taking his shape.
func _blanket_over() -> void:
	_down_now()
	_shot(Vector3(-0.75, 1.25, -2.75), Vector3(-2.75, 0.55, -4.25))
	var from := home._bed.position
	home.make_bed(TadHome.Bed.BARE)
	var folded := TadKit.make("blanket", 0.007)
	home.add_child(folded)
	folded.position = from
	tad.play_clip("pick_up")
	var lifted := folded.create_tween()
	lifted.tween_property(folded, "position", from + Vector3(0.35, 0.55, 0.0), 0.8).set_trans(Tween.TRANS_SINE)
	await _wait(0.8)
	folded.queue_free()
	var skeleton := pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_over = Node3D.new()
	home.add_child(_over)
	await skeleton.skeleton_updated   # the only moment his bones are where his lying down puts them
	if not is_inside_tree():
		return
	var quilt := QuiltDrape.over(skeleton, 0.0)
	_over.add_child(quilt)
	quilt.position = -_over.global_position
	var rest := _over.position
	_over.position = rest + Vector3(0.25, 0.55, 0.05)
	var t := _over.create_tween()
	t.tween_property(_over, "position", rest, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(0.8)
	tad.play_clip("kneel")


func _lamp_down() -> void:
	_down_now()
	_shot(Vector3(-1.15, 1.45, -4.6), Vector3(-3.3, 0.85, -2.75))
	tad.position = Vector3(-2.85, 0, -2.4)
	tad.rotation.y = atan2(TadHome.LAMP_AT.x + 2.85, TadHome.LAMP_AT.z + 2.4)
	tad.play_clip("pull")
	var t := create_tween()
	t.tween_interval(0.5)
	t.tween_property(home, "lamp", TadHome.LOW, 1.6).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: tad.play_clip("idle"))


## Lying there, however fast the words were read.
func _down_now() -> void:
	pip.position = TadHome.FLOOR_SPOT
	pip.rotation.y = 0.0
	_anim.play("pip_idle")
