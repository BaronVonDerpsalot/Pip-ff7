class_name Goslings
extends Node3D
## Five goslings who saw Pip first (THE-308), and one of them for good. They follow him everywhere in a line, in his own footsteps,
## and copy him: when he farts so do they, one after another, each a little higher. When the market dances they hop to it. They
## hatch at the nest (GoslingNest), which also takes four of them back. Flag `goslings`: 0 eggs, 1 all five out, 2 only Five.

const FLAG := "goslings"
const MODEL := "res://assets/creatures/goose/goose_live.glb"
const ALL := 5
const TALL: Array[float] = [0.4, 0.37, 0.39, 0.35, 0.28]    ## the last is Five
const YELLOW := Color(1.7, 1.4, 0.55)   # over 1: the goose is painted in greys
const FIRST := 1.0               ## metres behind Pip, behind any tadpoles (QuestFollowers)
const GAP := 0.52
const CRUMB := 0.12              ## how often his way is noted, metres
const FASTEST := 4.6             ## metres a second: he can outrun them, for a bit
const JUMPED := 5.0
const WADDLES := 3.2             ## steps a second
const FART_FROM := 1.75          ## seconds after his own that the first joins in
const FART_GAP := 0.17
const PITCHES: Array[float] = [1.7, 1.9, 2.15, 2.4, 3.0]
const PEEPS: Array[AudioStream] = [preload("res://assets/audio/town/peep_1.ogg"), preload("res://assets/audio/town/peep_2.ogg"),
	preload("res://assets/audio/town/peep_3.ogg"), preload("res://assets/audio/town/peep_4.ogg")]
const SAYS: Array[String] = ["Mum.", "Mum?", "Mum!", "Mum. Mum. Mum.", "Mum, look!", "Mum, a leaf!", "Mum, he's looking at me!"]
const FIVE_SAYS: Array[String] = ["Mum.", "Mum? I ate it.", "Mum!"]

var out: Array[Dictionary] = []  ## {"body", "at", "step", "lift"}, first in line first
var farted := 0                  ## how many have joined in, for the probe
var _host: Node3D
var _way := PackedVector2Array() # his last footsteps, newest first
var _farts := 0
var _voice := AudioStreamPlayer3D.new()
var _label: Label3D
var _says_in := 9.0
var _t := 0.0


static func state() -> int:
	return int(GameState.get_flag(FLAG, 0))


static func attach(host: Node3D) -> Goslings:
	var g := Goslings.new()
	g.name = "Goslings"
	g._host = host
	host.add_child(g)
	return g


func _ready() -> void:
	_voice.unit_size = 5.0
	_voice.max_polyphony = 5
	_voice.bus = GameSettings.bus("Effects")
	add_child(_voice)
	_label = Label3D.new()
	_label.add_to_group(&"speech")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 52
	_label.pixel_size = 0.006
	_label.outline_size = 16
	_label.modulate = Color("ffe9a0")
	_label.outline_modulate = Color("3a2a18")
	_label.visible = false
	add_child(_label)
	_farts = int(_host.get("farts_let"))


## One gosling, standing at `p`. The nest makes them too, before they are Pip's.
static func make(host: Node3D, i: int, p: Vector2) -> Node3D:
	var body: Node3D = host._creature(MODEL, Vector3.ZERO, 0.0, TALL[i], null, YELLOW, 0.005)
	body.scale *= Vector3(1.2, 0.92, 1.2)   # a gosling is mostly fluff
	body.set_meta("rise", body.position.y * 0.92)
	body.position = Vector3(p.x, host._ground_y(p.x, p.y) + float(body.get_meta("rise")), p.y)
	return body


## Takes over bodies that have just hatched, or makes them behind him (a loaded game).
func gather(bodies: Array[Node3D] = []) -> void:
	_restart()
	for i in (ALL if state() == 1 else 1):
		var n := i if state() == 1 else ALL - 1
		var body: Node3D = bodies[i] if i < bodies.size() else make(_host, n, _spot(i))
		var blob: Node3D = body.get_meta("blob") if body.has_meta("blob") else null
		for part: Node3D in [body, blob]:
			if part != null and part.get_parent() != self:
				part.reparent(self)
		out.append({"body": body, "blob": blob, "at": Vector2(body.global_position.x, body.global_position.z), "step": i * 0.4, "who": n})


## Four of them go to `to` and are gone; Five closes up behind Pip.
func send_home(to: Vector3) -> void:
	for o: Dictionary in out.slice(0, ALL - 1):
		var body: Node3D = o["body"]
		var from := body.global_position
		body.rotation.y = atan2(to.x - from.x, to.z - from.z)
		var tween := body.create_tween()
		tween.tween_method(func(k: float) -> void:
			body.global_position = from.lerp(to, k) + Vector3.UP * absf(sin(k * PI * 6.0)) * 0.08, 0.0, 1.0, 1.6 + 0.35 * int(o["who"]))
		if o["blob"] != null:
			(o["blob"] as Node3D).queue_free()
	out = out.slice(ALL - 1)


func _process(delta: float) -> void:
	var pip: Node3D = _host.pip_node()
	if pip == null:
		return
	if out.is_empty():
		if state() > 0 and not _host._story.busy:
			gather()
		return
	_t += delta
	visible = pip.visible and not _host._interior_open and _host.place_game == null and not _host._story.cinema.on \
			and not _host.murk_fight.fighting
	_mark_way(pip)
	var dancing: bool = _host.clock != null and _host.clock.state == "dancing"
	for i in out.size():
		_follow(out[i], i, delta, pip, dancing)
	var let: int = _host.get("farts_let")
	if let != _farts:
		_farts = let
		if visible and not _host._story.busy:
			_copy()
	_chatter(delta, pip)


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _crumbs() -> int:
	return int((FIRST + GAP * ALL + 4.0) / CRUMB) + 2


