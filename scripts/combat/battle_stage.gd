class_name BattleStage
extends Node3D
## A fight standing in the world itself (THE-151, docs/recipes/road-fights.md, "The fight in 3D"): a battle camera low
## over the ground Pip was walking on, and the fighters' own models on it instead of flat pictures over a painting.
##
## TurnFight still moves flat sprites about a 1920 by 1080 screen. This hides their pictures and, every frame, stands each
## model on the bit of ground that is seen at its sprite's feet. So a move, a number or a puff of anything that was right
## on the screen is right in the world, and nothing in the fight's rules has to know.

const FOV := 38.0
const PITCH := 13.0          ## degrees the camera looks down
const UP := 1.5              ## metres it is above the ground
const CENTRE := Vector2(1000, 640)   ## the spot on the screen where the middle of the clearing goes
const ROOM := 8.0            ## metres round the middle that have to be inside the clearing
const ROUND_FAR := 4.5       ## metres in front of him the camera ends up when he has won,
const ROUND_UP := 0.9        ## over his feet,
const ROUND_AIM := -0.2      ## looking at this height, so he is in the top half and the windows have the bottom,
const ROUND_SWAY := 24.0     ## and degrees it drifts to either side
const PX_PER_M := 330.0      ## at Pip, for turning a shake in pixels into one in metres

var cloud: FluidFartCloud    ## one for the whole fight, made while the murk still covers the screen
var cam: Camera3D            ## the one that is seen through: it leans in and swings round
var eye: Camera3D            ## where it starts from and comes back to. Everybody's place is worked out from here
var focus := CENTRE          ## the spot on the screen it leans in on, which stays where it is on the screen
var push := 0.0              ## how far it has gone towards that, 0 to 1
var _lean: Tween
var _round := 0.0            ## 0 at the fight to 1 in front of Pip (`swing_round`)
var _round_time := 0.0
var _lifts := {}             ## Sprite2D -> metres off the ground
var _turns := {}             ## Sprite2D -> how far he is rolled over, about his own middle (`tumble`)
var film := 0.0              ## 0 at the resting camera (and `push`) to 1 in a shot of its own (`shot`)
var sway := 0.0              ## degrees a shot rocks from side to side
var bubble: MeshInstance3D   ## Bubble guff's, round Pip
var book: Node3D             ## Compost cloud's
var props := {}              ## and the rest of its things: name -> Node3D (CompostShows)
var _now := {"from": Vector3.ZERO, "look": Vector3.FORWARD, "fov": FOV}   ## the shot there is
var _filming: Tween
var squeeze := 0.0           ## 0 to 1: how far the shot has closed in while everybody holds their breath
var _kick := 0.0             ## how much of a blow is still in the shot
var _kicking: Tween
var _balls := {}             ## Color -> the ball its slop is made of
var _ground: Callable        ## (Vector2) -> float, the height of the floor there
var _low := 0.0              ## the floor's height in the middle
var _bodies: Array[Dictionary] = []


## `place`: {"ground": Callable, "at": Vector2}, in the world's metres.
func _init(place: Dictionary) -> void:
	_ground = place["ground"]
	var at: Vector2 = place["at"]
	_low = _ground.call(at)
	eye = Camera3D.new()
	eye.fov = FOV
	eye.far = 900.0
	eye.rotation_degrees.x = -PITCH
	eye.position = Vector3(at.x, _low + UP, at.y)
	add_child(eye)
	cam = Camera3D.new()
	cam.fov = FOV
	cam.far = 900.0
	add_child(cam)
	cloud = FluidFartCloud.new()
	add_child(cloud)
	bubble = _make_bubble()
	add_child(bubble)
	book = _make_book()
	add_child(book)
	for id in CompostShows.PROPS:
		props[id] = CompostShows.make(id)
		add_child(props[id])
		(props[id] as Node3D).visible = false
	bubble.visible = false
	book.visible = false


func _ready() -> void:
	cam.make_current()
	var middle := on_ground(CENTRE)
	eye.position += Vector3(eye.position.x - middle.x, 0.0, eye.position.z - middle.z)
	cam.transform = eye.transform


## Where a clearing's fight is held: as near `at` as leaves room for everybody.
static func middle_for(at: Vector2, home: Vector2, radius: float) -> Vector2:
	return home + (at - home).limit_length(maxf(radius - ROOM, 0.0))


