extends Poke
## The post box in Lantern Row, which thinks everybody is feeding it. He may post a leaf, a hello or his hand. The hello is delivered.

const TALKS := 4
const BACK_S := 9.0      ## how long a hello takes, whatever it says about Thursday

var _head: Node3D
var _jaw: Node3D
var _gape := 0.0
var _want := 0.0
var _chew := 0.0


func prompt() -> String:
	return "Post box"


func _build() -> void:
	voice = "teeterlow"
	mouth = Vector3(0.0, 2.3, 0.0)
	can(0.86, 0.14, "2c2326", Vector3.ZERO)
	can(0.74, 1.0, "c8352b", Vector3(0.0, 0.14, 0.0))
	_jaw = pivot(Vector3(0.0, 1.14, 0.0))
	can(0.66, 0.36, "3a1618", Vector3(0.0, -0.02, 0.0), _jaw, -1.0, 0.0)
	ball(0.2, "e2808a", Vector3(0.0, 0.02, 0.17), _jaw, 0.4, 0.0)
	_head = pivot(Vector3(0.0, 1.17, -0.3))
	can(0.74, 0.3, "c8352b", Vector3(0.0, 0.0, 0.3), _head)
	can(0.86, 0.09, "a82a22", Vector3(0.0, 0.3, 0.3), _head)
	ball(0.4, "c8352b", Vector3(0.0, 0.36, 0.3), _head, 0.55)
	eyes(Vector3(0.0, 0.19, 0.66), 0.3, 0.085, _head)
	box(Vector3(0.34, 0.24, 0.03), "f6efdc", Vector3(0.0, 0.6, 0.36))
	words_on("POST", Vector3(0.0, 0.76, 0.385), 0.12)
	words_on("(PLEASE)", Vector3(0.0, 0.66, 0.385), 0.07)


func _tick(delta: float) -> void:
	_chew = maxf(0.0, _chew - delta)
	var want := absf(sin(_chew * 11.0)) * 0.5 if _chew > 0.0 else _want
	_gape = lerpf(_gape, want, minf(1.0, delta * 14.0))
	_head.rotation.x = -_gape * 0.62


## This one has choices, so it opens the window and holds him there.
func talk(box_top: bool) -> void:
	hush()
	var n := _count("poke_post_box")
	var at := global_position.lerp(pip().global_position, 0.4)
	var way := ((pip().global_position - global_position) * Vector3(1, 0, 1)).normalized()
	var view := BinDweller.clear_view(_host, at, way)
	_host.set("cam_scene", {"at": at + Vector3(0.0, 0.85, 0.0), "yaw": view.x, "pitch": deg_to_rad(12.0), "dist": view.y + 0.6})
	_want = 1.0
	var picked := [""]
	var window := DialogueBox.open(get_tree(), "post_%d" % turn(n, TALKS, 2), box_top, FILE)
	if window != null:
		window.chose.connect(func(_i: int, conv: String) -> void: picked[0] = conv)
		window.line_shown.connect(func(i: int) -> void: _on_line(window.text_at(i)))
		await window.finished
	_want = 0.0
	_host.set("cam_scene", {})
	if picked[0] == "post_hello":
		_deliver()


func _on_line(text: String) -> void:
	if text.begins_with("(Munch") or text.begins_with("(Gulp"):
		_want = 0.0
		_chew = 1.3 if text.begins_with("(Munch") else 0.3
		noise(preload("res://assets/audio/stack/munch.ogg"))
	elif text.begins_with("HELLO"):
		PipVoice.play(_host, ["hello_l3"], 1.0, 0.0)
	elif text.begins_with("Mmmf"):
		_want = 0.25
	elif text.begins_with("(Ptoo"):
		_want = 1.0
		noise("pop", 0.8)


## His own hello comes back to him, a little further on.
func _deliver() -> void:
	await secs(BACK_S)
	if _host._story.busy or pip_away() > 40.0:
		return
	_want = 1.0
	noise("pop", 0.7, 4.0)
	say("post_hello_back")
	await secs(0.7)
	PipVoice.play(_host, ["hello_l3"], 1.25, -4.0)
	await secs(1.2)
	_want = 0.0


func _farted(_size: float) -> void:
	_chew = 0.5
	noise(preload("res://assets/audio/stack/munch.ogg"), 0.8)
	say("post_fart_%d" % turn(_count("poke_post_fart"), 2))
