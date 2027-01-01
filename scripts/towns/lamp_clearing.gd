class_name LampClearing
extends Node3D
## One grey clearing in the Swamp Wood with three lamp carriers in it (THE-444, docs/plans/tidesend-wilds.md), to find out whether
## turning your back on them is horrible. They only move while nobody is watching: face one and it stops dead and hides behind its lamp.
## A fart comes out of the back and is what stops them for good, so he has to turn round and let one creep right up. Touched, he starts
## again. Grey on purpose: no fog, no lights, no sound of their own. Stands in the wild (wilds.gd) and only does anything while he is near.

const AT := Vector2(452.0, 628.0)   ## in the wild's own metres: flat ground in the Swamp Wood, well off the roads
const RADIUS := 12.0                ## of the clearing; the trunks stand outside it
const WAKES := RADIUS + 1.0         ## inside this they are about
const FORGOT := 30.0                ## and this far off they go back to where they began
const CREEP := 0.9                  ## metres a second
const TOUCH := 0.75
const SEES := 0.2                   ## how far round he can see: the dot of his facing and the way to it (about 78 degrees each side)
const BEHIND := -0.5                ## what a fart reaches: within 60 degrees of straight behind
const REACH := 1.9                  ## metres a tap of a fart reaches, times its size
const PITCH := 30.0                 ## the camera starts this high in here, to see the ground behind him
## Where the three begin, and where he comes in: south, looking north at all of them.
const HOMES: Array[Vector2] = [Vector2(-7.5, -3.0), Vector2(0.5, -9.0), Vector2(8.0, -1.5)]
const ENTRY := Vector2(0.0, RADIUS - 1.0)
const PALE := Color(0.80, 0.83, 0.78)
const DARK := Color(0.06, 0.07, 0.06)
const FLAME := Color(1.0, 0.86, 0.45)
const BARK := Color(0.33, 0.32, 0.31)

var host: Node3D                    ## the wild (grey_town.gd): Pip, his camera and his clips
var carriers: Array[Dictionary] = []   ## {body, at, lamp, face, arms, hidden (0 to 1), done}
var inside := false
var caught := 0                     ## times he has been touched, for the probe
var _fart: TownFart
var _cloud := FluidFartCloud.new()
var _sounds := PipSounds.new()
var _farting := false
var _black: ColorRect
var _restarting := false
var _told := false
var _t := 0.0


static func attach(to: Node3D) -> LampClearing:
	var c := LampClearing.new()
	c.name = "LampClearing"
	c.host = to
	to.add_child(c)
	return c


func _ready() -> void:
	add_child(_cloud)
	add_child(_sounds)
	_fart = TownFart.give(self)
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_black)
	_plant()
	for home in HOMES:
		carriers.append(_make(AT + home))
	reset()


func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, host.ground.height(p), p.y)


## Bare trunks all round, with a way in from the south. Only Pip feels them, so the camera isn't shoved about.
func _plant() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = TownWalker.EDGE
	add_child(body)
	var bark := _flat(BARK)
	for row in 2:
		var n := 34 + row * 8
		for i in n:
			var a := TAU * i / n + row * 0.07 + sin(i * 7.3 + row) * 0.04
			var r := RADIUS + 1.2 + row * 2.6 + sin(i * 3.1) * 0.5
			var p := AT + Vector2(cos(a), sin(a)) * r
			if p.y > AT.y and absf(p.x - AT.x) < 2.8:
				continue
			var tall := 3.6 + sin(i * 5.7 + row) * 0.9 + row * 0.8
			var trunk := CylinderMesh.new()
			trunk.bottom_radius = 0.3
			trunk.top_radius = 0.1
			trunk.height = tall
			trunk.radial_segments = 6
			trunk.rings = 0
			var mi := _shape(self, trunk, bark, _on_ground(p) + Vector3.UP * tall * 0.5)
			mi.rotation.z = sin(i * 2.3) * 0.09
			var limb := _shape(self, trunk, bark, _on_ground(p) + Vector3.UP * tall * 0.68)
			limb.scale = Vector3(0.45, 0.35, 0.45)
			limb.rotation = Vector3(0.0, a * 3.0, 0.95)
			limb.position += limb.basis.y.normalized() * tall * 0.16
			var shape := CollisionShape3D.new()
			var post := CylinderShape3D.new()
			post.radius = 0.28
			post.height = 3.0
			shape.shape = post
			shape.position = _on_ground(p) + Vector3.UP * 1.5
			body.add_child(shape)