## Takes `model` out of the viewport it was drawn in and stands it here, wherever `sprite` is. `metres`: how big one of
## its units is. One that `flies` keeps level with Pip instead of standing on the ground.
func add(model: Node3D, sprite: Sprite2D, metres: float, flies := false) -> Node3D:
	var body := Node3D.new()
	add_child(body)
	model.reparent(body, false)
	sprite.texture = null
	var paints: Array[ShaderMaterial] = []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for i in mi.mesh.get_surface_count():
			var paint := mi.get_surface_override_material(i) as ShaderMaterial
			if paint != null:
				paints.append(paint)
	_bodies.append({"body": body, "sprite": sprite, "size": sprite.scale.x, "metres": metres, "flies": flies,
			"paints": paints, "tint": Color.WHITE})
	return body


## Puts everybody where their sprites are. `shake` is the flat world's offset in pixels.
func sync(shake: Vector2) -> void:
	_place_cam()
	cam.h_offset = -shake.x / PX_PER_M
	cam.v_offset = shake.y / PX_PER_M
	for b in _bodies:
		var sprite: Sprite2D = b["sprite"]
		var body: Node3D = b["body"]
		body.position = level_with_pip(sprite.position) if b["flies"] else on_ground(sprite.position)
		body.position.y += float(_lifts.get(sprite, 0.0))
		# Fading out is melting away: the toon paint has no see-through.
		var there := smoothstep(0.0, 1.0, sprite.modulate.a)
		body.visible = sprite.visible and there > 0.02
		var by := sprite.scale / float(b["size"]) * float(b["metres"]) * maxf(there, 0.02)
		body.rotation.z = -sprite.rotation
		body.scale = Vector3(by.x, by.y, by.x)
		var over := float(_turns.get(sprite, 0.0))
		if over != 0.0:
			var middle := Vector3.UP * RoadFoes.PIP_TALL * 0.5
			body.rotation.z = -over
			body.position += middle - middle.rotated(Vector3.BACK, -over)
		var tint := sprite.modulate * sprite.self_modulate
		if tint != b["tint"]:
			b["tint"] = tint
			for paint: ShaderMaterial in b["paints"]:
				paint.set_shader_parameter("ambient_tint", Vector3(tint.r, tint.g, tint.b))
				paint.set_shader_parameter("ambient_mix", 1.0)


# --- The camera ----------------------------------------------------------------------------------------------------------

## Leans in on what stands at `px`. `amount`: how much of the way there. The Screen shake setting turns it down, or off.
func lean(px: Vector2, amount: float, seconds: float) -> void:
	_new_lean()
	_lean.tween_property(self, "focus", px, seconds).set_trans(Tween.TRANS_SINE)
	_lean.parallel().tween_property(self, "push", amount * _much(), seconds).set_trans(Tween.TRANS_SINE)