func _restart() -> void:
	var pip: Node3D = _host.pip_node()
	var back := -Vector2(sin(pip.rotation.y), cos(pip.rotation.y))
	_way = PackedVector2Array()
	for k in _crumbs():
		_way.append(_flat(pip.position) + back * CRUMB * k)


func _mark_way(pip: Node3D) -> void:
	var p := _flat(pip.position)
	if _way.is_empty() or p.distance_to(_way[0]) > JUMPED:
		_restart()
		for i in out.size():
			out[i]["at"] = _spot(i)
	elif p.distance_to(_way[0]) >= CRUMB:
		while p.distance_to(_way[0]) >= CRUMB:   # evenly, however slow the frames
			_way.insert(0, _way[0].move_toward(p, CRUMB))
		if _way.size() > _crumbs():
			_way.resize(_crumbs())


## Where number `i` belongs: that far back along his steps.
func _spot(i: int) -> Vector2:
	var hud: Variant = _host.get("_map_hud")
	var tadpoles: int = hud.followers.count() if hud is WorldMapHud and hud.followers != null else 0
	return _way[mini(int((FIRST + tadpoles * QuestFollowers.GAP + GAP * i) / CRUMB), _way.size() - 1)]


func _follow(o: Dictionary, i: int, delta: float, pip: Node3D, dancing: bool) -> void:
	var body: Node3D = o["body"]
	var at: Vector2 = o["at"]
	var to := _spot(i)
	var next := at.move_toward(at.lerp(to, 1.0 - exp(-delta * 9.0)), FASTEST * delta)
	var pace := next.distance_to(at) / maxf(delta, 0.0001)
	var moving := pace > 0.3
	o["at"] = next
	if moving:
		o["step"] = float(o["step"]) + delta * WADDLES * clampf(pace / 1.6, 0.7, 2.2)
	var step: float = o["step"]
	var up := absf(sin(step * PI)) * 0.05 * float(moving)
	if dancing:
		up = absf(sin((_t + i * 0.11) * PI * ClockStrikes.BPM / 60.0)) * 0.22
	up += float(o.get("jump", 0.0))
	var y: float = _host._ground_y(next.x, next.y)
	body.global_position = Vector3(next.x, y + float(body.get_meta("rise")) + up, next.y)
	var way := (next - at) if moving else _flat(pip.position) - next
	if way.length() > 0.001:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(way.x, way.y), minf(delta * 9.0, 1.0))
	body.rotation.z = sin(step * PI) * 0.22 * float(moving)
	if is_instance_valid(o["blob"]):
		(o["blob"] as Node3D).global_position = Vector3(next.x, y + 0.12, next.y)


## Each of them has a go, in order, a little higher every time.
func _copy() -> void:
	await get_tree().create_timer(FART_FROM).timeout
	for o: Dictionary in out.duplicate():
		if not is_inside_tree() or not is_instance_valid(o["body"]):
			return
		farted += 1
		_voice.stream = PipSounds.fart_stream()
		_voice.global_position = (o["body"] as Node3D).global_position
		_voice.pitch_scale = PITCHES[o["who"]]
		_voice.volume_db = -5.0
		_voice.play()
		_puff((o["body"] as Node3D).global_position - (o["body"] as Node3D).global_basis.z.normalized() * 0.15)
		var tween := create_tween()
		tween.tween_method(func(k: float) -> void: o["jump"] = sin(k * PI) * 0.2, 0.0, 1.0, 0.22)
		await get_tree().create_timer(FART_GAP if o["who"] < ALL - 2 else 0.55).timeout   # Five needs a moment


func _puff(at: Vector3) -> void:
	var puff := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.2
	puff.mesh = ball
	var gas := StandardMaterial3D.new()
	gas.albedo_color = Color(0.72, 0.86, 0.42, 0.75)
	gas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material_override = gas
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff)
	puff.global_position = at
	var tween := create_tween().set_parallel()
	tween.tween_property(puff, "scale", Vector3.ONE * 2.6, 0.9)
	tween.tween_property(puff, "position:y", puff.position.y + 0.35, 0.9)
	tween.tween_property(gas, "albedo_color:a", 0.0, 0.9)
	tween.chain().tween_callback(puff.queue_free)


func peep(at: Vector3) -> void:
	_voice.stream = PEEPS.pick_random()
	_voice.global_position = at
	_voice.pitch_scale = randf_range(0.92, 1.12)
	_voice.volume_db = -9.0
	_voice.play()


func _chatter(delta: float, _pip: Node3D) -> void:
	_says_in -= delta
	var last: Dictionary = out[-1]
	if _label.visible:
		_label.global_position = ((_label.get_meta("who") as Dictionary)["body"] as Node3D).global_position + Vector3(0.0, 0.75, 0.0)
	if _says_in > 0.0:
		return
	if _label.visible:
		_label.visible = false
		_says_in = randf_range(9.0, 20.0) * (1.0 if out.size() > 1 else 2.0)
		return
	if not visible or not _host.free_to_chat() or (_host._firefly != null and _host._firefly.chat.talking()):
		_says_in = 2.0
		return
	var who: Dictionary = out.pick_random() if out.size() > 1 else last
	_label.text = (SAYS if out.size() > 1 else FIVE_SAYS).pick_random()
	_label.set_meta("who", who)
	_label.global_position = (who["body"] as Node3D).global_position + Vector3(0.0, 0.75, 0.0)
	_label.visible = true
	_says_in = 2.2
	peep((who["body"] as Node3D).global_position)