func _flat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _shape(to: Node3D, mesh: Mesh, paint: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.position = at
	to.add_child(mi)
	return mi


func _ball(r: float, tall := 0.0) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = tall if tall > 0.0 else r * 2.0
	m.radial_segments = 12
	m.rings = 6
	return m


## A thin pale thing, taller than Pip, with a jar in front of it. It faces its own +z.
func _make(at: Vector2) -> Dictionary:
	var body := Node3D.new()
	add_child(body)
	var skin := _flat(PALE)
	var torso := CapsuleMesh.new()
	torso.radius = 0.17
	torso.height = 1.35
	_shape(body, torso, skin, Vector3(0, 0.68, 0))
	var face := Node3D.new()
	face.position = Vector3(0, 1.5, 0.05)
	body.add_child(face)
	_shape(face, _ball(0.22, 0.56), skin, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_shape(face, _ball(0.05, 0.14), _flat(DARK, true), Vector3(0.08 * side, 0.03, 0.2))
	var arms := Node3D.new()
	arms.position = Vector3(0, 1.08, 0)
	body.add_child(arms)
	var limb := CapsuleMesh.new()
	limb.radius = 0.045
	limb.height = 0.75
	for side: float in [-1.0, 1.0]:
		var arm := _shape(arms, limb, skin, Vector3(0.17 * side, 0.0, 0.3))
		arm.rotation = Vector3(PI / 2.0, 0.28 * side, 0.0)
	var lamp := Node3D.new()
	lamp.position = Vector3(0, 0.0, 0.66)
	lamp.scale = Vector3.ONE * 1.5
	arms.add_child(lamp)
	var glass := _flat(Color(0.85, 0.92, 0.95, 0.22), true)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var jar := CylinderMesh.new()
	jar.top_radius = 0.17
	jar.bottom_radius = 0.17
	jar.height = 0.4
	jar.radial_segments = 10
	var lid := jar.duplicate() as CylinderMesh
	lid.height = 0.06
	var flame := _shape(lamp, _ball(0.13, 0.32), _flat(FLAME, true), Vector3.ZERO)
	_shape(lamp, jar, glass, Vector3.ZERO)
	_shape(lamp, lid, _flat(BARK), Vector3(0, 0.23, 0))
	return {"body": body, "at": at, "face": face, "arms": arms, "lamp": lamp, "flame": flame, "skin": skin, "hidden": 0.0, "done": false}


func reset() -> void:
	_told = false
	for i in carriers.size():
		var c := carriers[i]
		c["at"] = AT + HOMES[i]
		c["done"] = false
		c["hidden"] = 0.0
		(c["skin"] as StandardMaterial3D).albedo_color = PALE
		(c["flame"] as Node3D).scale = Vector3.ONE
		(c["body"] as Node3D).position = _on_ground(c["at"])
		(c["body"] as Node3D).rotation.y = atan2(ENTRY.x - HOMES[i].x, ENTRY.y - HOMES[i].y)
		_posed(c, 0.0)


## Whoever can hold a carrier still by looking at it: {at, ahead}, flat. Only Pip for now; Firefly's light joins him here next.
func watchers() -> Array[Dictionary]:
	var y: float = host.pip.look.rotation.y
	return [{"at": _pip(), "ahead": Vector2(sin(y), cos(y))}]


func watched(at: Vector2) -> bool:
	return watchers().any(func(w: Dictionary) -> bool: return (w["ahead"] as Vector2).dot((at - (w["at"] as Vector2)).normalized()) > SEES)


func _pip() -> Vector2:
	return Vector2(host.pip.position.x, host.pip.position.z)


func _process(delta: float) -> void:
	_t += delta
	var about: bool = host.pip != null and not host.held and host.can_process()
	var far := _pip().distance_to(AT) if about else INF
	_fart.tick(delta, about and far < WAKES and not _farting and not _restarting)
	if not about:
		inside = false
		return
	if far < WAKES:
		host._cam_help.looked()   # it mustn't swing round by itself while he is trying to turn his back
		if not inside:
			inside = true
			host._pitch = deg_to_rad(PITCH)
	elif inside and far > WAKES + 1.0:
		inside = false
	if inside and host.firefly != null:
		host.firefly.visible = false   # out of this one: turning his back is judged on its own (strand_road.gd brings her back)
	if not inside and far > FORGOT and carriers.any(func(c: Dictionary) -> bool: return c["at"] != AT + HOMES[carriers.find(c)] or c["done"]):
		reset()


func _physics_process(delta: float) -> void:
	if not inside or _restarting:
		return
	var pip := _pip()
	for c in carriers:
		var at: Vector2 = c["at"]
		var seen := watched(at)
		c["hidden"] = move_toward(c["hidden"], 1.0 if seen else 0.0, delta * (9.0 if seen else 2.5))
		var body := c["body"] as Node3D
		if c["done"]:
			if not seen:   # terribly shy: it sidles off to the trees while he isn't looking
				var rim := AT + HOMES[carriers.find(c)].normalized() * (RADIUS - 0.5)
				c["at"] = at.move_toward(rim, CREEP * 0.6 * delta)
		elif not seen:
			var step := at.move_toward(pip, CREEP * delta)
			for other in carriers:
				if other != c and step.distance_to(other["at"]) < 0.8 and step.distance_to(other["at"]) < at.distance_to(other["at"]):
					step = at + (at - (other["at"] as Vector2)).normalized().orthogonal() * CREEP * delta
			c["at"] = AT + (step - AT).limit_length(RADIUS)
			if (c["at"] as Vector2).distance_to(pip) < TOUCH:
				_touched()
				return
		at = c["at"]
		body.position = _on_ground(at)
		if not seen or c["done"]:   # stopped dead, it doesn't so much as turn
			body.rotation.y = lerp_angle(body.rotation.y, atan2(pip.x - at.x, pip.y - at.y), minf(1.0, delta * 6.0))
		_posed(c, c["hidden"])


## 0: coming, leaning in with the jar held low. 1: seen, ducked down behind the jar.
func _posed(c: Dictionary, h: float) -> void:
	var body := c["body"] as Node3D
	var face := c["face"] as Node3D
	var arms := c["arms"] as Node3D
	if c["done"]:   # upright, jar at its middle, head bashfully down
		body.rotation.x = 0.0
		face.position.y = 1.5
		face.rotation = Vector3(0.35 + 0.3 * h, 0.4 * h, 0.0)
		arms.position.y = lerpf(1.0, 1.38, h)
		return
	var bob := (1.0 - h) * sin(_t * 5.0 + (c["at"] as Vector2).x) * 0.03
	body.rotation.x = lerpf(0.22, 0.0, h)
	face.position.y = lerpf(1.5, 1.26, h) + bob
	face.rotation = Vector3(-0.15, 0.0, lerpf(0.28, 0.0, h))
	arms.position.y = lerpf(0.82, 1.3, h)
	arms.rotation.x = lerpf(0.35, 0.0, h)


## The district's own fart, for TownFart.
func pip_node() -> Node3D:
	return host.pip.look


func let_fart(size := 1.0) -> void:
	if _farting:
		return
	_farting = true
	host.still_for = 1.1
	var anim: AnimationPlayer = host._anim
	anim.get_animation("pip_fart").loop_mode = Animation.LOOP_NONE
	anim.speed_scale = 1.0
	anim.play("pip_fart")
	host._gait = "pip_fart"
	await get_tree().create_timer(8.0 / 24.0).timeout
	if not is_inside_tree():
		return
	var ahead: Vector2 = watchers()[0]["ahead"]
	_cloud.let_go(host.pip.global_position, Vector3(ahead.x, 0.0, ahead.y), size)
	_sounds.fart(size)
	Feel.rumble(&"fart", minf(0.55 * size, 1.0))
	if not _restarting:
		for c in carriers:
			var to: Vector2 = (c["at"] as Vector2) - _pip()
			if not c["done"] and to.length() <= REACH * size and ahead.dot(to.normalized()) < BEHIND:
				_clean(c)
	await get_tree().create_timer(0.8).timeout
	_farting = false


## Farted clean of the murk, it is only one of the wood's old lamplighters.
func _clean(c: Dictionary) -> void:
	c["done"] = true
	(c["skin"] as StandardMaterial3D).albedo_color = Color(0.78, 0.68, 0.52)
	(c["flame"] as Node3D).scale = Vector3.ONE * 1.25
	_posed(c, c["hidden"])
	var left := carriers.filter(func(o: Dictionary) -> bool: return not o["done"]).size()
	if left == 0 and not _told:
		_told = true
		host.say("All three look terribly embarrassed.")


## A hand on his shoulder: black, and back to the way in.
func _touched() -> void:
	_restarting = true
	caught += 1
	host.still_for = 2.4
	Feel.rumble(&"fart", 1.0)
	_black.color.a = 1.0
	host.say("Something touched his shoulder.")
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree():
		return
	var back := AT + ENTRY
	host.place_pip(_on_ground(back), PI)
	host._pitch = deg_to_rad(PITCH)
	reset()
	_restarting = false
	create_tween().tween_property(_black, "color:a", 0.0, 0.6)
