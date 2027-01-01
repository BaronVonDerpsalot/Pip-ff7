class_name WoodScene
extends Node3D
## What the scenes in the Swamp Wood share (THE-444): a camera of its own, talks with something done on each line, silences, and a skip (Cancel or
## Menu, and Talk where nobody speaks). The camps are WoodCamp, the old one's are WoodFinale. Whoever plays one is swamp_wood.gd, which holds
## Pip and the black at each end, and asks `playing` and `her_at` every frame.

var wood: SwampWood
var her_at := Vector3.INF     ## where Firefly should be, in the wild's metres, while it plays
var playing := false
var skipped := false
var _cam: Camera3D
var _box: DialogueBox
var _wordless := false
var _moves: Array[Tween] = []  ## stopped when it ends, or a skip would leave them running on into the wood


func _input(event: InputEvent) -> void:
	if not playing or skipped or event.is_echo():
		return
	var out := event.is_action_pressed("cancel") or event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel")
	if not out and not (_wordless and event.is_action_pressed("talk")):
		return
	get_viewport().set_input_as_handled()
	skipped = true
	if is_instance_valid(_box):
		_box.finished.emit()
		_box.queue_free()


## The camera, dark behind the trees: the day showed through between the trunks.
func _roll() -> void:
	playing = true
	skipped = false
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.far = 400.0
	var air := wood._air().duplicate() as Environment
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.05, 0.075, 0.1)
	_cam.environment = air
	add_child(_cam)
	_cam.make_current()
	var layer := CanvasLayer.new()
	layer.name = "Skip"
	layer.layer = 41
	add_child(layer)
	var hint := ButtonHints.new()
	hint.anchor_left = 1.0
	hint.anchor_right = 1.0
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -36.0
	hint.offset_top = 26.0
	layer.add_child(hint)
	hint.show_hints([[ButtonHints.BACK, "Skip"]])
	hint.create_tween().tween_property(hint, "modulate:a", 0.0, 1.5).set_delay(5.0)


## Everything of it put away again.
func _cut() -> void:
	playing = false
	for t in _moves:
		t.kill()
	_moves.clear()
	wood.host.cam.make_current()
	var her: Firefly3D = wood.host.firefly
	if her != null:
		her.stay = false
		her.watches = Vector3.INF
	her_at = Vector3.INF
	_cam.queue_free()
	get_node("Skip").free()


func _moving() -> Tween:
	var t := create_tween()
	_moves.append(t)
	return t


## A talk, with something done on each line (`act`, told its words) and a silence before some of them (`before`: words -> what).
func _say(id: String, act: Callable, before: Dictionary) -> void:
	if skipped:
		return
	_box = DialogueBox.open(get_tree(), id, false, SwampWood.LINES)
	_box.line_shown.connect(func(i: int) -> void: act.call(_box.text_at(i)))
	for words: String in before:
		_box.beats[_box.line_with(words)] = before[words]
	while is_instance_valid(_box) and _box.is_inside_tree() and not _box.is_queued_for_deletion():
		await get_tree().process_frame
		if not is_inside_tree():
			return


## Nobody speaks for `secs`, and the camera comes in by `push` of the way. Cut short by a skip.
func _quiet(secs: float, push := 0.0) -> void:
	var from := _cam.position
	var to := from - _cam.basis.z * push * 8.0
	var t := 0.0
	while t < secs and not skipped:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
		_cam.position = from.lerp(to, smoothstep(0.0, 1.0, t / secs))


## A spot on the ground, x and z in this node's own metres.
func _on_ground(p: Vector2) -> Vector3:
	var w := Vector2(position.x, position.z) + Vector2(p.x, p.y).rotated(-rotation.y)
	return Vector3(p.x, wood.host.ground.height(w) - position.y, p.y)


func _shot(eye: Vector3, at: Vector3, clear_of_words := 0.1) -> void:
	eye.y = maxf(eye.y, _on_ground(Vector2(eye.x, eye.z)).y + 0.35)
	_cam.position = eye
	_cam.basis = Basis.looking_at(at - eye + Vector3.DOWN * eye.distance_to(at) * clear_of_words)
