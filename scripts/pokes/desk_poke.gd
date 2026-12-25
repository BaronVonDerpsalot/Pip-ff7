extends Poke
## The registration desk in Hall Square. Take a ticket; wait for the number to come up; it does, and by then there is only one thing to
## ask for. The board on top turns over as it goes.

const BOARD: Array[String] = ["3", "4", "5", "6", "7", "8", "10", "11", "12", "LUNCH"]
const STEPS := 12
const TOP := 1.44        ## the desk's top, metres: 1.8 wide

var _flap: Node3D
var _number: Label3D
var _ticket: Node3D


func prompt() -> String:
	return "Desk (ring the bell)"


func _build() -> void:
	voice = "fenwick"
	mouth = Vector3(0.0, 2.35, 0.0)
	var top := _top()
	mouth.y = top + 1.05
	box(Vector3(0.09, 0.5, 0.06), "6b4a30", Vector3(-0.36, top, -0.2))
	box(Vector3(0.09, 0.5, 0.06), "6b4a30", Vector3(0.36, top, -0.2))
	_flap = pivot(Vector3(0.0, top + 0.5, -0.2))
	box(Vector3(0.98, 0.46, 0.07), "2f3f38", Vector3(0.0, -0.23, 0.0), _flap)
	words_on("NOW SERVING", Vector3(0.0, 0.15, 0.04), 0.1, _flap, "e9dfc0")
	_number = words_on("", Vector3(0.0, -0.05, 0.04), 0.3, _flap, "ffd86a")
	_number.text = _shows(int(GameState.get_flag("poke_desk", 0)))
	can(0.2, 0.03, "6b4a30", Vector3(0.55, top, 0.12))
	ball(0.08, "f0c54a", Vector3(0.55, top + 0.05, 0.12), null, 1.0)


## The model says how high its desk is.
func _top() -> float:
	var high := 0.0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var b := (model.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		high = maxf(high, b.end.y)
	return high * 0.8


static func _shows(n: int) -> String:
	return BOARD[clampi(n - 1, 0, BOARD.size() - 1)]


func _poked(n: int) -> void:
	noise("ting", 1.0, 0.0, Vector3(0.55, 1.4, 0.1))
	var now := _shows(n)
	if now != _number.text:
		noise("spin", 1.7, -4.0)
		var tw := _flap.create_tween()
		tw.tween_property(_flap, "rotation:x", PI / 2.0, 0.12)
		tw.tween_callback(func() -> void:
			_number.text = now
			_number.pixel_size = (0.2 if now.length() > 2 else 0.3) / 64.0)
		tw.tween_property(_flap, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if n == 1 or n == 9:
		_give_ticket("12" if n == 1 else "40", 1.6 if n == 1 else 6.0)
	say("desk_%d" % turn(n, STEPS, 10))


func _give_ticket(number: String, after: float) -> void:
	await secs(after)
	if _ticket != null:
		_ticket.queue_free()
	_ticket = pivot(Vector3(0.0, _top(), 0.25))
	box(Vector3(0.36, 0.24, 0.02), "f6e7b8", Vector3.ZERO, _ticket)
	words_on(number, Vector3(0.0, 0.12, 0.015), 0.17, _ticket, "b8402e")
	noise("pop", 1.2)
	var tw := _ticket.create_tween()
	tw.tween_property(_ticket, "position", _ticket.position + Vector3(0.0, 0.55, 0.35), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void:
		var to := to_local(pip().global_position + Vector3.UP * 0.6)
		_ticket.create_tween().tween_property(_ticket, "position", to, 0.35))
	tw.tween_property(_ticket, "scale", Vector3.ONE * 0.05, 0.4)
	tw.tween_callback(_ticket.hide)


func _farted(_size: float) -> void:
	say("desk_fart_%d" % turn(_count("poke_desk_fart"), 2))