## A blow: in at once, held for a moment, and back.
func punch(px: Vector2, amount: float) -> void:
	if film > 0.0:   # in a shot it is the shot that jumps
		if _kicking != null:
			_kicking.kill()
		_kicking = create_tween()
		_kicking.tween_property(self, "_kick", amount * _much(), 0.05)
		_kicking.tween_property(self, "_kick", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
		return
	_new_lean()
	_lean.tween_property(self, "focus", px, 0.06)
	_lean.parallel().tween_property(self, "push", amount * _much(), 0.06).set_ease(Tween.EASE_OUT)
	_lean.tween_interval(0.16)
	_lean.tween_property(self, "push", 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func lean_back(seconds := 0.5) -> void:
	_new_lean()
	_lean.tween_property(self, "push", 0.0, seconds).set_trans(Tween.TRANS_SINE)


## The fight is won: round to the front of Pip, who is seen over the windows, and slowly from side to side.
func swing_round(seconds: float) -> void:
	_new_lean()
	_round_time = 0.0
	_lean.tween_property(self, "push", 0.0, seconds)
	_lean.parallel().tween_property(self, "_round", 1.0, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


# --- Shots: a camera of its own for a moment, as a film cuts --------------------------------------------------------------

## Cuts to `from`, looking at `look` (both in the world), or glides there over `seconds` from the shot there is. `over_windows`:
## the windows are up, so what it looks at is put above them. With Screen shake off there are no shots and the view stays put.
## Everybody's place is still worked out from `eye`, so nobody moves because of it.
func shot(from: Vector3, look: Vector3, fov := FOV, seconds := 0.0, over_windows := false) -> void:
	if _much() <= 0.0:
		return
	from.y = maxf(from.y, _ground.call(Vector2(from.x, from.z)) + 0.2)
	if over_windows:
		look.y -= from.distance_to(look) * tan(deg_to_rad(fov * 0.5)) * 0.2
	var to := {"from": from, "look": look, "fov": fov}
	if _filming != null:
		_filming.kill()
	if seconds <= 0.0 or film <= 0.0:
		_now = to
		film = 1.0
		sway = 0.0
		_place_cam()
		return
	var was := _now.duplicate()
	_filming = create_tween()
	_filming.tween_method(func(k: float) -> void:
		_now = {"from": (was["from"] as Vector3).lerp(from, k), "look": (was["look"] as Vector3).lerp(look, k),
				"fov": lerpf(was["fov"], fov, k)}, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


## Back to where the fight is watched from.
func home(seconds := 0.45) -> void:
	if film <= 0.0:
		return
	push = 0.0
	if _filming != null:
		_filming.kill()
	_filming = create_tween()
	_filming.tween_property(self, "film", 0.0, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## A spot by one fighter's feet as the other sees it: `ahead` metres towards them, `out` to the side the fight is watched from
## and `up`.
func by(feet: Vector2, facing: Vector2, ahead: float, out: float, up: float) -> Vector3:
	var at := on_ground(feet)
	var way := on_ground(facing) - at
	way = Vector3(way.x, 0.0, way.z).normalized()
	var side := way.cross(Vector3.UP)
	if side.z < 0.0:
		side = -side
	return at + way * ahead + side * out + Vector3.UP * up


## The spot on the resting screen of a place in the world.
func px_of(at: Vector3) -> Vector2:
	return eye.unproject_position(at)


## Where a spot on the resting screen is seen now, as far off as whoever stands at `feet`.
func now_at(px: Vector2, feet: Vector2) -> Vector2:
	if film <= 0.0:
		return lens() * px
	var from := eye.project_ray_origin(px)
	var dir := eye.project_ray_normal(px)
	return seen(from + dir * ((on_ground(feet).z - from.z) / dir.z))


## Where a place in the world is seen now, always somewhere on the screen.
func seen(at: Vector3) -> Vector2:
	var px := Vector2(960, 400) if cam.is_position_behind(at) else cam.unproject_position(at)
	return px.clamp(Vector2(260, 130), Vector2(1660, 820))


## Rolls one of the fighters over, in radians, about his own middle.
func tumble(sprite: Sprite2D, over: float) -> void:
	_turns[sprite] = over


## Draws everything a fight can show, and the place from every side, while the murk covers the screen. Whatever is drawn for the
## first time has its shader built then and there, which on a phone stopped a fight for 0.6 s (THE-390).
func warm() -> void:
	var middle := on_ground(CENTRE)
	var tried: Array[Node3D] = []
	for colour: Color in [TurnFight.MURK, TurnFight.BILE]:
		var drop := MeshInstance3D.new()
		drop.mesh = _slop(colour)
		drop.position = middle + Vector3.UP * 0.5
		tried.append(drop)
	var bits := CPUParticles3D.new()
	bits.mesh = _slop(TurnFight.MURK)
	bits.position = middle + Vector3.UP * 0.5
	bits.amount = 4
	bits.lifetime = 2.0
	bits.preprocess = 0.5
	tried.append(bits)
	for thing in tried:
		add_child(thing)
	bubble.position = middle + Vector3.UP * 0.6
	book.position = middle + Vector3.UP * 0.6
	bubble.scale = Vector3.ONE
	bubble.visible = true
	book.visible = true
	for prop: Node3D in props.values():
		prop.position = middle
		prop.visible = true
	film = 1.0
	for i in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
		_now = {"from": middle - way * 4.0 + Vector3.UP * 1.0, "look": middle + Vector3.UP * 0.7, "fov": 65.0}
		await get_tree().process_frame
	await get_tree().process_frame
	film = 0.0
	bubble.visible = false
	book.visible = false
	for prop: Node3D in props.values():
		prop.visible = false
	for thing in tried:
		thing.queue_free()


func _new_lean() -> void:
	if _lean != null:
		_lean.kill()
	_lean = create_tween()


## Shots are on: the Screen shake setting isn't off.
func on_film() -> bool:
	return _much() > 0.0


func _much() -> float:
	return minf(GameSettings.shake_strength(), 1.0)


## Where a spot on the resting screen is seen now, for the flat things drawn over the world.
func lens() -> Transform2D:
	var by := 1.0 / (1.0 - push)
	return Transform2D(0.0, Vector2.ONE * by, 0.0, focus * (1.0 - by))


func _process(delta: float) -> void:
	_round_time += delta


## Going straight for a spot keeps it where it is on the screen and makes what stands beside it bigger by the same amount,
## so the flat layer can follow with `lens`.
func _place_cam() -> void:
	var at := eye.global_transform
	at.origin += (on_ground(focus) - at.origin) * push
	if _round > 0.0:
		var pip := on_ground(TurnFight.PIP_AT)
		var turn := deg_to_rad(ROUND_SWAY) * sin(_round_time * 0.45) * _much()
		var from := pip + Vector3(sin(turn), 0.0, cos(turn)) * ROUND_FAR
		from.y = maxf(pip.y + ROUND_UP, _ground.call(Vector2(from.x, from.z)) + 0.35)
		var there := Transform3D(Basis.IDENTITY, from).looking_at(pip + Vector3.UP * ROUND_AIM, Vector3.UP)
		at = at.interpolate_with(there, _round)
	cam.fov = FOV
	if film > 0.0:
		var from: Vector3 = _now["from"]
		var there := Transform3D(Basis.IDENTITY, from).looking_at(_now["look"], Vector3.UP)
		there = there.rotated_local(Vector3.BACK, deg_to_rad(sway) * sin(Time.get_ticks_msec() * 0.0026))
		at = at.interpolate_with(there, film)
		cam.fov = lerpf(FOV, _now["fov"], film) * (1.0 - _kick) * (1.0 - 0.2 * squeeze)
	cam.global_transform = at


## Lifts one of the fighters off the ground, in metres.
func lift(metres: float, sprite: Sprite2D) -> void:
	_lifts[sprite] = metres


## A fart from `metres` above the ground at the screen's `from`, at the middle of what stands at `to`, `tall` metres high.
func fart(from: Vector2, metres: float, to: Vector2, tall: float, size: float, dyes: Array[Color], jet: float) -> void:
	blow(on_ground(from) + Vector3.UP * metres, on_ground(to) + Vector3.UP * tall * 0.5, size, dyes, jet)


## The same between two places in the world. Cut to the shot it is seen in first: it is laid out for that one.
func blow(at: Vector3, to: Vector3, size: float, dyes: Array[Color], jet: float, nearer := 0.7) -> void:
	cloud.let_fly(at, (to - at).normalized(), size, dyes, jet, nearer, _low)


## A blob goes off: bits of it fly, and what is left lies on the ground a while.
func burst(px: Vector2, tall: float, colour: Color, more := 1.0) -> void:
	var at := on_ground(px)
	var ball := _slop(colour)
	var bits := CPUParticles3D.new()
	bits.mesh = ball
	bits.position = at + Vector3.UP * tall * 0.45
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.amount = int(26 * more)
	bits.lifetime = 0.9
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = tall * 0.3
	bits.direction = Vector3.UP
	bits.spread = 80.0
	bits.gravity = Vector3.DOWN * 11.0
	bits.initial_velocity_min = 1.8
	bits.initial_velocity_max = 4.6 * more
	bits.scale_amount_min = 0.06
	bits.scale_amount_max = 0.24
	add_child(bits)
	bits.emitting = true
	bits.finished.connect(bits.queue_free)
	for i in int(6 * more):
		var out := Vector2.from_angle(TAU * i / 6.0 + randf() * 0.8) * randf_range(0.25, 0.9) * tall
		var here := Vector2(at.x, at.z) + (out if i > 0 else Vector2.ZERO)
		var wide := tall * (0.9 if i == 0 else randf_range(0.2, 0.42))
		_splat(ball, here, wide, 0.0 if i == 0 else randf_range(0.15, 0.4))


## A foe `tall` metres high at the screen's `px` is sick, in an arc towards Pip. `much`: 1 is all of it, less is a dribble.
func chunder(px: Vector2, tall: float, colour: Color, much := 1.0) -> void:
	var at := on_ground(px)
	var way := on_ground(TurnFight.PIP_AT) - at
	way = Vector3(way.x, 0.0, way.z).normalized()
	var ball := _slop(colour)
	var bits := CPUParticles3D.new()
	bits.mesh = ball
	bits.position = at + Vector3.UP * tall * 0.6 + way * tall * 0.36
	bits.one_shot = true
	bits.amount = int(70 * much)
	bits.lifetime = 0.55
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = tall * 0.05
	bits.direction = way + Vector3.UP * 0.35
	bits.spread = 9.0
	bits.gravity = Vector3.DOWN * 9.0
	bits.initial_velocity_min = 1.3 + 0.6 * much
	bits.initial_velocity_max = 1.7 + 1.1 * much
	bits.scale_amount_min = 0.05
	bits.scale_amount_max = 0.08 + 0.1 * much
	add_child(bits)
	bits.emitting = true
	bits.finished.connect(bits.queue_free)
	for i in 1 + int(5 * much):
		var out := at + way * tall * (0.75 + 0.18 * i * much) + way.cross(Vector3.UP) * randf_range(-0.16, 0.16) * tall * much
		_splat(ball, Vector2(out.x, out.z), tall * randf_range(0.2, 0.34) * (0.6 + 0.4 * much), 0.35 + 0.08 * i)


## One ball for each colour, kept for the whole fight: a paint thrown away takes its shader with it.
func _slop(colour: Color) -> SphereMesh:
	if _balls.has(colour):
		return _balls[colour]
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.25
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 12
	ball.rings = 6
	ball.material = paint
	_balls[colour] = ball
	return ball


func _make_bubble() -> MeshInstance3D:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://scripts/combat/gas_bubble.gdshader")
	var ball := SphereMesh.new()
	ball.radius = 0.95
	ball.height = 1.9
	ball.radial_segments = 32
	ball.rings = 16
	ball.material = skin
	var it := MeshInstance3D.new()
	it.mesh = ball
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return it


## A small red book, open, its cover towards -Z.
func _make_book() -> Node3D:
	var it := Node3D.new()
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.rotation.y = side * 0.32
		it.add_child(half)
		for part: Array in [[Vector3(0.17, 0.24, 0.012), 0.0, Color(0.62, 0.12, 0.1)], [Vector3(0.155, 0.22, 0.02), 0.014, Color(0.95, 0.9, 0.78)]]:
			var paint := StandardMaterial3D.new()
			paint.albedo_color = part[2]
			paint.roughness = 0.9
			var box := BoxMesh.new()
			box.size = part[0]
			box.material = paint
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.position = Vector3(side * 0.085, 0.0, part[1])
			half.add_child(mi)
	var title := Label3D.new()
	title.text = "The Wind\nin the\nWillows"
	title.font = UIStyle.sign_font("place")
	title.font_size = 48
	title.pixel_size = 0.00075
	title.modulate = Color(1.0, 0.85, 0.4)
	title.outline_size = 0
	title.position = Vector3(-0.083, 0.02, -0.036)
	title.rotation.y = PI - 0.32
	it.add_child(title)
	return it


## A flat blot on the ground after `wait` seconds, that dries up.
func _splat(ball: SphereMesh, here: Vector2, wide: float, wait: float) -> void:
	var drop := MeshInstance3D.new()
	drop.mesh = ball
	drop.position = Vector3(here.x, _ground.call(here), here.y)
	drop.scale = Vector3.ONE * 0.01
	add_child(drop)
	var t := drop.create_tween()
	t.tween_interval(wait)
	t.tween_property(drop, "scale", Vector3(wide, 0.07, wide), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.6)
	t.tween_property(drop, "scale", Vector3(wide * 0.2, 0.01, wide * 0.2), 0.9)
	t.tween_callback(drop.queue_free)


# --- The screen and the ground -------------------------------------------------------------------------------------------

## The ground seen at a spot on the screen.
func on_ground(px: Vector2) -> Vector3:
	var from := eye.project_ray_origin(px)
	var dir := eye.project_ray_normal(px)
	var y := _low
	var hit := from
	for i in 3:   # the floor there may be a little higher or lower than the middle
		hit = from + dir * ((y - from.y) / minf(dir.y, -0.02))
		y = _ground.call(Vector2(hit.x, hit.z))
	return Vector3(hit.x, y, hit.z)


## The spot in the air, as far from the camera as Pip is, seen at a spot on the screen.
func level_with_pip(px: Vector2) -> Vector3:
	var from := eye.project_ray_origin(px)
	var dir := eye.project_ray_normal(px)
	return from + dir * ((on_ground(TurnFight.PIP_AT).z - from.z) / dir.z)


## Where something `metres` over the ground is on the screen, standing at the screen's `feet`.
func over(feet: Vector2, metres: float) -> Vector2:
	return eye.unproject_position(on_ground(feet) + Vector3.UP * metres)
