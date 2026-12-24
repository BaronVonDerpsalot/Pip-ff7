class_name TownFart
extends Node2D
## How big a fart Pip lets off in the 3D districts, by how long the button is held: a tap is the everyday one, a short hold a
## Blast and a long hold a Mega, at the same times and in the same colours as in the marsh (FartMoves). While he holds it he
## trembles, the pad buzzes harder and harder, and a ring over his head fills. A bigger one has a bigger cloud, a deeper
## sound, and reaches more people, lamps and grass (`size`, read by those who notice farts_let going up). No gas to pay:
## the town has no meter to run dry. The district calls `tick`; words and scenes that make him fart (let_fart) get a tap.

## How big each is beside the everyday fart: 1 is the one the town was built round.
const SIZES := {FartMoves.Level.TOOT: 1.0, FartMoves.Level.BLAST: 1.5, FartMoves.Level.MEGA: 2.2}
const TREMBLE := 0.035        ## metres, at the full hold
const RING_AT := 1.75         ## metres over his feet
const BUZZ_EVERY := 0.12

var charging := false
var held := 0.0
var _host: Node3D
var _body_at := {}            ## the parts of him that tremble -> where they belong
var _buzz := 0.0
var _t := 0.0
var _down := false
var _ticked := 0             ## the last frame the district asked


static func give(host: Node3D) -> TownFart:
	var f := TownFart.new()
	f.name = "TownFart"
	f._host = host
	var layer := CanvasLayer.new()
	layer.layer = 5   # under the talk box and the menus
	host.add_child(layer)
	layer.add_child(f)
	return f


## Once a frame, with whether he may fart now.
func tick(delta: float, may: bool) -> void:
	_ticked = Engine.get_process_frames()
	_t += delta
	var down := Input.is_action_pressed("fart")
	var pressed := Input.is_action_just_pressed("fart") or (down and not _down)
	_down = down
	if not charging:
		if may and pressed:
			charging = true
			held = 0.0
			_buzz = 0.0
			for part: Node in _host.pip_node().get_children():
				if part is Node3D:
					_body_at[part] = (part as Node3D).position
		if not charging:
			return
	if not may:   # a talk or a scene has him: it comes to nothing
		_let_go()
		return
	if not down:
		var level := FartMoves.level_for_hold(held)
		_let_go()
		if level > FartMoves.Level.TOOT:
			_shout(FartMoves.fart_name(level) + "!", FartMoves.colour(level), 40 if level == FartMoves.Level.BLAST else 58)
		_host.let_fart(SIZES[level])
		return
	held += delta
	var k := clampf(held / FartMoves.INFO[FartMoves.Level.MEGA].hold, 0.0, 1.0)
	if held > 0.15:   # a tap has no time to tremble
		for part: Variant in _body_at:
			if is_instance_valid(part):
				(part as Node3D).position = _body_at[part] + Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)) * TREMBLE * k
		_buzz -= delta
		if _buzz <= 0.0:
			_buzz = BUZZ_EVERY
			Feel.vibrate(0.1 + 0.4 * k, 0.35 * k * k, BUZZ_EVERY + 0.03)
	queue_redraw()


## The district stopped asking (a room, a minigame, a film has the screen): so does the ring.
func _process(_delta: float) -> void:
	if charging and Engine.get_process_frames() - _ticked > 2:
		_let_go()


func _let_go() -> void:
	charging = false
	for part: Variant in _body_at:
		if is_instance_valid(part):
			(part as Node3D).position = _body_at[part]
	_body_at.clear()
	queue_redraw()


## Where on the screen `up` metres over his feet is; INF when that is behind the camera.
func _over_him(up: float) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	var pip: Node3D = _host.pip_node()
	if cam == null or pip == null:
		return Vector2.INF
	var at := pip.global_position + Vector3.UP * up
	return Vector2.INF if cam.is_position_behind(at) else cam.unproject_position(at)


func _draw() -> void:
	if not charging or held < 0.15:
		return
	var at := _over_him(RING_AT)
	if at == Vector2.INF:
		return
	var level := FartMoves.level_for_hold(held)
	var from: float = FartMoves.INFO[level].hold
	var into := 1.0 if level == FartMoves.Level.MEGA else (held - from) / (float(FartMoves.INFO[level + 1].hold) - from)
	var r := 20.0 * (1.0 + (0.08 * sin(_t * 30.0) if level == FartMoves.Level.MEGA else 0.0))
	draw_circle(at, r * 1.3, Color(0, 0, 0, 0.4), true, -1.0, true)
	draw_arc(at, r, 0.0, TAU, 40, Color(1, 1, 1, 0.2), r * 0.35, true)
	draw_arc(at, r, -PI / 2.0, -PI / 2.0 + TAU * clampf(into, 0.0, 1.0), 40, FartMoves.colour(level), r * 0.35, true)
	for i in 3:
		draw_circle(at + Vector2((i - 1) * r * 0.5, 0.0), r * 0.15,
				FartMoves.colour(level) if i < level else Color(1, 1, 1, 0.3), true, -1.0, true)


## A word that pops up over him and drifts away.
func _shout(words: String, colour: Color, size: int) -> void:
	var at := _over_him(RING_AT)
	if at == Vector2.INF:
		return
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", preload("res://assets/fonts/patrickhand/PatrickHand-Regular.ttf"))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.05))
	l.add_theme_constant_override("outline_size", 12)
	add_child(l)
	l.size = l.get_combined_minimum_size()
	l.pivot_offset = l.size * 0.5
	l.position = at - l.size * 0.5
	l.scale = Vector2.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 50.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)
